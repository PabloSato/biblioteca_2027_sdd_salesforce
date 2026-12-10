trigger SagaTrigger on Saga__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe una saga con ese nombre.'
  );
}
