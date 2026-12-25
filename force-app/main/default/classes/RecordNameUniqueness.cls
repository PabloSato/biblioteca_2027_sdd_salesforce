/**
 * Enforces a required, unique record Name per object. Name is stored in title case and
 * its normalized form (lowercase, accents folded except ñ, inner space runs as one and
 * the leading article moved to the end) is stored in Normalized_Name__c; uniqueness is
 * compared on that normalized form. Called from before-insert and before-update triggers.
 */
public inherited sharing class RecordNameUniqueness {
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static final String NAME_FIELD = 'Name';

  private static final String NORMALIZED_FIELD = 'Normalized_Name__c';

  /**
   * @description Stores Name in title case and its normalized form on every insert and
   * update, rejects blank names and rejects names whose normalized form is already used
   * by another record of the same object (in the load or in the database).
   * @param newRecords Trigger.new of a before insert/update trigger.
   * @param oldMap Trigger.oldMap (null on insert).
   * @param duplicateMessage Message shown on Name when the name is duplicated.
   */
  public static void enforce(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap,
    String duplicateMessage
  ) {
    if (newRecords == null || newRecords.isEmpty()) {
      return;
    }
    List<SObject> toCheck = normalizeAndSelect(newRecords, oldMap);
    Map<String, SObject> recordsByNormalized = rejectLoadDuplicates(
      toCheck,
      duplicateMessage
    );
    rejectDatabaseDuplicates(
      newRecords.getSObjectType(),
      recordsByNormalized,
      duplicateMessage
    );
  }

  private static List<SObject> normalizeAndSelect(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap
  ) {
    List<SObject> toCheck = new List<SObject>();
    for (SObject record : newRecords) {
      String name = TextNormalizer.titleCase((String) record.get(NAME_FIELD));
      String normalized = TextNormalizer.normalize(name);
      record.put(NAME_FIELD, name);
      record.put(NORMALIZED_FIELD, normalized);
      if (name == null) {
        record.addError(NAME_FIELD, REQUIRED_MESSAGE);
        continue;
      }
      if (
        oldMap == null ||
        !normalized.equals(
          (String) oldMap.get(record.Id)?.get(NORMALIZED_FIELD)
        )
      ) {
        toCheck.add(record);
      }
    }
    return toCheck;
  }

  private static Map<String, SObject> rejectLoadDuplicates(
    List<SObject> toCheck,
    String duplicateMessage
  ) {
    Map<String, SObject> recordsByNormalized = new Map<String, SObject>();
    for (SObject record : toCheck) {
      String normalized = (String) record.get(NORMALIZED_FIELD);
      if (recordsByNormalized.containsKey(normalized)) {
        record.addError(NAME_FIELD, duplicateMessage);
      } else {
        recordsByNormalized.put(normalized, record);
      }
    }
    return recordsByNormalized;
  }

  private static void rejectDatabaseDuplicates(
    Schema.SObjectType objectType,
    Map<String, SObject> recordsByNormalized,
    String duplicateMessage
  ) {
    if (recordsByNormalized.isEmpty()) {
      return;
    }
    Set<Id> checkedIds = new Set<Id>();
    for (SObject record : recordsByNormalized.values()) {
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    String query =
      'SELECT Id, Normalized_Name__c FROM ' +
      String.escapeSingleQuotes(objectType.getDescribe().getName()) +
      ' WHERE Normalized_Name__c IN :normalizedNames AND Id NOT IN :checkedIds';
    Map<String, Object> binds = new Map<String, Object>{
      'normalizedNames' => new List<String>(recordsByNormalized.keySet()),
      'checkedIds' => checkedIds
    };
    for (
      SObject candidate : Database.queryWithBinds(
        query,
        binds,
        AccessLevel.USER_MODE
      )
    ) {
      SObject match = recordsByNormalized.get(
        (String) candidate.get(NORMALIZED_FIELD)
      );
      if (match != null) {
        match.addError(NAME_FIELD, duplicateMessage);
      }
    }
  }
}
