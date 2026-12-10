trigger BookcaseTrigger on Bookcase__c(before insert, before update) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Bookcase__c.Room__c,
    'Ya existe una estantería con ese nombre en esta habitación.'
  );
}
