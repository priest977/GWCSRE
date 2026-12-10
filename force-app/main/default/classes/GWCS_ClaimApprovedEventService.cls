public inherited sharing class GWCS_ClaimApprovedEventService {
    public static void publishClaimApprovedEvents(Set<Id> claimIds) {
        if (claimIds == null || claimIds.isEmpty()) {
            return;
        }

        List<Warranty_Claim__c> claims = [
            SELECT Id, Name
            FROM Warranty_Claim__c
            WHERE Id IN :claimIds
        ];

        List<GWCS_Claim_Event__e> events = new List<GWCS_Claim_Event__e>();
        for (Warranty_Claim__c claim : claims) {
            events.add(new GWCS_Claim_Event__e(
                Claim_Id__c = String.valueOf(claim.Id),
                Claim_Number__c = claim.Name,
                Event_Type__c = 'CLAIM_APPROVED'
            ));
        }

        if (events.isEmpty()) {
            return;
        }

        List<Database.SaveResult> results = EventBus.publish(events);
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                for (Database.Error error : result.getErrors()) {
                    System.debug(
                        LoggingLevel.ERROR,
                        'Claim approved event publish failed: ' +
                            error.getStatusCode() + ' - ' + error.getMessage()
                    );
                }
            }
        }
    }
}
