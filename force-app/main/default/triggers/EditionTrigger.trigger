trigger EditionTrigger on Edition__c(before insert, before update) {
  EditionHandler.trimAndRequireName(Trigger.new);
  EditionHandler.enforceUniqueIsbn(Trigger.new, Trigger.oldMap);
}
