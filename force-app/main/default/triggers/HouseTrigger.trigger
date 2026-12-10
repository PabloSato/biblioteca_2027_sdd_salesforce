trigger HouseTrigger on House__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe una casa con ese nombre.'
  );
}
