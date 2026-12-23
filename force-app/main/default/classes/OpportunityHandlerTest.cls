/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@isTest
 class OpportunityHandlerTest {

    // ==========================================
    // TEST SETUP
    // Common test data for all test methods
    // ==========================================

    @TestSetup
    static void setupData() {

        List<Opportunity> oppList = new List<Opportunity>();

        for (Integer i = 0; i < 200; i++) {

            Opportunity opp = new Opportunity(
                Name = 'Test Opportunity ' + i,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30),
                Policy_Created__c = false
            );

            oppList.add(opp);
        }

        insert oppList;
    }


    // ==========================================
    // AC1: BULK POLICY CREATION
    // ==========================================

    @isTest
    static void testBulkPolicyCreation() {

        List<Opportunity> oppList = [
            SELECT Id, StageName, Policy_Created__c
            FROM Opportunity
        ];

        for (Opportunity opp : oppList) {
            opp.StageName = 'Underwriting';
        }

        Test.startTest();

        update oppList;

        Test.stopTest();

        // Verify 200 Policies created
        List<Policy__c> policies = [
            SELECT Id, Opportunity__c, Status__c
            FROM Policy__c
        ];

        System.assertEquals(
            200,
            policies.size(),
            '200 Opportunities should create 200 Policies.'
        );

        for (Policy__c policy : policies) {

            System.assertEquals('Draft', policy.Status__c);

            System.assertNotEquals(
                null,
                policy.Opportunity__c
            );
        }

        // Verify checkbox updated
        List<Opportunity> updatedOpps = [
            SELECT Id, Policy_Created__c
            FROM Opportunity
        ];

        for (Opportunity opp : updatedOpps) {

            System.assertEquals(
                true,
                opp.Policy_Created__c
            );
        }
    }


    // ==========================================
    // AC2: PREVENT DUPLICATE POLICY
    // ==========================================

    @isTest
    static void testPreventDuplicatePolicy() {

        Opportunity opp = [
            SELECT Id, StageName, Policy_Created__c
            FROM Opportunity
            LIMIT 1
        ];

        // First save: Move to Underwriting
        opp.StageName = 'Underwriting';

        Test.startTest();

        update opp;

        // Reload Opportunity
        opp = [
            SELECT Id, StageName, Policy_Created__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assertEquals(
            true,
            opp.Policy_Created__c,
            'Checkbox should be TRUE after Policy creation.'
        );

        // Second save: Update unrelated field
        opp.Description = 'Testing duplicate prevention';

        update opp;

        Test.stopTest();

        // Verify only one Policy exists
        Integer policyCount = [
            SELECT COUNT()
            FROM Policy__c
            WHERE Opportunity__c = :opp.Id
        ];

        System.assertEquals(
            1,
            policyCount,
            'Second save should not create another Policy.'
        );
    }


    // ==========================================
    // AC4: BULKIFICATION
    // ==========================================

    @isTest
    static void testBulkification() {

        List<Opportunity> oppList = [
            SELECT Id, StageName, Policy_Created__c
            FROM Opportunity
        ];

        for (Opportunity opp : oppList) {
            opp.StageName = 'Underwriting';
        }

        Test.startTest();

        Integer queriesBefore = Limits.getQueries();
        Integer dmlBefore = Limits.getDmlStatements();

        update oppList;

        Integer queriesUsed =
            Limits.getQueries() - queriesBefore;

        Integer dmlUsed =
            Limits.getDmlStatements() - dmlBefore;

        Test.stopTest();

        System.assertEquals(
            0,
            queriesUsed,
            'No SOQL queries should execute in the trigger.'
        );

        System.assert(
            dmlUsed <= 10,
            'DML statements should not exceed 10.'
        );

        Integer policyCount = [
            SELECT COUNT()
            FROM Policy__c
        ];

        System.assertEquals(
            200,
            policyCount,
            '200 Policies should be created.'
        );
    }
}