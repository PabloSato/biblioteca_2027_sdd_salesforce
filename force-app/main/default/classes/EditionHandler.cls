/**
 * Edition__c trigger logic: required Name stored in title case with its normalized form,
 * and unique ISBN with its own message, plus the automatic delete of collections left
 * without editions.
 * Called from EditionTrigger (before insert, before update, after update, after delete).
 */
public with sharing class EditionHandler {
  private static final String NAME_REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String ISBN_DUPLICATE_MESSAGE = 'Ya existe una edición con ese ISBN.';
  private static final String DIRECT_INSERT_MESSAGE = 'Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.';
  private static final Pattern ISBN_PATTERN = Pattern.compile(
    '([0-9]{9}[0-9X])|([0-9]{13})'
  );

  /**
   * Set to true by BookService only around its own Edition__c insert: the insert guard
   * lets those editions through without the skip flag.
   */
  public static Boolean serviceInsertInProgress = false;

  // Edition -> books linked to it, filled in before delete and consumed after delete.
  private static Map<Id, Set<Id>> booksByDeletedEdition = new Map<Id, Set<Id>>();

  /**
   * @description Rejects the insert of every edition that does not carry
   * Skip_Copy_Guard__c = true: editions are created with the edition service,
   * together with their first copy. It does not reject while BookService is inserting
   * (serviceInsertInProgress).
   * @param newRecords Trigger.new of a before insert trigger.
   */
  public static void requireSkipFlagOnInsert(List<Edition__c> newRecords) {
    for (Edition__c edition : newRecords) {
      if (edition.Skip_Copy_Guard__c != true && !serviceInsertInProgress) {
        edition.addError(DIRECT_INSERT_MESSAGE);
      }
    }
  }

  /**
   * @description Sets Skip_Copy_Guard__c back to false so it never stays true.
   * @param newRecords Trigger.new of a before insert/update trigger.
   */
  public static void clearSkipFlag(List<Edition__c> newRecords) {
    for (Edition__c edition : newRecords) {
      edition.Skip_Copy_Guard__c = false;
    }
  }

  /**
   * @description Stores Name in title case and Normalized_Name__c (always recalculated
   * by the system, overwriting any value written by hand). A blank Name gets
   * «El nombre es obligatorio.».
   * @param newRecords Trigger.new of a before insert/update trigger.
   */
  public static void trimAndRequireName(List<Edition__c> newRecords) {
    for (Edition__c edition : newRecords) {
      edition.Name = TextNormalizer.titleCase(edition.Name);
      edition.Normalized_Name__c = TextNormalizer.normalize(edition.Name);
      if (edition.Name == null) {
        edition.Name.addError(NAME_REQUIRED_MESSAGE);
      }
    }
  }

  /**
   * @description Rejects a well-formed ISBN already used by another edition, in the
   * same batch (the first one wins) or in the database. ISBN__c is never modified.
   * @param newRecords Trigger.new of a before insert/update trigger.
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceUniqueIsbn(
    List<Edition__c> newRecords,
    Map<Id, Edition__c> oldMap
  ) {
    Map<String, Edition__c> winnersByIsbn = new Map<String, Edition__c>();
    Set<Id> checkedIds = new Set<Id>();
    for (Edition__c edition : newRecords) {
      if (!isChecked(edition, oldMap)) {
        continue;
      }
      if (edition.Id != null) {
        checkedIds.add(edition.Id);
      }
      if (winnersByIsbn.containsKey(edition.ISBN__c)) {
        edition.ISBN__c.addError(ISBN_DUPLICATE_MESSAGE);
      } else {
        winnersByIsbn.put(edition.ISBN__c, edition);
      }
    }
    if (winnersByIsbn.isEmpty()) {
      return;
    }
    Set<String> isbns = winnersByIsbn.keySet();
    for (Edition__c existing : [
      SELECT ISBN__c
      FROM Edition__c
      WHERE ISBN__c IN :isbns AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      Edition__c winner = winnersByIsbn.get(existing.ISBN__c);
      if (winner != null) {
        winner.ISBN__c.addError(ISBN_DUPLICATE_MESSAGE);
      }
    }
  }

  /**
   * @description Deletes the collections left without editions: the previous collection
   * of every deleted edition, or of every edition whose Collection__c changed or was
   * cleared. It counts the state at the end of the operation. Silent; if a collection
   * cannot be deleted the whole operation fails (no try/catch).
   * @param oldRecords Trigger.old of an after update/after delete trigger.
   * @param newMap Trigger.newMap of an after update trigger (null on delete).
   */
  public static void deleteEmptiedCollections(
    List<Edition__c> oldRecords,
    Map<Id, Edition__c> newMap
  ) {
    Set<Id> candidateIds = new Set<Id>();
    for (Edition__c oldEdition : oldRecords) {
      if (oldEdition.Collection__c == null) {
        continue;
      }
      if (
        newMap == null ||
        newMap.get(oldEdition.Id).Collection__c != oldEdition.Collection__c
      ) {
        candidateIds.add(oldEdition.Collection__c);
      }
    }
    if (candidateIds.isEmpty()) {
      return;
    }
    List<Collection__c> emptied = [
      SELECT Id
      FROM Collection__c
      WHERE
        Id IN :candidateIds
        AND Id NOT IN (
          SELECT Collection__c
          FROM Edition__c
          WHERE Collection__c IN :candidateIds
        )
      WITH USER_MODE
    ];
    if (!emptied.isEmpty()) {
      delete as user emptied;
    }
  }

  /**
   * @description Remembers, for each edition about to be deleted, the books linked to it
   * through Book_Edition__c. The links are deleted in cascade without firing their
   * trigger, so restoreDefaultEditions needs the books from before the delete.
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void rememberBooksOfDeletedEditions(
    List<Edition__c> oldRecords
  ) {
    Set<Id> editionIds = new Set<Id>();
    for (Edition__c edition : oldRecords) {
      editionIds.add(edition.Id);
    }
    if (editionIds.isEmpty()) {
      return;
    }
    for (Book_Edition__c link : [
      SELECT Book__c, Edition__c
      FROM Book_Edition__c
      WHERE Edition__c IN :editionIds
      WITH USER_MODE
    ]) {
      if (!booksByDeletedEdition.containsKey(link.Edition__c)) {
        booksByDeletedEdition.put(link.Edition__c, new Set<Id>());
      }
      booksByDeletedEdition.get(link.Edition__c).add(link.Book__c);
    }
  }

  /**
   * @description Leaves each book that lost a link with the deleted editions with
   * exactly one default edition (the oldest of the ones it still has). No try/catch: if
   * it fails, the whole operation fails.
   * @param oldRecords Trigger.old of an after delete trigger.
   */
  public static void restoreDefaultEditions(List<Edition__c> oldRecords) {
    Set<Id> bookIds = new Set<Id>();
    for (Edition__c edition : oldRecords) {
      Set<Id> books = booksByDeletedEdition.remove(edition.Id);
      if (books != null) {
        bookIds.addAll(books);
      }
    }
    if (!bookIds.isEmpty()) {
      BookDefaultEdition.apply(bookIds);
    }
  }

  private static Boolean isChecked(
    Edition__c edition,
    Map<Id, Edition__c> oldMap
  ) {
    if (String.isBlank(edition.ISBN__c)) {
      return false;
    }
    if (!ISBN_PATTERN.matcher(edition.ISBN__c).matches()) {
      return false;
    }
    // equals(): Apex != on Strings ignores case.
    return oldMap == null ||
      !edition.ISBN__c.equals(oldMap.get(edition.Id).ISBN__c);
  }
}
