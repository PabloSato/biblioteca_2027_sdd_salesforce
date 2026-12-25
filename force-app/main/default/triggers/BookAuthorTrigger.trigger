trigger BookAuthorTrigger on Book_Author__c(
  before insert,
  before update,
  before delete,
  after insert,
  after delete
) {
  if (Trigger.isDelete) {
    if (Trigger.isBefore) {
      BookAuthorHandler.protectLastAuthor(Trigger.old);
    } else {
      BookAuthorHandler.linkDefaultAuthorToEmptyBooks(Trigger.old);
    }
  } else if (Trigger.isBefore) {
    BookAuthorHandler.enforceOneLinkPerAuthorAndBook(
      Trigger.new,
      Trigger.oldMap
    );
    BookAuthorHandler.blockDuplicateBookTitles(Trigger.new, Trigger.oldMap);
    BookAuthorHandler.consumeReplaceFlag(Trigger.new, Trigger.isInsert);
  } else {
    BookAuthorHandler.replaceDefaultAuthor(Trigger.new);
  }
}
