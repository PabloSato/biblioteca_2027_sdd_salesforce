trigger ShelfTrigger on Shelf__c(before insert, before update) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Shelf__c.Bookcase__c,
    'Ya existe una balda con ese nombre en esta estantería.'
  );
}
