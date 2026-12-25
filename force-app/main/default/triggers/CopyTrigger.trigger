trigger CopyTrigger on Copy__c(after update, after delete) {
  CopyHandler.deleteEditionsLeftWithoutCopies(
    Trigger.old,
    Trigger.isDelete ? null : Trigger.newMap
  );
}
