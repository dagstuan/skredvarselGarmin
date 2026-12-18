using System.Net;

using AutoFixture;

using AwesomeAssertions;

using Hangfire;
using Hangfire.Storage;

using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.Logging;

using NSubstitute;

using Refit;

using SkredvarselGarminWeb.Database;
using SkredvarselGarminWeb.Entities;
using SkredvarselGarminWeb.Helpers;
using SkredvarselGarminWeb.Services;
using SkredvarselGarminWeb.VippsApi;

using VippsAgreement = SkredvarselGarminWeb.VippsApi.Models.Agreement;
using VippsAgreementCampaign = SkredvarselGarminWeb.VippsApi.Models.AgreementCampaign;
using VippsAgreementStatus = SkredvarselGarminWeb.VippsApi.Models.AgreementStatus;
using VippsCampaignType = SkredvarselGarminWeb.VippsApi.Models.CampaignType;
using VippsCaptureChargeRequest = SkredvarselGarminWeb.VippsApi.Models.CaptureChargeRequest;
using VippsCharge = SkredvarselGarminWeb.VippsApi.Models.Charge;
using VippsChargeStatus = SkredvarselGarminWeb.VippsApi.Models.ChargeStatus;
using VippsCreateChargeRequest = SkredvarselGarminWeb.VippsApi.Models.CreateChargeRequest;
using VippsCreateChargeResponse = SkredvarselGarminWeb.VippsApi.Models.CreateChargeResponse;
using VippsPatchAgreementRequest = SkredvarselGarminWeb.VippsApi.Models.PatchAgreementRequest;
using VippsPatchAgreementStatus = SkredvarselGarminWeb.VippsApi.Models.PatchAgreementStatus;
using VippsPeriod = SkredvarselGarminWeb.VippsApi.Models.Period;
using VippsPeriodUnit = SkredvarselGarminWeb.VippsApi.Models.PeriodUnit;

namespace SkredvarselGarminWeb.Tests;

public class SubscriptionServiceTests
{
    private readonly Fixture _fixture;
    private readonly SkredvarselDbContext _dbContext;
    private readonly IDateTimeNowProvider _dateTimeNowProvider;
    private readonly IVippsApiClient _vippsApiClient;
    private readonly IVippsAgreementService _subscriptionService;

    public SubscriptionServiceTests()
    {
        _fixture = new Fixture();
        _fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        _fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var dbContextOptions = new DbContextOptionsBuilder<SkredvarselDbContext>()
            .UseInMemoryDatabase("HangfireServiceTests")
            .ConfigureWarnings(b => b.Ignore(InMemoryEventId.TransactionIgnoredWarning))
            .Options;

        _dbContext = new SkredvarselDbContext(dbContextOptions);
        _dbContext.Database.EnsureDeleted();
        _dbContext.Database.EnsureCreated();

        _vippsApiClient = Substitute.For<IVippsApiClient>();
        _dateTimeNowProvider = Substitute.For<IDateTimeNowProvider>();

        var jobStorageConnection = Substitute.For<IStorageConnection>();
        jobStorageConnection
            .AcquireDistributedLock(Arg.Any<string>(), Arg.Any<TimeSpan>())
            .Returns(Substitute.For<IDisposable>());
        var jobStorage = Substitute.For<JobStorage>();
        jobStorage.GetConnection().Returns(jobStorageConnection);

        _subscriptionService = new VippsAgreementService(
            _dbContext,
            _vippsApiClient,
            _dateTimeNowProvider,
            Substitute.For<INotificationService>(),
            jobStorage,
            Substitute.For<ILogger<VippsAgreementService>>());
    }

