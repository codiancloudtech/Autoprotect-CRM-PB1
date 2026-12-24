// this is version 1.0
// this is version 2.0
public with sharing class PolicyTriggerHandler {

    // Prevents creating a second first payment if the trigger re-enters in the same transaction
    private static Set<Id> policiesWithPayment = new Set<Id>();

    public void beforeInsert(List<Policy__c> newPolicies) {
        validatePolicies(newPolicies);
    }

    public void beforeUpdate(List<Policy__c> newPolicies) {
        validatePolicies(newPolicies);
    }

    public void afterInsert(List<Policy__c> newPolicies) {
        createFirstPayments(newPolicies);
        updateCustomerSince(newPolicies, null);
    }

    public void afterUpdate(List<Policy__c> newPolicies, Map<Id, Policy__c> oldMap) {
        updateCustomerSince(newPolicies, oldMap);
    }

    private void validatePolicies(List<Policy__c> policies) {
        for (Policy__c policy : policies) {
            if (policy.Start_Date__c != null
                && policy.End_Date__c != null
                && policy.End_Date__c <= policy.Start_Date__c) {
                policy.End_Date__c.addError('End Date must be after Start Date.');
            }

            if (policy.Policy_Type__c == 'Vehicle' && String.isBlank(policy.Vehicle_Reg_No__c)) {
                policy.Vehicle_Reg_No__c.addError('Vehicle Reg No is required for Vehicle policies.');
            }
        }
    }

    private void createFirstPayments(List<Policy__c> policies) {
        // Payment__c has no due date field, so Payment_Date__c holds the due date (ADR-07)
        Schema.RecordTypeInfo premiumType = Schema.SObjectType.Payment__c
            .getRecordTypeInfosByDeveloperName()
            .get('Premium_Payment');

        List<Payment__c> payments = new List<Payment__c>();

        for (Policy__c policy : policies) {
            if (policiesWithPayment.contains(policy.Id)) {
                continue;
            }

            payments.add(new Payment__c(
                Policy__c = policy.Id,
                Amount__c = policy.Premium_Amount__c,
                Status__c = 'Pending',
                Payment_Date__c = policy.Start_Date__c,
                RecordTypeId = premiumType?.getRecordTypeId()
            ));

            policiesWithPayment.add(policy.Id);
        }

        if (!payments.isEmpty()) {
            insert as user payments;
        }
    }

    private void updateCustomerSince(List<Policy__c> policies, Map<Id, Policy__c> oldMap) {
        // Earliest start date per account among policies that just became Active
        Map<Id, Date> startDateByAccount = new Map<Id, Date>();

        for (Policy__c policy : policies) {
            Boolean becameActive = policy.Status__c == 'Active'
                && (oldMap == null || oldMap.get(policy.Id).Status__c != 'Active');

            if (!becameActive || policy.Account__c == null || policy.Start_Date__c == null) {
                continue;
            }

            Date existing = startDateByAccount.get(policy.Account__c);
            if (existing == null || policy.Start_Date__c < existing) {
                startDateByAccount.put(policy.Account__c, policy.Start_Date__c);
            }
        }

        if (startDateByAccount.isEmpty()) {
            return;
        }

        Map<Id, Account> accounts = new Map<Id, Account>([
            SELECT Id, Customer_Since__c
            FROM Account
            WHERE Id IN :startDateByAccount.keySet()
            WITH USER_MODE
        ]);

        List<Account> accountsToUpdate = new List<Account>();

        for (Account account : accounts.values()) {
            if (account.Customer_Since__c == null) {
                account.Customer_Since__c = startDateByAccount.get(account.Id);
                accountsToUpdate.add(account);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update as user accountsToUpdate;
        }
    }
}