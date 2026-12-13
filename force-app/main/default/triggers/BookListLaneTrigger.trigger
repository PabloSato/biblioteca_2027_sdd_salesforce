trigger BookListLaneTrigger on Book_List_Lane__c(before insert, before update) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Book_List_Lane__c.Book_List__c,
    'Ya existe un carril con ese nombre en esta lista.'
  );
}
