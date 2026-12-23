using System.Net;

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
    // Refit 18 does not use reflection-based JSON, so each client gets a source-generated
    // JsonSerializerContext listing its request and response types.
    private static readonly RefitSettings LavinprognoserRefitSettings =
        RefitSettings.ForJsonContext(LavinprognoserJsonContext.Default);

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

        serviceCollection.AddRefitGeneratedClient<IVippsApiClient>(RefitSettings.ForJsonContext(VippsJsonContext.Default))
            .ConfigureHttpClient(c => c.BaseAddress = new Uri(vippsOptions.BaseUrl))
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy)
            .AddHttpMessageHandler<VippsAuthenticatedHttpClientHandler>();

        // Ask for compressed answers: the forecasts are JSON, several times larger uncompressed.
        static SocketsHttpHandler Decompressing() => new()
        {
            AutomaticDecompression = DecompressionMethods.All,
        };
        static SocketsHttpHandler LavinprognoserHandler()
        {
            var handler = Decompressing();
            handler.MaxConnectionsPerServer = 10;
            return handler;
        }

        var varsomApiSettings = new RefitSettings
        {
            ContentSerializer = SystemTextJsonContentSerializer.ForContext(VarsomJsonContext.Default),
            UrlParameterFormatter = new DateOnlyUrlParameterFormatter()
        };
        serviceCollection.AddRefitGeneratedClient<IVarsomApi>(varsomApiSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://api01.nve.no/hydrology/forecast/avalanche/v6.3.0/api"))
            .ConfigurePrimaryHttpMessageHandler(Decompressing)
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddTransient<LavinprognoserLoggingHandler>();
        serviceCollection.AddRefitGeneratedClient<ILavinprognoserWfsApi>(LavinprognoserRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://nvgis.naturvardsverket.se/geoserver/lavinprognoser/"))
            .ConfigurePrimaryHttpMessageHandler(LavinprognoserHandler)
            .AddHttpMessageHandler<LavinprognoserLoggingHandler>()
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddRefitGeneratedClient<ILavinprognoserWebsiteApi>(LavinprognoserRefitSettings)
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://www.lavinprognoser.se/"))
            .ConfigurePrimaryHttpMessageHandler(LavinprognoserHandler)
            .AddPolicyHandler(retryPolicy)
            .AddPolicyHandler(timeoutPolicy);

        serviceCollection.AddTransient<ILavinprognoserApi, LavinprognoserApiClient>();

        serviceCollection.AddRefitGeneratedClient<INtfyApiClient>(RefitSettings.ForJsonContext(NtfyJsonContext.Default))
            .ConfigureHttpClient(c => c.BaseAddress = new Uri("https://ntfy.sh/skredvarsel"));
    }
}
