public class OpportunityTriggerHelper {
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
}