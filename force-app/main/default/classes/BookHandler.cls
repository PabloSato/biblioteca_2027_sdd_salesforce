public with sharing class BookHandler {
  private static final String REQUIRED_MESSAGE = 'El título es obligatorio.';
  private static final String NUMBER_REQUIRED_MESSAGE = 'Si el libro pertenece a una saga, indica su número en la saga.';
  private static final String NUMBER_WITHOUT_SAGA_MESSAGE = 'El número en la saga solo se puede indicar si el libro pertenece a una saga.';
  private static final String OWN_UNIVERSE_MESSAGE = 'Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.';
  private static final String NEGATIVE_NUMBER_MESSAGE = 'El número en la saga no puede ser negativo.';
  private static final String DUPLICATE_NUMBER_MESSAGE = 'Ya existe un libro con ese número en esta saga.';
  private static final String RANGE_ORDER_MESSAGE = 'El último número del rango debe ser mayor que el primero.';
  private static final String DIRECT_CREATE_MESSAGE = 'Los libros solo se pueden crear con el alta de libros, no directamente.';
  private static final String DUPLICATE_TITLE_MESSAGE = '{0} ya tiene otro libro con este título: «{1}».';
  private static final String DUPLICATE_TITLES_MESSAGE = 'Ya hay otros libros con este título: ';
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

  /**
   * @description Before update. Rejects a title change when one of the book's authors
   * (other than VV.AA.) already has another book with the same normalized title, in the
   * database or in the same batch: a book that keeps its title wins wherever it is, and
   * between two renames to the same title the first wins. Only checked when the
   * normalized title is not blank and differs from the old one. Records that already
   * carry an error are skipped. Call it after trimAndRequireTitle.
   * @param newRecords Trigger.new of before update.
   * @param oldMap Trigger.oldMap of before update.
   */
  public static void blockDuplicateTitlesPerAuthor(
    List<Book__c> newRecords,
    Map<Id, Book__c> oldMap
  ) {
    Set<Id> liveIds = new Set<Id>();
    Set<Id> changedIds = new Set<Id>();
    Set<String> normalizedNames = new Set<String>();
    for (Book__c record : newRecords) {
      if (record.hasErrors() || String.isBlank(record.Normalized_Name__c)) {
        continue;
      }
      liveIds.add(record.Id);
      if (
        !record.Normalized_Name__c.equals(
          TextNormalizer.normalize(oldMap.get(record.Id).Name)
        )
      ) {
        changedIds.add(record.Id);
        normalizedNames.add(record.Normalized_Name__c);
      }
    }
    if (changedIds.isEmpty()) {
      return;
    }

    Id defaultAuthorId = BookAuthorHandler.findDefaultAuthorId();
    Map<Id, List<Book_Author__c>> linksByBook = new Map<Id, List<Book_Author__c>>();
    Set<Id> authorIds = new Set<Id>();
    // The order of this query is the order of the authors in the error message.
    for (Book_Author__c link : [
      SELECT Book__c, Author__c, Author__r.Name
      FROM Book_Author__c
      WHERE Book__c IN :liveIds AND Author__c != :defaultAuthorId
      WITH USER_MODE
      ORDER BY Author__r.Normalized_Name__c, Author__c
      LIMIT 50000
    ]) {
      if (!linksByBook.containsKey(link.Book__c)) {
        linksByBook.put(link.Book__c, new List<Book_Author__c>());
      }
      linksByBook.get(link.Book__c).add(link);
      if (changedIds.contains(link.Book__c)) {
        authorIds.add(link.Author__c);
      }
    }
    if (authorIds.isEmpty()) {
      return;
    }

    Map<String, List<Book_Author__c>> savedByKey = new Map<String, List<Book_Author__c>>();
    for (Book_Author__c row : [
      SELECT Author__c, Book__c, Book__r.Name, Book__r.Normalized_Name__c
      FROM Book_Author__c
      WHERE
        Author__c IN :authorIds
        AND Book__r.Normalized_Name__c IN :normalizedNames
        AND Book__c NOT IN :liveIds
      WITH USER_MODE
      LIMIT 50000
    ]) {
      String key = titleKey(row.Author__c, row.Book__r.Normalized_Name__c);
      if (!savedByKey.containsKey(key)) {
        savedByKey.put(key, new List<Book_Author__c>());
      }
      savedByKey.get(key).add(row);
    }

    // Books of the batch that keep their title own it wherever they are in the batch,
    // so they are registered before any rename is checked.
    Map<String, Book__c> ownerInBatch = new Map<String, Book__c>();
    for (Book__c record : newRecords) {
      if (
        liveIds.contains(record.Id) &&
        !changedIds.contains(record.Id) &&
        linksByBook.containsKey(record.Id)
      ) {
        registerTitle(ownerInBatch, record, linksByBook.get(record.Id));
      }
    }

    for (Book__c record : newRecords) {
      if (
        !changedIds.contains(record.Id) || !linksByBook.containsKey(record.Id)
      ) {
        continue;
      }
      List<List<String>> clashes = new List<List<String>>();
      Set<Id> clashAuthorIds = new Set<Id>();
      for (Book_Author__c link : linksByBook.get(record.Id)) {
        String key = titleKey(link.Author__c, record.Normalized_Name__c);
        String clashTitle = null;
        if (savedByKey.containsKey(key)) {
          for (Book_Author__c row : savedByKey.get(key)) {
            if (
              clashTitle == null ||
              row.Book__r.Name.compareTo(clashTitle) < 0
            ) {
              clashTitle = row.Book__r.Name;
            }
          }
        }
        if (clashTitle == null && ownerInBatch.containsKey(key)) {
          clashTitle = ownerInBatch.get(key).Name;
        }
        // An author linked twice to the book is named only once.
        if (clashTitle != null && clashAuthorIds.add(link.Author__c)) {
          clashes.add(new List<String>{ link.Author__r.Name, clashTitle });
        }
      }
      if (clashes.isEmpty()) {
        registerTitle(ownerInBatch, record, linksByBook.get(record.Id));
        continue;
      }
      record.Name.addError(duplicateTitlesMessage(clashes));
    }
  }

  private static void registerTitle(
    Map<String, Book__c> ownerInBatch,
    Book__c record,
    List<Book_Author__c> links
  ) {
    for (Book_Author__c link : links) {
      String key = titleKey(link.Author__c, record.Normalized_Name__c);
      if (!ownerInBatch.containsKey(key)) {
        ownerInBatch.put(key, record);
      }
    }
  }

  // Each clash is the author name and the title that author already has.
  private static String duplicateTitlesMessage(List<List<String>> clashes) {
    if (clashes.size() == 1) {
      return String.format(DUPLICATE_TITLE_MESSAGE, clashes[0]);
    }
    List<String> parts = new List<String>();
    for (List<String> clash : clashes) {
      parts.add(clash[0] + ' («' + clash[1] + '»)');
    }
    return DUPLICATE_TITLES_MESSAGE + String.join(parts, '; ') + '.';
  }

  private static String titleKey(Id authorId, String normalizedTitle) {
    return String.valueOf(authorId) + '|' + normalizedTitle;
  }

  /**
   * @description After update / after delete. A saga left without books (its last book
   * deleted, or moved to another saga or left without one) is deleted; that delete runs
   * SagaTrigger, which checks the universes of those sagas. Then a universe left without
   * content because its own books went away is deleted. It is done once, also in bulk,
   * and only counts how things end up at the end of the operation.
   * @param oldRecords Trigger.old.
   * @param newMap Trigger.newMap, or null on delete.
   */
  public static void deleteEmptiedSagasAndUniverses(
    List<Book__c> oldRecords,
    Map<Id, Book__c> newMap
  ) {
    Set<Id> sagaIds = new Set<Id>();
    Set<Id> universeIds = new Set<Id>();
    for (Book__c oldBook : oldRecords) {
      Boolean isDelete = newMap == null;
      Book__c newBook = isDelete ? null : newMap.get(oldBook.Id);
      if (
        oldBook.Saga__c != null &&
        (isDelete || newBook.Saga__c != oldBook.Saga__c)
      ) {
        sagaIds.add(oldBook.Saga__c);
      }
      if (
        oldBook.Universe__c != null &&
        (isDelete || newBook.Universe__c != oldBook.Universe__c)
      ) {
        universeIds.add(oldBook.Universe__c);
      }
    }
    if (!sagaIds.isEmpty()) {
      List<Saga__c> emptied = [
        SELECT Id
        FROM Saga__c
        WHERE
          Id IN :sagaIds
          AND Id NOT IN (SELECT Saga__c FROM Book__c WHERE Saga__c != NULL)
        WITH USER_MODE
      ];
      if (!emptied.isEmpty()) {
        delete as user emptied;
      }
    }
    UniverseHandler.deleteIfEmpty(universeIds);
  }

  public static void enforceSagaRules(
    List<Book__c> newRecords,
    Map<Id, Book__c> oldMap
  ) {
    Map<String, Book__c> winnersByKey = new Map<String, Book__c>();
    Set<Id> checkedIds = new Set<Id>();

    for (Book__c record : newRecords) {
      roundSagaNumbers(record);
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

  private static void roundSagaNumbers(Book__c record) {
    record.Saga_Number__c = round(record.Saga_Number__c);
    record.Saga_Number_End__c = round(record.Saga_Number_End__c);
  }

  private static Decimal round(Decimal value) {
    return value?.setScale(2, System.RoundingMode.HALF_UP);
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
    if (!hasSaga && record.Saga_Number_End__c != null) {
      record.Saga_Number_End__c.addError(NUMBER_WITHOUT_SAGA_MESSAGE);
    }
    if (hasSaga && record.Universe__c != null) {
      record.Universe__c.addError(OWN_UNIVERSE_MESSAGE);
    }
    if (hasSaga && hasNumber && record.Saga_Number__c < 0) {
      record.Saga_Number__c.addError(NEGATIVE_NUMBER_MESSAGE);
    }
    // A negative first number shows only its own error.
    if (hasSaga && record.Saga_Number__c >= 0 && isMalformedRange(record)) {
      record.Saga_Number_End__c.addError(RANGE_ORDER_MESSAGE);
    }
  }

  private static Boolean isMalformedRange(Book__c record) {
    return record.Saga_Number__c != null &&
      record.Saga_Number_End__c != null &&
      record.Saga_Number_End__c <= record.Saga_Number__c;
  }

  private static String buildKey(Book__c record) {
    if (record.Saga__c == null || record.Saga_Number__c == null) {
      return null;
    }
    // Both numbers are already rounded to scale 2 by roundSagaNumbers.
    // A single number keeps the two-part key, so saved books stay protected.
    String key =
      String.valueOf(record.Saga__c) +
      '|' +
      record.Saga_Number__c.toPlainString();
    return record.Saga_Number_End__c == null
      ? key
      : key + '|' + record.Saga_Number_End__c.toPlainString();
  }

  private static Boolean needsUniquenessCheck(
    Book__c record,
    Map<Id, Book__c> oldMap
  ) {
    // A negative number or a malformed range already carries its own error.
    if (
      record.Unique_Key__c == null ||
      record.Saga_Number__c < 0 ||
      isMalformedRange(record)
    ) {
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
