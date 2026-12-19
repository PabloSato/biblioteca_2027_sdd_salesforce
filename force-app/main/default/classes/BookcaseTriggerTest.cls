@IsTest
private with sharing class BookcaseTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una estantería con ese nombre en esta habitación.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Room__c room1;
  private static Room__c room2;

  private static void setup() {
    House__c house = new House__c(Name = 'H');
    insert house;
    room1 = new Room__c(Name = 'R1', House__c = house.Id);
    room2 = new Room__c(Name = 'R2', House__c = house.Id);
    insert new List<Room__c>{ room1, room2 };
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

  private static List<Bookcase__c> buildDistinct(Room__c room, Integer count) {
    List<Bookcase__c> bookcases = new List<Bookcase__c>();
    for (Integer i = 0; i < count; i++) {
      bookcases.add(
        new Bookcase__c(Name = 'Estantería ' + i, Room__c = room.Id)
      );
    }
    return bookcases;
  }

  @IsTest
  static void duplicateInSameRoomShowsBookcaseMessage() {
    setup();
    insert new Bookcase__c(Name = 'Librería', Room__c = room1.Id);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Bookcase__c>{
        new Bookcase__c(Name = 'LIBRERÍA', Room__c = room1.Id)
      },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
  }

  @IsTest
  static void renameToSiblingNameIsRejected() {
    setup();
    Bookcase__c vitrina = new Bookcase__c(Name = 'Vitrina', Room__c = room1.Id);
    insert new List<Bookcase__c>{
      new Bookcase__c(Name = 'Librería', Room__c = room1.Id),
      vitrina
    };

    vitrina.Name = 'librería';
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Bookcase__c>{ vitrina },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
  }

  @IsTest
  static void blankNameIsRejected() {
    setup();

    Test.startTest();
    Database.SaveResult nullName = Database.insert(
      new List<Bookcase__c>{ new Bookcase__c(Name = null, Room__c = room1.Id) },
      false
    )[0];
    Database.SaveResult blankName = Database.insert(
      new List<Bookcase__c>{
        new Bookcase__c(Name = '   ', Room__c = room1.Id)
      },
      false
    )[0];
    Test.stopTest();

    assertError(nullName, REQUIRED_MESSAGE);
    assertError(blankName, REQUIRED_MESSAGE);
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de borrarla.';

  @IsTest
  static void deleteBookcaseWithShelvesIsBlocked() {
    setup();
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Con baldas',
      Room__c = room1.Id
    );
    insert bookcase;
    Shelf__c shelf = new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase.Id);
    insert shelf;

    Test.startTest();
    Database.DeleteResult result = Database.delete(bookcase, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(1, result.getErrors().size(), 'Se esperaba un solo error');
    Assert.areEqual(
      DELETE_MESSAGE,
      result.getErrors()[0].getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Bookcase__c WHERE Id = :bookcase.Id LIMIT 1],
      'La estantería debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Shelf__c WHERE Id = :shelf.Id LIMIT 1],
      'La balda debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyBookcasesWithShelves() {
    setup();
    List<Bookcase__c> bookcases = buildDistinct(room1, 200);
    insert bookcases;
    List<Shelf__c> shelves = new List<Shelf__c>();
    for (Integer i = 0; i < 200; i += 2) {
      shelves.add(new Shelf__c(Name = 'Balda', Bookcase__c = bookcases[i].Id));
    }
    insert shelves;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(bookcases, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        Assert.isFalse(results[i].isSuccess(), 'Debe fallar el índice ' + i);
        Assert.areEqual(1, results[i].getErrors().size(), 'Un solo error');
        Assert.areEqual(
          DELETE_MESSAGE,
          results[i].getErrors()[0].getMessage(),
          'Mensaje de error inesperado'
        );
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Debe borrarse: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Bookcase__c LIMIT 1000],
      'Deben quedar 100 estanterías'
    );
  }
}
