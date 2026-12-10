@IsTest
private with sharing class RoomTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una habitación con ese nombre en esta casa.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static House__c newHouse() {
    House__c house = new House__c(Name = 'H');
    insert house;
    return house;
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

  private static List<Room__c> buildDistinct(House__c house, Integer count) {
    List<Room__c> rooms = new List<Room__c>();
    for (Integer i = 0; i < count; i++) {
      rooms.add(new Room__c(Name = 'Habitación ' + i, House__c = house.Id));
    }
    return rooms;
  }

  @IsTest
  static void duplicateInSameHouseShowsRoomMessage() {
    House__c house = newHouse();
    insert new Room__c(Name = 'Salón', House__c = house.Id);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Room__c>{ new Room__c(Name = 'Salón', House__c = house.Id) },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
  }

  @IsTest
  static void blankNameIsRejected() {
    House__c house = newHouse();

    Test.startTest();
    Database.SaveResult nullName = Database.insert(
      new List<Room__c>{ new Room__c(Name = null, House__c = house.Id) },
      false
    )[0];
    Database.SaveResult blankName = Database.insert(
      new List<Room__c>{ new Room__c(Name = '   ', House__c = house.Id) },
      false
    )[0];
    Test.stopTest();

    assertError(nullName, REQUIRED_MESSAGE);
    assertError(blankName, REQUIRED_MESSAGE);
  }

  @IsTest
  static void bulkDistinctNamesSucceed() {
    House__c house = newHouse();
    List<Room__c> rooms = buildDistinct(house, 200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(rooms, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      Assert.isTrue(
        result.isSuccess(),
        'Se esperaba guardar: ' + result.getErrors()
      );
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Room__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    House__c house = newHouse();
    List<Room__c> rooms = buildDistinct(house, 200);
    rooms[199].Name = 'HABITACIÓN 0';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(rooms, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertError(results[i], DUPLICATE_MESSAGE);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Se esperaba guardar: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Room__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Room__c
        WHERE Name = 'Habitación 0'
        LIMIT 1000
      ],
      'El índice 0 debe haberse guardado'
    );
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.';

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
  static void deleteRoomWithBookcasesIsBlocked() {
    House__c house = newHouse();
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    insert room;
    insert new Bookcase__c(Name = 'Librería', Room__c = room.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Room__c>{ room },
      false
    )[0];
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Room__c WHERE Id = :room.Id LIMIT 1000],
      'La habitación debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Bookcase__c WHERE Room__c = :room.Id LIMIT 1000],
      'La estantería debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteRoomWithoutBookcasesSucceeds() {
    House__c house = newHouse();
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    insert room;

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Room__c>{ room },
      false
    )[0];
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Room__c WHERE Id = :room.Id LIMIT 1000],
      'La habitación debe haberse borrado'
    );
  }

  @IsTest
  static void deleteSucceedsAfterMovingBookcases() {
    House__c house = newHouse();
    Room__c room = new Room__c(Name = 'Salón', House__c = house.Id);
    Room__c other = new Room__c(Name = 'Despacho', House__c = house.Id);
    insert new List<Room__c>{ room, other };
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Librería',
      Room__c = room.Id
    );
    insert bookcase;

    bookcase.Room__c = other.Id;
    update bookcase;
    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Room__c>{ room },
      false
    )[0];
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Bookcase__c WHERE Room__c = :other.Id LIMIT 1000],
      'La estantería debe seguir en la otra habitación'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyRoomsWithBookcases() {
    House__c house = newHouse();
    List<Room__c> rooms = buildDistinct(house, 200);
    insert rooms;
    List<Bookcase__c> bookcases = new List<Bookcase__c>();
    for (Integer i = 0; i < rooms.size(); i += 2) {
      bookcases.add(new Bookcase__c(Name = 'Librería', Room__c = rooms[i].Id));
    }
    insert bookcases;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(rooms, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Se esperaba borrar: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Room__c LIMIT 1000],
      'Deben quedar 100 habitaciones'
    );
  }
}
