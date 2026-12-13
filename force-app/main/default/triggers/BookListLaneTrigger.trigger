trigger BookListLaneTrigger on Book_List_Lane__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    LocationHandler.blockDeleteWithChildren(
      Trigger.old,
      Book_List_Item__c.SObjectType,
      Book_List_Item__c.Lane__c,
      'No se puede borrar este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de borrarlo.'
    );
  } else {
    LocationHandler.enforceUniqueNameInParent(
      Trigger.new,
      Trigger.oldMap,
      Book_List_Lane__c.Book_List__c,
      'Ya existe un carril con ese nombre en esta lista.'
    );
  }
}
