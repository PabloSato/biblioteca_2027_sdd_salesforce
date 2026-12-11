trigger BookAuthorTrigger on Book_Author__c(before insert, before update) {
  BookAuthorHandler.enforceOneLinkPerAuthorAndBook(Trigger.new, Trigger.oldMap);
}
