trigger RoomTrigger on Room__c(before insert, before update, before delete) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Bookcase__c.SObjectType,
      Bookcase__c.Room__c,
      'No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.'
    );
  } else {
    LocationHandler.enforceUniqueNameInParent(
      Trigger.new,
      Trigger.oldMap,
      Room__c.House__c,
      'Ya existe una habitación con ese nombre en esta casa.'
    );
  }
}
