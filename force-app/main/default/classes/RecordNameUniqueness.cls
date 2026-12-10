/**
 * Enforces a required, unique record Name per object, ignoring case, accents (except ñ)
 * and leading/trailing spaces. Called from before-insert and before-update triggers.
 */
public inherited sharing class RecordNameUniqueness {
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static final String NAME_FIELD = 'Name';

  private static final Map<String, String> FOLDING = new Map<String, String>{
    'á' => 'a',
    'à' => 'a',
    'â' => 'a',
    'ä' => 'a',
    'ã' => 'a',
    'å' => 'a',
    'é' => 'e',
    'è' => 'e',
    'ê' => 'e',
    'ë' => 'e',
    'í' => 'i',
    'ì' => 'i',
    'î' => 'i',
    'ï' => 'i',
    'ó' => 'o',
    'ò' => 'o',
    'ô' => 'o',
    'ö' => 'o',
    'õ' => 'o',
    'ú' => 'u',
    'ù' => 'u',
    'û' => 'u',
    'ü' => 'u',
    'ý' => 'y',
    'ÿ' => 'y',
    'ç' => 'c'
  };

  private static final Set<String> LIKE_ESCAPED = new Set<String>{
    '%',
    '_',
    '\\'
  };

  /**
   * @description Trims Name, rejects blank names and rejects names already used by
   * another record of the same object (in the batch or in the database).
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
    List<SObject> toCheck = trimAndSelect(newRecords, oldMap);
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

  private static List<SObject> trimAndSelect(
    List<SObject> newRecords,
    Map<Id, SObject> oldMap
  ) {
    List<SObject> toCheck = new List<SObject>();
    for (SObject record : newRecords) {
      String name = (String) record.get(NAME_FIELD);
      if (name != null) {
        name = name.trim();
        record.put(NAME_FIELD, name);
      }
      if (String.isBlank(name)) {
        record.addError(NAME_FIELD, REQUIRED_MESSAGE);
        continue;
      }
      if (
        oldMap == null ||
        !name.equals((String) oldMap.get(record.Id)?.get(NAME_FIELD))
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
      String key = key((String) record.get(NAME_FIELD));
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
    List<String> patterns = new List<String>();
    Set<Id> checkedIds = new Set<Id>();
    for (SObject record : recordsByKey.values()) {
      patterns.add(likePattern((String) record.get(NAME_FIELD)));
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    String query =
      'SELECT Id, Name FROM ' +
      String.escapeSingleQuotes(objectType.getDescribe().getName()) +
      ' WHERE Name LIKE :patterns AND Id NOT IN :checkedIds';
    Map<String, Object> binds = new Map<String, Object>{
      'patterns' => patterns,
      'checkedIds' => checkedIds
    };
    for (
      SObject candidate : Database.queryWithBinds(
        query,
        binds,
        AccessLevel.USER_MODE
      )
    ) {
      SObject match = recordsByKey.get(key((String) candidate.get(NAME_FIELD)));
      if (match != null) {
        match.addError(NAME_FIELD, duplicateMessage);
      }
    }
  }

  private static String key(String name) {
    String lower = name.trim().toLowerCase();
    String result = '';
    for (Integer i = 0; i < lower.length(); i++) {
      String character = lower.substring(i, i + 1);
      result += FOLDING.containsKey(character)
        ? FOLDING.get(character)
        : character;
    }
    return result;
  }

  private static String likePattern(String name) {
    String result = '';
    for (Integer i = 0; i < name.length(); i++) {
      String character = name.substring(i, i + 1);
      String folded = key(character);
      if (folded.length() == 1 && 'aeiouyc'.contains(folded)) {
        result += '_';
      } else if (LIKE_ESCAPED.contains(character)) {
        result += '\\' + character;
      } else {
        result += character;
      }
    }
    return result;
  }
}
