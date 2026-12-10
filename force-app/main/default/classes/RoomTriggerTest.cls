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
}
