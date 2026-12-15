public class AccountTriggerHelper {
	/*
    public static void apexTrigger64(List<Account> newList) {
		Map<Id, Id> accIdToSecondaryOwnerIdMap = new Map<Id, Id>();
		List<AccountShare> accShareList = new List<AccountShare>();

		for(Account acc : newList) {
			if(acc.Secondary_Owner__c != null) {
				accShareList.add(createShareRead(acc.Id, acc.Secondary_Owner__c));
			}
		}

		if(!accShareList.isEmpty()) {
			Database.SaveResult[] srList = Database.insert(accShareList, true);

			for(Database.SaveResult sr : srList) {
				if(!sr.isSuccess()) {
					Database.Error err = sr.getErrors()[0];
				}
			}
		}
	}
    
    public static void apexTrigger64(List<Account> newList, Map<Id, Account> oldMap) {
		List<AccountShare> accShareList = new List<AccountShare>();
        	Set<Id> accIds = new Set<Id>();
        
		for(Account acc : newList) {
			if(oldMap != null && acc.Secondary_Owner__c != oldMap.get(acc.Id).Secondary_Owner__c) {
				accIds.add(acc.Id);
			}
		}

		List<AccountShare> accSharesToDelete = [SELECT Id, AccountId FROM AccountShare WHERE AccountId IN :accIds];

		if(!accSharesToDelete.isEmpty()) {
			Database.DeleteResult[] delList = Database.delete(accSharesToDelete, true);
			for(Database.DeleteResult dr : delList) {
				if(!dr.isSuccess()) {
                    Database.Error err = dr.getErrors()[0];
				}
			}

			for(Account acc : newList) {
				if(oldMap != null && acc.Secondary_Owner__c != oldMap.get(acc.Id).Secondary_Owner__c) {
					accShareList.add(createShareRead(acc.Id, acc.Secondary_Owner__c));
				}
			}

			if(!accShareList.isEmpty()) {
				Database.SaveResult[] srList = Database.insert(accShareList, true);

				for(Database.SaveResult sr : srList) {
					if(!sr.isSuccess()) {
						Database.Error err = sr.getErrors()[0];
					}
				}
			}
		}
	}
    
    private static AccountShare createShareRead(Id accRecordId, Id secondaryOwnerId) {
		AccountShare accShare = new AccountShare();
		accShare.AccountId = accRecordId;
		accShare.UserOrGroupId = secondaryOwnerId;
		accShare.AccountAccessLevel = 'Read';
		accShare.RowCause = Schema.AccountShare.RowCause.Manual;
        	return accShare;
	}
	*/



	
	// above code has some missing or incorrect edge cases
	// final code shared by ChatGPT after all modifications
	public static void apexTrigger64(List<Account> newList, Map<Id, Account> oldMap) {
		List<AccountShare> accSharesToInsert = new List<AccountShare>();
		List<AccountShare> accSharesToDelete = new List<AccountShare>();

		// Account ID -> Previous Secondary Owner ID
		Map<Id, Id> updatedAccIdToOldSecOwnerIdMap = new Map<Id, Id>();

		// Account ID -> New Secondary Owner ID
		Map<Id, Id> updatedAccIdToNewSecOwnerIdMap = new Map<Id, Id>();

		if (oldMap == null) {
			for (Account acc : newList) {
				if (acc.Secondary_Owner__c != null) {
					accSharesToInsert.add(createAccountShare(acc.Id, acc.Secondary_Owner__c));
				}
			}
		}
		else {
			for (Account acc : newList) {
				Id oldSecondaryOwnerId = oldMap.get(acc.Id).Secondary_Owner__c;
				Id newSecondaryOwnerId = acc.Secondary_Owner__c;

				// No change in Secondary Owner
				if (oldSecondaryOwnerId == newSecondaryOwnerId) {
					continue;
				}

				// Store previous Secondary Owner
				if (oldSecondaryOwnerId != null) {
					updatedAccIdToOldSecOwnerIdMap.put(acc.Id, oldSecondaryOwnerId);
				}

				// Store new Secondary Owner
				if (newSecondaryOwnerId != null) {
					updatedAccIdToNewSecOwnerIdMap.put(acc.Id, newSecondaryOwnerId);
				}
			}

			// Find previous Secondary Owner sharing records
			if (!updatedAccIdToOldSecOwnerIdMap.isEmpty()) {
				Set<Id> accountIds = updatedAccIdToOldSecOwnerIdMap.keySet();
				Set<Id> oldUserIds = new Set<Id>(updatedAccIdToOldSecOwnerIdMap.values());

				for (AccountShare share : [SELECT Id, AccountId, UserOrGroupId FROM AccountShare 
											WHERE AccountId IN :accountIds AND UserOrGroupId IN :oldUserIds AND RowCause = 'Manual']) {
					// Match exact Account and Secondary Owner
					if (updatedAccIdToOldSecOwnerIdMap.get(share.AccountId) == share.UserOrGroupId) {
						accSharesToDelete.add(share);
					}
				}
			}

			// Delete previous Secondary Owner sharing records
			if (!accSharesToDelete.isEmpty()) {
				Database.DeleteResult[] deleteResults = Database.delete(accSharesToDelete, false);
				for (Database.DeleteResult result : deleteResults) {
					if (!result.isSuccess()) {
						for (Database.Error err : result.getErrors()) {
							System.debug('Share deletion failed: ' + err.getMessage());
						}
					}
				}
			}

			// Prepare new Secondary Owner sharing records
			for (Id accId : updatedAccIdToNewSecOwnerIdMap.keySet()) {
				accSharesToInsert.add(createAccountShare(accId, updatedAccIdToNewSecOwnerIdMap.get(accId)));
			}
		}

		// Insert new sharing records
		if (!accSharesToInsert.isEmpty()) {
			Database.SaveResult[] insertResults = Database.insert(accSharesToInsert, false);
			for (Database.SaveResult result : insertResults) {
				if (!result.isSuccess()) {
					for (Database.Error err : result.getErrors()) {
						System.debug('Share insertion failed: ' + err.getMessage());
					}
				}
			}
		}
	}

	private static AccountShare createAccountShare(Id accountId, Id userId) {
		AccountShare accShareObj = new AccountShare();
		accShareObj.AccountId = accountId;
		accShareObj.UserOrGroupId = userId;
		accShareObj.AccessLevel = 'Read';
		accShareObj.RowCause = Schema.AccountShare.RowCause.Manual;
		return accShareObj;
	}
}