@IsTest
private with sharing class ShelfTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una balda con ese nombre en esta estantería.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Bookcase__c bookcase1;
  private static Bookcase__c bookcase2;

  private static void setup() {
    House__c house = new House__c(Name = 'H');
    insert house;
    Room__c room = new Room__c(Name = 'R', House__c = house.Id);
    insert room;
    bookcase1 = new Bookcase__c(Name = 'B1', Room__c = room.Id);
    bookcase2 = new Bookcase__c(Name = 'B2', Room__c = room.Id);
    insert new List<Bookcase__c>{ bookcase1, bookcase2 };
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

  private static List<Shelf__c> buildDistinct(
    Bookcase__c bookcase,
    Integer count
  ) {
    List<Shelf__c> shelves = new List<Shelf__c>();
    for (Integer i = 0; i < count; i++) {
      shelves.add(new Shelf__c(Name = 'Balda ' + i, Bookcase__c = bookcase.Id));
    }
    return shelves;
  }

  @IsTest
  static void duplicateInSameBookcaseShowsShelfMessage() {
    setup();
    insert new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Shelf__c>{
        new Shelf__c(Name = 'BALDA 1', Bookcase__c = bookcase1.Id)
      },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
  }

  @IsTest
  static void renameToSiblingNameIsRejected() {
    setup();
    Shelf__c second = new Shelf__c(
      Name = 'Balda 2',
      Bookcase__c = bookcase1.Id
    );
    insert new List<Shelf__c>{
      new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id),
      second
    };

    second.Name = 'balda 1';
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Shelf__c>{ second },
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
      new List<Shelf__c>{
        new Shelf__c(Name = null, Bookcase__c = bookcase1.Id)
      },
      false
    )[0];
    Database.SaveResult blankName = Database.insert(
      new List<Shelf__c>{
        new Shelf__c(Name = '   ', Bookcase__c = bookcase1.Id)
      },
      false
    )[0];
    Test.stopTest();

    assertError(nullName, REQUIRED_MESSAGE);
    assertError(blankName, REQUIRED_MESSAGE);
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.';

  private static Edition__c newEdition() {
    Edition__c edition = new Edition__c(
      Name = 'Edición',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert edition;
    return edition;
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de error inesperado'
    );
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser a nivel de registro'
    );
    Assert.areEqual(DELETE_MESSAGE, error.getMessage(), 'Mensaje inesperado');
  }

  @IsTest
  static void deleteShelfWithCopyIsBlocked() {
    setup();
    Edition__c edition = newEdition();
    Shelf__c shelf = new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id);
    insert shelf;
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = shelf.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(shelf, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Shelf__c WHERE Id = :shelf.Id LIMIT 1],
      'La balda debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Copy__c WHERE Shelf__c = :shelf.Id LIMIT 1],
      'La copia debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyShelvesWithCopies() {
    setup();
    Edition__c edition = newEdition();
    List<Shelf__c> shelves = buildDistinct(bookcase1, 200);
    insert shelves;
    List<Copy__c> copies = new List<Copy__c>();
    for (Integer i = 0; i < 200; i += 2) {
      copies.add(
        new Copy__c(Edition__c = edition.Id, Shelf__c = shelves[i].Id)
      );
    }
    insert copies;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(shelves, false);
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
      [SELECT COUNT() FROM Shelf__c LIMIT 1000],
      'Deben quedar 100 baldas'
    );
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Copy__c LIMIT 1000],
      'Deben quedar 100 copias'
    );
  }
}
