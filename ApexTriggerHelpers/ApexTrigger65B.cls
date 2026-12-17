public class OpportunityTriggerHelper {
    /*
    public static void apexTrigger65B(List<Opportunity> newList, Map<Id, Opportunity> oldMap) {
		Map<Id, Id> oppIdToOwnerIdMap = new Map<Id, Id>();
		Map<Id, Id> ownerIdToManagerIdMap = new Map<Id, Id>();
        List<Deal_Review__Share> shareRecordsToInsert = new List<Deal_Review__Share>();

        if(oldMap != null) {
			for(Opportunity opp : newList) {
				if(opp.StageName == 'Closed Won' && oldMap.get(opp.Id).StageName != opp.StageName) {
					oppIdToOwnerIdMap.put(opp.Id, opp.OwnerId);
				}
			}
		}

        if(oppIdToOwnerIdMap.isEmpty()) return;

		for(User usr : [Select Id, ManagerId from User where Id IN :oppIdToOwnerIdMap.values()]) {
			ownerIdToManagerIdMap.put(usr.Id, usr.ManagerId);
		}

		for(Deal_Review__c dr : [Select Id, OpportunityId from Deal_Review__c where OpportunityId IN :oppIdToOwnerIdMap.keySet()]) {
			shareRecordsToInsert.add(createDealReviewShare(dr.Id, ownerIdToManagerIdMap.get(oppIdToOwnerIdMap.get(dr.OpportunityId))));
		}

		if(!shareRecordsToInsert.isEmpty()) {
			Database.SaveResult[] srList = Database.insert(shareRecordsToInsert, false);
			for(Database.SaveResult sr : srList) {
				if(!sr.isSuccess()) {
					for(Database.Error err : sr.getErrors()) {
						System.debug(err.getMessage());
					}
				}
			}
		}
	}
	private static Deal_Review__Share createDealReviewShare(Id drId, Id userId) {
		Deal_Review__Share drShare = new Deal_Review__Share();
		drShare.ParentId = drId;
		drShare.UserOrGroupId = userId;
		drShare.AccessLevel = 'Read';
		drShare.RowCause = Schema.Deal_Review__Share.RowCause.Manual;
		return drShare;
	}
    */

    
    // above code is also correct, final code shared by ChatGPT after including an edge case
    public static void apexTrigger65B(List<Opportunity> newList, Map<Id, Opportunity> oldMap) {
        Set<Id> dealReviewIds = new Set<Id>();
        Map<Id, Id> oppIdToOwnerIdMap = new Map<Id, Id>();
        Map<Id, Id> ownerIdToManagerIdMap = new Map<Id, Id>();
        Set<String> existingShareKeys = new Set<String>();
        List<Deal_Review__Share> shareRecordsToInsert = new List<Deal_Review__Share>();

        if (oldMap != null) {
            // Step 1: Identify Opportunities moving to Closed Won
            for (Opportunity opp : newList) {
                if (opp.StageName == 'Closed Won' && oldMap.get(opp.Id).StageName != 'Closed Won') {
                    oppIdToOwnerIdMap.put(opp.Id, opp.OwnerId);
                }
            }
        }

        if (oppIdToOwnerIdMap.isEmpty()) return;

        // Step 2: Get Opportunity owners and their managers
        for (User usr : [SELECT Id, ManagerId FROM User WHERE Id IN :oppIdToOwnerIdMap.values()]) {
            ownerIdToManagerIdMap.put(usr.Id, usr.ManagerId);
        }

        // Step 3: Get related Deal Reviews
        for (Deal_Review__c dr : [SELECT Id, OpportunityId FROM Deal_Review__c WHERE OpportunityId IN :oppIdToOwnerIdMap.keySet()]) {
            dealReviewIds.add(dr.Id);
        }

        if (dealReviewIds.isEmpty()) return;

        // Step 4: Get existing Manual share records
        for (Deal_Review__Share drShare : [SELECT ParentId, UserOrGroupId FROM Deal_Review__Share
                                            WHERE ParentId IN :dealReviewIds AND UserOrGroupId IN :ownerIdToManagerIdMap.values() 
                                            AND RowCause = 'Manual']) {
            existingShareKeys.add(String.valueOf(drShare.ParentId) + '-' + String.valueOf(drShare.UserOrGroupId));
        }

        // Step 5: Prepare new share records
        for (Deal_Review__c dr : [SELECT Id, OpportunityId FROM Deal_Review__c WHERE Id IN :dealReviewIds]) {
            Id managerId = ownerIdToManagerIdMap.get(oppIdToOwnerIdMap.get(dr.OpportunityId));
            String shareKey = String.valueOf(dr.Id) + '-' + String.valueOf(managerId);
            
            if (!existingShareKeys.contains(shareKey)) {
                shareRecordsToInsert.add(createDealReviewShare(dr.Id, managerId));

                // Avoid duplicate candidates in the same execution
                existingShareKeys.add(shareKey);
            }
        }

        // Step 6: Insert share records
        if (!shareRecordsToInsert.isEmpty()) {
            Database.SaveResult[] srList = Database.insert(shareRecordsToInsert, false);
            
            for (Database.SaveResult sr : srList) {
                if (!sr.isSuccess()) {
                    for (Database.Error err : sr.getErrors()) {
                        System.debug(err.getMessage());
                    }
                }
            }
        }
    }
    private static Deal_Review__Share createDealReviewShare(Id drId, Id userId) {
        Deal_Review__Share drShare = new Deal_Review__Share();
        drShare.ParentId = drId;
        drShare.UserOrGroupId = userId;
        drShare.AccessLevel = 'Read';
        drShare.RowCause = Schema.Deal_Review__Share.RowCause.Manual;
        return drShare;
    }
}