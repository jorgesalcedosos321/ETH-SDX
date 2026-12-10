// SFESWCSD-91: cleanup of prod TDTM smoke test records
Id cId = '003aA00000iB5O2QAK';
Contact c = [SELECT Id, AccountId FROM Contact WHERE Id = :cId AND LastName = 'DeleteMe' AND FirstName = 'ZZSmoke91'];
List<npe03__Recurring_Donation__c> rds = [SELECT Id FROM npe03__Recurring_Donation__c WHERE npe03__Contact__c = :cId];
List<Opportunity> opps = [SELECT Id FROM Opportunity WHERE npe03__Recurring_Donation__c IN :rds OR npsp__Primary_Contact__c = :cId];
List<npe01__OppPayment__c> pays = [SELECT Id FROM npe01__OppPayment__c WHERE npe01__Opportunity__c IN :opps];
List<Task> tasks = [SELECT Id FROM Task WHERE WhoId = :cId];
Id accId = c.AccountId;
System.debug('SMOKE-DEL rds=' + rds.size() + ' opps=' + opps.size() + ' pays=' + pays.size() + ' tasks=' + tasks.size());
delete tasks;
delete pays;
delete opps;
delete rds;
delete c;
List<Account> accs = [SELECT Id, Name FROM Account WHERE Id = :accId AND Name LIKE '%DeleteMe%'];
System.debug('SMOKE-DEL accounts=' + accs.size());
delete accs;
