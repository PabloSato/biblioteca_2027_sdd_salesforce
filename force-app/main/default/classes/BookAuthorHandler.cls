public with sharing class BookAuthorHandler {
  private static final String DUPLICATE_MESSAGE = 'Este autor ya está en este libro.';

  /**
   * @description Rejects a Libro-Autor whose book and author are already linked
   * by another record, in the same batch or in the database.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceOneLinkPerAuthorAndBook(
    List<Book_Author__c> newRecords,
    Map<Id, Book_Author__c> oldMap
  ) {
    for (Book_Author__c record : newRecords) {
      record.Unique_Key__c = (record.Book__c == null ||
        record.Author__c == null)
        ? null
        : pairKey(record);
    }

    List<Book_Author__c> checked = new List<Book_Author__c>();
    for (Book_Author__c record : newRecords) {
      if (record.Book__c == null || record.Author__c == null) {
        continue;
      }
      if (
        oldMap == null ||
        !oldMap.containsKey(record.Id) ||
        record.Author__c != oldMap.get(record.Id).Author__c
      ) {
        checked.add(record);
      }
    }
    if (checked.isEmpty()) {
      return;
    }

    Set<String> seenKeys = new Set<String>();
    List<Book_Author__c> firstInBatch = new List<Book_Author__c>();
    Set<Id> bookIds = new Set<Id>();
    Set<Id> authorIds = new Set<Id>();
    Set<Id> checkedIds = new Set<Id>();
    for (Book_Author__c record : checked) {
      String key = pairKey(record);
      if (!seenKeys.add(key)) {
        record.Author__c.addError(DUPLICATE_MESSAGE);
        continue;
      }
      firstInBatch.add(record);
      bookIds.add(record.Book__c);
      authorIds.add(record.Author__c);
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }

    Set<String> existingKeys = new Set<String>();
    for (Book_Author__c row : [
      SELECT Book__c, Author__c
      FROM Book_Author__c
      WHERE
        Book__c IN :bookIds
        AND Author__c IN :authorIds
        AND Id NOT IN :checkedIds
      WITH USER_MODE
      LIMIT 50000
    ]) {
      existingKeys.add(pairKey(row));
    }
    for (Book_Author__c record : firstInBatch) {
      if (existingKeys.contains(pairKey(record))) {
        record.Author__c.addError(DUPLICATE_MESSAGE);
      }
    }
  }

  private static String pairKey(Book_Author__c record) {
    return String.valueOf(record.Book__c) +
      '|' +
      String.valueOf(record.Author__c);
  }
}
