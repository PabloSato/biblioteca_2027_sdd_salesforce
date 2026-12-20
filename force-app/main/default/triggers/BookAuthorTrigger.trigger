trigger BookAuthorTrigger on Book_Author__c(
  before insert,
  before update,
  after insert
) {
  if (Trigger.isBefore) {
    BookAuthorHandler.enforceOneLinkPerAuthorAndBook(
      Trigger.new,
      Trigger.oldMap
    );
    BookAuthorHandler.consumeReplaceFlag(Trigger.new, Trigger.isInsert);
  } else {
    BookAuthorHandler.replaceDefaultAuthor(Trigger.new);
  }
}
