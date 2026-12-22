public with sharing class BookAuthorHandler {
  private static final String DUPLICATE_MESSAGE = 'Este autor ya está en este libro.';
  private static final String NO_DEFAULT_AUTHOR_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.';
  private static final String LAST_DEFAULT_AUTHOR_MESSAGE = 'Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.';
  private static final String NO_DEFAULT_AUTHOR_ON_DELETE_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.';
  private static final String DEFAULT_AUTHOR_CODE = 'VVAA';

  // Parallel to the books that reach after insert; recomputed on every before insert run.
  private static List<Boolean> survivorsFlagged;

  // Same idea for Book_Author__c: replace flag of the links that reach after insert.
  private static List<Boolean> survivorsReplace;

  /**
   * @description Returns the Id of the author VV.AA. (Code__c = 'VVAA'), or null.
   * @return The author Id, or null if it does not exist.
   */
  public static Id findDefaultAuthorId() {
    List<Author__c> found = [
      SELECT Id
      FROM Author__c
      WHERE Code__c = :DEFAULT_AUTHOR_CODE
      WITH USER_MODE
      LIMIT 1
    ];
    return found.isEmpty() ? null : found[0].Id;
  }

  /**
   * @description Remembers which of the books that passed before insert carried the skip
   * flag. Call it at the end of the before insert run, so records with errors are left out
   * and the list stays aligned with Trigger.new of after insert.
   * @param newRecords Trigger.new of before insert.
   * @param flagged Result of BookHandler.applySkipGuard for the same records.
   */
  public static void rememberFlaggedBooks(
    List<Book__c> newRecords,
    List<Boolean> flagged
  ) {
    survivorsFlagged = new List<Boolean>();
    for (Integer i = 0; i < newRecords.size(); i++) {
      if (!newRecords[i].hasErrors()) {
        survivorsFlagged.add(flagged[i]);
      }
    }
  }

  /**
   * @description Links VV.AA. (role Author) to the books inserted with the skip flag.
   * If VV.AA. is missing or a link cannot be saved, that book gets a record error and
   * is not created.
   * @param inserted Trigger.new of after insert.
   */
  public static void linkDefaultAuthor(List<Book__c> inserted) {
    Boolean aligned =
      survivorsFlagged != null &&
      survivorsFlagged.size() == inserted.size();
    List<Book__c> flaggedBooks = new List<Book__c>();
    for (Integer i = 0; i < inserted.size(); i++) {
      // Without the list, treat every book as flagged: the guard already rejected the rest.
      if (!aligned || survivorsFlagged[i]) {
        flaggedBooks.add(inserted[i]);
      }
    }
    if (flaggedBooks.isEmpty()) {
      return;
    }

    Id defaultAuthorId = findDefaultAuthorId();
    if (defaultAuthorId == null) {
      for (Book__c book : flaggedBooks) {
        book.addError(NO_DEFAULT_AUTHOR_MESSAGE);
      }
      return;
    }

    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Book__c book : flaggedBooks) {
      links.add(
        new Book_Author__c(
          Book__c = book.Id,
          Author__c = defaultAuthorId,
          Role__c = 'Author'
        )
      );
    }
    List<Database.SaveResult> results = Database.insert(
      links,
      false,
      AccessLevel.USER_MODE
    );
    for (Integer i = 0; i < results.size(); i++) {
      if (!results[i].isSuccess()) {
        flaggedBooks[i].addError(NO_DEFAULT_AUTHOR_MESSAGE);
      }
    }
  }

  /**
   * @description Sets Replace_Default_Author__c back to false on every record, so it never
   * stays true. On insert it first remembers which of the records that passed validation
   * carried it, aligned with Trigger.new of after insert. Call it after
   * enforceOneLinkPerAuthorAndBook, so records with errors are left out.
   * @param newRecords Trigger.new (before insert / before update).
   * @param isInsert True on before insert.
   */
  public static void consumeReplaceFlag(
    List<Book_Author__c> newRecords,
    Boolean isInsert
  ) {
    if (isInsert) {
      survivorsReplace = new List<Boolean>();
    }
    for (Book_Author__c record : newRecords) {
      if (isInsert && !record.hasErrors()) {
        survivorsReplace.add(record.Replace_Default_Author__c == true);
      }
      record.Replace_Default_Author__c = false;
    }
  }

  /**
   * @description Removes the VV.AA. link of the books whose new link was inserted with
   * the replace flag, unless the new link is VV.AA. itself. Does nothing if VV.AA. does
   * not exist.
   * @param inserted Trigger.new of after insert.
   */
  public static void replaceDefaultAuthor(List<Book_Author__c> inserted) {
    if (
      survivorsReplace == null ||
      survivorsReplace.size() != inserted.size()
    ) {
      return;
    }
    List<Book_Author__c> requested = new List<Book_Author__c>();
    for (Integer i = 0; i < inserted.size(); i++) {
      if (survivorsReplace[i]) {
        requested.add(inserted[i]);
      }
    }
    if (requested.isEmpty()) {
      return;
    }

    Id defaultAuthorId = findDefaultAuthorId();
    if (defaultAuthorId == null) {
      return;
    }
    Set<Id> bookIds = new Set<Id>();
    for (Book_Author__c record : requested) {
      if (record.Author__c != defaultAuthorId) {
        bookIds.add(record.Book__c);
      }
    }
    if (bookIds.isEmpty()) {
      return;
    }

    List<Book_Author__c> toDelete = [
      SELECT Id
      FROM Book_Author__c
      WHERE Author__c = :defaultAuthorId AND Book__c IN :bookIds
      WITH USER_MODE
      LIMIT 50000
    ];
    if (!toDelete.isEmpty()) {
      Database.delete(toDelete, AccessLevel.USER_MODE);
    }
  }

  /**
   * @description Before delete. For each book that would be left without authors: if the
   * VV.AA. link is among the deleted ones, rejects only that link; otherwise, if VV.AA.
   * does not exist, rejects every deleted link of that book.
   * @param deleted Trigger.old of before delete.
   */
  public static void protectLastAuthor(List<Book_Author__c> deleted) {
    Set<Id> emptiedBookIds = booksLeftWithoutAuthors(deleted);
    if (emptiedBookIds.isEmpty()) {
      return;
    }
    Id defaultAuthorId = findDefaultAuthorId();
    for (Book_Author__c record : deleted) {
      if (!emptiedBookIds.contains(record.Book__c)) {
        continue;
      }
      if (record.Author__c == defaultAuthorId) {
        record.addError(LAST_DEFAULT_AUTHOR_MESSAGE);
      } else if (defaultAuthorId == null) {
        record.addError(NO_DEFAULT_AUTHOR_ON_DELETE_MESSAGE);
      }
    }
  }

  /**
   * @description After delete. Links VV.AA. (role Author) to each book that has no links
   * left.
   * @param deleted Trigger.old of after delete.
   */
  public static void linkDefaultAuthorToEmptyBooks(
    List<Book_Author__c> deleted
  ) {
    Set<Id> emptiedBookIds = booksLeftWithoutAuthors(deleted);
    if (emptiedBookIds.isEmpty()) {
      return;
    }
    Id defaultAuthorId = findDefaultAuthorId();
    if (defaultAuthorId == null) {
      return;
    }
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Id bookId : emptiedBookIds) {
      links.add(
        new Book_Author__c(
          Book__c = bookId,
          Author__c = defaultAuthorId,
          Role__c = 'Author'
        )
      );
    }
    Database.insert(links, AccessLevel.USER_MODE);
  }

  // Books of the deleted links that have no link outside this delete (one query).
  private static Set<Id> booksLeftWithoutAuthors(List<Book_Author__c> deleted) {
    Set<Id> bookIds = new Set<Id>();
    Set<Id> deletedIds = new Set<Id>();
    for (Book_Author__c record : deleted) {
      bookIds.add(record.Book__c);
      deletedIds.add(record.Id);
    }
    for (Book_Author__c row : [
      SELECT Book__c
      FROM Book_Author__c
      WHERE Book__c IN :bookIds AND Id NOT IN :deletedIds
      WITH USER_MODE
      LIMIT 50000
    ]) {
      bookIds.remove(row.Book__c);
    }
    return bookIds;
  }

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
