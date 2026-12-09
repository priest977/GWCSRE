public class GWCS_DynamicBatchScheduler implements Schedulable {
    private String batchClassName;
    private Integer batchSize;

    public GWCS_DynamicBatchScheduler(String className, Integer size) {
        this.batchClassName = className;
        this.batchSize = (size != null && size > 0) ? size : 200;
    }

    public void execute(SchedulableContext sc) {
        // Dynamically instantiate any Batch class by its String name!
        Type batchType = Type.forName(batchClassName);
        if (batchType != null) {
            Database.Batchable<SObject> batchInstance = (Database.Batchable<SObject>) batchType.newInstance();
            Database.executeBatch(batchInstance, batchSize);
        }
    }
}