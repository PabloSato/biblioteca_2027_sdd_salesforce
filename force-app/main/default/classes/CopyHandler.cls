public with sharing class CopyHandler {
  // Recalculates Is_Owned__c on the books of the editions a copy enters or
  // leaves. Insert: oldRecords is null. Delete: newRecords is null.
  public static void recalculateBookOwnership(
    List<Copy__c> newRecords,
    List<Copy__c> oldRecords
  ) {
    Set<Id> editionIds = new Set<Id>();
    if (oldRecords == null) {
      for (Copy__c copy : newRecords) {
        editionIds.add(copy.Edition__c);
      }
    } else if (newRecords == null) {
      for (Copy__c copy : oldRecords) {
        editionIds.add(copy.Edition__c);
      }
    } else {
      for (Integer i = 0; i < newRecords.size(); i++) {
        if (newRecords[i].Edition__c != oldRecords[i].Edition__c) {
          editionIds.add(oldRecords[i].Edition__c);
          editionIds.add(newRecords[i].Edition__c);
        }
      }
    }
    if (editionIds.isEmpty()) {
      return;
    }
    BookOwnership.recalculate(BookOwnership.booksOfEditions(editionIds));
  }

  // An edition left without copies (its last copy deleted or moved to another
  // edition) is deleted, once, also in bulk.
  public static void deleteEditionsLeftWithoutCopies(
    List<Copy__c> oldCopies,
    Map<Id, Copy__c> newMap
  ) {
    Set<Id> editionIds = new Set<Id>();
    for (Copy__c oldCopy : oldCopies) {
      Boolean isDelete = newMap == null;
      if (isDelete || newMap.get(oldCopy.Id).Edition__c != oldCopy.Edition__c) {
        editionIds.add(oldCopy.Edition__c);
      }
    }
    if (editionIds.isEmpty()) {
      return;
    }
    List<Edition__c> emptied = [
      SELECT Id
      FROM Edition__c
      WHERE Id IN :editionIds AND Id NOT IN (SELECT Edition__c FROM Copy__c)
      WITH USER_MODE
    ];
    if (!emptied.isEmpty()) {
      delete as user emptied;
    }
  }
}
