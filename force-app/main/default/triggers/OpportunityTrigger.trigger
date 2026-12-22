trigger OpportunityTrigger on Opportunity (before insert) {

     if (Trigger.isAfter && Trigger.isUpdate) {

        OpportunityHandler.handleAfterUpdate(
            Trigger.new,
            Trigger.oldMap
        );

}}