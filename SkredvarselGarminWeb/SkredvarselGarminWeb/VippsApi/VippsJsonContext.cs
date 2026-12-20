using System.Text.Json;
using System.Text.Json.Serialization;

using SkredvarselGarminWeb.VippsApi.Models;

namespace SkredvarselGarminWeb.VippsApi;

// Web defaults (camelCase, case-insensitive, numbers readable from strings) match Refit 16's defaults.
[JsonSourceGenerationOptions(JsonSerializerDefaults.Web)]
[JsonSerializable(typeof(Agreement))]
[JsonSerializable(typeof(List<Agreement>))]
[JsonSerializable(typeof(DraftAgreementRequest))]
[JsonSerializable(typeof(DraftAgreementResponse))]
[JsonSerializable(typeof(PatchAgreementRequest))]
[JsonSerializable(typeof(Charge))]
[JsonSerializable(typeof(List<Charge>))]
[JsonSerializable(typeof(CreateChargeRequest))]
[JsonSerializable(typeof(CreateChargeResponse))]
[JsonSerializable(typeof(CaptureChargeRequest))]
[JsonSerializable(typeof(UserInfo))]
public partial class VippsJsonContext : JsonSerializerContext
{
}
