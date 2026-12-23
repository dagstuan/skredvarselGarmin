using Hangfire;

using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Http.Extensions;
using Microsoft.EntityFrameworkCore;

using Resend;

using SkredvarselGarminWeb.Configuration;
using SkredvarselGarminWeb.Database;
using SkredvarselGarminWeb.Endpoints;
using SkredvarselGarminWeb.Hangfire;
using SkredvarselGarminWeb.Helpers;
using SkredvarselGarminWeb.MagicLink;
using SkredvarselGarminWeb.Middlewares;
using SkredvarselGarminWeb.Options;
using SkredvarselGarminWeb.Services;

using Stripe;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddHealthChecks();

builder.Services.AddProblemDetails();
builder.Services.AddMemoryCache();
builder.Services.AddHttpContextAccessor();

builder.Services.AddDataProtection()
    .PersistKeysToDbContext<SkredvarselDbContext>();

builder.Services.Configure<AppOptions>(builder.Configuration.GetSection("App"));

var databaseOptions = builder.Configuration.GetSection("Database").Get<DatabaseOptions>()!;
builder.Services.ConfigureDatabase(databaseOptions);
builder.Services.ConfigureHangfireServices(databaseOptions);

var vippsOptionsSection = builder.Configuration.GetSection("Vipps");
builder.Services.Configure<VippsOptions>(vippsOptionsSection);
var vippsOptions = vippsOptionsSection.Get<VippsOptions>();

var stripeOptionsSection = builder.Configuration.GetSection("Stripe");
builder.Services.Configure<StripeOptions>(stripeOptionsSection);

builder.Services.AddTransient<IStripeClient>(f => new StripeClient(stripeOptionsSection.Get<StripeOptions>()!.ApiKey));

StripeConfiguration.ApiKey = stripeOptionsSection.Get<StripeOptions>()!.ApiKey;

var authOptions = builder.Configuration.GetSection("Auth").Get<AuthOptions>();
var googleOptions = builder.Configuration.GetSection("Google").Get<GoogleOptions>();
var facebookOptions = builder.Configuration.GetSection("Facebook").Get<FacebookOptions>();

builder.Services.AddTransient<IDateTimeNowProvider, DateTimeNowProvider>();
builder.Services.AddTransient<IGarminAuthenticationService, GarminAuthenticationService>();
builder.Services.AddTransient<IVippsAgreementService, VippsAgreementService>();
builder.Services.AddTransient<IUserService, UserService>();
builder.Services.AddTransient<IStripeGateway, StripeGateway>();
builder.Services.AddTransient<IStripeService, StripeService>();
builder.Services.AddTransient<INotificationService, NotificationService>();
builder.Services.AddTransient<IForecastAreaService, ForecastAreaService>();
builder.Services.AddTransient<ILavinprognoserWarningService, LavinprognoserWarningService>();
builder.Services.AddHostedService<LavinprognoserCacheWarmer>();
builder.Services.AddTransient<IVarsomWarningService, VarsomWarningService>();
builder.Services.AddTransient<ISwedishForecastAreaSeeder, SwedishForecastAreaSeeder>();
builder.Services.AddTransient<IWatchService, WatchService>();

builder.Services.SetupAuthentication(authOptions!, googleOptions!, facebookOptions!);
builder.Services.AddRefitClients(vippsOptions!);

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.CustomSchemaIds(type => type.ToString());
    c.SwaggerDoc("v1", new Microsoft.OpenApi.OpenApiInfo { Title = "SkredvarselGarminWeb", Version = "v1" });
});

builder.Services.AddHttpClient<ResendClient>();

var healthchecksOptionsSection = builder.Configuration.GetSection("Healthchecks");
builder.Services.Configure<HealthchecksOptions>(healthchecksOptionsSection);
builder.Services.AddHttpClient(HangfireService.HealthchecksHttpClientName, client => client.Timeout = TimeSpan.FromSeconds(10));

var resendOptionsSection = builder.Configuration.GetSection("Resend");
builder.Services.Configure<ResendOptions>(resendOptionsSection);
var resendOptions = resendOptionsSection.Get<ResendOptions>() ?? new ResendOptions();

builder.Services.Configure<ResendClientOptions>(
    o => o.ApiToken = resendOptions.ApiToken);
builder.Services.AddTransient<IResend, ResendClient>();
builder.Services.AddTransient<IEmailService, EmailService>();
builder.Services.AddTransient<IResendAudienceSyncService, ResendAudienceSyncService>();

builder.Services.AddTransient<IMagicLinkTokenDataFormat, MagicLinkTokenDataFormat>();

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<SkredvarselDbContext>();
    db.Database.Migrate();

    var backgroundJobClient = scope.ServiceProvider.GetRequiredService<IBackgroundJobClient>();
    backgroundJobClient.Enqueue<HangfireService>(s => s.SeedSwedishForecastAreas(CancellationToken.None));
}

