// Branch 014: one-off calculation of Book__c.Is_Owned__c for every existing book.
// Safe to run again: BookOwnership.recalculate only saves books whose value changes.
List<Book__c> books = [SELECT Id FROM Book__c WITH USER_MODE LIMIT 10001];
Assert.isTrue(
  books.size() <= 10000,
  'More than 10000 books: this script does not cover them all.'
);
Integer updated = BookOwnership.recalculate(
  new Map<Id, Book__c>(books).keySet()
);
System.debug(
  LoggingLevel.ERROR,
  'Is_Owned__c updated on ' + updated + ' of ' + books.size() + ' books.'
);
