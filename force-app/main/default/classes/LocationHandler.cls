/**
 * Shared logic for the children whose name is unique inside their parent (Room, Bookcase,
 * Shelf, Book_List_Phase, Book_List_Lane, Book_List_Thread): required Name stored in title
 * case, system-maintained Normalized_Name__c and Unique_Key__c (parent Id + '|' +
 * normalized name), Name unique inside its parent by that normalized value, and the delete
 * block for containers that still have children.
 */
public inherited sharing class LocationHandler {
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String NAME_FIELD = 'Name';
  private static final String KEY_FIELD = 'Unique_Key__c';
  private static final String NORMALIZED_FIELD = 'Normalized_Name__c';

  /**
   * @description Stores Name in title case, rejects blank names, recomputes
   * Normalized_Name__c and Unique_Key__c (parent Id + '|' + normalized name) on every
   * insert and update, and rejects names already used by a sibling under the same parent,
   * in the batch (first one wins) or in the database.
   * @param newRecords Trigger.new of a before insert/update trigger.
   * @param oldMap Trigger.oldMap (null on insert).
   * @param parentField Lookup to the parent, e.g. Room__c.House__c.
   * @param duplicateMessage Message shown on Name when the name is duplicated.
   */
  public static void enforceUniqueNameInParent(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap,
    Schema.SObjectField parentField,
    String duplicateMessage
  ) {
    if (newRecords == null || newRecords.isEmpty()) {
      return;
    }
    List<SObject> toCheck = prepareAndSelect(newRecords, oldMap, parentField);
    Map<String, SObject> recordsByKey = rejectBatchDuplicates(
      toCheck,
      duplicateMessage
    );
    rejectDatabaseDuplicates(
      newRecords.getSObjectType(),
      recordsByKey,
      duplicateMessage
    );
  }

  /**
   * @description Rejects the deletion of every record that still has children.
   * @param oldRecords Trigger.old of a before delete trigger.
   * @param childType Object type of the children, e.g. Room__c.SObjectType.
   * @param childParentField Lookup on the child pointing to the parent.
   * @param message Record-level error shown when the record has children.
   */
  public static void blockDeleteWithChildren(
    List<SObject> oldRecords,
    Schema.SObjectType childType,
    Schema.SObjectField childParentField,
    String message
  ) {
    if (oldRecords == null || oldRecords.isEmpty()) {
      return;
    }
    Set<Id> parentIds = new Map<Id, SObject>(oldRecords).keySet();
    String parentName = childParentField.getDescribe().getName();
    String query =
      'SELECT ' +
      String.escapeSingleQuotes(parentName) +
      ' FROM ' +
      String.escapeSingleQuotes(childType.getDescribe().getName()) +
      ' WHERE ' +
      String.escapeSingleQuotes(parentName) +
      ' IN :parentIds GROUP BY ' +
      String.escapeSingleQuotes(parentName);
    Set<Id> withChildren = new Set<Id>();
    for (
      SObject row : Database.queryWithBinds(
        query,
        new Map<String, Object>{ 'parentIds' => parentIds },
        AccessLevel.USER_MODE
      )
    ) {
      withChildren.add((Id) row.get(parentName));
    }
    for (SObject record : oldRecords) {
      if (withChildren.contains(record.Id)) {
        record.addError(message);
      }
    }
  }

  private static List<SObject> prepareAndSelect(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap,
    Schema.SObjectField parentField
  ) {
    List<SObject> toCheck = new List<SObject>();
    for (SObject record : newRecords) {
      String name = TextNormalizer.titleCase((String) record.get(NAME_FIELD));
      record.put(NAME_FIELD, name);
      if (name == null) {
        record.put(NORMALIZED_FIELD, null);
        record.addError(NAME_FIELD, REQUIRED_MESSAGE);
        continue;
      }
      String normalized = TextNormalizer.normalize(name);
      record.put(NORMALIZED_FIELD, normalized);
      Id parentId = (Id) record.get(parentField);
      if (parentId == null) {
        continue;
      }
      String key = String.valueOf(parentId) + '|' + normalized;
      record.put(KEY_FIELD, key);
      if (
        oldMap == null ||
        !key.equals((String) oldMap.get(record.Id)?.get(KEY_FIELD))
      ) {
        toCheck.add(record);
      }
    }
    return toCheck;
  }

  private static Map<String, SObject> rejectBatchDuplicates(
    List<SObject> toCheck,
    String duplicateMessage
  ) {
    Map<String, SObject> recordsByKey = new Map<String, SObject>();
    for (SObject record : toCheck) {
      String key = (String) record.get(KEY_FIELD);
      if (recordsByKey.containsKey(key)) {
        record.addError(NAME_FIELD, duplicateMessage);
      } else {
        recordsByKey.put(key, record);
      }
    }
    return recordsByKey;
  }

  private static void rejectDatabaseDuplicates(
    Schema.SObjectType objectType,
    Map<String, SObject> recordsByKey,
    String duplicateMessage
  ) {
    if (recordsByKey.isEmpty()) {
      return;
    }
    Set<Id> checkedIds = new Set<Id>();
    for (SObject record : recordsByKey.values()) {
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    Set<String> keys = recordsByKey.keySet();
    String query =
      'SELECT ' +
      KEY_FIELD +
      ' FROM ' +
      String.escapeSingleQuotes(objectType.getDescribe().getName()) +
      ' WHERE ' +
      KEY_FIELD +
      ' IN :keys AND Id NOT IN :checkedIds';
    for (
      SObject candidate : Database.queryWithBinds(
        query,
        new Map<String, Object>{ 'keys' => keys, 'checkedIds' => checkedIds },
        AccessLevel.USER_MODE
      )
    ) {
      SObject match = recordsByKey.get((String) candidate.get(KEY_FIELD));
      if (match != null) {
        match.addError(NAME_FIELD, duplicateMessage);
      }
    }
  }
}
