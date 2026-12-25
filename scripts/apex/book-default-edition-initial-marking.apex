// Branch 015: one-off marking of Book_Edition__c.Is_Default__c for every book with editions.
// Safe to run again: BookDefaultEdition.apply only saves links whose value changes.
List<Book__c> books = [
  SELECT Id
  FROM Book__c
  WHERE Id IN (SELECT Book__c FROM Book_Edition__c)
  WITH USER_MODE
  LIMIT 10001
];
Assert.isTrue(
  books.size() <= 10000,
  'More than 10000 books with editions: this script does not cover them all.'
);
Integer updated = BookDefaultEdition.apply(new Map<Id, Book__c>(books).keySet());
System.debug(
  LoggingLevel.ERROR,
  'Is_Default__c updated on ' + updated + ' links of ' + books.size() + ' books.'
);
