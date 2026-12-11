/**
 * @File Name : OpportunityServiceTest.cls
 * @Description : SFEUCMSD-152 coverage of OpportunityService paths released with 152
 *                (sponsorship opportunity with the Kentico donationId, legacy thank-you rule without recipients).
 *                Recipients are built so no email is sent.
 * @Author : Jorge Salcedo
 **/
@IsTest
private class OpportunityServiceTest {
    private static Contact insertContact(String lastName) {
        Contact contact = new Contact(FirstName = 'Test', LastName = lastName);
        insert contact;
        return [SELECT Id, AccountId FROM Contact WHERE Id = :contact.Id];
    }

    private static Id fakeOpportunityId(Integer index) {
        return Id.valueOf(Opportunity.SObjectType.getDescribe().getKeyPrefix() + String.valueOf(index).leftPad(12, '0'));
    }

    //SFEUCMSD-152
    @IsTest
    static void createSponsorshipStoresTheKenticoDonationId() {
        Contact contact = insertContact('Sponsor152');
        DonationRequest request = new DonationRequest();
        request.firstName = 'Test';
        request.lastName = 'Sponsor152';
        request.amount = 25;
        request.donationId = 'SPONSORSHIP-OPP-152';

        Test.startTest();
        Opportunity opportunity = OpportunityService.createSponsorship(request, contact.AccountId, null);
        Test.stopTest();

        Opportunity saved = [SELECT Name, StageName, Donation_ID__c, AccountId FROM Opportunity WHERE Id = :opportunity.Id];
        Assert.areEqual('Test Sponsor152 Donation', saved.Name, 'Name from the donor');
        Assert.areEqual(ApiConstants.STAGE_PLEDGED, saved.StageName, 'New sponsorship opportunity is pledged');
        Assert.areEqual('SPONSORSHIP-OPP-152', saved.Donation_ID__c, 'Kentico donationId is stored');
        Assert.areEqual(contact.AccountId, saved.AccountId, 'Linked to the donor account');
    }

    //SFEUCMSD-152 the donor has no preferred email, so no thank-you email is sent
    @IsTest
    static void closedWonWithoutRecurringDonationNeedsAnEmailToNotify() {
        Contact contact = insertContact('NoEmail152');
        Id opportunityId = fakeOpportunityId(1);
        Opportunity closedWon = new Opportunity(
            Id = opportunityId,
            ContactId = contact.Id,
            StageName = 'Closed Won',
            Type = 'Individual One-off',
            Donation_Type__c = 'Recurring Donation'
        );
        Map<Id, Opportunity> oldRecords = new Map<Id, Opportunity>{
            opportunityId => new Opportunity(Id = opportunityId, StageName = ApiConstants.STAGE_PLEDGED)
        };
        OpportunityService service = new OpportunityService();

        Test.startTest();
        service.checkOpportunitiesWithNoRDToNotify(new List<Opportunity>{ closedWon }, null);
        service.checkOpportunitiesWithNoRDToNotify(new List<Opportunity>{ closedWon }, oldRecords);
        service.sendOneTimeDonorThankYouEmail(new List<Opportunity>(), new Map<Id, Opportunity>());
        Integer emailsSent = Limits.getEmailInvocations();
        Test.stopTest();

        Assert.areEqual(0, emailsSent, 'No email without a preferred email address');
    }
}
