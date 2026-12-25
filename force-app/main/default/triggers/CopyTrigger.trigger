trigger CopyTrigger on Copy__c(after insert, after update, after delete) {
  // Recalculate first: the Book_Edition__c of an edition about to be deleted
  // for lack of copies must still exist to find its books.
  CopyHandler.recalculateBookOwnership(Trigger.new, Trigger.old);
  if (!Trigger.isInsert) {
    CopyHandler.deleteEditionsLeftWithoutCopies(
      Trigger.old,
      Trigger.isDelete ? null : Trigger.newMap
    );
  }
}
