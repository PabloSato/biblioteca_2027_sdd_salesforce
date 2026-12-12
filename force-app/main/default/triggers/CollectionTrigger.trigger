trigger CollectionTrigger on Collection__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Edition__c.SObjectType,
      Edition__c.Collection__c,
      'No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra colección antes de borrarla.'
    );
  } else {
    RecordNameUniqueness.enforce(
      Trigger.new,
      Trigger.oldMap,
      'Ya existe una colección con ese nombre.'
    );
  }
}
