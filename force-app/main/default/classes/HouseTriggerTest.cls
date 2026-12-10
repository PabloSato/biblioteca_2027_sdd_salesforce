@IsTest
private with sharing class HouseTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una casa con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static House__c insertOne(String name) {
    House__c record = new House__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<House__c>{ new House__c(Name = name) },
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
      [SELECT COUNT() FROM House__c LIMIT 1000],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void caseAccentAndOuterSpaceVariantsAreDuplicates() {
    insertOne('Casa del Pueblo');

    Test.startTest();
    Database.SaveResult lower = tryInsert('casa del pueblo');
    Database.SaveResult spaced = tryInsert(' CASA DEL PUÉBLO ');
    Test.stopTest();

    assertError(lower, DUPLICATE_MESSAGE);
    assertError(spaced, DUPLICATE_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM House__c LIMIT 1000],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('Casa del Pueblo');

    Test.startTest();
    Database.SaveResult result = tryInsert('Casa  del  Pueblo');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void nameIsStoredTrimmed() {
    Test.startTest();
    House__c record = insertOne(' Piso Centro ');
    Test.stopTest();

    Assert.areEqual(
      'Piso Centro',
      [SELECT Name FROM House__c WHERE Id = :record.Id].Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void renameToExistingNameFails() {
    insertOne('Piso Centro');
    House__c other = insertOne('Chalet');

    Test.startTest();
    other.Name = 'piso centro';
    Database.SaveResult result = Database.update(
      new List<House__c>{ other },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      'Chalet',
      [SELECT Name FROM House__c WHERE Id = :other.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void sameNameAsOtherObjectIsAllowed() {
    insert new Collection__c(Name = 'Mundodisco');

    Test.startTest();
    Database.SaveResult result = tryInsert('Mundodisco');
    Test.stopTest();

    assertSuccess(result);
  }

  private static List<House__c> buildDistinct(Integer count) {
    List<House__c> records = new List<House__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(new House__c(Name = 'Casa ' + i));
    }
    return records;
  }

  @IsTest
  static void bulkInsertOfDistinctNamesSucceeds() {
    List<House__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM House__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkInsertRejectsLaterDuplicateOnly() {
    List<House__c> records = buildDistinct(200);
    records[199].Name = 'CASA 0';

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
      [SELECT COUNT() FROM House__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM House__c WHERE Name = 'Casa 0' LIMIT 1000],
      'El índice 0 debe haberse guardado'
    );
  }

  private static void assertSuccess(Database.DeleteResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar correctamente: ' + result.getErrors()
    );
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.';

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
      'Mensaje de borrado inesperado'
    );
  }

  @IsTest
  static void deleteHouseWithRoomsIsBlocked() {
    House__c house = insertOne('Piso Centro');
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    insert room;

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<House__c>{ house },
      false
    )[0];
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM House__c WHERE Id = :house.Id LIMIT 1],
      'La casa debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Room__c WHERE Id = :room.Id LIMIT 1],
      'La habitación debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteHouseWithoutRoomsSucceeds() {
    House__c house = insertOne('Piso Centro');

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<House__c>{ house },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void deleteSucceedsAfterRemovingRooms() {
    House__c house = insertOne('Piso Centro');
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    insert room;
    delete room;

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<House__c>{ house },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void deleteSucceedsAfterMovingRooms() {
    House__c house = insertOne('Piso Centro');
    House__c other = insertOne('Chalet');
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    insert room;
    room.House__c = other.Id;
    update room;

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<House__c>{ house },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void bulkDeleteBlocksOnlyHousesWithRooms() {
    List<House__c> houses = buildDistinct(200);
    insert houses;
    List<Room__c> rooms = new List<Room__c>();
    for (Integer i = 0; i < 200; i += 2) {
      rooms.add(new Room__c(Name = 'Salón', House__c = houses[i].Id));
    }
    insert rooms;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(houses, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM House__c LIMIT 1000],
      'Deben quedar las 100 casas con habitaciones'
    );
  }
}