app.Use(next => context =>
{
    if (string.Equals(context.Request.Headers["X-Forwarded-Proto"], "https", StringComparison.OrdinalIgnoreCase))
    {
        context.Request.Scheme = "https";
    }

    return next(context);
});

app.UseCookiePolicy();
app.UseAuthentication();
app.UseAuthorization();

app.MapHealthChecks("/healthz");

app.MapUserEndpoints();
app.MapAuthEndpoints();
app.MapVarsomApiEndpoints(authOptions!);
app.MapLavinprognoserApiEndpoints(authOptions!);
app.MapLocationApiEndpoints(authOptions!);
app.MapStripeSubscriptionEndpoints();
app.MapVippsSubscriptionEndpoints();
app.MapSubscriptionApiEndpoints();
app.MapWatchApiEndpoints();
app.MapAdminEndpoints();
app.MapForecastAreaEndpoints();

app.MapHangfireDashboard();

app.UseMiddleware<SwaggerOAuthMiddleware>();
app.UseSwagger();
app.UseSwaggerUI();

using (var scope = app.Services.CreateScope())
{
    var recurringJobManager = scope.ServiceProvider.GetRequiredService<IRecurringJobManager>();
    recurringJobManager.AddOrUpdate<HangfireService>("UpdatePendingAgreements", s => s.UpdatePendingAgreements(), "*/10 * * * *");
    recurringJobManager.AddOrUpdate<HangfireService>("RemoveStalePendingAgreements", s => s.RemoveStalePendingAgreements(), "*/10 * * * *");
    recurringJobManager.AddOrUpdate<HangfireService>("UpdateAgreementCharges", s => s.UpdateAgreementCharges(), "5 * * * *");
    recurringJobManager.AddOrUpdate<HangfireService>("RemoveStaleWatchAddRequests", s => s.RemoveStaleWatchAddRequests(), "*/25 * * * *");
    recurringJobManager.AddOrUpdate<HangfireService>("RemoveStaleUsers", s => s.RemoveStaleUsers(), "0 3 * * *");
    recurringJobManager.AddOrUpdate<HangfireService>("SyncResendAudience", s => s.SyncResendAudience(CancellationToken.None), "30 3 * * *");

    recurringJobManager.AddOrUpdate<HangfireService>("SeedSwedishForecastAreas", s => s.SeedSwedishForecastAreas(CancellationToken.None), Cron.Daily);
    recurringJobManager.AddOrUpdate<HangfireService>("CreateNextChargeForAgreements", s => s.CreateNextChargeForAgreements(), Cron.Hourly);

    recurringJobManager.AddOrUpdate<HangfireService>("PingHealthchecks", s => s.PingHealthchecks(CancellationToken.None), "*/10 * * * *");

    recurringJobManager.RemoveIfExists("CreateNextChargeForAgreement");
    recurringJobManager.RemoveIfExists("PreWarmLavinprognoserCache");
}

if (app.Environment.IsDevelopment())
{
    app.MapTestEndpoints();

    // Redirect all non-matched requests to SPA.
    app.Use(async (context, next) =>
    {
        var endpoint = context.GetEndpoint();

        if (endpoint == null)
        {
            var redirectUrl = UriHelper.BuildAbsolute(
                "https",
                new HostString("localhost:5173"),
                context.Request.PathBase,
                context.Request.Path,
                context.Request.QueryString);

            context.Response.Redirect(redirectUrl);
        }
        else
        {
            await next();
        }
    });
}
else
{
    // Public pages are prerendered at build time (React Router, Frontend/react-router.config.ts).
    // Serve their HTML, and the app shell (__spa-fallback.html) for every other page.
    app.Use(async (context, next) =>
    {
        if (HttpMethods.IsGet(context.Request.Method) || HttpMethods.IsHead(context.Request.Method))
        {
            var fileProvider = app.Environment.WebRootFileProvider;
            var file = PrerenderedPages.Resolve(
                context.Request.Path.Value,
                path => fileProvider.GetFileInfo(path).Exists);
            if (file is not null)
            {
                // Routing already matched the fallback below; clear it so the static
                // file middleware serves the file instead.
                context.Request.Path = file;
                context.SetEndpoint(null);
            }
        }

        await next();
    });
    app.UseStaticFiles(new StaticFileOptions
    {
        OnPrepareResponse = ctx =>
        {
            // Files under /assets/ have a content hash in their name. Others (the
            // pages, robots.txt, sitemap.xml, og-image.jpg) keep their name.
            if (ctx.Context.Request.Path.StartsWithSegments("/assets"))
            {
                ctx.Context.Response.Headers.Append("Cache-Control", $"public, max-age=31536000");
            }
        },
    });
    app.MapFallbackToFile("__spa-fallback.html");
}

app.Run();
