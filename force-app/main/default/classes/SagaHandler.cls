public with sharing class SagaHandler {
  // A universe left without content (its last saga deleted, or moved to another
  // universe or left without one) is deleted, once, also in bulk.
  public static void deleteEmptiedUniverses(
    List<Saga__c> oldRecords,
    Map<Id, Saga__c> newMap
  ) {
    Set<Id> universeIds = new Set<Id>();
    for (Saga__c oldSaga : oldRecords) {
      Boolean isDelete = newMap == null;
      if (
        oldSaga.Universe__c != null &&
        (isDelete || newMap.get(oldSaga.Id).Universe__c != oldSaga.Universe__c)
      ) {
        universeIds.add(oldSaga.Universe__c);
      }
    }
    UniverseHandler.deleteIfEmpty(universeIds);
  }
}
