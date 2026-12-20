using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.Json.Serialization.Metadata;

using Polly;
using Polly.Extensions.Http;
using Polly.Timeout;

using Refit;

using SkredvarselGarminWeb.LavinprognoserApi;
using SkredvarselGarminWeb.NtfyApi;
using SkredvarselGarminWeb.Options;
using SkredvarselGarminWeb.VarsomApi;
using SkredvarselGarminWeb.VippsApi;

namespace SkredvarselGarminWeb.Configuration;

public static class RefitConfiguration
{
    // Refit 18 no longer builds JSON type metadata by reflection, so every client needs
    // serializer options with a TypeInfoResolver. These mirror Refit 16's defaults.
    private static SystemTextJsonContentSerializer CreateContentSerializer() =>
        new(new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true,
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
            NumberHandling = JsonNumberHandling.AllowReadingFromString,
            TypeInfoResolver = new DefaultJsonTypeInfoResolver(),
        });

    private static readonly RefitSettings DefaultRefitSettings = new()
    {
        ContentSerializer = CreateContentSerializer()
    };

    private static readonly RefitSettings LavinprognoserRefitSettings = new()
    {
        ContentSerializer = CreateContentSerializer()
    };

    public static void AddRefitClients(this IServiceCollection serviceCollection, VippsOptions vippsOptions)
    {
        serviceCollection.AddSingleton<VippsAuthTokenStore>();
        serviceCollection.AddTransient<VippsAuthenticatedHttpClientHandler>();

        var retryPolicy = HttpPolicyExtensions
            .HandleTransientHttpError()
            .Or<TimeoutRejectedException>() // thrown by Polly's TimeoutPolicy if the inner execution times out
            .WaitAndRetryAsync(
            [
                TimeSpan.FromSeconds(1),
                TimeSpan.FromSeconds(5),
                TimeSpan.FromSeconds(30)
            ]);

        var timeoutPolicy = Policy.TimeoutAsync<HttpResponseMessage>(TimeSpan.FromSeconds(30));

        serviceCollection.AddRefitGeneratedClient<IVippsApiClient>(DefaultRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri(vippsOptions.BaseUrl))
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy)
            .AddHttpMessageHandler<VippsAuthenticatedHttpClientHandler>();

        var varsomApiSettings = new RefitSettings
        {
            ContentSerializer = CreateContentSerializer(),
            UrlParameterFormatter = new DateOnlyUrlParameterFormatter()
        };
        serviceCollection.AddRefitGeneratedClient<IVarsomApi>(varsomApiSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://api01.nve.no/hydrology/forecast/avalanche/v6.3.0/api"))
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddTransient<LavinprognoserLoggingHandler>();
        serviceCollection.AddRefitGeneratedClient<ILavinprognoserWfsApi>(LavinprognoserRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://nvgis.naturvardsverket.se/geoserver/lavinprognoser/"))
            .ConfigurePrimaryHttpMessageHandler(() => new SocketsHttpHandler
            {
                MaxConnectionsPerServer = 10,
            })
            .AddHttpMessageHandler<LavinprognoserLoggingHandler>()
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddRefitGeneratedClient<ILavinprognoserWebsiteApi>(LavinprognoserRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://www.lavinprognoser.se/"))
            .ConfigurePrimaryHttpMessageHandler(() => new SocketsHttpHandler
            {
                MaxConnectionsPerServer = 10,
            })
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddTransient<ILavinprognoserApi, LavinprognoserApiClient>();

        serviceCollection.AddRefitGeneratedClient<INtfyApiClient>(DefaultRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://ntfy.sh/skredvarsel"));
    }
}
