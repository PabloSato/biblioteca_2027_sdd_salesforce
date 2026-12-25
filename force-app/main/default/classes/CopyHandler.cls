public with sharing class CopyHandler {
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
