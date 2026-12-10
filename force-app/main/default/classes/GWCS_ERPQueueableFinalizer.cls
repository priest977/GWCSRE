public class GWCS_ERPQueueableFinalizer implements System.Finalizer {

    private Set<Id> claimIds;
    private Integer retryCount;

    public GWCS_ERPQueueableFinalizer(Set<Id> claimIds, Integer retryCount) {
        this.claimIds = claimIds;
        this.retryCount = retryCount;
    }

    public void execute(FinalizerContext ctx) {
        String parentJobId = ctx.getAsyncApexJobId();

        if (ctx.getResult() == ParentJobResult.SUCCESS) {
            System.debug('Queueable Job ' + parentJobId + ' succeeded cleanly.');
        } else {
            // Queueable crashed due to unhandled exception or Governor Limit!
            String errorMsg = ctx.getException() != null ? ctx.getException().getMessage() : 'Unknown Async Failure';
            System.debug('Queueable Job ' + parentJobId + ' FAILED: ' + errorMsg);

            // 1. Log crash in Batch_Job_Log__c
            Id logId = BatchLoggerService.startJob('GWCS_ERPClaimSyncQueueable_Crash');
            BatchLoggerService.finishJob(logId, claimIds != null ? claimIds.size() : 0, 0, claimIds != null ? claimIds.size() : 0);

            // 2. Do not retry recursively unless the Queueable has a matching constructor in the deployed package.
        }
    }
}