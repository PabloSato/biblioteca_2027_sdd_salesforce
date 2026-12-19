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

  private static List<Saga__c> buildDistinct(Integer count) {
    List<Saga__c> records = new List<Saga__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Saga__c(Name = 'Saga ' + String.valueOf(i).leftPad(3, '0'))
      );
    }
    return records;
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.';

  private static void assertDeleteBlocked(Database.DeleteResult result) {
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
    Assert.areEqual(
      DELETE_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
  }

  @IsTest
  static void deleteSagaWithBookIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = insertOne('Mundodisco');
    Book__c book = new Book__c(
      Name = 'El color de la magia',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );
    insert book;

    Test.startTest();
    Database.DeleteResult result = Database.delete(saga, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Saga__c WHERE Id = :saga.Id],
      'La saga debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlySagasWithBooks() {
    TestDataFactory.insertDefaultAuthor();
    List<Saga__c> sagas = buildDistinct(200);
    insert sagas;
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i += 2) {
      books.add(
        new Book__c(
          Name = 'Libro ' + i,
          Saga__c = sagas[i].Id,
          Saga_Number__c = 1,
          Skip_Author_Guard__c = true
        )
      );
    }
    insert books;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(sagas, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(results[i].isSuccess(), 'Debe borrarse sin libros');
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'Deben quedar las 100 con libros'
    );
  }
}