    [Fact]
    public async Task Should_claim_charge_and_update_agreement_with_NextChargeDate_and_NextChargeAmount()
    {
        var agreementStart = new DateOnly(2023, 2, 13);

        var nextChargeDate = new DateOnly(2023, 4, 13);
        var expectedNextChargeDate = new DateOnly(2023, 5, 13);

        _dateTimeNowProvider.Now.Returns(nextChargeDate.ToDateTime(TimeOnly.MinValue).AddDays(7.0));

        var nextVippsCharge = _fixture.Build<VippsCharge>()
            .With(c => c.Status, VippsChargeStatus.RESERVED)
            .Create();

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, nextChargeDate)
            .With(a => a.NextChargeId, nextVippsCharge.Id)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Type = VippsCampaignType.PeriodCampaign,
                Price = 2000,
                End = new DateTime(2023, 2, 12),
                Period = new VippsPeriod
                {
                    Count = 1,
                    Unit = VippsPeriodUnit.Month
                }
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);
        _vippsApiClient.GetCharge(agreement.Id, nextVippsCharge.Id).Returns(nextVippsCharge);

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.StatusCode.Returns(HttpStatusCode.OK);
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Any<VippsCaptureChargeRequest>(), Arg.Any<Guid>()).Returns(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Is<VippsCaptureChargeRequest>(x => x.Amount == nextVippsCharge.Amount), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(expectedNextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_not_do_anything_if_agreement_is_not_due_for_charge()
    {
        var agreementStart = new DateOnly(2023, 2, 13);
        var nextChargeDate = new DateOnly(2023, 2, 25);

        _dateTimeNowProvider.Now.Returns(new DateOnly(2023, 2, 20).ToDateTime(TimeOnly.MinValue));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, nextChargeDate)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().GetAgreement(default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().GetCharge(default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CaptureCharge(default!, default!, default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default!);
    }

    [Fact]
    public async Task Should_use_normal_price_and_date_at_end_of_campaign_if_inside_period_campaign()
    {
        var agreementStart = new DateOnly(2023, 2, 13);
        var expectedNextChargeDate = agreementStart.AddDays(7);

        _dateTimeNowProvider.Now.Returns(agreementStart.ToDateTime(TimeOnly.MaxValue));

        var nextVippsCharge = _fixture.Build<VippsCharge>()
            .With(c => c.Status, VippsChargeStatus.RESERVED)
            .Create();

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, agreementStart)
            .With(a => a.NextChargeId, nextVippsCharge.Id)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Type = VippsCampaignType.PeriodCampaign,
                Price = 1000,
                Period = new VippsPeriod
                {
                    Count = 1,
                    Unit = VippsPeriodUnit.Week
                }
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);
        _vippsApiClient.GetCharge(agreement.Id, nextVippsCharge.Id).Returns(nextVippsCharge);

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.StatusCode.Returns(HttpStatusCode.OK);
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Any<VippsCaptureChargeRequest>(), Arg.Any<Guid>()).Returns(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Is<VippsCaptureChargeRequest>(x => x.Amount == nextVippsCharge.Amount), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(expectedNextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_use_campaign_price_and_normal_interval_if_inside_price_campaign()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);
        var expectedNextChargeDate = agreementStart.AddDays(7);

        _dateTimeNowProvider.Now.Returns(agreementStart.ToDateTime(TimeOnly.MaxValue).AddDays(1));

        var nextVippsCharge = _fixture.Build<VippsCharge>()
            .With(c => c.Status, VippsChargeStatus.RESERVED)
            .Create();

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, agreementStart)
            .With(a => a.NextChargeId, nextVippsCharge.Id)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Price = 1000,
                Type = VippsCampaignType.PriceCampaign,
                End = agreementStart.AddMonths(1).ToDateTime(TimeOnly.MinValue)
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Week
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);
        _vippsApiClient.GetCharge(agreement.Id, nextVippsCharge.Id).Returns(nextVippsCharge);

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.StatusCode.Returns(HttpStatusCode.OK);
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Any<VippsCaptureChargeRequest>(), Arg.Any<Guid>()).Returns(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Is<VippsCaptureChargeRequest>(x => x.Amount == nextVippsCharge.Amount), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Campaign!.Price);
        updatedAgreementInDb.NextChargeDate.Should().Be(expectedNextChargeDate);
    }

    [Fact]
    public async Task Should_use_normal_price_and_normal_interval_if_outside_price_campaign()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);
        var expectedNextChargeDate = new DateOnly(2023, 3, 20);

        _dateTimeNowProvider.Now.Returns(new DateOnly(2023, 3, 14).ToDateTime(TimeOnly.MinValue));

        var nextVippsCharge = _fixture.Build<VippsCharge>()
            .With(c => c.Status, VippsChargeStatus.RESERVED)
            .Create();

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, agreementStart)
            .With(a => a.NextChargeId, nextVippsCharge.Id)
            .With(a => a.NextChargeDate, new DateOnly(2023, 3, 13))
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Price = 1000,
                Type = VippsCampaignType.PriceCampaign,
                End = agreementStart.AddMonths(1).ToDateTime(TimeOnly.MinValue)
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Week
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);
        _vippsApiClient.GetCharge(agreement.Id, nextVippsCharge.Id).Returns(nextVippsCharge);

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.StatusCode.Returns(HttpStatusCode.OK);
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Any<VippsCaptureChargeRequest>(), Arg.Any<Guid>()).Returns(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).CaptureCharge(agreement.Id, nextVippsCharge.Id, Arg.Is<VippsCaptureChargeRequest>(x => x.Amount == nextVippsCharge.Amount), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(expectedNextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_not_try_to_capture_if_charge_is_already_charged()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);

        var nextChargeDate = new DateOnly(2023, 3, 13);
        var expectedNextChargeDate = nextChargeDate.AddMonths(1);

        _dateTimeNowProvider.Now.Returns(nextChargeDate.ToDateTime(TimeOnly.MinValue));

        var nextVippsCharge = _fixture.Build<VippsCharge>()
            .With(c => c.Status, VippsChargeStatus.CHARGED)
            .Create();

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, new DateOnly(2023, 3, 13))
            .With(a => a.NextChargeId, nextVippsCharge.Id)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Type = VippsCampaignType.PeriodCampaign,
                Price = 1000,
                Period = new VippsPeriod
                {
                    Count = 1,
                    Unit = VippsPeriodUnit.Week
                }
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);
        _vippsApiClient.GetCharges(default!, default!).ReturnsForAnyArgs([]);
        _vippsApiClient.GetCharge(agreement.Id, nextVippsCharge.Id).Returns(nextVippsCharge);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().CaptureCharge(default!, default!, default!, default!);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(expectedNextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_not_stop_agreements_in_vipps_that_are_unsubscribed_and_date_is_earlier_than_nextChargeDate()
    {
        var nextChargeDate = new DateOnly(2023, 4, 13);

        _dateTimeNowProvider.Now.Returns(nextChargeDate.ToDateTime(TimeOnly.MinValue).AddDays(-1));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, nextChargeDate)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.PatchAgreement(default!, default!, default!).ReturnsForAnyArgs(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().PatchAgreement(default!, default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CaptureCharge(default!, default!, default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default!);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.UNSUBSCRIBED);
        updatedAgreementInDb.NextChargeDate.Should().NotBeNull();
    }

    [Fact]
    public async Task Should_stop_agreements_in_vipps_that_are_unsubscribed_and_date_is_same_as_nextChargeDate()
    {
        var nextChargeDate = new DateOnly(2023, 4, 13);

        _dateTimeNowProvider.Now.Returns(nextChargeDate.ToDateTime(TimeOnly.MinValue));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, nextChargeDate)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.PatchAgreement(default!, default!, default!).ReturnsForAnyArgs(successResponse);

        _vippsApiClient.GetAgreement(agreement.Id).Returns(_fixture.Build<VippsAgreement>()
            .With(x => x.Id, agreement.Id)
            .With(x => x.Status, VippsAgreementStatus.Active)
            .Create());

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).PatchAgreement(agreement.Id, Arg.Is<VippsPatchAgreementRequest>(r => r.Status == VippsPatchAgreementStatus.Stopped), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CaptureCharge(default!, default!, default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default!);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.STOPPED);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().BeNull();
    }

    [Fact]
    public async Task Should_stop_agreements_in_vipps_that_are_unsubscribed_and_date_is_later_than_nextChargeDate()
    {
        var nextChargeDate = new DateOnly(2023, 4, 13);

        _dateTimeNowProvider.Now.Returns(nextChargeDate.ToDateTime(TimeOnly.MinValue).AddDays(1));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, nextChargeDate)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var successResponse = Substitute.For<IApiResponse>();
        successResponse.IsSuccessStatusCode.Returns(true);

        _vippsApiClient.GetAgreement(agreement.Id).Returns(_fixture.Build<VippsAgreement>()
            .With(x => x.Id, agreement.Id)
            .With(x => x.Status, VippsAgreementStatus.Active)
            .Create());

        _vippsApiClient.PatchAgreement(default!, default!, default!).ReturnsForAnyArgs(successResponse);

        await _subscriptionService.UpdateAgreementCharges(agreement.Id);

        await _vippsApiClient.Received(1).PatchAgreement(agreement.Id, Arg.Is<VippsPatchAgreementRequest>(r => r.Status == VippsPatchAgreementStatus.Stopped), Arg.Any<Guid>());
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CaptureCharge(default!, default!, default!, default!);
        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default!);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.STOPPED);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().BeNull();
    }

    [Fact]
    public async Task Should_calculate_reactivation_price_and_date_correctly_when_reactivating_an_agreement_without_campagin()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);

        _dateTimeNowProvider.Now.Returns(agreementStart.ToDateTime(TimeOnly.MaxValue).AddDays(3));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, new DateOnly(2023, 3, 13))
            .Without(a => a.NextChargeId)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .Without(a => a.Campaign)
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);

        await _subscriptionService.ReactivateAgreement(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default!);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.ACTIVE);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(agreement.NextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_calculate_reactivation_price_and_date_correctly_when_reactivating_an_agreement_with_period_campagin()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);
        var expectedNextChargeDate = new DateOnly(2023, 2, 20);

        _dateTimeNowProvider.Now.Returns(agreementStart.ToDateTime(TimeOnly.MaxValue).AddDays(3));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, new DateOnly(2023, 3, 13))
            .Without(a => a.NextChargeId)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Type = VippsCampaignType.PeriodCampaign,
                Price = 1000,
                Period = new VippsPeriod
                {
                    Count = 1,
                    Unit = VippsPeriodUnit.Week
                }
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);

        await _subscriptionService.ReactivateAgreement(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.ACTIVE);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(agreement.NextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Pricing.Amount);
    }

    [Fact]
    public async Task Should_calculate_reactivation_price_and_date_correctly_when_reactivating_an_agreement_with_price_campagin()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);
        var expectedNextChargeDate = new DateOnly(2023, 3, 13);

        _dateTimeNowProvider.Now.Returns(agreementStart.ToDateTime(TimeOnly.MaxValue).AddDays(3));

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.UNSUBSCRIBED)
            .With(a => a.NextChargeDate, new DateOnly(2023, 3, 13))
            .Without(a => a.NextChargeId)
            .Create();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .With(a => a.Campaign, new VippsAgreementCampaign
            {
                Price = 1000,
                Type = VippsCampaignType.PriceCampaign,
                End = agreementStart.AddMonths(1).ToDateTime(TimeOnly.MinValue)
            })
            .With(a => a.Interval, new VippsPeriod
            {
                Count = 1,
                Unit = VippsPeriodUnit.Month
            })
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var agreementFromDb = _dbContext.Agreements.First();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);

        await _subscriptionService.ReactivateAgreement(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.Status.Should().Be(AgreementStatus.ACTIVE);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
        updatedAgreementInDb.NextChargeDate.Should().Be(agreement.NextChargeDate);
        updatedAgreementInDb.NextChargeAmount.Should().Be(vippsAgreement.Campaign!.Price);
    }

    [Fact]
    public async Task Should_create_new_charge_for_agreement_if_next_charge_date_is_within_30_days()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var expectedNewChargeId = "newChargeId";

        var agreementStart = new DateOnly(2023, 2, 13);

        _dateTimeNowProvider.Now.Returns(new DateTime(2023, 3, 16));

        var nextChargeDate = new DateOnly(2023, 4, 13);
        var nextChargeAmount = 1000;

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, nextChargeDate)
            .With(a => a.NextChargeAmount, nextChargeAmount)
            .Without(a => a.NextChargeId)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .Create();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);

        _vippsApiClient.CreateCharge(agreement.Id, Arg.Any<VippsCreateChargeRequest>(), Arg.Any<Guid>()).Returns(new VippsCreateChargeResponse
        {
            ChargeId = expectedNewChargeId
        });

        await _subscriptionService.CreateNextChargeForAgreement(agreement.Id);

        await _vippsApiClient.Received(1).CreateCharge(agreement.Id, Arg.Is<VippsCreateChargeRequest>(x => x.Amount == agreement.NextChargeAmount && x.Due == agreement.NextChargeDate), Arg.Any<Guid>());

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().Be(expectedNewChargeId);
    }

    [Fact]
    public async Task Should_create_new_charge_for_agreement_if_next_charge_date_is_in_the_past()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var expectedNewChargeId = "newChargeId";

        var agreementStart = new DateOnly(2023, 2, 13);

        _dateTimeNowProvider.Now.Returns(new DateTime(2023, 4, 16));

        var nextChargeDate = new DateOnly(2023, 4, 13);
        var nextChargeAmount = 1000;

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, nextChargeDate)
            .With(a => a.NextChargeAmount, nextChargeAmount)
            .Without(a => a.NextChargeId)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var vippsAgreement = _fixture.Build<VippsAgreement>()
            .With(a => a.Start, agreementStart.ToDateTime(TimeOnly.MinValue))
            .With(a => a.Status, VippsAgreementStatus.Active)
            .Create();

        _vippsApiClient.GetAgreement(agreement.Id).Returns(vippsAgreement);

        _vippsApiClient.CreateCharge(agreement.Id, Arg.Any<VippsCreateChargeRequest>(), Arg.Any<Guid>()).Returns(new VippsCreateChargeResponse
        {
            ChargeId = expectedNewChargeId
        });

        await _subscriptionService.CreateNextChargeForAgreement(agreement.Id);

        await _vippsApiClient.Received(1).CreateCharge(agreement.Id, Arg.Is<VippsCreateChargeRequest>(x => x.Amount == agreement.NextChargeAmount && x.Due == agreement.NextChargeDate), Arg.Any<Guid>());

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().Be(expectedNewChargeId);
    }

    [Fact]
    public async Task Should_not_do_anything_if_more_than_30_days_until_nextChargeDate()
    {
        var fixture = new Fixture();
        fixture.Customize<DateOnly>(composer => composer.FromFactory<DateTime>(DateOnly.FromDateTime));
        fixture.Behaviors.Add(new OmitOnRecursionBehavior());

        var agreementStart = new DateOnly(2023, 2, 13);

        _dateTimeNowProvider.Now.Returns(new DateTime(2023, 2, 25));

        var nextChargeDate = new DateOnly(2023, 4, 13);
        var nextChargeAmount = 1000;

        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Start, agreementStart)
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .With(a => a.NextChargeDate, nextChargeDate)
            .With(a => a.NextChargeAmount, nextChargeAmount)
            .Without(a => a.NextChargeId)
            .Create();

        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        await _subscriptionService.CreateNextChargeForAgreement(agreement.Id);

        await _vippsApiClient.DidNotReceiveWithAnyArgs().CreateCharge(default!, default!, default);

        var updatedAgreementInDb = _dbContext.Agreements.Single(a => a.Id == agreement.Id);
        updatedAgreementInDb.NextChargeId.Should().BeNull();
    }

    [Theory]
    [InlineData(VippsAgreementStatus.Stopped)]
    [InlineData(VippsAgreementStatus.Expired)]
    public async Task StopAgreementInVippsIfNotStopped_should_not_patch_when_already_stopped(VippsAgreementStatus status)
    {
        var vippsAgreement = _fixture.Build<VippsAgreement>().With(a => a.Status, status).Create();
        _vippsApiClient.GetAgreement("agr_1").Returns(vippsAgreement);

        await _subscriptionService.StopAgreementInVippsIfNotStopped("agr_1");

        await _vippsApiClient.DidNotReceiveWithAnyArgs().PatchAgreement(default!, default!, default);
    }

    [Fact]
    public async Task StopAgreementInVippsIfNotStopped_should_patch_active_agreement_without_touching_db()
    {
        var agreement = _fixture.Build<Agreement>()
            .With(a => a.Id, "agr_1")
            .With(a => a.Status, AgreementStatus.ACTIVE)
            .Without(a => a.User)
            .Create();
        _dbContext.Add(agreement);
        _dbContext.SaveChanges();

        var vippsAgreement = _fixture.Build<VippsAgreement>().With(a => a.Status, VippsAgreementStatus.Active).Create();
        _vippsApiClient.GetAgreement("agr_1").Returns(vippsAgreement);
        var successResponse = Substitute.For<IApiResponse>();
        successResponse.IsSuccessStatusCode.Returns(true);
        _vippsApiClient.PatchAgreement("agr_1", Arg.Any<VippsPatchAgreementRequest>(), Arg.Any<Guid>()).Returns(successResponse);

        await _subscriptionService.StopAgreementInVippsIfNotStopped("agr_1");

        await _vippsApiClient.Received(1).PatchAgreement(
            "agr_1",
            Arg.Is<VippsPatchAgreementRequest>(r => r.Status == VippsPatchAgreementStatus.Stopped),
            Arg.Any<Guid>());
        _dbContext.Agreements.Single(a => a.Id == "agr_1").Status.Should().Be(AgreementStatus.ACTIVE);
    }

    [Fact]
    public async Task StopAgreementInVippsIfNotStopped_should_throw_when_vipps_fails_so_hangfire_retries()
    {
        var vippsAgreement = _fixture.Build<VippsAgreement>().With(a => a.Status, VippsAgreementStatus.Active).Create();
        _vippsApiClient.GetAgreement("agr_1").Returns(vippsAgreement);
        var failedResponse = Substitute.For<IApiResponse>();
        failedResponse.IsSuccessStatusCode.Returns(false);
        _vippsApiClient.PatchAgreement("agr_1", Arg.Any<VippsPatchAgreementRequest>(), Arg.Any<Guid>()).Returns(failedResponse);

        var act = () => _subscriptionService.StopAgreementInVippsIfNotStopped("agr_1");

        await act.Should().ThrowAsync<Exception>();
    }
}
