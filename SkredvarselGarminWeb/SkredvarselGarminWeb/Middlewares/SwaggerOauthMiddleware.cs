using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;

namespace SkredvarselGarminWeb.Middlewares;

// Swagger (the UI and its JSON) is for the admin only: someone signed out is
// sent to log in, and anyone else signed in is refused.
public class SwaggerOAuthMiddleware(RequestDelegate next)
{
    private readonly RequestDelegate next = next;

    public async Task InvokeAsync(HttpContext context, IAuthorizationService authorizationService)
    {
        if (IsSwaggerUI(context.Request.Path))
        {
            if (!context.User.Identity?.IsAuthenticated ?? true)
            {
                await context.ChallengeAsync();
                return;
            }

            var result = await authorizationService.AuthorizeAsync(context.User, "Admin");
            if (!result.Succeeded)
            {
                await context.ForbidAsync();
                return;
            }
        }
        await next.Invoke(context);
    }
    public bool IsSwaggerUI(PathString pathString)
    {
        return pathString.StartsWithSegments("/swagger");
    }
}
