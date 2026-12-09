public class GWCS_ERPClaimSyncQueueable implements Queueable, Database.AllowsCallouts {

    private Set<Id> claimIds;

    // Constructor: Trigger passes IDs of newly Approved claims
    public GWCS_ERPClaimSyncQueueable(Set<Id> approvedClaimIds) {
        this.claimIds = approvedClaimIds;
    }

    // JSON Payload Wrapper
    public class ClaimPayloadWrapper {
        public String claimNumber;
        public String claimId;
        public String vehicleVin;
        public String partName;
        public Decimal claimAmount;
        public Date claimDate;
    }

    public void execute(QueueableContext context) {
        if (claimIds == null || claimIds.isEmpty()) {
            return;
        }

        // 1. Fetch Default_Config from Custom Metadata (Zero SOQL!)
        Org_Integration_Config__mdt config = Org_Integration_Config__mdt.getInstance('Default_Config');
        if (config == null || String.isBlank(config.Endpoint_Named_Credential__c)) {
            System.debug('GWCS ERP Sync skipped: Endpoint_Named_Credential__c is blank.');
            return;
        }

        // Build Named Credential Endpoint: 'callout:ERP_Sync_Endpoint'
        String endpoint = 'callout:' + config.Endpoint_Named_Credential__c;

        // 2. Query Approved Claims with Parent Vehicle & Part details
        List<Warranty_Claim__c> claimsToSync = [
            SELECT Id, Name, Claimed_Amount__c, Claim_Date__c, ERP_Sync_Status__c,
                   Registered_Vehicle__r.VIN__c, Master_Product_Part__r.Name
            FROM Warranty_Claim__c
            WHERE Id IN :claimIds
        ];

        // 3. Serialize to JSON Payload
        List<ClaimPayloadWrapper> payloadList = new List<ClaimPayloadWrapper>();
        for (Warranty_Claim__c clm : claimsToSync) {
            ClaimPayloadWrapper item = new ClaimPayloadWrapper();
            item.claimNumber = clm.Name;
            item.claimId     = clm.Id;
            item.vehicleVin  = clm.Registered_Vehicle__r != null ? clm.Registered_Vehicle__r.VIN__c : 'UNKNOWN';
            item.partName    = clm.Master_Product_Part__r != null ? clm.Master_Product_Part__r.Name : 'UNKNOWN';
            item.claimAmount = clm.Claimed_Amount__c;
            item.claimDate   = clm.Claim_Date__c;
            payloadList.add(item);
        }

        String jsonBody = JSON.serialize(payloadList);
        System.debug('=== OUTBOUND ERP JSON === ' + jsonBody);

        // 4. Send HTTP POST Callout via Named Credential
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(15000);
        req.setBody(jsonBody);

        Http http = new Http();
        String syncResultStatus = 'Failed';
        String errorMessage = '';

        try {
            HttpResponse res = http.send(req);
            System.debug('=== ERP HTTP STATUS === ' + res.getStatusCode());
            System.debug('=== ERP RESPONSE BODY === ' + res.getBody());

            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                syncResultStatus = 'Synced';
            } else {
                errorMessage = 'HTTP ' + res.getStatusCode() + ': ' + res.getStatus();
            }
        } catch (Exception ex) {
            errorMessage = 'Callout Exception: ' + ex.getMessage();
            System.debug('=== CALLOUT ERROR === ' + errorMessage);
        }

        // 5. Update Sync Status on Claims
        for (Warranty_Claim__c clm : claimsToSync) {
            clm.ERP_Sync_Status__c = syncResultStatus;
        }
        update claimsToSync;

        // 6. Log failure in Batch_Job_Log__c if ERP sync failed
        if (syncResultStatus == 'Failed') {
            Id logId = BatchLoggerService.startJob('GWCS_ERPClaimSyncQueueable');
            BatchLoggerService.finishJob(logId, claimsToSync.size(), 0, claimsToSync.size());
        }
    }
}