public with sharing class BookHandler {
  private static final String REQUIRED_MESSAGE = 'El título es obligatorio.';
  private static final String NUMBER_REQUIRED_MESSAGE = 'Si el libro pertenece a una saga, indica su número en la saga.';
  private static final String NUMBER_WITHOUT_SAGA_MESSAGE = 'El número en la saga solo se puede indicar si el libro pertenece a una saga.';
  private static final String OWN_UNIVERSE_MESSAGE = 'Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.';
  private static final String NEGATIVE_NUMBER_MESSAGE = 'El número en la saga no puede ser negativo.';
  private static final String DUPLICATE_NUMBER_MESSAGE = 'Ya existe un libro con ese número en esta saga.';
  private static final String DIRECT_CREATE_MESSAGE = 'Los libros solo se pueden crear con el alta de libros, no directamente.';
  private static final String DELETE_IN_LISTS_MESSAGE = 'No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.';

  /**
   * Set to true by BookService only around its own Book__c insert: the insert guard
   * lets those books through without the skip flag.
   */
  public static Boolean serviceInsertInProgress = false;

  /**
   * @description Rejects books created without the skip flag (insert only) and sets the
   * flag back to false on every record, so it is never stored as true. It does not reject
   * while BookService is inserting (serviceInsertInProgress).
   * @param newRecords Trigger.new (before insert / before update).
   * @param isInsert True on before insert.
   * @return For each record, whether it carried the flag before the reset.
   */
  public static List<Boolean> applySkipGuard(
    List<Book__c> newRecords,
    Boolean isInsert
  ) {
    List<Boolean> flagged = new List<Boolean>();
    for (Book__c record : newRecords) {
      Boolean hadFlag = record.Skip_Author_Guard__c == true;
      flagged.add(hadFlag);
      if (isInsert && !hadFlag && !serviceInsertInProgress) {
        record.addError(DIRECT_CREATE_MESSAGE);
      }
      record.Skip_Author_Guard__c = false;
    }
    return flagged;
  }

  /**
   * @description Blocks deleting books that are in at least one list, unless the record
   * already carries an error (the editions block runs first and wins).
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void blockDeleteInLists(List<Book__c> oldRecords) {
    List<Book__c> withoutErrors = new List<Book__c>();
    for (Book__c record : oldRecords) {
      if (!record.hasErrors()) {
        withoutErrors.add(record);
      }
    }
    LocationHandler.blockDeleteWithChildren(
      withoutErrors,
      Book_List_Item__c.SObjectType,
      Book_List_Item__c.Book__c,
      DELETE_IN_LISTS_MESSAGE
    );
  }

  /**
   * @description Stores Name in title case and Normalized_Name__c (always recalculated by
   * the system, overwriting any value written by hand), and Subtitle__c in title case. A
   * blank title gets «El título es obligatorio.»; a blank subtitle is saved empty.
   * @param newRecords Trigger.new of a before insert/update trigger.
   */
  public static void trimAndRequireTitle(List<Book__c> newRecords) {
    for (Book__c record : newRecords) {
      record.Name = TextNormalizer.titleCase(record.Name);
      record.Normalized_Name__c = TextNormalizer.normalize(record.Name);
      record.Subtitle__c = TextNormalizer.titleCase(record.Subtitle__c);
      if (record.Name == null) {
        record.Name.addError(REQUIRED_MESSAGE);
      }
    }
  }

  public static void enforceSagaRules(
    List<Book__c> newRecords,
    Map<Id, Book__c> oldMap
  ) {
    Map<String, Book__c> winnersByKey = new Map<String, Book__c>();
    Set<Id> checkedIds = new Set<Id>();

    for (Book__c record : newRecords) {
      roundSagaNumber(record);
      applyFieldRules(record);
      record.Unique_Key__c = buildKey(record);

      if (!needsUniquenessCheck(record, oldMap)) {
        continue;
      }
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
      if (winnersByKey.containsKey(record.Unique_Key__c)) {
        record.Saga_Number__c.addError(DUPLICATE_NUMBER_MESSAGE);
      } else {
        winnersByKey.put(record.Unique_Key__c, record);
      }
    }

    rejectKeysTakenInDatabase(winnersByKey, checkedIds);
  }

  private static void roundSagaNumber(Book__c record) {
    if (record.Saga_Number__c != null) {
      record.Saga_Number__c = record.Saga_Number__c.setScale(
        2,
        System.RoundingMode.HALF_UP
      );
    }
  }

  private static void applyFieldRules(Book__c record) {
    Boolean hasSaga = record.Saga__c != null;
    Boolean hasNumber = record.Saga_Number__c != null;

    if (hasSaga && !hasNumber) {
      record.Saga_Number__c.addError(NUMBER_REQUIRED_MESSAGE);
    }
    if (!hasSaga && hasNumber) {
      record.Saga_Number__c.addError(NUMBER_WITHOUT_SAGA_MESSAGE);
    }
    if (hasSaga && record.Universe__c != null) {
      record.Universe__c.addError(OWN_UNIVERSE_MESSAGE);
    }
    if (hasSaga && hasNumber && record.Saga_Number__c < 0) {
      record.Saga_Number__c.addError(NEGATIVE_NUMBER_MESSAGE);
    }
  }

  private static String buildKey(Book__c record) {
    if (record.Saga__c == null || record.Saga_Number__c == null) {
      return null;
    }
    // Saga_Number__c is already rounded to scale 2 by roundSagaNumber.
    return String.valueOf(record.Saga__c) +
      '|' +
      record.Saga_Number__c.toPlainString();
  }

  private static Boolean needsUniquenessCheck(
    Book__c record,
    Map<Id, Book__c> oldMap
  ) {
    // A negative number already carries its own error: only one error per field.
    if (record.Unique_Key__c == null || record.Saga_Number__c < 0) {
      return false;
    }
    if (oldMap == null) {
      return true;
    }
    return record.Unique_Key__c != oldMap.get(record.Id).Unique_Key__c;
  }

  private static void rejectKeysTakenInDatabase(
    Map<String, Book__c> winnersByKey,
    Set<Id> checkedIds
  ) {
    if (winnersByKey.isEmpty()) {
      return;
    }
    Set<String> keys = winnersByKey.keySet();
    for (Book__c existing : [
      SELECT Unique_Key__c
      FROM Book__c
      WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      winnersByKey.get(existing.Unique_Key__c)
        .Saga_Number__c.addError(DUPLICATE_NUMBER_MESSAGE);
    }
  }
}
