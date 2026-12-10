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
  static void keyHasParentIdAndLowercasedTrimmedName() {
    setup();
    Bookcase__c bookcase = new Bookcase__c(
      Name = ' Librería Grande ',
      Room__c = room1.Id
    );

    Test.startTest();
    insert bookcase;
    Test.stopTest();

    Bookcase__c saved = [
      SELECT Name, Unique_Key__c
      FROM Bookcase__c
      WHERE Id = :bookcase.Id
      LIMIT 1
    ];
    Assert.areEqual('Librería Grande', saved.Name, 'El nombre debe recortarse');
    Assert.areEqual(
      String.valueOf(room1.Id) + '|librería grande',
      saved.Unique_Key__c,
      'Clave inesperada'
    );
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
  static void accentsCount() {
    setup();

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Bookcase__c>{
        new Bookcase__c(Name = 'Librería', Room__c = room1.Id),
        new Bookcase__c(Name = 'Libreria', Room__c = room1.Id)
      },
      false
    );
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess(), 'Debe guardarse con acento');
    Assert.isTrue(results[1].isSuccess(), 'Debe guardarse sin acento');
  }

  @IsTest
  static void sameNameInDifferentRoomIsAllowed() {
    setup();

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Bookcase__c>{
        new Bookcase__c(Name = 'Librería', Room__c = room1.Id),
        new Bookcase__c(Name = 'Librería', Room__c = room2.Id)
      },
      false
    );
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess(), 'Debe guardarse en R1');
    Assert.isTrue(results[1].isSuccess(), 'Debe guardarse en R2');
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
  static void moveToRoomWithSameNameIsRejected() {
    setup();
    Bookcase__c inR2 = new Bookcase__c(Name = 'Librería', Room__c = room2.Id);
    Bookcase__c vitrina = new Bookcase__c(Name = 'Vitrina', Room__c = room2.Id);
    insert new List<Bookcase__c>{
      new Bookcase__c(Name = 'Librería', Room__c = room1.Id),
      inR2,
      vitrina
    };

    inR2.Room__c = room1.Id;
    vitrina.Room__c = room1.Id;
    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Bookcase__c>{ inR2, vitrina },
      false
    );
    Test.stopTest();

    assertError(results[0], DUPLICATE_MESSAGE);
    Assert.isTrue(results[1].isSuccess(), 'Vitrina debe poder moverse');
    Bookcase__c moved = [
      SELECT Unique_Key__c
      FROM Bookcase__c
      WHERE Id = :vitrina.Id
      LIMIT 1
    ];
    Assert.areEqual(
      String.valueOf(room1.Id) + '|vitrina',
      moved.Unique_Key__c,
      'La clave debe recalcularse con la nueva habitación'
    );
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

  @IsTest
  static void bulkDistinctNamesSucceed() {
    setup();
    List<Bookcase__c> bookcases = buildDistinct(room1, 200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(bookcases, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      Assert.isTrue(
        result.isSuccess(),
        'Se esperaba guardar: ' + result.getErrors()
      );
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Bookcase__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    setup();
    List<Bookcase__c> bookcases = buildDistinct(room1, 200);
    bookcases[199].Name = 'ESTANTERÍA 0';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(bookcases, false);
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
      [SELECT COUNT() FROM Bookcase__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Bookcase__c
        WHERE Name = 'Estantería 0'
        LIMIT 1000
      ],
      'El índice 0 debe haberse guardado'
    );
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
  static void deleteBookcaseWithoutShelvesSucceeds() {
    setup();
    Bookcase__c bookcase = new Bookcase__c(Name = 'Vacía', Room__c = room1.Id);
    insert bookcase;

    Test.startTest();
    Database.DeleteResult result = Database.delete(bookcase, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'Debe borrarse: ' + result.getErrors());
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Bookcase__c WHERE Id = :bookcase.Id LIMIT 1],
      'La estantería debe haberse borrado'
    );
  }

  @IsTest
  static void deleteSucceedsAfterMovingShelves() {
    setup();
    Bookcase__c source = new Bookcase__c(Name = 'Origen', Room__c = room1.Id);
    Bookcase__c target = new Bookcase__c(Name = 'Destino', Room__c = room1.Id);
    insert new List<Bookcase__c>{ source, target };
    Shelf__c shelf = new Shelf__c(Name = 'Balda 1', Bookcase__c = source.Id);
    insert shelf;

    shelf.Bookcase__c = target.Id;
    update shelf;

    Test.startTest();
    Database.DeleteResult result = Database.delete(source, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'Debe borrarse: ' + result.getErrors());
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Bookcase__c WHERE Id = :source.Id LIMIT 1],
      'La estantería de origen debe haberse borrado'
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
