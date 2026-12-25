public with sharing class UniverseHandler {
  // A universe left without content (no saga and no book with it as own universe) is
  // deleted, once, also in bulk. Universes that no longer exist or are not empty are
  // left alone.
  public static void deleteIfEmpty(Set<Id> universeIds) {
    universeIds.remove(null);
    if (universeIds.isEmpty()) {
      return;
    }
    List<Universe__c> emptied = [
      SELECT Id
      FROM Universe__c
      WHERE
        Id IN :universeIds
        AND Id NOT IN (
          SELECT Universe__c
          FROM Saga__c
          WHERE Universe__c != NULL
        )
        AND Id NOT IN (
          SELECT Universe__c
          FROM Book__c
          WHERE Universe__c != NULL
        )
      WITH USER_MODE
    ];
    if (!emptied.isEmpty()) {
      delete as user emptied;
    }
  }
}
