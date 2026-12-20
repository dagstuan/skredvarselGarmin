using System.Text.Json;
using System.Text.Json.Serialization;

using SkredvarselGarminWeb.VarsomApi.Models;

namespace SkredvarselGarminWeb.VarsomApi;

// Web defaults (camelCase, case-insensitive, numbers readable from strings) match Refit 16's defaults.
[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(IEnumerable<VarsomDetailedAvalancheWarning>))]
public partial class VarsomJsonContext : JsonSerializerContext
{
}
