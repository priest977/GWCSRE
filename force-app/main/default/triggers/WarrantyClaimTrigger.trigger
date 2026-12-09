trigger WarrantyClaimTrigger on Warranty_Claim__c (
    before insert, before update, after insert, after update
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
    } else if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            handler.handleAfterInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            handler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}