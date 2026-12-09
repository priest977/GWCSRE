public inherited sharing class GWCS_IntegrationConstants {
    // Batch & Integration Process Names (Matches Org_Integration_Config__mdt DeveloperName)
    public static final String PROCESS_WARRANTY_EXPIRY   = 'VehicleWarrantyExpiryBatch';
    public static final String PROCESS_ERP_CLAIM_SYNC    = 'GWCS_ERP_Claim_Sync';
    public static final String CONFIG_DEFAULT_RECORD     = 'GWCS_Default_Config';

    // Claim & Vehicle Status Constants
    public static final String STATUS_ACTIVE             = 'Active';
    public static final String STATUS_EXPIRED            = 'Expired';
    public static final String STATUS_APPROVED           = 'Approved';
    public static final String STATUS_PENDING_PRE_AUTH   = 'Pending Pre-Authorization';

    // Batch Log Statuses
    public static final String LOG_IN_PROGRESS           = 'In Progress';
    public static final String LOG_COMPLETED             = 'Completed';
    public static final String LOG_COMPLETED_WITH_ERRORS = 'Completed with Errors';
    public static final String LOG_FAILED                = 'Failed';
}