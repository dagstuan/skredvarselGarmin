using System.Security.Claims;

using AwesomeAssertions;

using Microsoft.EntityFrameworkCore;

using NSubstitute;

using SkredvarselGarminWeb.Database;
using SkredvarselGarminWeb.Entities;
using SkredvarselGarminWeb.Helpers;
using SkredvarselGarminWeb.Services;

namespace SkredvarselGarminWeb.Tests;

public class UserServiceTests
{
    [Fact]
    public void RegisterLogin_should_update_tracked_user_with_same_id_when_email_has_changed()
    {
        using var dbContext = CreateDbContext();
        dbContext.Users.Add(new User
        {
            Id = "vipps-sub",
            Email = "old@example.com",
            Name = "Old Name",
            CreatedDate = new DateOnly(2025, 1, 1),
            LastLoggedIn = new DateOnly(2025, 1, 1),
        });
        dbContext.SaveChanges();

        // Load the user so it is tracked, like the Vipps subscribe callback does.
        var trackedUser = dbContext.Users.First(u => u.Id == "vipps-sub");

        var dateTimeNowProvider = Substitute.For<IDateTimeNowProvider>();
        dateTimeNowProvider.Now.Returns(new DateTime(2026, 12, 17));

        var userService = new UserService(dbContext, dateTimeNowProvider);

        userService.RegisterLogin(CreatePrincipal("vipps-sub", "new@example.com", "New Name"));

        dbContext.Users.Should().ContainSingle();
        trackedUser.Email.Should().Be("new@example.com");
        trackedUser.Name.Should().Be("New Name");
        trackedUser.LastLoggedIn.Should().Be(new DateOnly(2026, 12, 17));
    }

    private static ClaimsPrincipal CreatePrincipal(string sub, string email, string name)
    {
        return new ClaimsPrincipal(new ClaimsIdentity(
        [
            new Claim("sub", sub),
            new Claim("email", email),
            new Claim("name", name),
        ]));
    }

    private static SkredvarselDbContext CreateDbContext()
    {
        var dbContextOptions = new DbContextOptionsBuilder<SkredvarselDbContext>()
            .UseInMemoryDatabase($"UserServiceTests-{Guid.NewGuid()}")
            .Options;

        var dbContext = new SkredvarselDbContext(dbContextOptions);
        dbContext.Database.EnsureCreated();

        return dbContext;
    }
}
