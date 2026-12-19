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
  static void keyHasParentIdAndLowercasedTrimmedName() {
    setup();
    Shelf__c shelf = new Shelf__c(
      Name = ' Balda Alta ',
      Bookcase__c = bookcase1.Id
    );

    Test.startTest();
    insert shelf;
    Test.stopTest();

    Shelf__c saved = [
      SELECT Name, Unique_Key__c
      FROM Shelf__c
      WHERE Id = :shelf.Id
      LIMIT 1
    ];
    Assert.areEqual('Balda Alta', saved.Name, 'El nombre debe recortarse');
    Assert.areEqual(
      String.valueOf(bookcase1.Id) + '|balda alta',
      saved.Unique_Key__c,
      'Clave inesperada'
    );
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
  static void accentsCount() {
    setup();

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Shelf__c>{
        new Shelf__c(Name = 'Balda Única', Bookcase__c = bookcase1.Id),
        new Shelf__c(Name = 'Balda Unica', Bookcase__c = bookcase1.Id)
      },
      false
    );
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess(), 'Debe guardarse con acento');
    Assert.isTrue(results[1].isSuccess(), 'Debe guardarse sin acento');
  }

  @IsTest
  static void sameNameInDifferentBookcaseIsAllowed() {
    setup();

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Shelf__c>{
        new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id),
        new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase2.Id)
      },
      false
    );
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess(), 'Debe guardarse en B1');
    Assert.isTrue(results[1].isSuccess(), 'Debe guardarse en B2');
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
  static void moveToBookcaseWithSameNameIsRejected() {
    setup();
    Shelf__c inB2 = new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase2.Id);
    Shelf__c third = new Shelf__c(Name = 'Balda 3', Bookcase__c = bookcase2.Id);
    insert new List<Shelf__c>{
      new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id),
      inB2,
      third
    };

    inB2.Bookcase__c = bookcase1.Id;
    third.Bookcase__c = bookcase1.Id;
    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Shelf__c>{ inB2, third },
      false
    );
    Test.stopTest();

    assertError(results[0], DUPLICATE_MESSAGE);
    Assert.isTrue(results[1].isSuccess(), 'Balda 3 debe poder moverse');
    Shelf__c moved = [
      SELECT Unique_Key__c
      FROM Shelf__c
      WHERE Id = :third.Id
      LIMIT 1
    ];
    Assert.areEqual(
      String.valueOf(bookcase1.Id) + '|balda 3',
      moved.Unique_Key__c,
      'La clave debe recalcularse con la nueva estantería'
    );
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

  @IsTest
  static void bulkDistinctNamesSucceed() {
    setup();
    List<Shelf__c> shelves = buildDistinct(bookcase1, 200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(shelves, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      Assert.isTrue(
        result.isSuccess(),
        'Se esperaba guardar: ' + result.getErrors()
      );
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Shelf__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    setup();
    List<Shelf__c> shelves = buildDistinct(bookcase1, 200);
    shelves[199].Name = 'BALDA 0';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(shelves, false);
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
      [SELECT COUNT() FROM Shelf__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Shelf__c WHERE Name = 'Balda 0' LIMIT 1000],
      'El índice 0 debe haberse guardado'
    );
  }

  @IsTest
  static void deleteShelfSucceeds() {
    setup();
    Shelf__c shelf = new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id);
    insert shelf;

    Test.startTest();
    Database.DeleteResult result = Database.delete(shelf, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'Una balda debe poder borrarse');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Shelf__c WHERE Id = :shelf.Id LIMIT 1],
      'La balda debe haberse borrado'
    );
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
  static void deleteShelfSucceedsAfterMovingCopy() {
    setup();
    Edition__c edition = newEdition();
    Shelf__c shelf1 = new Shelf__c(
      Name = 'Balda 1',
      Bookcase__c = bookcase1.Id
    );
    Shelf__c shelf2 = new Shelf__c(
      Name = 'Balda 2',
      Bookcase__c = bookcase1.Id
    );
    insert new List<Shelf__c>{ shelf1, shelf2 };
    Copy__c copy = new Copy__c(Edition__c = edition.Id, Shelf__c = shelf1.Id);
    insert copy;

    copy.Shelf__c = shelf2.Id;
    Database.SaveResult moved = Database.update(copy, false);
    Assert.isTrue(moved.isSuccess(), 'La copia debe poder moverse');

    Test.startTest();
    Database.DeleteResult result = Database.delete(shelf1, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'La balda vacía debe poder borrarse');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Shelf__c WHERE Id = :shelf1.Id LIMIT 1],
      'La balda debe haberse borrado'
    );
    Copy__c saved = [
      SELECT Shelf__c
      FROM Copy__c
      WHERE Id = :copy.Id
      LIMIT 1
    ];
    Assert.areEqual(shelf2.Id, saved.Shelf__c, 'La copia debe estar en S2');
  }

  @IsTest
  static void deleteShelfSucceedsAfterDeletingCopy() {
    setup();
    Edition__c edition = newEdition();
    Shelf__c shelf = new Shelf__c(Name = 'Balda 1', Bookcase__c = bookcase1.Id);
    insert shelf;
    Copy__c copy = new Copy__c(Edition__c = edition.Id, Shelf__c = shelf.Id);
    insert copy;
    delete copy;

    Test.startTest();
    Database.DeleteResult result = Database.delete(shelf, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'La balda sin copias debe borrarse');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Shelf__c WHERE Id = :shelf.Id LIMIT 1],
      'La balda debe haberse borrado'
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
