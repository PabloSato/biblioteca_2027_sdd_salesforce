public with sharing class BookListItemHandler {
  private static final String BOOK_DUPLICATE_MESSAGE = 'Este libro ya está en esta lista.';
  private static final String PHASE_OTHER_LIST_MESSAGE = 'La fase tiene que ser de esta lista.';
  private static final String LANE_OTHER_LIST_MESSAGE = 'El carril tiene que ser de esta lista.';
  private static final String LINKED_MESSAGE = 'No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus diálogos.';

  /**
   * @description Fills Unique_Key__c (list Id|book Id) on every record, rejects a
   * book that is already in the same list (in the batch or in the database) and
   * rejects a phase or lane that belongs to another list.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceRules(
    List<Book_List_Item__c> newRecords,
    Map<Id, Book_List_Item__c> oldMap
  ) {
    enforceOneBookPerList(newRecords, oldMap);
    enforcePhaseAndLaneOfSameList(newRecords);
  }

  /**
   * @description Blocks deleting list items that are in at least one link, on either
   * side, with one record-level error per item.
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void blockDeleteWithLinks(List<Book_List_Item__c> oldRecords) {
    LocationHandler.blockDeleteWithChildren(
      oldRecords,
      Book_List_Item_Link__c.SObjectType,
      Book_List_Item_Link__c.Item_A__c,
      LINKED_MESSAGE
    );
    List<Book_List_Item__c> withoutError = new List<Book_List_Item__c>();
    for (Book_List_Item__c record : oldRecords) {
      if (!record.hasErrors()) {
        withoutError.add(record);
      }
    }
    LocationHandler.blockDeleteWithChildren(
      withoutError,
      Book_List_Item_Link__c.SObjectType,
      Book_List_Item_Link__c.Item_B__c,
      LINKED_MESSAGE
    );
  }

  private static void enforceOneBookPerList(
    List<Book_List_Item__c> newRecords,
    Map<Id, Book_List_Item__c> oldMap
  ) {
    Set<String> keys = new Set<String>();
    Set<Id> checkedIds = new Set<Id>();
    List<Book_List_Item__c> winners = new List<Book_List_Item__c>();
    for (Book_List_Item__c record : newRecords) {
      record.Unique_Key__c = (record.Book_List__c != null &&
        record.Book__c != null)
        ? String.valueOf(record.Book_List__c) +
          '|' +
          String.valueOf(record.Book__c)
        : null;
      if (record.Unique_Key__c == null || !isChecked(record, oldMap)) {
        continue;
      }
      if (!keys.add(record.Unique_Key__c)) {
        record.Book__c.addError(BOOK_DUPLICATE_MESSAGE);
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
    for (Book_List_Item__c row : [
      SELECT Unique_Key__c
      FROM Book_List_Item__c
      WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      existingKeys.add(row.Unique_Key__c);
    }
    for (Book_List_Item__c record : winners) {
      if (existingKeys.contains(record.Unique_Key__c)) {
        record.Book__c.addError(BOOK_DUPLICATE_MESSAGE);
      }
    }
  }

  private static void enforcePhaseAndLaneOfSameList(
    List<Book_List_Item__c> newRecords
  ) {
    Set<Id> phaseIds = new Set<Id>();
    Set<Id> laneIds = new Set<Id>();
    for (Book_List_Item__c record : newRecords) {
      if (record.Phase__c != null) {
        phaseIds.add(record.Phase__c);
      }
      if (record.Lane__c != null) {
        laneIds.add(record.Lane__c);
      }
    }

    Map<Id, Id> listByPhase = new Map<Id, Id>();
    if (!phaseIds.isEmpty()) {
      for (Book_List_Phase__c phase : [
        SELECT Id, Book_List__c
        FROM Book_List_Phase__c
        WHERE Id IN :phaseIds
        WITH USER_MODE
      ]) {
        listByPhase.put(phase.Id, phase.Book_List__c);
      }
    }
    Map<Id, Id> listByLane = new Map<Id, Id>();
    if (!laneIds.isEmpty()) {
      for (Book_List_Lane__c lane : [
        SELECT Id, Book_List__c
        FROM Book_List_Lane__c
        WHERE Id IN :laneIds
        WITH USER_MODE
      ]) {
        listByLane.put(lane.Id, lane.Book_List__c);
      }
    }

    for (Book_List_Item__c record : newRecords) {
      if (
        record.Phase__c != null &&
        listByPhase.get(record.Phase__c) != record.Book_List__c
      ) {
        record.Phase__c.addError(PHASE_OTHER_LIST_MESSAGE);
      }
      if (
        record.Lane__c != null &&
        listByLane.get(record.Lane__c) != record.Book_List__c
      ) {
        record.Lane__c.addError(LANE_OTHER_LIST_MESSAGE);
      }
    }
  }

  private static Boolean isChecked(
    Book_List_Item__c record,
    Map<Id, Book_List_Item__c> oldMap
  ) {
    return oldMap == null ||
      !record.Unique_Key__c.equals(oldMap.get(record.Id).Unique_Key__c);
  }
}
