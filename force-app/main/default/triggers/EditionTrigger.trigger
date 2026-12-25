trigger EditionTrigger on Edition__c(
  before insert,
  before update,
  before delete,
  after update,
  after delete
) {
  if (Trigger.isAfter) {
    if (Trigger.isDelete) {
      EditionHandler.restoreDefaultEditions(Trigger.old);
    }
    EditionHandler.deleteEmptiedCollections(
      Trigger.old,
      Trigger.isDelete ? null : Trigger.newMap
    );
  } else if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Copy__c.SObjectType,
      Copy__c.Edition__c,
      'No se puede borrar esta edición porque tiene copias. Bórralas o asígnalas a otra edición antes de borrarla.'
    );
    EditionHandler.rememberBooksOfDeletedEditions(Trigger.old);
  } else {
    if (Trigger.isInsert) {
      EditionHandler.requireSkipFlagOnInsert(Trigger.new);
    }
    EditionHandler.clearSkipFlag(Trigger.new);
    EditionHandler.trimAndRequireName(Trigger.new);
    EditionHandler.enforceUniqueIsbn(Trigger.new, Trigger.oldMap);
  }
}
