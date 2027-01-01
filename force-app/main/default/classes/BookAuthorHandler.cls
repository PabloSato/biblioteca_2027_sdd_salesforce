public with sharing class BookAuthorHandler {
  private static final String DUPLICATE_MESSAGE = 'Este autor ya está en este libro.';
  private static final String NO_DEFAULT_AUTHOR_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.';
  private static final String LAST_DEFAULT_AUTHOR_MESSAGE = 'Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.';
  private static final String NO_DEFAULT_AUTHOR_ON_DELETE_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.';
  private static final String DEFAULT_AUTHOR_CODE = 'VVAA';
  private static final String DUPLICATE_TITLE_MESSAGE = '{0} ya tiene otro {1} con {2}: «{3}».';
  private static final String DUPLICATE_TITLES_MESSAGE = 'Ya hay otros {0} con {1}: ';

  /**
   * Links rejected by blockDuplicateBookTitles, keyed by Book__c Id + '|' + Author__c Id
   * (18-character Ids), with the rejection message. Only BookService reads it.
   */
  public static Map<String, String> duplicateTitleRejections = new Map<String, String>();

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

  /**
   * @description What makes two books of an author the same one: normalized title,
   * subtitle (normalized the same way; blank is one more value) and the comic checkbox.
   * @param book Book with Normalized_Name__c, Subtitle__c and Is_Comic__c.
   * @return The key of that combination.
   */
  public static String combinationKey(Book__c book) {
    return JSON.serialize(
      new List<Object>{
        book.Normalized_Name__c,
        TextNormalizer.normalize(book.Subtitle__c),
        book.Is_Comic__c
      }
    );
  }

  /**
   * @description Key of an author together with the combination of one of their books.
   * @param authorId The author.
   * @param book Same fields as in combinationKey.
   * @return The key.
   */
  public static String titleKey(Id authorId, Book__c book) {
    return String.valueOf(authorId) + '|' + combinationKey(book);
  }

  /**
   * @description The title of a book as the duplicate messages show it.
   * @param book Book with Name and Subtitle__c.
   * @return «Title», or «Title: Subtitle» when it has a subtitle.
   */
  public static String displayTitle(Book__c book) {
    return String.isBlank(book.Subtitle__c)
      ? book.Name
      : book.Name + ': ' + book.Subtitle__c;
  }

  /**
   * @description Message for one author who already has another book like this one.
   * @param authorName Name of the author.
   * @param book The rejected book: gives «libro» or «cómic» and whether to name the subtitle.
   * @param otherTitle displayTitle of the other book.
   * @return The message.
   */
  public static String duplicateTitleMessage(
    String authorName,
    Book__c book,
    String otherTitle
  ) {
    return String.format(
      DUPLICATE_TITLE_MESSAGE,
      new List<String>{
        authorName,
        book.Is_Comic__c ? 'cómic' : 'libro',
        matchedParts(book),
        otherTitle
      }
    );
  }

  /**
   * @description Message for a book that clashes for one or several of its authors.
   * @param clashes For each author, their name and the displayTitle of their other book.
   * @param book The rejected book.
   * @return The message.
   */
  public static String duplicateTitlesMessage(
    List<List<String>> clashes,
    Book__c book
  ) {
    if (clashes.size() == 1) {
      return duplicateTitleMessage(clashes[0][0], book, clashes[0][1]);
    }
    List<String> parts = new List<String>();
    for (List<String> clash : clashes) {
      parts.add(clash[0] + ' («' + clash[1] + '»)');
    }
    return String.format(
        DUPLICATE_TITLES_MESSAGE,
        new List<String>{
          book.Is_Comic__c ? 'cómics' : 'libros',
          matchedParts(book)
        }
      ) +
      String.join(parts, '; ') +
      '.';
  }

  private static String matchedParts(Book__c book) {
    return String.isBlank(book.Subtitle__c)
      ? 'este título'
      : 'este título y subtítulo';
  }

  /**
   * @description Rejects a Libro-Autor whose author (other than VV.AA.) is already linked
   * to another book with the same title, subtitle and comic checkbox (combinationKey), in
   * the database or earlier in the same batch (the first wins). Records that already
   * carry an error are skipped. Each rejection is also stored in
   * duplicateTitleRejections. Call it after enforceOneLinkPerAuthorAndBook.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void blockDuplicateBookTitles(
    List<Book_Author__c> newRecords,
    Map<Id, Book_Author__c> oldMap
  ) {
    List<Book_Author__c> checked = new List<Book_Author__c>();
    for (Book_Author__c record : newRecords) {
      if (
        record.hasErrors() ||
        record.Book__c == null ||
        record.Author__c == null
      ) {
        continue;
      }
      if (
        oldMap != null &&
        oldMap.containsKey(record.Id) &&
        record.Author__c == oldMap.get(record.Id).Author__c
      ) {
        continue;
      }
      checked.add(record);
    }
    if (checked.isEmpty()) {
      return;
    }

    Id defaultAuthorId = findDefaultAuthorId();
    Set<Id> bookIds = new Set<Id>();
    Set<Id> authorIds = new Set<Id>();
    Set<Id> checkedIds = new Set<Id>();
    List<Book_Author__c> candidates = new List<Book_Author__c>();
    for (Book_Author__c record : checked) {
      if (record.Author__c == defaultAuthorId) {
        continue;
      }
      candidates.add(record);
      bookIds.add(record.Book__c);
      authorIds.add(record.Author__c);
      if (record.Id != null) {
        checkedIds.add(record.Id);
      }
    }
    if (candidates.isEmpty()) {
      return;
    }

    Map<Id, Book__c> books = new Map<Id, Book__c>(
      [
        SELECT Id, Name, Normalized_Name__c, Subtitle__c, Is_Comic__c
        FROM Book__c
        WHERE Id IN :bookIds
        WITH USER_MODE
        LIMIT 50000
      ]
    );
    Map<Id, Author__c> authors = new Map<Id, Author__c>(
      [
        SELECT Id, Name
        FROM Author__c
        WHERE Id IN :authorIds
        WITH USER_MODE
        LIMIT 50000
      ]
    );
    Set<String> normalizedNames = new Set<String>();
    for (Book__c book : books.values()) {
      if (String.isNotBlank(book.Normalized_Name__c)) {
        normalizedNames.add(book.Normalized_Name__c);
      }
    }
    if (normalizedNames.isEmpty()) {
      return;
    }

    Map<String, List<Book_Author__c>> savedByKey = new Map<String, List<Book_Author__c>>();
    for (Book_Author__c row : [
      SELECT
        Author__c,
        Book__c,
        Book__r.Name,
        Book__r.Normalized_Name__c,
        Book__r.Subtitle__c,
        Book__r.Is_Comic__c
      FROM Book_Author__c
      WHERE
        Author__c IN :authorIds
        AND Book__r.Normalized_Name__c IN :normalizedNames
        AND Id NOT IN :checkedIds
      WITH USER_MODE
      LIMIT 50000
    ]) {
      String key = titleKey(row.Author__c, row.Book__r);
      if (!savedByKey.containsKey(key)) {
        savedByKey.put(key, new List<Book_Author__c>());
      }
      savedByKey.get(key).add(row);
    }

    Map<String, Book__c> firstInBatch = new Map<String, Book__c>();
    for (Book_Author__c record : candidates) {
      Book__c book = books.get(record.Book__c);
      if (book == null || String.isBlank(book.Normalized_Name__c)) {
        continue;
      }
      String key = titleKey(record.Author__c, book);
      String clashTitle = null;
      if (savedByKey.containsKey(key)) {
        for (Book_Author__c row : savedByKey.get(key)) {
          if (row.Book__c == record.Book__c) {
            continue;
          }
          String title = displayTitle(row.Book__r);
          if (clashTitle == null || title.compareTo(clashTitle) < 0) {
            clashTitle = title;
          }
        }
      }
      if (
        clashTitle == null &&
        firstInBatch.containsKey(key) &&
        firstInBatch.get(key).Id != book.Id
      ) {
        clashTitle = displayTitle(firstInBatch.get(key));
      }
      if (clashTitle == null) {
        if (!firstInBatch.containsKey(key)) {
          firstInBatch.put(key, book);
        }
        continue;
      }
      String message = duplicateTitleMessage(
        authors.get(record.Author__c).Name,
        book,
        clashTitle
      );
      record.addError(message);
      duplicateTitleRejections.put(
        String.valueOf(record.Book__c) + '|' + String.valueOf(record.Author__c),
        message
      );
    }
  }

  private static String pairKey(Book_Author__c record) {
    return String.valueOf(record.Book__c) +
      '|' +
      String.valueOf(record.Author__c);
  }
}
