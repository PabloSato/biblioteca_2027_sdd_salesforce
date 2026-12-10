trigger UniverseTrigger on Universe__c(
  before insert,
  before update,
  before delete
) {
  if (Trigger.isDelete) {
    Set<Id> withSagas = new Set<Id>();
    for (Saga__c saga : [
      SELECT Universe__c
      FROM Saga__c
      WHERE Universe__c IN :Trigger.oldMap.keySet()
      WITH USER_MODE
    ]) {
      withSagas.add(saga.Universe__c);
    }
    for (Universe__c universe : Trigger.old) {
      if (withSagas.contains(universe.Id)) {
        universe.addError(
          'No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.'
        );
      }
    }
  } else {
    RecordNameUniqueness.enforce(
      Trigger.new,
      Trigger.oldMap,
      'Ya existe un universo con ese nombre.'
    );
  }
}
