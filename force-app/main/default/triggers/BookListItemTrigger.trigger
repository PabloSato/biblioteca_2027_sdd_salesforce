trigger BookListItemTrigger on Book_List_Item__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    BookListItemHandler.blockDeleteWithLinks(Trigger.old);
  } else {
    BookListNumbering.enforceUniquePositiveInteger(
      Trigger.new,
      Trigger.oldMap,
      Book_List_Item__c.Book_List__c,
      Book_List_Item__c.Position__c,
      Book_List_Item__c.Position_Key__c,
      'La posición debe ser un número entero mayor que 0.',
      'Ya hay un libro en esa posición en esta lista.'
    );
    BookListItemHandler.enforceRules(Trigger.new, Trigger.oldMap);
  }
}
