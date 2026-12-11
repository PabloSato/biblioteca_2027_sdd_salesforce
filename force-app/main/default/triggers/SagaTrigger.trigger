trigger SagaTrigger on Saga__c(before insert, before update, before delete) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book__c.SObjectType,
      Book__c.Saga__c,
      'No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.'
    );
  } else {
    RecordNameUniqueness.enforce(
      Trigger.new,
      Trigger.oldMap,
      'Ya existe una saga con ese nombre.'
    );
  }
}
