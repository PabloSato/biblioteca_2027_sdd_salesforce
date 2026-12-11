trigger AuthorTrigger on Author__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe un autor con ese nombre.'
  );
}
