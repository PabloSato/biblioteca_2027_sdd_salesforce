trigger BookListItemLinkTrigger on Book_List_Item_Link__c(
  before insert,
  before update
) {
  BookListItemLinkHandler.enforceRules(Trigger.new, Trigger.oldMap);
}
