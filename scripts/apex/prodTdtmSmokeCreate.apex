// SFESWCSD-91: prod TDTM smoke test - creates throwaway Contact + Sponsorship RD. Delete afterwards with prodTdtmSmokeCleanup.apex
Contact c = new Contact(FirstName = 'ZZSmoke91', LastName = 'DeleteMe', Email = 'jorge.salcedo@sos-kd.org');
insert c;
npe03__Recurring_Donation__c rd = new npe03__Recurring_Donation__c(
    npe03__Contact__c = c.Id,
    npe03__Amount__c = 10,
    npsp__PaymentMethod__c = 'Check',
    npsp__Day_of_Month__c = '1',
    npe03__Installment_Period__c = 'Monthly',
    Donor_Type__c = 'Individual',
    Donation_Type__c = ApiConstants.DONATION_SPONSORSHIP
);
insert rd;
System.debug('SMOKE contact=' + c.Id + ' rd=' + rd.Id);
