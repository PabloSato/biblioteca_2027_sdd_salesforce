trigger BookEditionTrigger on Book_Edition__c(
  before insert,
  before update,
  after insert,
  after update,
  after delete
) {
  if (Trigger.isAfter) {
    BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old);
    BookEditionHandler.maintainDefaultEdition(Trigger.new, Trigger.old);
  } else {
    BookEditionHandler.enforceOneLinkPerBookAndEdition(
      Trigger.new,
      Trigger.oldMap
    );
  }
}
