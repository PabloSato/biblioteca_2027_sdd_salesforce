/**
 * Shared logic for the numbered children of a book list (phases, items, threads): the
 * number must be an integer greater than 0, unique inside its parent, and a
 * system-maintained key (parent Id + '|' + number) backs the uniqueness.
 */
public inherited sharing class BookListNumbering {
  /**
   * @description Validates the number, recomputes the key on every record and rejects
   * numbers already used by a sibling under the same parent, in the batch (first one wins)
   * or in the database. An invalid number is never checked as repeated.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   * @param parentField Field that scopes the uniqueness, e.g. Book_List_Phase__c.Book_List__c.
   * @param numberField The number, e.g. Book_List_Phase__c.Order__c.
   * @param keyField The key it maintains, e.g. Book_List_Phase__c.Order_Key__c.
   * @param invalidMessage Error on numberField when the number is 0, negative or has decimals.
   * @param duplicateMessage Error on numberField when another record of the same parent has it.
   */
  public static void enforceUniquePositiveInteger(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap,
    Schema.SObjectField parentField,
    Schema.SObjectField numberField,
    Schema.SObjectField keyField,
    String invalidMessage,
    String duplicateMessage
  ) {
    if (newRecords == null || newRecords.isEmpty()) {
      return;
    }
    Map<String, SObject> winnersByKey = new Map<String, SObject>();
    for (SObject record : newRecords) {
      String key = computeKey(record, parentField, numberField, invalidMessage);
      record.put(keyField, key);
      if (key == null || !isChecked(record, oldMap, keyField, key)) {
        continue;
      }
      if (winnersByKey.containsKey(key)) {
        record.addError(numberField, duplicateMessage);
      } else {
        winnersByKey.put(key, record);
      }
    }
    rejectDatabaseDuplicates(
      newRecords.getSObjectType(),
      winnersByKey,
      numberField,
      keyField,
      duplicateMessage
    );
  }

  private static String computeKey(
    SObject record,
    Schema.SObjectField parentField,
    Schema.SObjectField numberField,
    String invalidMessage
  ) {
    Decimal n = (Decimal) record.get(numberField);
    if (n != null && (n <= 0 || n != n.round(System.RoundingMode.FLOOR))) {
      record.addError(numberField, invalidMessage);
      return null;
    }
    Id parentId = (Id) record.get(parentField);
    if (n == null || parentId == null) {
      return null;
    }
    return String.valueOf(parentId) + '|' + String.valueOf(n.longValue());
  }

  private static Boolean isChecked(
    SObject record,
    Map<Id, SObject> oldMap,
    Schema.SObjectField keyField,
    String key
  ) {
    if (oldMap == null) {
      return true;
    }
    SObject old = oldMap.get(record.Id);
    return old == null || !key.equals((String) old.get(keyField));
  }

  private static void rejectDatabaseDuplicates(
    Schema.SObjectType objectType,
    Map<String, SObject> winnersByKey,
    Schema.SObjectField numberField,
    Schema.SObjectField keyField,
    String duplicateMessage
  ) {
    if (winnersByKey.isEmpty()) {
      return;
    }
    Set<Id> checkedIds = new Set<Id>();
    for (SObject record : winnersByKey.values()) {
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    Set<String> keys = winnersByKey.keySet();
    String keyName = String.escapeSingleQuotes(
      keyField.getDescribe().getName()
    );
    String query =
      'SELECT ' +
      keyName +
      ' FROM ' +
      String.escapeSingleQuotes(objectType.getDescribe().getName()) +
      ' WHERE ' +
      keyName +
      ' IN :keys AND Id NOT IN :checkedIds';
    for (
      SObject candidate : Database.queryWithBinds(
        query,
        new Map<String, Object>{ 'keys' => keys, 'checkedIds' => checkedIds },
        AccessLevel.USER_MODE
      )
    ) {
      SObject match = winnersByKey.get((String) candidate.get(keyField));
      if (match != null) {
        match.addError(numberField, duplicateMessage);
      }
    }
  }
}
