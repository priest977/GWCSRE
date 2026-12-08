trigger WarrantyClaimTrigger on Warranty_Claim__c (
    before insert, before update
) {
    // 1. Check if trigger execution is bypassed
    if (TriggerContextHelper.isTriggerBypassed()) {
        return;
    }

    // 2. Delegate execution to the Handler class
    WarrantyClaimTriggerHandler handler = new WarrantyClaimTriggerHandler();

    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            handler.handleBeforeInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            handler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}