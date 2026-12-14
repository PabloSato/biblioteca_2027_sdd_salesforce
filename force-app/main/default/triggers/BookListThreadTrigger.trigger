trigger BookListThreadTrigger on Book_List_Thread__c(
  before insert,
  before update
) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Book_List_Thread__c.Book_List__c,
    'Ya existe un hilo con ese nombre en esta lista.'
  );
}
