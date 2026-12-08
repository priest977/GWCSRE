public class WarrantyClaimService {
    public static void validateClaims(
        List<Warranty_Claim__c> claims,
        Map<Id, Warranty_Claim__c> oldMap
    ) {
        Set<Id> vehicleIds = new Set<Id>();
        Set<Id> partIds = new Set<Id>();
        Set<Id> currentClaimIds = new Set<Id>();

        for (Warranty_Claim__c claim : claims) {
            if (claim.Registered_Vehicle__c != null) {
                vehicleIds.add(claim.Registered_Vehicle__c);
            }
            if (claim.Master_Product_Part__c != null) {
                partIds.add(claim.Master_Product_Part__c);
            }
            if (claim.Id != null) {
                currentClaimIds.add(claim.Id);
            }
        }

        Map<Id, Registered_Vehicle__c> vehiclesById = new Map<Id, Registered_Vehicle__c>();
        if (!vehicleIds.isEmpty()) {
            vehiclesById = new Map<Id, Registered_Vehicle__c>([
                SELECT Id, Warranty_End_Date__c, Warranty_Status__c
                FROM Registered_Vehicle__c
                WHERE Id IN :vehicleIds
            ]);
        }

        Map<Id, Master_Product_Part__c> partsById = new Map<Id, Master_Product_Part__c>();
        if (!partIds.isEmpty()) {
            partsById = new Map<Id, Master_Product_Part__c>([
                SELECT Id, Max_Claim_Amount__c, Is_Return_Required__c
                FROM Master_Product_Part__c
                WHERE Id IN :partIds
            ]);
        }

        Set<String> existingClaimKeys = new Set<String>();
        if (!vehicleIds.isEmpty() && !partIds.isEmpty()) {
            for (Warranty_Claim__c existingClaim : [
                SELECT Id, Registered_Vehicle__c, Master_Product_Part__c
                FROM Warranty_Claim__c
                WHERE Registered_Vehicle__c IN :vehicleIds
                    AND Master_Product_Part__c IN :partIds
                    AND Claim_Status__c IN ('Draft', 'Submitted', 'Approved')
                    AND Id NOT IN :currentClaimIds
            ]) {
                existingClaimKeys.add(
                    existingClaim.Registered_Vehicle__c + '_' + existingClaim.Master_Product_Part__c
                );
            }
        }

        Set<String> incomingBatchKeys = new Set<String>();
        for (Warranty_Claim__c claim : claims) {
            Registered_Vehicle__c vehicle = vehiclesById.get(claim.Registered_Vehicle__c);
            if (
                vehicle != null &&
                (vehicle.Warranty_Status__c == 'Expired' ||
                    (vehicle.Warranty_End_Date__c != null && vehicle.Warranty_End_Date__c < Date.today()))
            ) {
                claim.addError('The registered vehicle warranty has expired.');
                continue;
            }

            Master_Product_Part__c part = partsById.get(claim.Master_Product_Part__c);
            if (
                part != null &&
                part.Max_Claim_Amount__c != null &&
                claim.Claimed_Amount__c != null &&
                claim.Claimed_Amount__c > part.Max_Claim_Amount__c
            ) {
                claim.addError('Claimed amount exceeds the maximum amount allowed for this part.');
                continue;
            }

            if (claim.Registered_Vehicle__c != null && claim.Master_Product_Part__c != null) {
                String compositeKey = claim.Registered_Vehicle__c + '_' + claim.Master_Product_Part__c;
                if (existingClaimKeys.contains(compositeKey) || incomingBatchKeys.contains(compositeKey)) {
                    claim.addError('An active claim already exists for this vehicle and part combination.');
                    continue;
                }
                incomingBatchKeys.add(compositeKey);
            }
        }
    }

    public static void applyBusinessRules(
        List<Warranty_Claim__c> claims,
        Map<Id, Warranty_Claim__c> oldMap
    ) {
        Decimal preAuthLimit = getPreAuthThreshold();
        Set<Id> partIds = new Set<Id>();
        for (Warranty_Claim__c claim : claims) {
            if (claim.Master_Product_Part__c != null) {
                partIds.add(claim.Master_Product_Part__c);
            }
        }

        Map<Id, Master_Product_Part__c> partsById = new Map<Id, Master_Product_Part__c>();
        if (!partIds.isEmpty()) {
            partsById = new Map<Id, Master_Product_Part__c>([
                SELECT Id, Is_Return_Required__c
                FROM Master_Product_Part__c
                WHERE Id IN :partIds
            ]);
        }

        for (Warranty_Claim__c claim : claims) {
            Boolean isInsert = oldMap == null;
            Warranty_Claim__c oldClaim = isInsert ? null : oldMap.get(claim.Id);
            Boolean amountChanged = isInsert ||
                (oldClaim != null && claim.Claimed_Amount__c != oldClaim.Claimed_Amount__c);

            if (amountChanged && claim.Claimed_Amount__c != null) {
                if (claim.Claimed_Amount__c > preAuthLimit) {
                    if (claim.Pre_Auth_Status__c != 'Approved') {
                        claim.Pre_Auth_Status__c = 'Pending';
                    }
                } else {
                    claim.Pre_Auth_Status__c = 'Not Required';
                }
            }

            Master_Product_Part__c part = partsById.get(claim.Master_Product_Part__c);
            claim.Return_Shipment_Qty__c = part != null && part.Is_Return_Required__c ? 1 : 0;
        }
    }

    private static Decimal getPreAuthThreshold() {
        Decimal defaultThreshold = 50000;
        Org_Integration_Config__mdt config = Org_Integration_Config__mdt.getInstance('GWCS_Default_Config');
        if (config != null && config.Pre_Auth_Threshold__c != null) {
            return config.Pre_Auth_Threshold__c;
        }
        return defaultThreshold;
    }
}