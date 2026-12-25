public with sharing class BookOwnership {
  /** Recalculates Book__c.Is_Owned__c and saves only the books whose value changes. */
  public static Integer recalculate(Set<Id> bookIds) {
    if (bookIds == null || bookIds.isEmpty()) {
      return 0;
    }
    Set<Id> ownedBookIds = new Set<Id>();
    for (Book_Edition__c link : [
      SELECT Book__c
      FROM Book_Edition__c
      WHERE
        Book__c IN :bookIds
        AND Edition__c IN (SELECT Edition__c FROM Copy__c)
      WITH USER_MODE
    ]) {
      ownedBookIds.add(link.Book__c);
    }
    List<Book__c> changedBooks = new List<Book__c>();
    for (Book__c book : [
      SELECT Id, Is_Owned__c
      FROM Book__c
      WHERE Id IN :bookIds
      WITH USER_MODE
    ]) {
      Boolean owned = ownedBookIds.contains(book.Id);
      if (book.Is_Owned__c != owned) {
        changedBooks.add(new Book__c(Id = book.Id, Is_Owned__c = owned));
      }
    }
    if (!changedBooks.isEmpty()) {
      // System mode: Is_Owned__c is read-only for users, only the system writes it.
      Database.update(changedBooks, true, AccessLevel.SYSTEM_MODE);
    }
    return changedBooks.size();
  }

  /** Ids of the books linked by a Book_Edition__c to any of the given editions. */
  public static Set<Id> booksOfEditions(Set<Id> editionIds) {
    Set<Id> bookIds = new Set<Id>();
    if (editionIds == null || editionIds.isEmpty()) {
      return bookIds;
    }
    for (Book_Edition__c link : [
      SELECT Book__c
      FROM Book_Edition__c
      WHERE Edition__c IN :editionIds
      WITH USER_MODE
    ]) {
      bookIds.add(link.Book__c);
    }
    return bookIds;
  }
}
