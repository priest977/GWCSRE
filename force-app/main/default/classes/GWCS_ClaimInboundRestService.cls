@RestResource(urlMapping='/gwcs/v1/claims/*')
global with sharing class GWCS_ClaimInboundRestService {

    // Incoming JSON Request Wrapper
    global class InboundDispatchRequest {
        public String claimNumber;
        public String dispatchStatus;
        public String trackingNumber;
    }

    // Outgoing JSON Response Wrapper
    global class InboundDispatchResponse {
        public Boolean isSuccess;
        public String message;
        public String salesforceRecordId;
    }

    @HttpPatch
    global static InboundDispatchResponse updateClaimDispatchDetails() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        InboundDispatchResponse responseWrapper = new InboundDispatchResponse();

        try {
            // 1. Read & Deserialize JSON Body from External ERP
            String requestBody = req.requestBody != null ? req.requestBody.toString() : '';
            if (String.isBlank(requestBody)) {
                res.statusCode = 400; // Bad Request
                responseWrapper.isSuccess = false;
                responseWrapper.message = 'Request body cannot be empty.';
                return responseWrapper;
            }

            InboundDispatchRequest payload = (InboundDispatchRequest) JSON.deserialize(
                requestBody, InboundDispatchRequest.class
            );

            // 2. Validate Required Fields
            if (String.isBlank(payload.claimNumber) || String.isBlank(payload.trackingNumber)) {
                res.statusCode = 400; // Bad Request
                responseWrapper.isSuccess = false;
                responseWrapper.message = 'Both claimNumber and trackingNumber are required.';
                return responseWrapper;
            }

            // 3. Find Matching Claim in Salesforce
            List<Warranty_Claim__c> matchingClaims = [
                SELECT Id, Name, ERP_Sync_Status__c, Tracking_Number__c
                FROM Warranty_Claim__c
                WHERE Name = :payload.claimNumber
                LIMIT 1
            ];

            if (matchingClaims.isEmpty()) {
                res.statusCode = 404; // Not Found
                responseWrapper.isSuccess = false;
                responseWrapper.message = 'No Warranty Claim found with number: ' + payload.claimNumber;
                return responseWrapper;
            }

            // 4. Update Claim Record with ERP Dispatch Data
            Warranty_Claim__c claimToUpdate = matchingClaims[0];
            claimToUpdate.Tracking_Number__c = payload.trackingNumber;
            if (String.isNotBlank(payload.dispatchStatus)) {
                claimToUpdate.ERP_Sync_Status__c = payload.dispatchStatus;
            }
            update claimToUpdate;

            // 5. Return 200 OK Success Response
            res.statusCode = 200;
            responseWrapper.isSuccess = true;
            responseWrapper.message = 'Claim dispatch details updated successfully.';
            responseWrapper.salesforceRecordId = claimToUpdate.Id;
            return responseWrapper;

        } catch (Exception ex) {
            res.statusCode = 500; // Internal Server Error
            responseWrapper.isSuccess = false;
            responseWrapper.message = 'Error processing inbound request: ' + ex.getMessage();
            return responseWrapper;
        }
    }
}