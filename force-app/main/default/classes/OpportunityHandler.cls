// AP-204 OpportunityTrigger: draft policy creation
public class OpportunityHandler {

    public static void handleAfterUpdate(
        List<Opportunity> newRecords,
        Map<Id, Opportunity> oldMap
    ) {

        // STEP 1: Identify eligible Opportunities

        List<Opportunity> eligibleOpportunities =
            new List<Opportunity>();

        Set<Id> opportunityIds = new Set<Id>();

        for (Opportunity opp : newRecords) {

            Opportunity oldOpp = oldMap.get(opp.Id);

            if (
                opp.StageName == 'Underwriting' &&
                oldOpp.StageName != 'Underwriting' &&
                opp.Policy_Created__c == false &&
                opp.Policy__c == null
            ) {

                eligibleOpportunities.add(opp);
                opportunityIds.add(opp.Id);

            }
        }

        // Stop if no eligible Opportunities

        if (eligibleOpportunities.isEmpty()) {
            return;
        }


        // STEP 2: Query existing Policies

        Set<Id> opportunitiesWithPolicies = new Set<Id>();

        for (Policy__c existingPolicy : [
            SELECT Id, Opportunity__c
            FROM Policy__c
            WHERE Opportunity__c IN :opportunityIds
        ]) {

            opportunitiesWithPolicies.add(
                existingPolicy.Opportunity__c
            );

        }


        // STEP 3: Filter Opportunities without existing Policies

        List<Opportunity> filteredOpportunities =
            new List<Opportunity>();

        for (Opportunity opp : eligibleOpportunities) {

            if (!opportunitiesWithPolicies.contains(opp.Id)) {

                filteredOpportunities.add(opp);

            }
        }

        if (filteredOpportunities.isEmpty()) {
            return;
        }


        // STEP 4: Prepare Draft Policy records

        List<Policy__c> policiesToInsert =
            new List<Policy__c>();

        for (Opportunity opp : filteredOpportunities) {

            Policy__c policy = new Policy__c();

            // Policy default status

            policy.Status__c = 'Draft';

            // Link Policy to Opportunity

            policy.Opportunity__c = opp.Id;

            // TODO: Populate mandatory Policy fields
            // after confirming business field mappings.

            policiesToInsert.add(policy);

        }


        // STEP 5: Insert all Policies in one DML

        insert policiesToInsert;


        // STEP 6: Prepare Opportunity updates

        List<Opportunity> opportunitiesToUpdate =
            new List<Opportunity>();

        for (Integer i = 0;
             i < filteredOpportunities.size();
             i++) {

            Opportunity opp = filteredOpportunities[i];

            Opportunity oppUpdate = new Opportunity();

            oppUpdate.Id = opp.Id;

            // Link Policy back to Opportunity

            oppUpdate.Policy__c = policiesToInsert[i].Id;

            // Mark Policy as created

            oppUpdate.Policy_Created__c = true;

            opportunitiesToUpdate.add(oppUpdate);

        }


        // STEP 7: Update all Opportunities in one DML

        update opportunitiesToUpdate;

    }

}