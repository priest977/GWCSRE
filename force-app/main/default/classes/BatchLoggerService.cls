public class BatchLoggerService {

    // 1. Create Header Log when Batch starts
    public static Id startJob(String jobName) {
        Batch_Job_Log__c logHeader = new Batch_Job_Log__c(
            Job_Name__c = jobName,
            Status__c = 'In Progress',
            Total_Records__c = 0
        );
        insert logHeader;
        return logHeader.Id;
    }

    // 2. Log failed records from Database.SaveResult in bulk
    public static void logSaveErrors(Id jobLogId, List<SObject> records, Database.SaveResult[] results) {
        List<Batch_Job_Log_Detail__c> errorDetails = new List<Batch_Job_Log_Detail__c>();

        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                String errMsg = '';
                for (Database.Error err : results[i].getErrors()) {
                    errMsg += err.getStatusCode() + ': ' + err.getMessage() + ' | ';
                }

                errorDetails.add(new Batch_Job_Log_Detail__c(
                    Batch_Job_Log__c = jobLogId,
                    Error_Message__c = (
                        'Record ID: ' + String.valueOf(records[i].Id) + ' | ' + errMsg
                    ).abbreviate(255)
                ));
            }
        }

        if (!errorDetails.isEmpty()) {
            insert errorDetails;
        }
    }

    // 3. Finalize Header Log in finish() method
    public static void finishJob(Id jobLogId, Integer totalProcessed, Integer successCount, Integer failureCount) {
        String finalStatus = (failureCount > 0) 
            ? (successCount > 0 ? 'Completed with Errors' : 'Failed') 
            : 'Completed';

        Batch_Job_Log__c logHeader = new Batch_Job_Log__c(
            Id = jobLogId,
            Total_Records__c = totalProcessed,
            Status__c = finalStatus
        );
        update logHeader;
    }
}