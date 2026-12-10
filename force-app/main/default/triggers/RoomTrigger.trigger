trigger RoomTrigger on Room__c(before insert, before update) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Room__c.House__c,
    'Ya existe una habitación con ese nombre en esta casa.'
  );
}
