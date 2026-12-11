trigger BookTrigger on Book__c(before insert, before update) {
  BookHandler.trimAndRequireTitle(Trigger.new);
  BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap);
}
