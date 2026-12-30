/**
 * Created by Jorge on 13/11/2024.
 */

@isTest
private with sharing class InsertWSDataTest { 
    @testSetup
    static void setupData() {
        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;
        Account acc = new Account(name = 'test 2', RecordTypeId = recordTypeId);
        insert acc;
        
        Contact con1 = new Contact(LastName = 'Peréz 2', FirstName = 'Juan Manuel 2', AccountId = acc.Id, Phone = '9847591111', email = 'test2@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;
        
        Other_Participation__c op = new Other_Participation__c (); 
        op.Facer_Code__c = '1122';
        op.Contact__c = con1.Id;
        INSERT op;
        
        Facer_Campaign__c fc = new Facer_Campaign__c();
        fc.Campaign_Name__c = 'Campaign Name'; 
        fc.Online_Campaign_Name__c = 'Online Campaign Name';
        fc.Facer_ID__c = '1122';
        INSERT fc;
        
        Location__c c = new Location__c();
        c.Location_ID__c = '101094';
        INSERT c;
        
        Campaign cp = new Campaign();
        cp.Name = 'New Campaign';
        INSERT cp;
        
        // Create Recurring Donation
        npe03__Recurring_Donation__c recurringDonation = new npe03__Recurring_Donation__c(
            npe03__Amount__c = 1000,
            //npe03__Organization__c = acc.Id,
            npe03__Contact__c = con1.Id,
            npsp__Day_of_Month__c = '1',
            npe03__Open_Ended_Status__c = 'Open',
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            transaction_ID__c = '123456',
            Donation_ID__c = 'AAAAA',
            npsp__Status__c = 'Active',
            npe03__Installment_Period__c = 'Monthly',
            npsp__InstallmentFrequency__c = 3
        );
        insert recurringDonation;
    }
    
    @isTest static void createSecondRD() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock()); //Dan 21102026: closing the old RD chains the ArifPay cancellation callouts
        Id cont1 = [SELECT Id FROM Contact WHERE email = 'test2@gmail.com' LIMIT 1].Id;
        npe03__Recurring_Donation__c recurringDonation = new npe03__Recurring_Donation__c(
            npe03__Amount__c = 1000,
            //npe03__Organization__c = acc.Id,
            npe03__Contact__c = cont1,
            npsp__Day_of_Month__c = '1',
            npe03__Open_Ended_Status__c = 'Open',
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            transaction_ID__c = '123456',
            Donation_ID__c = 'AAAAA',
            npsp__Status__c = 'Active',
            npe03__Installment_Period__c = 'Monthly',
            npsp__InstallmentFrequency__c = 3
        );
        insert recurringDonation;   
    }
    
    @isTest static void NewPaymentTest() {
        for (npe01__OppPayment__c pay : [SELECT npe01__Opportunity__r.npe03__Recurring_Donation__r.Donation_ID__c, npe01__Opportunity__r.Donation_ID__c FROM npe01__OppPayment__c ORDER BY npe01__Scheduled_Date__c]) {
            System.debug('rds Donation_ID__c:' + pay.npe01__Opportunity__r.Donation_ID__c);
            System.debug('rds Name:' + pay.npe01__Opportunity__r.npe03__Recurring_Donation__r.Donation_ID__c);            
        }
        String donationName = [SELECT Donation_ID__c FROM npe03__Recurring_Donation__c LIMIT 1].Donation_ID__c;
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"' + donationName+ '",\n' +
            '"Amount":"200.00",\n' +
            '"paymentType":"Credit Card",\n' +
            '"CreditCardExpiry":"102026",\n' +
            '"CreditCardNumber":"2211333212101094",\n' +
            '"CreditCardHolder":"Mr.Lee",\n' +
            '"Frequency":"annual"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;
		InsertWSData.CreateWSTransaction();       
    }
    
    @isTest static void WrongEmailTransaction() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail@@.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"Frequency":"annual"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;
		InsertWSData.CreateWSTransaction();       
    }
    
    @isTest static void WrongAmountTransaction() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangugmail@.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200AEDX|.00",\n' +
            '"Frequency":"monthly"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;
		InsertWSData.CreateWSTransaction();       
    }
    
    @isTest static void WrongPhoneTransaction() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangugmail@.com",\n' +
            '"Phone":"12343535AAA",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"Frequency":"monthly"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;
		InsertWSData.CreateWSTransaction();       
    }
    
    @isTest static void CreateCommonTransaction() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"Frequency":"monthly"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }
    
    @isTest static void CreateOneOffTransactionWithNoPayment() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"One-time Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"Frequency":"one-off"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }
    
    @isTest static void CreateAnuallyTransactionWithNoPayment() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +            
            '"facerID":"1122",\n' +
            '"locationID":"101094",\n' +
            '"FacerLocationId":"101094",\n' +            
            '"Frequency":"anually"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }
    
    @isTest static void CreateCommonTransactionWithNoPayment() {
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"PaymentStatus":"False",\n' +
            '"PaymentType":"Credit",\n' +
            '"Frequency":"monthly"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }
    
    @isTest static void CreateCommonTransaction_SamePhoneNumber() {
        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;
		String samephone = 'NA(+264)12343535';
        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = samephone, email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        List<Contact> cons = [SELECT Phone FROM Contact];
        System.debug('Cons: ' + cons);
        
        String JsonMsg = '{\n' +
            '"TransactionId":"638759991155797803",\n' +
            '"TransactionDate":"20250224130515",\n' +
            '"FormType":"Recurring Donation",\n' +
            '"Salutation":"Mr.",\n' +
            '"FirstName":"Dan",\n' +
            '"LastName":"Mulupi",\n' +
            '"AddressLine1":"Test ksjdksd",\n' +
            '"Zip":"23400",\n' +
            '"City":"NBO",\n' +
            '"Region":"Erongo",\n' +
            '"Country":"NA",\n' +
            '"Email":"dsiangu@gmail.com",\n' +
            '"Phone":"12343535",\n' +
            '"PhoneArea":"NA(+264)",\n' +
            '"Newsletter":"False",\n' +
            '"DonationId":"60106-7937174362",\n' +
            '"Amount":"200.00",\n' +
            '"Frequency":"monthly"}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }
    
    @isTest static void GeneralDonation_Monthly_ExistingContact_Company() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz 2', FirstName = 'Juan 3', AccountId = acc.Id, Phone = '98475934758 4', email = 'test5634@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test21@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            Name = 'ICD TEST 4 21',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Monthly',
            npe03__Installment_Period__c = 'Monthly',
            npe03__Contact__c = con.id,
            npsp__PaymentMethod__c = 'Check',
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Corporate', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "general",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "email@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "True",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "True",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
            	'"AddressType":"01256",\n' +
            	'"CompanyName":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void GeneralDonation_Oneoff_NonExistingContact() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test2', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            npsp__PaymentMethod__c = 'Check',
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "oneoff",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "general",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "emailXXX123@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "True",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "True",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
            	'"FormType":"One-time Donation",\n' +
            	'"FacerLocationId":"101094",\n' +
            	'"campaignID":"New Campaign",\n' +
            	'"facerID":"1122"\n' +            
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void F2FDonation_Monthly_ExistingContact() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npsp__PaymentMethod__c = 'Check',
            //npe03__Last_Payment_Date__c = Date.parse('02-07-2023'),
            //npe03__Next_Payment_Date__c = Date.parse('04-08-2023'),
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "F2F",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "email@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "True",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "True",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
                '"facerID":"123014",\n' +
                '"locationID":"36",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void F2FDonation_Monthly_ExistingContact_PaymentFalse() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npsp__PaymentMethod__c = 'Check',
            //npe03__Last_Payment_Date__c = Date.parse('02-07-2023'),
            //npe03__Next_Payment_Date__c = Date.parse('04-08-2023'),
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "F2F",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "email@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "False",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "False",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
            	'"facerID":"123014",\n' +
                '"locationID":"36",\n' +
                '"country":"country",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void F2FDonation_Monthly_NonExistingContact_PaymentFalse() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '33666555', email = 'xyz@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '9966332255', email = 'xxx@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npsp__PaymentMethod__c = 'Check',
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            //npe03__Last_Payment_Date__c = Date.parse('02-07-2023'),
            //npe03__Next_Payment_Date__c = Date.parse('04-08-2023'),
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "F2F",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Non",\n' +
                '"lastName" : "Existing",\n' +
                '"email" : "non@exist.com",\n' +
                '"phone": "223355888",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "False",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "False",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
            	'"facerID":"123014",\n' +
                '"locationID":"36",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);


    }

    @isTest static void PayrollDonation_Monthly_ExistingContact() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        /*Other_Participation__c op = new Other_Participation__c();
        op.Contact__c = con1.Id;
        op.Name = 'Facer';
        op.Facer_Code__c = '123014';
        insert op;

        Location__c l = new Location__c();
        l.Name = 'Test';
        l.Location_ID__c = '36';
        insert l;*/

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npsp__PaymentMethod__c = 'Check',
            //npe03__Last_Payment_Date__c = Date.parse('02-07-2023'),
            //npe03__Next_Payment_Date__c = Date.parse('04-08-2023'),
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "50",\n' +
                '"donationSubType" : "payroll",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "email@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "True",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "True",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
            	'"facerID":"123014",\n' +
                '"locationID":"36",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void AmountEmpty() {

        String JsonMsg = '{\n' +
                '"frequencyOfDonation" : "monthly",\n' +
                '"amount" : "",\n' +
                '"donationSubType" : "payroll",\n' +
                '"startDate" : "2023-08-15",\n' +
                '"firstName" : "Michael",\n' +
                '"lastName" : "Jackson",\n' +
                '"email" : "email@email.com",\n' +
                '"phone": "995654245",\n' +
                '"campaignID": "I01",\n' +
                '"paymentStatus": "True",\n' +
                '"responseCode": "SampleCode",\n' +
                '"responseMessage": "SampleMessage",\n' +
                '"cardHolderID": "SampleCardHolderID",\n' +
                '"orderID": "SampleOrderID",\n' +
                '"paymentID": "SamplePaymentID",\n' +
                '"personalDataProtectionPolicy": "True",\n' +
                '"dedicatedTo": "SampleText",\n' +
                '"coverTransactionsCosts": "True",\n' +
                '"expDate": "2026-08-15",\n' +
                '"address":"address",\n' +
                '"postalCode":"01256",\n' +
                '"city":"city",\n' +
                '"country":"country",\n' +
            	'"TransactionDate":"20250101102030",\n' +
                '"dateOfBirth":"2000-08-08"\n' +
                '}';
        system.debug('JsonMsg:' + JsonMsg);



        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void UnitTest2() {
        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;
        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', Email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;
        Contact con = new Contact(Id = '0031w00000XQg2JAAT', LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Email = 'test@gmail.com', Phone = '98475934758', npo02__FirstCloseDate__c = Date.today().addDays(20));
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = JSON.serialize(con);
        system.debug('JsonMsg:' + JsonMsg);

        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = con1.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void UnitTest3() {
        //String recordTypeICD = '0120D0000004KPdQAM';
        String recordTypeICD = RecordTypeUtils.getRecordTypeId('npe03__Recurring_Donation__c', 'Individual Committed Donation'); //'0121t0000005sKyAAI';

        Id recordTypeId = [SELECT Id FROM RecordType WHERE Name = 'Organization' AND SObjectType = 'Account' LIMIT 1].Id;

        Account acc = new Account(name = 'test', RecordTypeId = recordTypeId);
        insert acc;
        Contact con = new Contact(LastName = 'Peréz', FirstName = 'Juan', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con;
        Contact con1 = new Contact(LastName = 'Peréz', FirstName = 'Juan Manuel', AccountId = acc.Id, Phone = '98475934758', email = 'test@gmail.com', npo02__FirstCloseDate__c = Date.today().addDays(20));
        insert con1;

        npe03__Recurring_Donation__c donation9 = new npe03__Recurring_Donation__c(
            //RecordTypeId = recordTypeICD,
            npsp__PaymentMethod__c = 'Check',
            Name = 'ICD TEST 4',
            npe03__Open_Ended_Status__c = 'Open',
            npe03__Schedule_Type__c = 'Bimonthly',
            npe03__Installment_Period__c = 'Bimonthly',
            npe03__Contact__c = con.id,
            npe03__Last_Payment_Date__c = System.today(),
            npe03__Next_Payment_Date__c = System.today(),
            Donor_Type__c = 'Individual', 
            Donation_Type__c = 'Recurring Donation',
            npe03__Amount__c = 1000);
        insert donation9;
        List<Contact> lstCon = new List<Contact> ();
        String JsonMsg = JSON.serialize(donation9);
        system.debug('JsonMsg:' + JsonMsg);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    @isTest static void UnitErrorTest() {
        String JsonMsg = JSON.serialize('');

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueof(JsonMsg);
        RestContext.request = req;
        RestContext.response = res;

        InsertWSData.CreateWSTransaction();
    }

    //SFEUCMSD-152 payload of the ticket: both calls send PaymentType "Credit Card", PaymentStatus says which stage it is
    private static String buildPaymentStatusPayload(String paymentStatus, String donationId) {
        Map<String, Object> payload = new Map<String, Object>{
            'TransactionDate' => '20261130100533',
            'FormType' => 'Recurring Donation',
            'Salutation' => 'Mr',
            'FirstName' => 'Test',
            'LastName' => 'User152',
            'CompanyName' => '',
            'AddressLine1' => '242223 fddfdf',
            'Zip' => '00100',
            'City' => 'Nairobi',
            'Region' => 'Region1',
            'Country' => 'KE',
            'Email' => 'tester152@gmail.com',
            'Phone' => '5452545',
            'PhoneArea' => '+251',
            'AddressType' => 'personal',
            'CampaignId' => 'I04',
            'Source' => 'Web',
            'PaymentMethod' => 'Online',
            'DonationId' => donationId,
            'DonationGuid' => 'ca6d64a9-d3f7-425d-aeae-5ef9474d8829',
            'Amount' => '1.00',
            'Frequency' => 'monthly',
            'PaymentType' => 'Credit Card',
            'PaymentStatus' => paymentStatus,
            'Currency' => 'ETB'
        };
        if (paymentStatus == 'HANDLED') {
            payload.put('ReferenceId', donationId);
        } else {
            //in tests NPSP runs with default (legacy) RD settings and rebuilds open installments when the RD is updated;
            //a TransactionId on the 1st call means the HANDLED call does not need to update the RD
            payload.put('TransactionId', donationId);
        }
        return JSON.serialize(payload);
    }

    private static String postInsertWSData(String body) {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/InsertWSData';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        InsertWSData.CreateWSTransaction();
        return RestContext.response.responseBody.toString();
    }

    //SFEUCMSD-164 Corporate payload of the ticket (company "Health Aid")
    private static String buildCorporatePayload(String donationId) {
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', donationId));
        payload.putAll(new Map<String, Object>{
            'FirstName' => 'Corporate',
            'LastName' => 'monthly',
            'CompanyName' => 'Health Aid',
            'AddressType' => 'company',
            'AddressLine1' => 'makidq',
            'Zip' => '55975',
            'City' => '4584',
            'Country' => 'DJ'
        });
        return JSON.serialize(payload);
    }

    //SFEUCMSD-164
    private static Account getHealthAid() {
        return [SELECT AccountSource, BillingStreet, BillingCity, BillingPostalCode, BillingCountry FROM Account WHERE Name = 'Health Aid'];
    }

    //SFEUCMSD-164 A new corporate account gets the Source and the whole billing address
    @isTest
    static void corporatePendingFillsSourceAndAddressOfNewAccount() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());

        Test.startTest();
        String response = postInsertWSData(buildCorporatePayload('02097-8513516139'));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), 'PENDING should register the donation: ' + response);
        Account acc = getHealthAid();
        Assert.areEqual('Web', acc.AccountSource, 'Source must be stored in Account Source');
        Assert.areEqual('makidq', acc.BillingStreet, 'AddressLine1 must be stored in Billing Street');
        Assert.areEqual('4584', acc.BillingCity, 'City must be stored in Billing City');
        Assert.areEqual('55975', acc.BillingPostalCode, 'Zip must be stored in Billing Zip/Postal Code');
        Assert.areEqual('DJ', acc.BillingCountry, 'Country must be stored in Billing Country');
    }

    //SFEUCMSD-164 An existing account with the same street (state of the ticket's test account) gets its empty fields filled
    @isTest
    static void corporatePendingCompletesExistingAccount() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        insert new Account(Name = 'Health Aid', BillingStreet = 'makidq');

        Test.startTest();
        postInsertWSData(buildCorporatePayload('02097-8513516140'));
        Test.stopTest();

        Account acc = getHealthAid();
        Assert.areEqual('Web', acc.AccountSource, 'An empty Account Source must be filled');
        Assert.areEqual('4584', acc.BillingCity, 'An empty Billing City must be filled');
        Assert.areEqual('55975', acc.BillingPostalCode, 'An empty Billing Zip/Postal Code must be filled');
        Assert.areEqual('DJ', acc.BillingCountry, 'An empty Billing Country must be filled');
    }

    //SFEUCMSD-164 An existing account keeps its own Source and a different address is not mixed with the one of the website
    @isTest
    static void corporatePendingKeepsDataOfExistingAccount() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        insert new Account(Name = 'Health Aid', AccountSource = 'Other', BillingStreet = 'Bole Road');

        Test.startTest();
        postInsertWSData(buildCorporatePayload('02097-8513516141'));
        Test.stopTest();

        Account acc = getHealthAid();
        Assert.areEqual('Other', acc.AccountSource, 'The existing Account Source must not be overwritten');
        Assert.areEqual('Bole Road', acc.BillingStreet, 'The existing street must not be overwritten');
        Assert.isNull(acc.BillingCity, 'The website city must not be added to a different address');
    }

    //SFEUCMSD-162 Payload of the ticket: "Mrs" must become the Salutation "Mrs." and "Web" must fill the contact Source
    @isTest
    static void pendingMapsSalutationWithoutDotAndSource() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', '02097-8513494479'));
        payload.put('Salutation', 'Mrs');

        Test.startTest();
        String response = postInsertWSData(JSON.serialize(payload));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), 'PENDING should register the donation: ' + response);
        Contact donor = [SELECT Salutation, Source__c FROM Contact WHERE npe01__HomeEmail__c = 'tester152@gmail.com'];
        Assert.areEqual('Mrs.', donor.Salutation, '"Mrs" from the website must map to the Salutation "Mrs."');
        Assert.areEqual('Web', donor.Source__c, 'The Source sent by the website must be stored on the contact');
    }

    //SFEUCMSD-163 Payment Type, Payment Method, Currency, Transaction ID and Donation GUID of the payload are stored, before and after HANDLED
    @isTest
    static void paymentFieldsAndIdentifiersAreStored() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        String donationId = '02097-8513494481';

        Test.startTest();
        String response = postInsertWSData(buildPaymentStatusPayload('PENDING', donationId));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        npe03__Recurring_Donation__c rd = [
            SELECT Payment_Type__c, npsp__PaymentMethod__c, Transaction_ID__c, Donation_GUID__c
            FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = :donationId
        ];
        Assert.areEqual('Credit Card', rd.Payment_Type__c);
        Assert.areEqual('Online', rd.npsp__PaymentMethod__c);
        Assert.areEqual(donationId, rd.Transaction_ID__c);
        Assert.areEqual('ca6d64a9-d3f7-425d-aeae-5ef9474d8829', rd.Donation_GUID__c);
        Opportunity opp = [SELECT Currency__c, Donation_GUID__c FROM Opportunity WHERE npe03__Recurring_Donation__c = :rd.Id ORDER BY CloseDate LIMIT 1];
        Assert.areEqual('ETB', opp.Currency__c);
        Assert.areEqual(rd.Donation_GUID__c, opp.Donation_GUID__c);
        npe01__OppPayment__c pending = [
            SELECT npe01__Paid__c, npe01__Payment_Method__c FROM npe01__OppPayment__c
            WHERE npe01__Opportunity__c = :opp.Id ORDER BY npe01__Scheduled_Date__c LIMIT 1
        ];
        Assert.isFalse(pending.npe01__Paid__c, 'The payment method must not mark the payment as paid');

        postInsertWSData(buildPaymentStatusPayload('HANDLED', donationId));
        npe01__OppPayment__c paid = [SELECT npe01__Paid__c, npe01__Payment_Method__c FROM npe01__OppPayment__c WHERE Id = :pending.Id];
        Assert.isTrue(paid.npe01__Paid__c);
        Assert.areEqual('Online', paid.npe01__Payment_Method__c, 'HANDLED must keep the payment method');
    }

    //SFEUCMSD-163 With multiple currencies active, the donation, its opportunity and its payment carry the currency of the payload
    @isTest
    static void standardCurrencyIsStoredOnTheDonation() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        String donationId = '02097-8513494490';

        Test.startTest();
        String response = postInsertWSData(buildPaymentStatusPayload('PENDING', donationId));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        if (UserInfo.isMultiCurrencyOrganization()) {
            SObject payment = Database.query(
                'SELECT CurrencyIsoCode, npe01__Opportunity__r.CurrencyIsoCode, npe01__Opportunity__r.npe03__Recurring_Donation__r.CurrencyIsoCode '
                + 'FROM npe01__OppPayment__c WHERE npe01__Opportunity__r.npe03__Recurring_Donation__r.Donation_ID__c = :donationId LIMIT 1'
            );
            SObject opp = payment.getSObject('npe01__Opportunity__r');
            Assert.areEqual('ETB', payment.get('CurrencyIsoCode'));
            Assert.areEqual('ETB', opp.get('CurrencyIsoCode'));
            Assert.areEqual('ETB', opp.getSObject('npe03__Recurring_Donation__r').get('CurrencyIsoCode'));
        }
    }

    //SFEUCMSD-163 A blank or unknown currency becomes ETB; nothing is set when the org has a single currency
    @isTest
    static void standardCurrencyDefaultsToETB() {
        for (String currencyCode : new List<String>{ 'ETB', 'etb', '', null, 'XXX' }) {
            Opportunity opp = new Opportunity();
            Utils.setStandardCurrency(opp, currencyCode);
            Assert.areEqual(
                UserInfo.isMultiCurrencyOrganization() ? 'ETB' : null,
                opp.getPopulatedFieldsAsMap().get('CurrencyIsoCode'),
                'Currency sent: ' + currencyCode
            );
        }
    }

    //SFEUCMSD-163 The next installments take Currency__c and the standard currency from the first one
    @isTest
    static void nextInstallmentTakesTheCurrencyOfTheFirst() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        String donationId = '02097-8513494491';

        Test.startTest();
        postInsertWSData(buildPaymentStatusPayload('PENDING', donationId));
        Test.stopTest();

        Id rdId = [SELECT Id FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = :donationId].Id;
        Opportunity next = new Opportunity(npe03__Recurring_Donation__c = rdId, npsp__Recurring_Donation_Installment_Number__c = 2);
        new OpportunityService().setDefaultValuesForRDOpportunity(new List<Opportunity>{ next });

        Assert.areEqual('ETB', next.Currency__c);
        Assert.areEqual(UserInfo.isMultiCurrencyOrganization() ? 'ETB' : null, next.getPopulatedFieldsAsMap().get('CurrencyIsoCode'));
    }

    //SFEUCMSD-163 Unknown payment values are left blank and the donation is still registered
    @isTest
    static void unknownPaymentValuesDoNotBlockTheDonation() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', '02097-8513494482'));
        payload.put('PaymentType', 'Barter');
        payload.put('PaymentMethod', 'Pigeon');

        Test.startTest();
        String response = postInsertWSData(JSON.serialize(payload));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        npe03__Recurring_Donation__c rd = [SELECT Payment_Type__c, npsp__PaymentMethod__c FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = '02097-8513494482'];
        Assert.isNull(rd.Payment_Type__c);
        Assert.isNull(rd.npsp__PaymentMethod__c);
    }

    //SFEUCMSD-163 A one-off donation stores the Donation GUID on the opportunity and still takes PaymentType as method of its payment
    @isTest
    static void oneOffStoresDonationGuid() {
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', '02097-8513494483'));
        payload.put('FormType', 'One-time Donation');

        Test.startTest();
        String response = postInsertWSData(JSON.serialize(payload));
        payload.put('PaymentStatus', 'HANDLED');
        String handledResponse = postInsertWSData(JSON.serialize(payload));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        Assert.isTrue(handledResponse.contains('was paid'), handledResponse);
        Opportunity opp = [SELECT Id, Donation_GUID__c FROM Opportunity WHERE Donation_ID__c = '02097-8513494483'];
        Assert.areEqual('ca6d64a9-d3f7-425d-aeae-5ef9474d8829', opp.Donation_GUID__c);
        Assert.areEqual('Credit Card', [SELECT npe01__Payment_Method__c FROM npe01__OppPayment__c WHERE npe01__Opportunity__c = :opp.Id LIMIT 1].npe01__Payment_Method__c);
    }

    //SFEUCMSD-162 An existing contact keeps the Source it already has
    @isTest
    static void pendingKeepsSourceOfExistingContact() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        insert new Contact(FirstName = 'Test', LastName = 'User152', npe01__HomeEmail__c = 'tester152@gmail.com', Source__c = 'Event');

        Test.startTest();
        postInsertWSData(buildPaymentStatusPayload('PENDING', '02097-8513494480'));
        Test.stopTest();

        Assert.areEqual('Event', [SELECT Source__c FROM Contact WHERE npe01__HomeEmail__c = 'tester152@gmail.com' LIMIT 1].Source__c,
            'The website Source must not overwrite the Source of an existing contact');
    }

    //SFEUCMSD-162
    @isTest
    static void matchingPicklistValueIgnoresCaseAndTrailingDot() {
        Assert.areEqual('Mrs.', Utils.getMatchingPicklistValue('Contact', 'Salutation', 'mrs'), 'Case and the missing dot must be ignored');
        Assert.areEqual('Mr.', Utils.getMatchingPicklistValue('Contact', 'Salutation', 'Mr.'), 'An exact value must match');
        Assert.isNull(Utils.getMatchingPicklistValue('Contact', 'Salutation', 'Sir'), 'An unknown value must not match');
        Assert.isNull(Utils.getMatchingPicklistValue('Contact', 'Salutation', ''), 'A blank value must not match');
        Assert.isNull(Utils.getMatchingPicklistValue('Contact', 'No_Such_Field__c', 'Mrs'), 'An unknown field must not match');
    }

    //SFEUCMSD-152 PENDING creates donor and donation with the payment still pending, HANDLED closes that same payment as paid
    @isTest
    static void pendingThenHandledClosesTheSamePayment() {
        Test.setMock(HttpCalloutMock.class, new ArifPayHttpMock());
        String donationId = '02097-8493481457';

        Test.startTest();
        String pendingResponse = postInsertWSData(buildPaymentStatusPayload('PENDING', donationId));
        Test.stopTest();

        Assert.isTrue(pendingResponse.contains('was created'), 'PENDING should register the donation: ' + pendingResponse);
        List<npe03__Recurring_Donation__c> rds = [SELECT Id, npe03__Contact__c FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = :donationId];
        Assert.areEqual(1, rds.size(), 'PENDING should create one recurring donation');
        Assert.areEqual(1, [SELECT COUNT() FROM Contact WHERE npe01__HomeEmail__c = 'tester152@gmail.com'], 'PENDING should create the donor');

        List<npe01__OppPayment__c> payments = [
            SELECT Id, npe01__Paid__c, npe01__Written_Off__c, npe01__Opportunity__c
            FROM npe01__OppPayment__c
            WHERE npe01__Opportunity__r.npe03__Recurring_Donation__c = :rds[0].Id
            ORDER BY npe01__Scheduled_Date__c
        ];
        Assert.isFalse(payments.isEmpty(), 'The donation should have a payment');
        Assert.isFalse(payments[0].npe01__Paid__c, 'PENDING must leave the payment unpaid');

        String handledResponse = postInsertWSData(buildPaymentStatusPayload('HANDLED', donationId));

        Assert.isTrue(handledResponse.contains('was paid'), 'HANDLED should pay the donation: ' + handledResponse);
        List<npe01__OppPayment__c> afterHandled = [
            SELECT Id, npe01__Paid__c, Status__c, Transaction_Ref__c
            FROM npe01__OppPayment__c
            WHERE npe01__Opportunity__r.npe03__Recurring_Donation__c = :rds[0].Id
            ORDER BY npe01__Scheduled_Date__c
        ];
        Assert.isFalse(afterHandled.isEmpty(), 'The donation should still have its payment');
        npe01__OppPayment__c paid = afterHandled[0];
        Assert.isTrue(paid.npe01__Paid__c, 'HANDLED should mark the pending payment as paid: ' + afterHandled);
        Assert.areEqual('Paid', paid.Status__c, 'HANDLED should set the payment status to Paid');
        Assert.areEqual(donationId, paid.Transaction_Ref__c, 'HANDLED should store the ReferenceId');
        Assert.areEqual(1, [SELECT COUNT() FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = :donationId], 'HANDLED must not create another donation');
        Assert.areEqual(1, [SELECT COUNT() FROM Contact WHERE npe01__HomeEmail__c = 'tester152@gmail.com'], 'HANDLED must not create another donor');

        String repeatedResponse = postInsertWSData(buildPaymentStatusPayload('HANDLED', donationId));
        Assert.isTrue(repeatedResponse.contains('was already paid'), 'A repeated HANDLED should change nothing: ' + repeatedResponse);
    }

    //SFEUCMSD-152 HANDLED without DonationId cannot be linked to the first transaction
    @isTest
    static void handledWithoutDonationIdIsRejected() {
        String response = postInsertWSData(buildPaymentStatusPayload('HANDLED', ''));
        Assert.isTrue(response.contains('Donation Id is mandatory when PaymentStatus is HANDLED'), response);
    }

    //SFEUCMSD-152 sponsorship sent in the flat payload with PENDING: the new optional fields fill the RD and the Sponsorship ID is generated
    @isTest
    static void sponsorshipPendingFillsSponsorshipFields() {
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', 'SP152-0001'));
        payload.put('FormType', 'Sponsorship');
        payload.put('SponsorshipType', 'Education');
        payload.put('Preference', 'SchoolFees');
        payload.put('VillageSelection', 'Mekelle');
        payload.put('Age', '8 - 11 yrs');
        payload.put('Gender', 'Girl');

        Test.startTest();
        String response = postInsertWSData(JSON.serialize(payload));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        npe03__Recurring_Donation__c rd = [
            SELECT Sponsorship_Type__c, Sponsorship_Category__c, Sponsorship_Location__c, Sponsorship_Age_Preference__c,
                Sponsorship_Preference__c, Sponsorship_ID__c, Donation_Type__c
            FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = 'SP152-0001'
        ];
        Assert.areEqual('Sponsorship', rd.Donation_Type__c);
        Assert.areEqual('Education', rd.Sponsorship_Type__c);
        Assert.areEqual('School Fees', rd.Sponsorship_Category__c, 'Preference keeps filling the category');
        Assert.areEqual('Makalle', rd.Sponsorship_Location__c);
        Assert.areEqual('8 - 11 yrs', rd.Sponsorship_Age_Preference__c);
        Assert.areEqual('Girl', rd.Sponsorship_Preference__c);
        Assert.areEqual('020-524-0001', rd.Sponsorship_ID__c);
    }

    //SFEUCMSD-167 payload of the ticket: DonationType fills Sponsorship Type and Preference fills Sponsorship Preference
    @isTest
    static void sponsorshipMapsDonationTypeAndPreference() {
        String payload = '{"TransactionId":"639338050339044873","TransactionDate":"20261225141713","FormType":"Sponsorship","Salutation":"Mr.",'
            + '"FirstName":"Child","LastName":"Boy Test","AddressLine1":"Street 1","Zip":"0002","City":"7500","Region":"Gambela","Country":"MK",'
            + '"Email":"tester167@example.com","Phone":"911 761 63","PhoneArea":"+251","CampaignId":"I04","Source":"Web","PaymentMethod":"Online",'
            + '"DonationId":"SP167-0001","DonationGuid":"ad790070-9d84-4c4d-a7ab-6bc23037db70","Amount":"5500.00","Currency":"ETB",'
            + '"DonationType":"Child","Preference":"Boy","Frequency":"monthly","PaymentStatus":"PENDING","PaymentType":"Credit Card"}';

        Test.startTest();
        String response = postInsertWSData(payload);
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        npe03__Recurring_Donation__c rd = [
            SELECT Sponsorship_Type__c, Sponsorship_Preference__c, Sponsorship_Category__c
            FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = 'SP167-0001'
        ];
        Assert.areEqual('Child', rd.Sponsorship_Type__c, 'DonationType must fill Sponsorship Type');
        Assert.areEqual('Boy', rd.Sponsorship_Preference__c, 'Preference must fill Sponsorship Preference');
        Assert.areEqual('Boy', rd.Sponsorship_Category__c, 'Preference keeps filling the category');
    }

    //SFEUCMSD-167 "Either" is "No Preference", Preference wins over Gender, and a preference of another type leaves Gender in place
    @isTest
    static void sponsorshipPreferenceRules() {
        Assert.areEqual('No Preference', mapSponsorship('Child', 'Either', null).Sponsorship_Preference__c);
        Assert.areEqual('Girl', mapSponsorship('Child', 'Girl', 'Boy').Sponsorship_Preference__c);
        Assert.areEqual('Boy', mapSponsorship('Education', 'SchoolFees', 'Boy').Sponsorship_Preference__c);
        Assert.isNull(mapSponsorship('Family', 'Family of 4', null).Sponsorship_Preference__c);
        Assert.areEqual('Child', mapSponsorship('child', 'Boy', null).Sponsorship_Type__c, 'Case must be ignored');
        Assert.isNull(mapSponsorship('Unknown', 'Boy', null).Sponsorship_Type__c, 'An unknown type is left blank');
    }

    //SFEUCMSD-167
    private static npe03__Recurring_Donation__c mapSponsorship(String donationType, String preference, String gender) {
        WSUtilsV2.WSV2 ws = new WSUtilsV2.WSV2();
        ws.DonationType = donationType;
        ws.Preference = preference;
        ws.Gender = gender;
        npe03__Recurring_Donation__c rd = new npe03__Recurring_Donation__c();
        InsertWSData.setSponsorshipFields(rd, ws, null, false);
        return rd;
    }

    //SFEUCMSD-152 sponsorship fields are optional: unknown values are left out and the donation is still registered
    @isTest
    static void sponsorshipWithUnknownValuesIsStillRegistered() {
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(buildPaymentStatusPayload('PENDING', 'SP152-0002'));
        payload.put('FormType', 'Sponsorship');
        payload.put('VillageSelection', 'Atlantis');
        payload.put('Age', '99 yrs');
        payload.put('Gender', 'Unknown');
        payload.put('SponsorshipType', 'Child');
        payload.put('Preference', 'SchoolFees');

        Test.startTest();
        String response = postInsertWSData(JSON.serialize(payload));
        Test.stopTest();

        Assert.isTrue(response.contains('was created'), response);
        npe03__Recurring_Donation__c rd = [
            SELECT Sponsorship_Type__c, Sponsorship_Category__c, Sponsorship_Location__c, Sponsorship_Age_Preference__c, Sponsorship_Preference__c, Sponsorship_ID__c
            FROM npe03__Recurring_Donation__c WHERE Donation_ID__c = 'SP152-0002'
        ];
        Assert.areEqual('Child', rd.Sponsorship_Type__c);
        Assert.isNull(rd.Sponsorship_Category__c, 'School Fees is not a Child category');
        Assert.isNull(rd.Sponsorship_Location__c);
        Assert.isNull(rd.Sponsorship_Age_Preference__c);
        Assert.isNull(rd.Sponsorship_Preference__c);
        Assert.isNull(rd.Sponsorship_ID__c, 'No Sponsorship ID without a known village');
    }

    //SFEUCMSD-152 a HANDLED call for a DonationId Salesforce does not know is reported back
    @isTest
    static void handledForUnknownDonationReturnsError() {
        String response = postInsertWSData(buildPaymentStatusPayload('HANDLED', 'NOT-EXISTING-152'));
        Assert.isTrue(response.contains('Payment by Donation Id does not exists'), response);
    }
}
