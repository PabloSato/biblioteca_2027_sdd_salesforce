trigger BookEditionTrigger on Book_Edition__c(
  before insert,
  before update,
  before delete,
  after insert,
  after update,
  after delete
) {
  if (Trigger.isAfter) {
    BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old);
    BookEditionHandler.maintainDefaultEdition(Trigger.new, Trigger.old);
  } else if (Trigger.isDelete) {
    BookEditionHandler.preventRemovingLastBook(Trigger.old);
  } else {
    BookEditionHandler.enforceOneLinkPerBookAndEdition(
      Trigger.new,
      Trigger.oldMap
    );
  }
}
