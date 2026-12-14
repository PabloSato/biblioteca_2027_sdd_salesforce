public with sharing class BookListThreadItemHandler {
  private static final String OTHER_LIST_MESSAGE = 'El libro tiene que ser de la misma lista que el hilo.';
  private static final String DUPLICATE_MESSAGE = 'Este libro ya está en este hilo.';

  /**
   * @description Fills Unique_Key__c (thread Id|item Id) on every record, rejects
   * a thread item whose item belongs to another list than the thread, and rejects
   * an item repeated in the same thread, in the same batch or in the database.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceRules(
    List<Book_List_Thread_Item__c> newRecords,
    Map<Id, Book_List_Thread_Item__c> oldMap
  ) {
    Set<Id> threadIds = new Set<Id>();
    Set<Id> itemIds = new Set<Id>();
    for (Book_List_Thread_Item__c record : newRecords) {
      record.Unique_Key__c = (record.Thread__c != null &&
        record.Item__c != null)
        ? String.valueOf(record.Thread__c) +
          '|' +
          String.valueOf(record.Item__c)
        : null;
      if (record.Thread__c != null) {
        threadIds.add(record.Thread__c);
      }
      if (record.Item__c != null) {
        itemIds.add(record.Item__c);
      }
    }

    Map<Id, Id> listByThread = new Map<Id, Id>();
    if (!threadIds.isEmpty()) {
      for (Book_List_Thread__c thread : [
        SELECT Id, Book_List__c
        FROM Book_List_Thread__c
        WHERE Id IN :threadIds
        WITH USER_MODE
      ]) {
        listByThread.put(thread.Id, thread.Book_List__c);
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

    Set<String> keys = new Set<String>();
    Set<Id> checkedIds = new Set<Id>();
    List<Book_List_Thread_Item__c> winners = new List<Book_List_Thread_Item__c>();
    for (Book_List_Thread_Item__c record : newRecords) {
      if (isOtherList(record, listByThread, listByItem)) {
        record.Item__c.addError(OTHER_LIST_MESSAGE);
        continue;
      }
      if (record.Unique_Key__c == null || !isChecked(record, oldMap)) {
        continue;
      }
      if (!keys.add(record.Unique_Key__c)) {
        record.Item__c.addError(DUPLICATE_MESSAGE);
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
    for (Book_List_Thread_Item__c row : [
      SELECT Unique_Key__c
      FROM Book_List_Thread_Item__c
      WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      existingKeys.add(row.Unique_Key__c);
    }
    for (Book_List_Thread_Item__c record : winners) {
      if (existingKeys.contains(record.Unique_Key__c)) {
        record.Item__c.addError(DUPLICATE_MESSAGE);
      }
    }
  }

  private static Boolean isOtherList(
    Book_List_Thread_Item__c record,
    Map<Id, Id> listByThread,
    Map<Id, Id> listByItem
  ) {
    return listByThread.containsKey(record.Thread__c) &&
      listByItem.containsKey(record.Item__c) &&
      listByThread.get(record.Thread__c) != listByItem.get(record.Item__c);
  }

  private static Boolean isChecked(
    Book_List_Thread_Item__c record,
    Map<Id, Book_List_Thread_Item__c> oldMap
  ) {
    return oldMap == null ||
      !record.Unique_Key__c.equals(oldMap.get(record.Id).Unique_Key__c);
  }
}
