public class VehicleWarrantyExpiryBatch implements Database.Batchable<SObject>, Database.Stateful {

    // Stateful variables preserved across all 200-record execute chunks
    private Id jobLogId;
    private Integer totalProcessed = 0;
    private Integer successCount = 0;
    private Integer failureCount = 0;

    // Constructor: Initialize the Audit Log Header before batch begins
    public VehicleWarrantyExpiryBatch() {
        this.jobLogId = BatchLoggerService.startJob(GWCS_IntegrationConstants.PROCESS_WARRANTY_EXPIRY);
    }

    // 1. START: Query all Active vehicles whose warranty end date has passed
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name, Warranty_End_Date__c, Warranty_Status__c 
            FROM Registered_Vehicle__c 
            WHERE Warranty_Status__c = 'Active' 
              AND Warranty_End_Date__c < TODAY
        ]);
    }

    // 2. EXECUTE: Process each chunk (default 200 records)
    public void execute(Database.BatchableContext bc, List<Registered_Vehicle__c> scope) {
        for (Registered_Vehicle__c veh : scope) {
            veh.Warranty_Status__c = 'Expired';
        }

        // Partial update so 1 invalid record doesn't fail the remaining 199
        Database.SaveResult[] results = Database.update(scope, false);

        for (Database.SaveResult sr : results) {
            totalProcessed++;
            if (sr.isSuccess()) {
                successCount++;
            } else {
                failureCount++;
            }
        }

        // Log any failed records into Batch_Job_Log_Detail__c
        BatchLoggerService.logSaveErrors(jobLogId, scope, results);
    }

    // 3. FINISH: Update final summary counts & status in Batch_Job_Log__c
    public void finish(Database.BatchableContext bc) {
        BatchLoggerService.finishJob(jobLogId, totalProcessed, successCount, failureCount);
    }
}