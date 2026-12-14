@IsTest
private class PolicyTriggerHandlerTest {

    private static final String BLANK_ACCOUNT = 'Blank Customer Since Account';
    private static final String EXISTING_ACCOUNT = 'Existing Customer Since Account';

    @TestSetup
    static void setup() {

        insert new List<Account>{
            new Account(
                Name = BLANK_ACCOUNT,
                Email__c = 'blank.account@example.com',
                PAN__c = 'ABCDE1234F'
            ),
            new Account(
                Name = EXISTING_ACCOUNT,
                Email__c = 'existing.account@example.com',
                PAN__c = 'ABCDE5678G',
                Customer_Since__c = Date.today().addDays(-100)
            )
        };
    }

    private static Account getAccount(String name) {

        return [
            SELECT Id, Customer_Since__c
            FROM Account
            WHERE Name = :name
            LIMIT 1
        ];
    }

    private static Policy__c createPolicy(
        Id accountId,
        String status,
        Date startDate,
        Date endDate,
        Decimal premium
    ) {

        return new Policy__c(
            Account__c = accountId,
            Policy_Type__c = 'Vehicle',
            Vehicle_Reg_No__c = 'MH12AB1234',
            Status__c = status,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Premium_Amount__c = premium,
            Discount__c = 0
        );
    }

    @IsTest
    static void testBulkPaymentCreation() {

        Account acc = getAccount(BLANK_ACCOUNT);

        List<Policy__c> policies = new List<Policy__c>();

        for (Integer i = 0; i < 200; i++) {

            policies.add(
                createPolicy(
                    acc.Id,
                    'Draft',
                    Date.today().addDays(1),
                    Date.today().addDays(365),
                    1000 + i
                )
            );
        }

        Test.startTest();

        insert policies;

        Test.stopTest();

        Set<Id> policyIds = new Set<Id>();
        Map<Id, Decimal> expectedAmounts = new Map<Id, Decimal>();
        Map<Id, Date> expectedDates = new Map<Id, Date>();

        for (Policy__c policy : policies) {

            policyIds.add(policy.Id);
            expectedAmounts.put(policy.Id, policy.Premium_Amount__c);
            expectedDates.put(policy.Id, policy.Start_Date__c);
        }

        List<Payment__c> payments = [
            SELECT Id, Policy__c, Amount__c, Status__c, Payment_Date__c
            FROM Payment__c
            WHERE Policy__c IN :policyIds
        ];

        System.assertEquals(200, payments.size());

        Set<Id> processedPolicyIds = new Set<Id>();

        for (Payment__c payment : payments) {

            System.assertEquals(
                expectedAmounts.get(payment.Policy__c),
                payment.Amount__c
            );

            System.assertEquals('Pending', payment.Status__c);

            System.assertEquals(
                expectedDates.get(payment.Policy__c),
                payment.Payment_Date__c
            );

            System.assert(
                !processedPolicyIds.contains(payment.Policy__c),
                'Duplicate payment found.'
            );

            processedPolicyIds.add(payment.Policy__c);
        }

        System.assertEquals(200, processedPolicyIds.size());
    }

    @IsTest
    static void testInvalidEndDateOnInsert() {

        Account acc = getAccount(BLANK_ACCOUNT);

        Policy__c policy = createPolicy(
            acc.Id,
            'Draft',
            Date.today(),
            Date.today(),
            5000
        );

        Test.startTest();

        Database.SaveResult result = Database.insert(policy, false);

        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors().size() > 0);
    }

    @IsTest
    static void testInvalidEndDateOnUpdate() {

        Account acc = getAccount(BLANK_ACCOUNT);

        Policy__c policy = createPolicy(
            acc.Id,
            'Draft',
            Date.today(),
            Date.today().addDays(365),
            5000
        );

        insert policy;

        policy.End_Date__c = policy.Start_Date__c;

        Test.startTest();

        Database.SaveResult result = Database.update(policy, false);

        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
    }

    @IsTest
    static void testMissingVehicleRegistration() {

        Account acc = getAccount(BLANK_ACCOUNT);

        Policy__c policy = createPolicy(
            acc.Id,
            'Draft',
            Date.today(),
            Date.today().addDays(365),
            5000
        );

        policy.Vehicle_Reg_No__c = null;

        Test.startTest();

        Database.SaveResult result = Database.insert(policy, false);

        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
    }

    @IsTest
    static void testCustomerInceptionDateUpdate() {

        Account acc = getAccount(BLANK_ACCOUNT);

        Date startDate = Date.today().addDays(-30);

        Policy__c policy = createPolicy(
            acc.Id,
            'Draft',
            startDate,
            Date.today().addDays(365),
            5000
        );

        insert policy;

        Test.startTest();

        policy.Status__c = 'Active';

        update policy;

        Test.stopTest();

        Account updatedAccount = [
            SELECT Customer_Since__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            startDate,
            updatedAccount.Customer_Since__c
        );
    }

    @IsTest
    static void testExistingCustomerSinceNotChanged() {

        Date existingDate = Date.today().addDays(-100);

        Account acc = getAccount(EXISTING_ACCOUNT);

        Policy__c policy = createPolicy(
            acc.Id,
            'Draft',
            Date.today().addDays(-10),
            Date.today().addDays(365),
            5000
        );

        insert policy;

        Test.startTest();

        policy.Status__c = 'Active';

        update policy;

        Test.stopTest();

        Account updatedAccount = [
            SELECT Customer_Since__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            existingDate,
            updatedAccount.Customer_Since__c
        );
    }

    @IsTest
    static void testMultiplePoliciesSameAccount() {

        Account acc = getAccount(BLANK_ACCOUNT);

        Date firstDate = Date.today().addDays(-30);
        Date secondDate = Date.today().addDays(-60);

        List<Policy__c> policies = new List<Policy__c>();

        policies.add(
            createPolicy(
                acc.Id,
                'Draft',
                firstDate,
                Date.today().addDays(365),
                5000
            )
        );

        policies.add(
            createPolicy(
                acc.Id,
                'Draft',
                secondDate,
                Date.today().addDays(365),
                6000
            )
        );

        insert policies;

        Test.startTest();

        for (Policy__c policy : policies) {
            policy.Status__c = 'Active';
        }

        update policies;

        Test.stopTest();

        Account updatedAccount = [
            SELECT Customer_Since__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            secondDate,
            updatedAccount.Customer_Since__c
        );
    }
}