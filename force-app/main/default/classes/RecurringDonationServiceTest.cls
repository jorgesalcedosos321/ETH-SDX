/**
 * @File Name : RecurringDonationServiceTest.cls
 * @Description : SFEUCMSD-152 coverage of the RecurringDonationService trigger-path methods
 *                (default day of month, closing older RDs, cancellation, welcome / loyalty / registration rules).
 *                Recipients are built so no DLE email is sent.
 * @Author : Jorge Salcedo
 **/
@IsTest
private class RecurringDonationServiceTest {
    private static Contact insertContact(String lastName) {
        Contact contact = new Contact(FirstName = 'Test', LastName = lastName, Email = lastName.toLowerCase() + '@example.com', Phone = '0911000000');
        insert contact;
        return contact;
    }

    private static npe03__Recurring_Donation__c insertRecurringDonation(Id contactId, String donationId) {
        npe03__Recurring_Donation__c recurringDonation = new npe03__Recurring_Donation__c(
            npe03__Contact__c = contactId,
            npe03__Amount__c = 25,
            npe03__Date_Established__c = Date.today(),
            npe03__Installment_Period__c = ApiConstants.PERIOD_MONTHLY,
            npe03__Open_Ended_Status__c = 'Open',
            npsp__RecurringType__c = 'Open',
            npsp__PaymentMethod__c = ApiConstants.PAYMENT_CARD,
            Donor_Type__c = ApiConstants.DONOR_INDIVIDUAL,
            Donation_Type__c = 'Recurring Donation',
            Donation_Id__c = donationId
        );
        insert recurringDonation;
        return recurringDonation;
    }

    private static Id fakeRecurringDonationId(Integer index) {
        String prefix = npe03__Recurring_Donation__c.SObjectType.getDescribe().getKeyPrefix();
        return Id.valueOf(prefix + String.valueOf(index).leftPad(12, '0'));
    }

    //SFEUCMSD-152
    @IsTest
    static void defaultMonthlyDayOfMonthFillsTheFirstDay() {
        npe03__Recurring_Donation__c monthly = new npe03__Recurring_Donation__c(npe03__Installment_Period__c = ApiConstants.PERIOD_MONTHLY);
        npe03__Recurring_Donation__c withDay = new npe03__Recurring_Donation__c(
            npe03__Installment_Period__c = ApiConstants.PERIOD_MONTHLY,
            npsp__Day_of_Month__c = '15'
        );

        new RecurringDonationService().defaultMonthlyDayOfMonth(new List<npe03__Recurring_Donation__c>{ monthly, withDay });

        Assert.areEqual('1', monthly.npsp__Day_of_Month__c, 'Monthly RD without a day gets day 1');
        Assert.areEqual('15', withDay.npsp__Day_of_Month__c, 'An existing day is kept');
    }

    //SFEUCMSD-152
    @IsTest
    static void closeOldRDsClosesTheDonorsOpenDonations() {
        Contact contact = insertContact('CloseOld152');
        npe03__Recurring_Donation__c existing = insertRecurringDonation(contact.Id, 'CLOSE-OLD-152');
        npe03__Recurring_Donation__c incoming = new npe03__Recurring_Donation__c(
            npe03__Contact__c = contact.Id,
            npsp__RecurringType__c = 'Open',
            Donor_Type__c = ApiConstants.DONOR_INDIVIDUAL
        );
        npe03__Recurring_Donation__c incomingCorporate = new npe03__Recurring_Donation__c(
            npe03__Organization__c = [SELECT AccountId FROM Contact WHERE Id = :contact.Id].AccountId,
            npsp__RecurringType__c = 'Open',
            Donor_Type__c = ApiConstants.DONOR_CORPORATE
        );

        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        Test.startTest();
        new RecurringDonationService().closeOldRDs(new List<npe03__Recurring_Donation__c>{ incoming, incomingCorporate });
        Test.stopTest();

        npe03__Recurring_Donation__c closed = [SELECT npsp__Status__c, npsp__EndDate__c FROM npe03__Recurring_Donation__c WHERE Id = :existing.Id];
        Assert.areEqual('Closed', closed.npsp__Status__c, 'The donor\'s older open RD is closed');
        Assert.areEqual(Date.today(), closed.npsp__EndDate__c, 'End date is today');
    }

