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
            !approvedClaimIds.isEmpty() &&
            !System.isBatch() &&
            !System.isQueueable()
        ) {
            System.enqueueJob(new GWCS_ERPClaimSyncQueueable(approvedClaimIds));
        }
    }
}