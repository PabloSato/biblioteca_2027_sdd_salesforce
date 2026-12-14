trigger BookListThreadItemTrigger on Book_List_Thread_Item__c(
  before insert,
  before update
) {
  BookListNumbering.enforceUniquePositiveInteger(
    Trigger.new,
    Trigger.oldMap,
    Book_List_Thread_Item__c.Thread__c,
    Book_List_Thread_Item__c.Order__c,
    Book_List_Thread_Item__c.Order_Key__c,
    'El orden debe ser un número entero mayor que 0.',
    'Ya hay un libro con ese orden en este hilo.'
  );
  BookListThreadItemHandler.enforceRules(Trigger.new, Trigger.oldMap);
}
