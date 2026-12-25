trigger AuthorTrigger on Author__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book_Author__c.SObjectType,
      Book_Author__c.Author__c,
      'No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.'
    );
  } else {
    AuthorHandler.normalizeAliases(Trigger.new);
    RecordNameUniqueness.enforce(
      Trigger.new,
      Trigger.oldMap,
      'Ya existe un autor con ese nombre.'
    );
  }
}
