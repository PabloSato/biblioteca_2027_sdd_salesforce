trigger BookListPhaseTrigger on Book_List_Phase__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book_List_Item__c.SObjectType,
      Book_List_Item__c.Phase__c,
      'No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra fase antes de borrarla.'
    );
  } else {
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
}
