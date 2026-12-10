trigger GWCSClaimEventTrigger on GWCS_Claim_Event__e (after insert) {
    Set<Id> approvedClaimIds = new Set<Id>();

    for (GWCS_Claim_Event__e evt : Trigger.new) {
        if (evt.Event_Type__c == 'CLAIM_APPROVED' && String.isNotBlank(evt.Claim_Id__c)) {
            approvedClaimIds.add((Id) evt.Claim_Id__c);
        }
    }

    // Decoupled Subscriber: Enqueues ERP Sync from Event Bus!
    if (!approvedClaimIds.isEmpty()) {
        System.enqueueJob(new GWCS_ERPClaimSyncQueueable(approvedClaimIds));
    }
}