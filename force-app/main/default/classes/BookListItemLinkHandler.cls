public with sharing class BookListItemLinkHandler {
  private static final String MISSING_A_MESSAGE = 'Indica el libro A.';
  private static final String MISSING_B_MESSAGE = 'Indica el libro B.';
  private static final String A_OTHER_LIST_MESSAGE = 'El libro A tiene que ser de esta lista.';
  private static final String B_OTHER_LIST_MESSAGE = 'El libro B tiene que ser de esta lista.';
  private static final String SAME_ITEM_MESSAGE = 'Un libro no puede dialogar consigo mismo.';
  private static final String PAIR_REPEATED_MESSAGE = 'Estos dos libros ya dialogan en esta lista.';

  /**
   * @description Fills Unique_Key__c (the two item Ids, the smaller first, joined by a
   * pipe, so A|B and B|A coincide), requires both items, requires them to belong to the
   * link's list, rejects a link of an item with itself and rejects a pair already
   * recorded in any order (in the batch, first one wins, or in the database).
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceRules(
    List<Book_List_Item_Link__c> newRecords,
    Map<Id, Book_List_Item_Link__c> oldMap
  ) {
    Set<Id> itemIds = new Set<Id>();
    for (Book_List_Item_Link__c record : newRecords) {
      record.Unique_Key__c = buildKey(record.Item_A__c, record.Item_B__c);
      if (record.Item_A__c == null) {
        record.Item_A__c.addError(MISSING_A_MESSAGE);
      } else {
        itemIds.add(record.Item_A__c);
      }
      if (record.Item_B__c == null) {
        record.Item_B__c.addError(MISSING_B_MESSAGE);
      } else {
        itemIds.add(record.Item_B__c);
      }
    }

    Map<Id, Id> listByItem = new Map<Id, Id>();
    if (!itemIds.isEmpty()) {
      for (Book_List_Item__c item : [
        SELECT Id, Book_List__c
        FROM Book_List_Item__c
        WHERE Id IN :itemIds
        WITH USER_MODE
      ]) {
        listByItem.put(item.Id, item.Book_List__c);
      }
    }

    List<Book_List_Item_Link__c> pairCandidates = new List<Book_List_Item_Link__c>();
    for (Book_List_Item_Link__c record : newRecords) {
      Boolean aOk = isOfList(record.Item_A__c, record, listByItem);
      Boolean bOk = isOfList(record.Item_B__c, record, listByItem);
      if (record.Item_A__c != null && !aOk) {
        record.Item_A__c.addError(A_OTHER_LIST_MESSAGE);
      }
      if (record.Item_B__c != null && !bOk) {
        record.Item_B__c.addError(B_OTHER_LIST_MESSAGE);
      }
      if (!aOk || !bOk) {
        continue;
      }
      if (record.Item_A__c == record.Item_B__c) {
        record.Item_B__c.addError(SAME_ITEM_MESSAGE);
      } else if (isChecked(record, oldMap)) {
        pairCandidates.add(record);
      }
    }
    rejectRepeatedPairs(pairCandidates);
  }

  private static void rejectRepeatedPairs(
    List<Book_List_Item_Link__c> candidates
  ) {
    Set<String> keys = new Set<String>();
    Set<Id> checkedIds = new Set<Id>();
    List<Book_List_Item_Link__c> winners = new List<Book_List_Item_Link__c>();
    for (Book_List_Item_Link__c record : candidates) {
      if (!keys.add(record.Unique_Key__c)) {
        record.Item_B__c.addError(PAIR_REPEATED_MESSAGE);
        continue;
      }
      winners.add(record);
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    if (winners.isEmpty()) {
      return;
    }

    Set<String> existingKeys = new Set<String>();
    for (Book_List_Item_Link__c row : [
      SELECT Unique_Key__c
      FROM Book_List_Item_Link__c
      WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      existingKeys.add(row.Unique_Key__c);
    }
    for (Book_List_Item_Link__c record : winners) {
      if (existingKeys.contains(record.Unique_Key__c)) {
        record.Item_B__c.addError(PAIR_REPEATED_MESSAGE);
      }
    }
  }

  private static String buildKey(Id itemA, Id itemB) {
    if (itemA == null || itemB == null) {
      return null;
    }
    String first = String.valueOf(itemA);
    String second = String.valueOf(itemB);
    return first.compareTo(second) <= 0
      ? first + '|' + second
      : second + '|' + first;
  }

  private static Boolean isOfList(
    Id itemId,
    Book_List_Item_Link__c record,
    Map<Id, Id> listByItem
  ) {
    return itemId != null &&
      listByItem.containsKey(itemId) &&
      listByItem.get(itemId) == record.Book_List__c;
  }

  private static Boolean isChecked(
    Book_List_Item_Link__c record,
    Map<Id, Book_List_Item_Link__c> oldMap
  ) {
    return oldMap == null ||
      !record.Unique_Key__c.equals(oldMap.get(record.Id).Unique_Key__c);
  }
}
