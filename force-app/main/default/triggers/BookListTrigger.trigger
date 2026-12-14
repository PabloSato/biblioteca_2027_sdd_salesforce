trigger BookListTrigger on Book_List__c(before insert, before update) {
  RecordNameUniqueness.enforce(
    Trigger.new,
    Trigger.oldMap,
    'Ya existe una lista con ese nombre.'
  );
}