    //SFEUCMSD-152
    @IsTest
    static void cancelDonationQueuesTheArifPayCancellation() {
        Contact contact = insertContact('Cancel152');
        npe03__Recurring_Donation__c recurringDonation = insertRecurringDonation(contact.Id, 'CANCEL-152');

        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        Test.startTest();
        RecurringDonationService.cancelDonation(new Set<Id>{ recurringDonation.Id });
        Assert.areEqual(1, Limits.getQueueableJobs(), 'One cancellation job is queued');
        Test.stopTest();
    }

    //SFEUCMSD-152
    @IsTest
    static void closeOpportunitiesFromClosedRDsMarksPledgedAsLost() {
        Contact contact = insertContact('ClosedRd152');
        npe03__Recurring_Donation__c recurringDonation = insertRecurringDonation(contact.Id, null);
        Opportunity pledged = new Opportunity(
            Name = 'Pledged 152',
            AccountId = [SELECT AccountId FROM Contact WHERE Id = :contact.Id].AccountId,
            npe03__Recurring_Donation__c = recurringDonation.Id,
            StageName = ApiConstants.STAGE_PLEDGED,
            CloseDate = Date.today().addMonths(2),
            Amount = 25
        );
        insert pledged;

        npe03__Recurring_Donation__c oldRecord = new npe03__Recurring_Donation__c(Id = recurringDonation.Id, npsp__Status__c = 'Active');
        npe03__Recurring_Donation__c newRecord = new npe03__Recurring_Donation__c(Id = recurringDonation.Id, npsp__Status__c = 'Closed');

        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        Test.startTest();
        new RecurringDonationService()
            .closeOpportunitiesFromClosedRDs(
                new List<npe03__Recurring_Donation__c>{ newRecord },
                new Map<Id, npe03__Recurring_Donation__c>{ recurringDonation.Id => oldRecord }
            );
        Test.stopTest();

        Assert.areEqual(
            0,
            [SELECT COUNT() FROM Opportunity WHERE npe03__Recurring_Donation__c = :recurringDonation.Id AND StageName = :ApiConstants.STAGE_PLEDGED],
            'No pledged opportunity is left on a closed RD'
        );
    }

