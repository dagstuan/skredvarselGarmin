namespace SkredvarselGarminWeb.Helpers;

public static class PrerenderedPages
{
    // The file the frontend build prerendered for a page path, like
    // "/en/faq/index.html" for "/en/faq" and "/index.html" for "/". Null for paths
    // with a file extension or "..", and for pages that weren't prerendered (the
    // app shell, __spa-fallback.html, serves those).
    public static string? Resolve(string? path, Func<string, bool> fileExists)
    {
        if (string.IsNullOrEmpty(path) || path[0] != '/' || path.Contains("..") || path.Contains('\\'))
        {
            return null;
        }

        var trimmed = path.TrimEnd('/');
        var lastSegment = trimmed[(trimmed.LastIndexOf('/') + 1)..];
        if (lastSegment.Contains('.'))
        {
            return null;
        }

        var file = $"{trimmed}/index.html";
        return fileExists(file) ? file : null;
    }
}
