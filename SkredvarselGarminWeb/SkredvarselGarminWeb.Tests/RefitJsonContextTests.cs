using System.Net;
using System.Reflection;
using System.Text;
using System.Text.Json.Serialization;

using AwesomeAssertions;

using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Http;

using Refit;

using SkredvarselGarminWeb.Configuration;
using SkredvarselGarminWeb.LavinprognoserApi;
using SkredvarselGarminWeb.NtfyApi;
using SkredvarselGarminWeb.Options;
using SkredvarselGarminWeb.VarsomApi;
using SkredvarselGarminWeb.VippsApi;

namespace SkredvarselGarminWeb.Tests;

/// <summary>
/// Refit 18 has no reflection-based JSON: every request body and response type of a client must be
/// registered in that client's source-generated JsonSerializerContext, or calls fail at run time.
/// </summary>
public class RefitJsonContextTests
{
    public static TheoryData<Type, JsonSerializerContext> Clients => new()
    {
        { typeof(IVarsomApi), VarsomJsonContext.Default },
        { typeof(IVippsApiClient), VippsJsonContext.Default },
        { typeof(ILavinprognoserWfsApi), LavinprognoserJsonContext.Default },
        { typeof(ILavinprognoserWebsiteApi), LavinprognoserJsonContext.Default },
        { typeof(INtfyApiClient), NtfyJsonContext.Default },
    };

    [Theory]
    [MemberData(nameof(Clients))]
    public void Context_should_describe_every_body_and_response_type(Type apiType, JsonSerializerContext context)
    {
        var jsonTypes = apiType.GetMethods()
            .SelectMany(m => m.GetParameters()
                .Where(p => p.GetCustomAttribute<BodyAttribute>() is not null)
                .Select(p => p.ParameterType)
                .Append(UnwrapResponseType(m.ReturnType)))
            .OfType<Type>()
            .Distinct();

        foreach (var type in jsonTypes)
        {
            context.GetTypeInfo(type).Should().NotBeNull(
                $"{type} is used by {apiType.Name} and must be registered with [JsonSerializable] on {context.GetType().Name}");
        }
    }

    [Fact]
    public async Task Varsom_client_should_deserialize_detailed_warnings()
    {
        const string json = """
        [
          {
            "PublishTime": "2026-12-17T16:00:00",
            "ValidFrom": "2026-12-18T00:00:00",
            "ValidTo": "2026-12-18T23:59:59",
            "DangerLevel": "2",
            "MainText": "Moderat skredfare.",
            "EmergencyWarning": "Ikke gitt",
            "IsTendency": false,
            "AvalancheProblems": [
              {
                "AvalancheProblemTypeName": "Fokksnø (flak)",
                "AvalancheProblemTypeId": 10,
                "ExposedHeight1": 800,
                "ExposedHeight2": 0,
                "ExposedHeightFill": 1,
                "ValidExpositions": "11100001",
                "DangerLevel": 2,
                "DestructiveSizeExtId": 2,
                "AvalTriggerSensitivityId": 20,
                "AvalPropagationId": 1
              }
            ],
            "MountainWeather": {
              "CloudCoverName": "Skyet",
              "MeasurementTexts": [ { "SortOrder": 1, "Text": "Nedbør 5 mm" } ]
            }
          }
        ]
        """;

        var api = CreateClient<IVarsomApi>(json);

        var warnings = (await api.GetDetailedWarningsByRegion(3028, "1", new DateOnly(2026, 12, 18), new DateOnly(2026, 12, 22))).ToList();

        warnings.Should().ContainSingle();
        warnings[0].DangerLevel.Should().Be("2");
        warnings[0].AvalancheProblems.Should().ContainSingle()
            .Which.ExposedHeight1.Should().Be(800);
        warnings[0].MountainWeather!.MeasurementTexts.Should().ContainSingle()
            .Which.Text.Should().Be("Nedbør 5 mm");
    }

    private static Type? UnwrapResponseType(Type returnType)
    {
        var type = returnType;
        while (type.IsGenericType)
        {
            var definition = type.GetGenericTypeDefinition();
            if (definition != typeof(Task<>) && definition != typeof(ApiResponse<>) && definition != typeof(IApiResponse<>))
            {
                return type;
            }

            type = type.GetGenericArguments()[0];
        }

        return type == typeof(Task) || typeof(IApiResponse).IsAssignableFrom(type) ? null : type;
    }

    private static T CreateClient<T>(string responseJson) where T : class
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddRefitClients(new VippsOptions { BaseUrl = "https://vipps.example" });
        services.ConfigureAll<HttpClientFactoryOptions>(o =>
            o.HttpMessageHandlerBuilderActions.Add(b => b.PrimaryHandler = new StubHandler(responseJson)));

        return services.BuildServiceProvider().GetRequiredService<T>();
    }

    private sealed class StubHandler(string json) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) =>
            Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StringContent(json, Encoding.UTF8, "application/json"),
            });
    }
}
