public inherited sharing class GWCS_ClaimInboundRestService {
    public static void publishClaimApprovedEvents(List<Warranty_Claim__c> approvedClaims) {
        if (approvedClaims == null || approvedClaims.isEmpty()) {
            return;
        }

        List<GWCS_Claim_Event__e> eventsToPublish = new List<GWCS_Claim_Event__e>();

        for (Warranty_Claim__c claim : approvedClaims) {
            eventsToPublish.add(new GWCS_Claim_Event__e(
                Claim_Id__c = String.valueOf(claim.Id),
                Claim_Number__c = claim.Name,
                Event_Type__c = 'CLAIM_APPROVED'
            ));
        }

        if (!eventsToPublish.isEmpty()) {
            List<Database.SaveResult> results = EventBus.publish(eventsToPublish);
            for (Database.SaveResult result : results) {
                if (!result.isSuccess()) {
                    for (Database.Error error : result.getErrors()) {
                        System.debug(
                            LoggingLevel.ERROR,
                            'Platform Event Publish Failed: ' +
                                error.getStatusCode() + ' - ' + error.getMessage()
                        );
                    }
                }
            }
        }
    }
}