public class WarrantyClaimTriggerHandler {
    
    public void handleBeforeInsert(List<Warranty_Claim__c> newClaims) {
        // Step 1: Gatekeeping - Validate bulk/single claims before saving
        WarrantyClaimService.validateClaims(newClaims, null);
        
        // Step 2: Business Rules - Pre-Auth check & Shipment Qty calculation
        WarrantyClaimService.applyBusinessRules(newClaims, null);
    }

    public void handleBeforeUpdate(List<Warranty_Claim__c> newClaims, Map<Id, Warranty_Claim__c> oldClaimMap) {
        List<Warranty_Claim__c> claimsToProcess = new List<Warranty_Claim__c>();
        
        // Filter out records already processed in this transaction
        for (Warranty_Claim__c claim : newClaims) {
            if (!TriggerContextHelper.processedBeforeUpdateIds.contains(claim.Id)) {
                claimsToProcess.add(claim);
                TriggerContextHelper.processedBeforeUpdateIds.add(claim.Id);
            }
        }

        if (claimsToProcess.isEmpty()) {
            return;
        }

        // Step 1: Validate changes
        WarrantyClaimService.validateClaims(claimsToProcess, oldClaimMap);
        
        // Step 2: Re-evaluate Pre-Auth & Shipment Qty on update
        WarrantyClaimService.applyBusinessRules(claimsToProcess, oldClaimMap);
    }

    public void handleAfterInsert(List<Warranty_Claim__c> newClaims) {
        triggerErpSync(newClaims, null);
    }

    public void handleAfterUpdate(
        List<Warranty_Claim__c> newClaims,
        Map<Id, Warranty_Claim__c> oldClaimMap
    ) {
        triggerErpSync(newClaims, oldClaimMap);
    }

    public static void triggerErpSync(
        List<Warranty_Claim__c> newList,
        Map<Id, Warranty_Claim__c> oldMap
    ) {
        Set<Id> approvedClaimIds = new Set<Id>();

        for (Warranty_Claim__c claim : newList) {
            Boolean isNewlyApproved =
                oldMap == null
                    ? claim.Claim_Status__c == GWCS_IntegrationConstants.STATUS_APPROVED
                    : claim.Claim_Status__c == GWCS_IntegrationConstants.STATUS_APPROVED &&
                      oldMap.get(claim.Id) != null &&
                      oldMap.get(claim.Id).Claim_Status__c != GWCS_IntegrationConstants.STATUS_APPROVED;

            if (isNewlyApproved) {
                approvedClaimIds.add(claim.Id);
            }
        }

        if (
            approvedClaimIds.isEmpty() ||
            System.isBatch() ||
            System.isQueueable()
        ) {
            return;
        }

        List<GWCS_Claim_Event__e> eventsToPublish = new List<GWCS_Claim_Event__e>();

        for (Warranty_Claim__c claim : newList) {
            if (approvedClaimIds.contains(claim.Id)) {
                eventsToPublish.add(new GWCS_Claim_Event__e(
                    Claim_Id__c = String.valueOf(claim.Id),
                    Claim_Number__c = claim.Name,
                    Event_Type__c = 'CLAIM_APPROVED'
                ));
            }
        }

        if (!eventsToPublish.isEmpty()) {
            List<Database.SaveResult> publishResults = EventBus.publish(eventsToPublish);

            for (Database.SaveResult publishResult : publishResults) {
                if (!publishResult.isSuccess()) {
                    for (Database.Error publishError : publishResult.getErrors()) {
                        System.debug(
                            LoggingLevel.ERROR,
                            'GWCS claim-approved event publish failed: ' +
                                publishError.getStatusCode() + ' - ' + publishError.getMessage()
                        );
                    }
                }
            }
        }
    }
}