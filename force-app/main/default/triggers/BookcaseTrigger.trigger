trigger BookcaseTrigger on Bookcase__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Shelf__c.SObjectType,
      Shelf__c.Bookcase__c,
      'No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de borrarla.'
    );
  } else {
    LocationHandler.enforceUniqueNameInParent(
      Trigger.new,
      Trigger.oldMap,
      Bookcase__c.Room__c,
      'Ya existe una estantería con ese nombre en esta habitación.'
    );
  }
}
