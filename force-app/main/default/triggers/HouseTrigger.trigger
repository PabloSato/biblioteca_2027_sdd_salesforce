trigger HouseTrigger on House__c(before insert, before update, before delete) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Room__c.SObjectType,
      Room__c.House__c,
      'No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.'
    );
  } else {
    RecordNameUniqueness.enforce(
      Trigger.new,
      Trigger.oldMap,
      'Ya existe una casa con ese nombre.'
    );
  }
}
