@IsTest
private with sharing class UniverseTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe un universo con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String DELETE_MESSAGE = 'No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.';

  private static Universe__c insertOne(String name) {
    Universe__c record = new Universe__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Universe__c>{ new Universe__c(Name = name) },
      false
    )[0];
  }

  private static void assertError(Database.SaveResult result, String message) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Name'),
      'El error debe estar en el campo Name'
    );
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  @IsTest
  static void insertWithoutNameFails() {
    Test.startTest();
    Database.SaveResult nullName = tryInsert(null);
    Database.SaveResult blankName = tryInsert('   ');
    Test.stopTest();

    assertError(nullName, REQUIRED_MESSAGE);
    assertError(blankName, REQUIRED_MESSAGE);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void caseAccentAndOuterSpaceVariantsAreDuplicates() {
    insertOne('Universo Marvel');

    Test.startTest();
    Database.SaveResult lower = tryInsert('universo marvel');
    Database.SaveResult spaced = tryInsert(' UNIVERSO MÁRVEL ');
    Test.stopTest();

    assertError(lower, DUPLICATE_MESSAGE);
    assertError(spaced, DUPLICATE_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('Universo Marvel');

    Test.startTest();
    Database.SaveResult result = tryInsert('Universo  Marvel');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void nameIsStoredTrimmed() {
    Test.startTest();
    Universe__c record = insertOne(' Tierra Media ');
    Test.stopTest();

    Assert.areEqual(
      'Tierra Media',
      [SELECT Name FROM Universe__c WHERE Id = :record.Id].Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void renameToExistingNameFails() {
    insertOne('Universo Marvel');
    Universe__c other = insertOne('Otro Universo');

    Test.startTest();
    other.Name = 'UNIVERSO MARVEL';
    Database.SaveResult result = Database.update(
      new List<Universe__c>{ other },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      'Otro Universo',
      [SELECT Name FROM Universe__c WHERE Id = :other.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void sameNameAsCollectionIsAllowed() {
    insert new Collection__c(Name = 'Mundodisco');

    Test.startTest();
    Database.SaveResult result = tryInsert('Mundodisco');
    Test.stopTest();

    assertSuccess(result);
  }

  private static List<Universe__c> buildDistinct(Integer count) {
    List<Universe__c> records = new List<Universe__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Universe__c(Name = 'Universo ' + String.valueOf(i).leftPad(3, '0'))
      );
    }
    return records;
  }

  @IsTest
  static void bulkInsertOfDistinctNamesSucceeds() {
    List<Universe__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'Deben guardarse los 200'
    );
  }

  @IsTest
  static void bulkInsertRejectsLaterDuplicateOnly() {
    List<Universe__c> records = buildDistinct(200);
    records[199].Name = ' UNIVERSO 000 ';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertError(results[i], DUPLICATE_MESSAGE);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c WHERE Name = 'Universo 000'],
      'El índice 0 debe haberse guardado'
    );
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Assert.areEqual(
      DELETE_MESSAGE,
      result.getErrors()[0].getMessage(),
      'Mensaje de error inesperado'
    );
  }

  @IsTest
  static void deleteUniverseWithSagaIsBlocked() {
    Universe__c universe = insertOne('Mundodisco');
    Saga__c saga = new Saga__c(Name = 'Guardias', Universe__c = universe.Id);
    insert saga;

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Saga__c WHERE Id = :saga.Id],
      'La saga debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteUniverseWithoutSagasSucceeds() {
    Universe__c universe = insertOne('Mundodisco');

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe haberse borrado'
    );
  }

  @IsTest
  static void deleteSucceedsAfterMovingOrClearingSaga() {
    Universe__c first = insertOne('Primero');
    Universe__c second = insertOne('Segundo');
    Saga__c saga = new Saga__c(Name = 'Guardias', Universe__c = first.Id);
    insert saga;

    saga.Universe__c = second.Id;
    update saga;
    Database.DeleteResult firstResult = Database.delete(first, false);
    Database.DeleteResult blocked = Database.delete(second, false);

    saga.Universe__c = null;
    update saga;
    Database.DeleteResult secondResult = Database.delete(second, false);

    Assert.isTrue(firstResult.isSuccess(), 'Debe borrarse tras mover la saga');
    assertDeleteBlocked(blocked);
    Assert.isTrue(
      secondResult.isSuccess(),
      'Debe borrarse tras vaciar el universo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Saga__c WHERE Id = :saga.Id],
      'La saga debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteRejectsOnlyUniversesWithSagas() {
    List<Universe__c> universes = buildDistinct(200);
    insert universes;
    List<Saga__c> sagas = new List<Saga__c>();
    for (Integer i = 0; i < 200; i += 2) {
      sagas.add(new Saga__c(Name = 'Saga ' + i, Universe__c = universes[i].Id));
    }
    insert sagas;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(universes, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(results[i].isSuccess(), 'Debe borrarse sin sagas');
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'Deben quedar los 100 con sagas'
    );
  }

  private static final String BOOKS_MESSAGE = 'No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.';
  private static final String COMBINED_MESSAGE = 'No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.';

  private static void assertBlockedWith(
    Database.DeleteResult result,
    String message
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areNotEqual(
      StatusCode.DELETE_FAILED,
      error.getStatusCode(),
      'No debe ser el error de plataforma DELETE_FAILED'
    );
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de error inesperado'
    );
    Assert.isTrue(error.getFields().isEmpty(), 'El error debe ser de registro');
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
  }

  @IsTest
  static void deleteUniverseWithBookIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = insertOne('Mundodisco');
    Book__c book = new Book__c(
      Name = 'Mort',
      Universe__c = universe.Id,
      Skip_Author_Guard__c = true
    );
    insert book;

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    assertBlockedWith(result, BOOKS_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteUniverseWithSagaAndBookShowsCombinedMessage() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = insertOne('Mundodisco');
    insert new Saga__c(Name = 'Guardias', Universe__c = universe.Id);
    insert new Book__c(
      Name = 'Mort',
      Universe__c = universe.Id,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    assertBlockedWith(result, COMBINED_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe seguir existiendo'
    );
  }

  @IsTest
  static void bookThroughSagaDoesNotCountAsBook() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = insertOne('Mundodisco');
    Saga__c saga = new Saga__c(Name = 'Guardias', Universe__c = universe.Id);
    insert saga;
    insert new Book__c(
      Name = 'Guardias! Guardias!',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    assertBlockedWith(result, DELETE_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteUniverseSucceedsAfterRemovingBooks() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = insertOne('Mundodisco');
    Book__c book = new Book__c(
      Name = 'Mort',
      Universe__c = universe.Id,
      Skip_Author_Guard__c = true
    );
    insert book;

    book.Universe__c = null;
    update book;

    Test.startTest();
    Database.DeleteResult result = Database.delete(universe, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Universe__c WHERE Id = :universe.Id],
      'El universo debe haberse borrado'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteShowsMessagePerCase() {
    TestDataFactory.insertDefaultAuthor();
    List<Universe__c> universes = buildDistinct(200);
    insert universes;
    List<Saga__c> sagas = new List<Saga__c>();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      Integer kind = Math.mod(i, 4);
      if (kind == 0 || kind == 2) {
        sagas.add(
          new Saga__c(Name = 'Saga ' + i, Universe__c = universes[i].Id)
        );
      }
      if (kind == 1 || kind == 2) {
        books.add(
          new Book__c(
            Name = 'Libro ' + i,
            Universe__c = universes[i].Id,
            Skip_Author_Guard__c = true
          )
        );
      }
    }
    insert sagas;
    insert books;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(universes, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      Integer kind = Math.mod(i, 4);
      if (kind == 0) {
        assertBlockedWith(results[i], DELETE_MESSAGE);
      } else if (kind == 1) {
        assertBlockedWith(results[i], BOOKS_MESSAGE);
      } else if (kind == 2) {
        assertBlockedWith(results[i], COMBINED_MESSAGE);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Debe borrarse sin sagas ni libros'
        );
      }
    }
    Assert.areEqual(
      150,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'Deben quedar los 150 con sagas o libros'
    );
  }
}
