trigger UniverseTrigger on Universe__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe un universo con ese nombre.'
  );
}
