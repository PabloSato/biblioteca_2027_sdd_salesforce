trigger BookListPhaseTrigger on Book_List_Phase__c(
  before insert,
  before update
) {
  LocationHandler.enforceUniqueNameInParent(
    Trigger.new,
    Trigger.oldMap,
    Book_List_Phase__c.Book_List__c,
    'Ya existe una fase con ese nombre en esta lista.'
  );
  BookListNumbering.enforceUniquePositiveInteger(
    Trigger.new,
    Trigger.oldMap,
    Book_List_Phase__c.Book_List__c,
    Book_List_Phase__c.Order__c,
    Book_List_Phase__c.Order_Key__c,
    'El orden debe ser un número entero mayor que 0.',
    'Ya existe una fase con ese orden en esta lista.'
  );
}
