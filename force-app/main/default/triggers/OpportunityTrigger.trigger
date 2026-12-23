trigger OpportunityTrigger on Opportunity (after update) {

    if (Trigger.isAfter && Trigger.isUpdate) {
        OpportunityHandler.createDraftPolicies(
            Trigger.new,
            Trigger.oldMap
        );
    }

}


