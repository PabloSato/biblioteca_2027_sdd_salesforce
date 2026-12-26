public with sharing class BookEditionHandler {
  private static final String DUPLICATE_MESSAGE = 'Este libro ya está en esta edición.';
  private static final String LAST_BOOK_MESSAGE = 'Una edición siempre tiene al menos un libro: no se puede quitar el último.';

  /**
   * @description Rejects the delete of the links that would leave their edition without
   * books: if every remaining link of an edition is deleted in this operation, each of them
   * gets «Una edición siempre tiene al menos un libro: no se puede quitar el último.» as a
   * record error. Links deleted in cascade with their edition do not fire this trigger.
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void preventRemovingLastBook(List<Book_Edition__c> oldRecords) {
    Map<Id, List<Book_Edition__c>> deletingByEdition = new Map<Id, List<Book_Edition__c>>();
    for (Book_Edition__c record : oldRecords) {
      if (!deletingByEdition.containsKey(record.Edition__c)) {
        deletingByEdition.put(record.Edition__c, new List<Book_Edition__c>());
      }
      deletingByEdition.get(record.Edition__c).add(record);
    }

    for (AggregateResult row : [
      SELECT Edition__c editionId, COUNT(Id) total
      FROM Book_Edition__c
      WHERE Edition__c IN :deletingByEdition.keySet()
      WITH USER_MODE
      GROUP BY Edition__c
    ]) {
      List<Book_Edition__c> deleting = deletingByEdition.get(
        (Id) row.get('editionId')
      );
      if ((Integer) row.get('total') - deleting.size() <= 0) {
        for (Book_Edition__c record : deleting) {
          record.addError(LAST_BOOK_MESSAGE);
        }
      }
    }
  }

  /**
   * @description Fills Unique_Key__c (edition Id|book Id) on every record and
   * rejects a Libro-Edición whose book is already in that edition, in the same
   * batch or in the database.
   * @param newRecords Trigger.new (before insert / before update).
   * @param oldMap Trigger.oldMap (null on insert).
   */
  public static void enforceOneLinkPerBookAndEdition(
    List<Book_Edition__c> newRecords,
    Map<Id, Book_Edition__c> oldMap
  ) {
    Set<String> keys = new Set<String>();
    Set<Id> checkedIds = new Set<Id>();
    List<Book_Edition__c> winners = new List<Book_Edition__c>();
    for (Book_Edition__c record : newRecords) {
      record.Unique_Key__c = (record.Edition__c != null &&
        record.Book__c != null)
        ? String.valueOf(record.Edition__c) +
          '|' +
          String.valueOf(record.Book__c)
        : null;
      if (record.Unique_Key__c == null || !isChecked(record, oldMap)) {
        continue;
      }
      if (!keys.add(record.Unique_Key__c)) {
        record.Book__c.addError(DUPLICATE_MESSAGE);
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
    for (Book_Edition__c row : [
      SELECT Unique_Key__c
      FROM Book_Edition__c
      WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds
      WITH USER_MODE
    ]) {
      existingKeys.add(row.Unique_Key__c);
    }
    for (Book_Edition__c record : winners) {
      if (existingKeys.contains(record.Unique_Key__c)) {
        record.Book__c.addError(DUPLICATE_MESSAGE);
      }
    }
  }

  /**
   * @description Recalculates Is_Owned__c on the books affected by a change in
   * Libro-Edición: the book of each new or deleted link, and the old and new
   * book of each link whose book changed.
   * @param newRecords Trigger.new (null on delete).
   * @param oldRecords Trigger.old (null on insert).
   */
  public static void recalculateBookOwnership(
    List<Book_Edition__c> newRecords,
    List<Book_Edition__c> oldRecords
  ) {
    Set<Id> bookIds = new Set<Id>();
    if (newRecords == null) {
      for (Book_Edition__c record : oldRecords) {
        bookIds.add(record.Book__c);
      }
    } else if (oldRecords == null) {
      for (Book_Edition__c record : newRecords) {
        bookIds.add(record.Book__c);
      }
    } else {
      for (Integer i = 0; i < newRecords.size(); i++) {
        if (newRecords[i].Book__c != oldRecords[i].Book__c) {
          bookIds.add(newRecords[i].Book__c);
          bookIds.add(oldRecords[i].Book__c);
        }
      }
    }
    bookIds.remove(null);
    if (bookIds.isEmpty()) {
      return;
    }
    BookOwnership.recalculate(bookIds);
  }

  /**
   * @description Keeps exactly one default link per book after links are created,
   * updated or deleted. Does nothing while BookDefaultEdition saves its own changes.
   * @param newRecords Trigger.new (null on delete).
   * @param oldRecords Trigger.old (null on insert).
   */
  public static void maintainDefaultEdition(
    List<Book_Edition__c> newRecords,
    List<Book_Edition__c> oldRecords
  ) {
    if (BookDefaultEdition.saving) {
      return;
    }
    Set<Id> bookIds = new Set<Id>();
    Set<Id> markedIds = new Set<Id>();
    Set<Id> unmarkedIds = new Set<Id>();
    Set<Id> arrivedIds = new Set<Id>();
    if (newRecords != null && oldRecords == null) {
      for (Book_Edition__c record : newRecords) {
        bookIds.add(record.Book__c);
        if (record.Is_Default__c) {
          markedIds.add(record.Id);
        }
      }
    } else if (newRecords == null && oldRecords != null) {
      for (Book_Edition__c record : oldRecords) {
        bookIds.add(record.Book__c);
      }
    } else if (newRecords != null && oldRecords != null) {
      for (Integer i = 0; i < newRecords.size(); i++) {
        Book_Edition__c current = newRecords[i];
        Book_Edition__c previous = oldRecords[i];
        bookIds.add(current.Book__c);
        Boolean moved = current.Book__c != previous.Book__c;
        if (moved) {
          bookIds.add(previous.Book__c);
        }
        if (current.Is_Default__c && !previous.Is_Default__c) {
          markedIds.add(current.Id);
        } else if (!current.Is_Default__c && previous.Is_Default__c) {
          unmarkedIds.add(current.Id);
        }
        if (moved && !markedIds.contains(current.Id)) {
          arrivedIds.add(current.Id);
        }
      }
    }
    bookIds.remove(null);
    if (bookIds.isEmpty()) {
      return;
    }
    BookDefaultEdition.apply(bookIds, markedIds, unmarkedIds, arrivedIds);
  }

  private static Boolean isChecked(
    Book_Edition__c record,
    Map<Id, Book_Edition__c> oldMap
  ) {
    return oldMap == null || record.Book__c != oldMap.get(record.Id).Book__c;
  }
}
