using AwesomeAssertions;

using SkredvarselGarminWeb.Helpers;

namespace SkredvarselGarminWeb.Tests;

public class PrerenderedPagesTests
{
    private static readonly HashSet<string> Files =
    [
        "/index.html",
        "/faq/index.html",
        "/en/index.html",
        "/en/faq/index.html",
    ];

    [Theory]
    [InlineData("/", "/index.html")]
    [InlineData("/faq", "/faq/index.html")]
    [InlineData("/faq/", "/faq/index.html")]
    [InlineData("/en", "/en/index.html")]
    [InlineData("/en/faq", "/en/faq/index.html")]
    [InlineData("/account", null)]
    [InlineData("/en/account", null)]
    [InlineData("/index.html", null)]
    [InlineData("/assets/app.js", null)]
    [InlineData("/en/../faq", null)]
    [InlineData("", null)]
    [InlineData(null, null)]
    public void Resolve_should_find_the_prerendered_file_for_a_page(string? path, string? expected)
    {
        PrerenderedPages.Resolve(path, Files.Contains).Should().Be(expected);
    }
}
