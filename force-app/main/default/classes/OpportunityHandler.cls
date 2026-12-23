// AP-204 OpportunityTrigger: draft policy creation
public class OpportunityHandler {

   public static void createDraftPolicies(List<Opportunity> newList,Map<Id, Opportunity> oldMap)
{
     List<Policy__c> policiesToInsert = new List<Policy__c>();
     // Collection for updating Opportunities
        List<Opportunity> opportunitiesToUpdate = new List<Opportunity>();


          for (Opportunity opp : newList) {

            Opportunity oldOpp = oldMap.get(opp.Id);
            

               if (opp.Policy_Created__c == true) {
              continue;
    }

            // Check whether Opportunity has moved to Underwriting
            // and a Policy has not already been created

            if (
                oldOpp.StageName != 'Underwriting' &&
                opp.StageName == 'Underwriting' &&
                opp.Policy_Created__c == false
            ) {

                // Create Draft Policy
          Policy__c newPolicy = new Policy__c();

newPolicy.Opportunity__c = opp.Id;
newPolicy.Status__c = 'Draft';

newPolicy.Policy_Type__c = 'Life';
newPolicy.Premium_Amount__c = 10000;
newPolicy.Discount__c = 0;
newPolicy.Start_Date__c = Date.today();
newPolicy.End_Date__c = Date.today().addYears(1);

policiesToInsert.add(newPolicy);

                // Prepare Opportunity update
                opportunitiesToUpdate.add(
                    new Opportunity(
                        Id = opp.Id,
                        Policy_Created__c = true
                    )
                );
            }
        }

        // Insert all policies together
        if (!policiesToInsert.isEmpty()) {
            insert policiesToInsert;
        }

        // Update all opportunities together
        if (!opportunitiesToUpdate.isEmpty()) {
            update opportunitiesToUpdate;
        }
}


}