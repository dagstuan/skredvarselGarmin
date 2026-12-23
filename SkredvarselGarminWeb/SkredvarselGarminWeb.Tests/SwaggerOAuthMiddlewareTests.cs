using System.Security.Claims;

using AwesomeAssertions;

using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

using NSubstitute;

using SkredvarselGarminWeb.Middlewares;

namespace SkredvarselGarminWeb.Tests;

public class SwaggerOAuthMiddlewareTests
{
    private const string AdminEmail = "admin@example.com";

    private readonly IAuthenticationService _authenticationService = Substitute.For<IAuthenticationService>();
    private bool _isServed;

    [Theory]
    [InlineData("/swagger/index.html")]
    [InlineData("/swagger/v1/swagger.json")]
    public async Task Should_serve_swagger_to_the_admin(string path)
    {
        await Invoke(path, SignedIn(AdminEmail));

        _isServed.Should().BeTrue();
    }

    [Theory]
    [InlineData("/swagger/index.html")]
    [InlineData("/swagger/v1/swagger.json")]
    public async Task Should_refuse_other_signed_in_users(string path)
    {
        var context = await Invoke(path, SignedIn("user@example.com"));

        _isServed.Should().BeFalse();
        await _authenticationService.Received(1).ForbidAsync(context, null, null);
    }

    [Fact]
    public async Task Should_ask_signed_out_users_to_log_in()
    {
        var context = await Invoke("/swagger/index.html", new ClaimsPrincipal(new ClaimsIdentity()));

        _isServed.Should().BeFalse();
        await _authenticationService.Received(1).ChallengeAsync(context, null, null);
    }

    [Fact]
    public async Task Should_leave_other_paths_alone()
    {
        await Invoke("/api/subscription", new ClaimsPrincipal(new ClaimsIdentity()));

        _isServed.Should().BeTrue();
    }

    private static ClaimsPrincipal SignedIn(string email) =>
        new(new ClaimsIdentity([new Claim("email", email)], "Test"));

    private async Task<HttpContext> Invoke(string path, ClaimsPrincipal user)
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddSingleton(_authenticationService);
        // The same as in AuthenticationConfiguration.
        services.AddAuthorizationBuilder()
            .AddPolicy("Admin", policy => policy.RequireClaim("email", AdminEmail));
        var serviceProvider = services.BuildServiceProvider();

        var context = new DefaultHttpContext { RequestServices = serviceProvider, User = user };
        context.Request.Path = path;

        var middleware = new SwaggerOAuthMiddleware(_ =>
        {
            _isServed = true;
            return Task.CompletedTask;
        });
        await middleware.InvokeAsync(context, serviceProvider.GetRequiredService<IAuthorizationService>());
        return context;
    }
}
