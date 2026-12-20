using System.Text.Json;
using System.Text.Json.Serialization;

namespace SkredvarselGarminWeb.NtfyApi;

[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(string))]
public partial class NtfyJsonContext : JsonSerializerContext
{
}
