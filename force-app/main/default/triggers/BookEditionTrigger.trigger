trigger BookEditionTrigger on Book_Edition__c(before insert, before update) {
  BookEditionHandler.enforceOneLinkPerBookAndEdition(
    Trigger.new,
    Trigger.oldMap
  );
}
