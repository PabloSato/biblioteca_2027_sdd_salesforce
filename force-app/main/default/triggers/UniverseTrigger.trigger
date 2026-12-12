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
    Set<Id> withBooks = new Set<Id>();
    for (Book__c book : [
      SELECT Universe__c
      FROM Book__c
      WHERE Universe__c IN :Trigger.oldMap.keySet()
      WITH USER_MODE
    ]) {
      withBooks.add(book.Universe__c);
    }
    for (Universe__c universe : Trigger.old) {
      Boolean hasSagas = withSagas.contains(universe.Id);
      Boolean hasBooks = withBooks.contains(universe.Id);
      if (hasSagas && hasBooks) {
        universe.addError(
          'No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.'
        );
      } else if (hasSagas) {
        universe.addError(
          'No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.'
        );
      } else if (hasBooks) {
        universe.addError(
          'No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.'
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
