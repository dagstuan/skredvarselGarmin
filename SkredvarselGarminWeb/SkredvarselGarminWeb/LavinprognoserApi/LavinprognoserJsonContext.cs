using System.Text.Json;
using System.Text.Json.Serialization;

using SkredvarselGarminWeb.LavinprognoserApi.Models;

namespace SkredvarselGarminWeb.LavinprognoserApi;

[JsonSourceGenerationOptions(PropertyNameCaseInsensitive = true)]
[JsonSerializable(typeof(WfsFeatureCollection<JsonElement>))]
[JsonSerializable(typeof(WfsFeatureCollection<LavinprognoserLocation>))]
[JsonSerializable(typeof(LavinprognoserWebResponse))]
public partial class LavinprognoserJsonContext : JsonSerializerContext
{
}
