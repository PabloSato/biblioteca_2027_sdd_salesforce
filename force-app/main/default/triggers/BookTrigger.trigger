trigger BookTrigger on Book__c(before insert, before update, before delete) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book_Edition__c.SObjectType,
      Book_Edition__c.Book__c,
      'No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.'
    );
    BookHandler.blockDeleteInLists(Trigger.old);
  } else {
    BookHandler.trimAndRequireTitle(Trigger.new);
    BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap);
  }
}