    //SFEUCMSD-152 no recipient qualifies, so no email is sent
    @IsTest
    static void welcomeAndMilestoneRulesWithoutRecipientsSendNothing() {
        Contact donorWithoutRds = insertContact('NoRds152');
        npe03__Recurring_Donation__c firstPaid = new npe03__Recurring_Donation__c(
            Id = fakeRecurringDonationId(1),
            npe03__Contact__c = donorWithoutRds.Id,
            Donation_Type__c = 'Recurring Donation',
            npe03__Total_Paid_Installments__c = 1
        );
        npe03__Recurring_Donation__c sponsorshipWithoutContact = new npe03__Recurring_Donation__c(
            Id = fakeRecurringDonationId(2),
            Donation_Type__c = ApiConstants.DONATION_SPONSORSHIP,
            npe03__Total_Paid_Installments__c = 3
        );
        List<npe03__Recurring_Donation__c> records = new List<npe03__Recurring_Donation__c>{ firstPaid, sponsorshipWithoutContact };
        Map<Id, npe03__Recurring_Donation__c> oldRecords = new Map<Id, npe03__Recurring_Donation__c>{
            firstPaid.Id => new npe03__Recurring_Donation__c(Id = firstPaid.Id, npe03__Total_Paid_Installments__c = 0),
            sponsorshipWithoutContact.Id => new npe03__Recurring_Donation__c(Id = sponsorshipWithoutContact.Id, npe03__Total_Paid_Installments__c = 2)
        };
        RecurringDonationService service = new RecurringDonationService();

        Test.startTest();
        // the donor has no Recurring Donation in Salesforce, so it is not their first committed donation
        service.sendFirstCommittedDonationWelcomeEmail(records, oldRecords);
        service.sendSponsorshipWelcomeEmail(new List<npe03__Recurring_Donation__c>{ sponsorshipWithoutContact });
        service.sendSuccessfulPaymentMilestoneEmails(new List<npe03__Recurring_Donation__c>{ sponsorshipWithoutContact }, oldRecords);
        service.sendSponsorshipCancellationEmail(new List<npe03__Recurring_Donation__c>{ sponsorshipWithoutContact }, oldRecords);
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Task WHERE WhoId = :donorWithoutRds.Id], 'No follow-up task is created');
    }

    //SFEUCMSD-152
    @IsTest
    static void sixthPaymentCreatesLoyaltyCallTasksForTheTeam() {
        Contact contact = insertContact('Loyalty152');
        npe03__Recurring_Donation__c recurringDonation = insertRecurringDonation(contact.Id, 'LOYALTY-152');
        npe03__Recurring_Donation__c newRecord = new npe03__Recurring_Donation__c(
            Id = recurringDonation.Id,
            npe03__Contact__c = contact.Id,
            Donation_Type__c = 'Recurring Donation',
            npe03__Total_Paid_Installments__c = 6
        );
        npe03__Recurring_Donation__c fifthPayment = new npe03__Recurring_Donation__c(
            Id = fakeRecurringDonationId(3),
            npe03__Contact__c = contact.Id,
            Donation_Type__c = 'Recurring Donation',
            npe03__Total_Paid_Installments__c = 5
        );
        Map<Id, npe03__Recurring_Donation__c> oldRecords = new Map<Id, npe03__Recurring_Donation__c>{
            recurringDonation.Id => new npe03__Recurring_Donation__c(Id = recurringDonation.Id, npe03__Total_Paid_Installments__c = 5),
            fifthPayment.Id => new npe03__Recurring_Donation__c(Id = fifthPayment.Id, npe03__Total_Paid_Installments__c = 4)
        };
        Integer teamSize = [
            SELECT COUNT()
            FROM User
            WHERE Email IN ('Yonas.Hailu@sos-ethiopia.org', 'beza.teklu@sos-ethiopia.org') AND IsActive = TRUE
        ];

        Test.startTest();
        new RecurringDonationService()
            .createSixPaymentLoyaltyCallTasks(new List<npe03__Recurring_Donation__c>{ newRecord, fifthPayment }, oldRecords);
        Test.stopTest();

        Assert.areEqual(
            teamSize,
            [SELECT COUNT() FROM Task WHERE WhoId = :contact.Id AND Subject = 'Loyalty call after 6 payments'],
            'One loyalty call task per active team member, only for the 6th payment'
        );
    }

    //SFEUCMSD-152
    @IsTest
    static void sponsorshipRegistrationTaskIsCreatedWhenTheAssigneeIsActive() {
        Contact contact = insertContact('Registration152');
        npe03__Recurring_Donation__c recurringDonation = insertRecurringDonation(contact.Id, 'REGISTRATION-152');
        npe03__Recurring_Donation__c sponsorship = new npe03__Recurring_Donation__c(
            Id = recurringDonation.Id,
            npe03__Contact__c = contact.Id,
            Donation_Type__c = ApiConstants.DONATION_SPONSORSHIP
        );
        Integer assignees = [SELECT COUNT() FROM User WHERE Email = 'beza.teklu@sos-ethiopia.org' AND IsActive = TRUE];
        Integer before = [SELECT COUNT() FROM Task WHERE WhoId = :contact.Id];

        Test.startTest();
        new RecurringDonationService().createSponsorshipRegistrationTasks(new List<npe03__Recurring_Donation__c>{ sponsorship });
        Test.stopTest();

        Assert.areEqual(
            before + (assignees > 0 ? 1 : 0),
            [SELECT COUNT() FROM Task WHERE WhoId = :contact.Id],
            'One registration task when the assignee is active'
        );
    }

    //SFEUCMSD-152
    @IsTest
    static void apiConstantsCanBeInstantiatedInTests() {
        Assert.isNotNull(new ApiConstants(), 'Constants holder');
        Assert.areEqual('PENDING', ApiConstants.WS_PAYMENT_STATUS_PENDING, 'PENDING status');
        Assert.areEqual('HANDLED', ApiConstants.WS_PAYMENT_STATUS_HANDLED, 'HANDLED status');
    }
}
