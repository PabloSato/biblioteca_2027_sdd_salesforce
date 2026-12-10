@IsTest
private with sharing class SagaTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una saga con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Saga__c insertOne(String name) {
    Saga__c record = new Saga__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Saga__c>{ new Saga__c(Name = name) },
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
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void caseAccentAndOuterSpaceVariantsAreDuplicates() {
    insertOne('La Rueda del Tiempo');

    Test.startTest();
    Database.SaveResult lower = tryInsert('la rueda del tiempo');
    Database.SaveResult spaced = tryInsert(' LA RUEDA DEL TIEMPO ');
    Test.stopTest();

    assertError(lower, DUPLICATE_MESSAGE);
    assertError(spaced, DUPLICATE_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('La Rueda del Tiempo');

    Test.startTest();
    Database.SaveResult result = tryInsert('La  Rueda del Tiempo');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void nameIsStoredTrimmed() {
    Test.startTest();
    Saga__c record = insertOne(' Dune ');
    Test.stopTest();

    Assert.areEqual(
      'Dune',
      [SELECT Name FROM Saga__c WHERE Id = :record.Id].Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void renameToExistingNameFails() {
    insertOne('La Rueda del Tiempo');
    Saga__c other = insertOne('Otra Saga');

    Test.startTest();
    other.Name = 'LA RUEDA DEL TIEMPO';
    Database.SaveResult result = Database.update(
      new List<Saga__c>{ other },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      'Otra Saga',
      [SELECT Name FROM Saga__c WHERE Id = :other.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void sameNameAsUniverseOrCollectionIsAllowed() {
    insert new Universe__c(Name = 'Mundodisco');
    insert new Collection__c(Name = 'Mundodisco');

    Test.startTest();
    Database.SaveResult result = tryInsert('Mundodisco');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void universeIsOptional() {
    Universe__c universe = new Universe__c(Name = 'Mundodisco');
    insert universe;

    Test.startTest();
    Database.SaveResult without = tryInsert('Sin Universo');
    Database.SaveResult with = Database.insert(
      new List<Saga__c>{
        new Saga__c(Name = 'Con Universo', Universe__c = universe.Id)
      },
      false
    )[0];
    Test.stopTest();

    assertSuccess(without);
    assertSuccess(with);
  }

  private static List<Saga__c> buildDistinct(Integer count) {
    List<Saga__c> records = new List<Saga__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Saga__c(Name = 'Saga ' + String.valueOf(i).leftPad(3, '0'))
      );
    }
    return records;
  }

  @IsTest
  static void bulkInsertOfDistinctNamesSucceeds() {
    List<Saga__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkInsertRejectsLaterDuplicateOnly() {
    List<Saga__c> records = buildDistinct(200);
    records[5].Name = 'La Rueda del Tiempo';
    records[100].Name = ' la rueda del tiempo ';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 100) {
        assertError(results[i], DUPLICATE_MESSAGE);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Saga__c WHERE Name = 'La Rueda del Tiempo'],
      'El índice 5 debe haberse guardado'
    );
  }
}
