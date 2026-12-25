trigger BookTrigger on Book__c(
  before insert,
  before update,
  before delete,
  after insert
) {
  if (Trigger.isAfter) {
    BookAuthorHandler.linkDefaultAuthor(Trigger.new);
  } else if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book_Edition__c.SObjectType,
      Book_Edition__c.Book__c,
      'No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.'
    );
    BookHandler.blockDeleteInLists(Trigger.old);
  } else {
    List<Boolean> skipFlags = BookHandler.applySkipGuard(
      Trigger.new,
      Trigger.isInsert
    );
    BookHandler.trimAndRequireTitle(Trigger.new);
    BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap);
    if (Trigger.isUpdate) {
      BookHandler.blockDuplicateTitlesPerAuthor(Trigger.new, Trigger.oldMap);
    }
    if (Trigger.isInsert) {
      BookAuthorHandler.rememberFlaggedBooks(Trigger.new, skipFlags);
    }
  }
}
