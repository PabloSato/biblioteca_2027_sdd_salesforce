trigger CollectionTrigger on Collection__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe una colección con ese nombre.'
  );
}
