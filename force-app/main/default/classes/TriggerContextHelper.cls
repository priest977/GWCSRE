public class TriggerContextHelper {
    // Track already processed records in the current transaction to prevent recursion
    public static Set<Id> processedBeforeUpdateIds = new Set<Id>();
    
    // Programmatic bypass flag (useful inside Batch jobs or Test classes)
    public static Boolean bypassAllTriggers = false;

    public static Boolean isTriggerBypassed() {
        // Checks both Apex flag and Custom Permission assigned to the running user
        return bypassAllTriggers || FeatureManagement.checkPermission('Bypass_GWCS_Triggers');
    }
}