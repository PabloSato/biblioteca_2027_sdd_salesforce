trigger ShelfTrigger on Shelf__c(before insert, before update, before delete) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Copy__c.SObjectType,
      Copy__c.Shelf__c,
      'No se puede borrar esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.'
    );
  } else {
    LocationHandler.enforceUniqueNameInParent(
      Trigger.new,
      Trigger.oldMap,
      Shelf__c.Bookcase__c,
      'Ya existe una balda con ese nombre en esta estantería.'
    );
  }
}
