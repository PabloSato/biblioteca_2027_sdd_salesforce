@IsTest
private class EditionTriggerTest {
  private static final String NAME_REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String ISBN_FORMAT_MESSAGE = 'El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.';
  private static final String ISBN_DUPLICATE_MESSAGE = 'Ya existe una edición con ese ISBN.';
  private static final String PAGES_MESSAGE = 'Las páginas deben ser un número entero mayor que 0.';
  private static final String NUMBER_REQUIRES_COLLECTION_MESSAGE = 'El nº en la colección solo se puede indicar si la edición pertenece a una colección.';
  private static final String NUMBER_POSITIVE_MESSAGE = 'El nº en la colección debe ser un número entero mayor que 0.';
  private static final String ISBN_A = '9788497592208';
  private static final String ISBN_B = '9788437604947';

  private static Edition__c buildEdition(String name, String isbn) {
    return new Edition__c(
      Name = name,
      ISBN__c = isbn,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
  }

  private static Collection__c insertCollection(String name) {
    Collection__c collection = new Collection__c(Name = name);
    insert collection;
    return collection;
  }

  private static Database.SaveResult tryInsert(Edition__c edition) {
    return Database.insert(new List<Edition__c>{ edition }, false)[0];
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static void assertRejected(
    Database.SaveResult result,
    StatusCode expectedCode,
    String field,
    String message
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba rechazo en ' + field);
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      expectedCode,
      error.getStatusCode(),
      'StatusCode inesperado: ' + error.getMessage()
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains(field),
      'El error debe estar en el campo ' + field
    );
    if (message != null) {
      Assert.areEqual(message, error.getMessage(), 'Mensaje inesperado');
    }
  }

  private static void assertValidationError(
    Database.SaveResult result,
    String field,
    String message
  ) {
    assertRejected(
      result,
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      field,
      message
    );
  }

  @IsTest
  static void nameIsTrimmed() {
    Test.startTest();
    Database.SaveResult result = tryInsert(
      buildEdition('  Cien años de soledad  ', null)
    );
    Test.stopTest();

    assertSuccess(result);
    Edition__c stored = [
      SELECT Name
      FROM Edition__c
      WHERE Id = :result.getId()
    ];
    Assert.areEqual(
      'Cien años de soledad',
      stored.Name,
      'El nombre debe guardarse sin espacios laterales'
    );
  }

  @IsTest
  static void blankNameIsRejected() {
    Test.startTest();
    Database.SaveResult result = tryInsert(buildEdition('   ', null));
    Test.stopTest();

    assertValidationError(result, 'Name', NAME_REQUIRED_MESSAGE);
  }

  @IsTest
  static void sameNameIsAllowed() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('Cien años de soledad', null),
        buildEdition('Cien años de soledad', null)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Edition__c WHERE Name = 'Cien años de soledad'],
      'Deben existir las dos ediciones'
    );
  }

  @IsTest
  static void validIsbnsSave() {
    List<String> isbns = new List<String>{
      '8437604947',
      '843760494X',
      '9788437604947'
    };
    List<Edition__c> editions = new List<Edition__c>();
    for (String isbn : isbns) {
      editions.add(buildEdition('Edición ' + isbn, isbn));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    Set<String> stored = new Set<String>();
    for (Edition__c e : [
      SELECT ISBN__c
      FROM Edition__c
      WHERE ISBN__c IN :isbns
    ]) {
      stored.add(e.ISBN__c);
    }
    for (Integer i = 0; i < results.size(); i++) {
      assertSuccess(results[i]);
      Assert.isTrue(
        stored.contains(isbns[i]),
        'El ISBN debe guardarse tal cual: ' + isbns[i]
      );
    }
  }

  @IsTest
  static void malformedIsbnIsRejected() {
    List<String> malformed = new List<String>{
      '843760494x',
      '84-376-0494-7',
      '97884376049',
      '978843760494 ',
      '84376049X7'
    };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (String isbn : malformed) {
      results.add(tryInsert(buildEdition('Mal formado', isbn)));
    }
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      assertValidationError(results[i], 'ISBN__c', ISBN_FORMAT_MESSAGE);
    }
  }

  @IsTest
  static void editionsWithoutIsbnAreAllowed() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('Sin ISBN uno', null),
        buildEdition('Sin ISBN dos', null)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
  }

  @IsTest
  static void duplicateIsbnIsRejected() {
    insert buildEdition('E1', ISBN_A);

    Test.startTest();
    Database.SaveResult result = tryInsert(buildEdition('E2', ISBN_A));
    Test.stopTest();

    assertValidationError(result, 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
  }

  @IsTest
  static void changingIsbnToTakenOneIsRejected() {
    Edition__c first = buildEdition('E1', ISBN_A);
    Edition__c second = buildEdition('E2', ISBN_B);
    insert new List<Edition__c>{ first, second };

    second.ISBN__c = ISBN_A;
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Edition__c>{ second },
      false
    )[0];
    Test.stopTest();

    assertValidationError(result, 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
    Assert.areEqual(
      ISBN_B,
      [SELECT ISBN__c FROM Edition__c WHERE Id = :second.Id].ISBN__c,
      'E2 debe conservar su ISBN'
    );
  }

  @IsTest
  static void editingOtherFieldsSaves() {
    Edition__c edition = buildEdition('E1', ISBN_A);
    insert edition;

    edition.Pages__c = 450;
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Edition__c>{ edition },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Edition__c stored = [
      SELECT Pages__c, ISBN__c
      FROM Edition__c
      WHERE Id = :edition.Id
    ];
    Assert.areEqual(450, stored.Pages__c, 'Las páginas deben actualizarse');
    Assert.areEqual(ISBN_A, stored.ISBN__c, 'El ISBN no debe cambiar');
  }

  @IsTest
  static void malformedDuplicateIsbnShowsOnlyFormatError() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('M1', '843760494x'),
        buildEdition('M2', '843760494x')
      },
      false
    );
    Test.stopTest();

    assertValidationError(results[0], 'ISBN__c', ISBN_FORMAT_MESSAGE);
    assertValidationError(results[1], 'ISBN__c', ISBN_FORMAT_MESSAGE);
  }

  @IsTest
  static void pagesMustBePositiveInteger() {
    List<Decimal> invalid = new List<Decimal>{ 0, -5, 2.5 };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (Decimal pages : invalid) {
      Edition__c edition = buildEdition('Páginas', null);
      edition.Pages__c = pages;
      results.add(tryInsert(edition));
    }
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertValidationError(result, 'Pages__c', PAGES_MESSAGE);
    }
  }

  @IsTest
  static void pagesAreRequired() {
    Edition__c edition = buildEdition('Sin páginas', null);
    edition.Pages__c = null;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertRejected(result, StatusCode.REQUIRED_FIELD_MISSING, 'Pages__c', null);
  }

  @IsTest
  static void editionTypeIsRequired() {
    Edition__c edition = buildEdition('Sin tipo', null);
    edition.Edition_Type__c = null;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertRejected(
      result,
      StatusCode.REQUIRED_FIELD_MISSING,
      'Edition_Type__c',
      null
    );
  }

  @IsTest
  static void languagesDefaultToSpanish() {
    Edition__c edition = buildEdition('Idiomas', null);

    Test.startTest();
    insert edition;
    Test.stopTest();

    Assert.areEqual(
      'Spanish',
      [SELECT Languages__c FROM Edition__c WHERE Id = :edition.Id].Languages__c,
      'Idiomas debe valer Spanish por defecto'
    );
  }

  @IsTest
  static void collectionNumberWithoutCollectionIsRejected() {
    Edition__c edition = buildEdition('Sin colección', null);
    edition.Collection_Number__c = 3;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertValidationError(
      result,
      'Collection_Number__c',
      NUMBER_REQUIRES_COLLECTION_MESSAGE
    );
  }

  @IsTest
  static void collectionNumberMustBePositiveInteger() {
    Collection__c collection = insertCollection('Austral');
    List<Decimal> invalid = new List<Decimal>{ 0, -1, 1.5 };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (Decimal value : invalid) {
      Edition__c edition = buildEdition('Con colección', null);
      edition.Collection__c = collection.Id;
      edition.Collection_Number__c = value;
      results.add(tryInsert(edition));
    }
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertValidationError(
        result,
        'Collection_Number__c',
        NUMBER_POSITIVE_MESSAGE
      );
    }
  }

  @IsTest
  static void collectionNumberIsOptionalAndNotUnique() {
    Collection__c collection = insertCollection('Austral');
    List<Decimal> numbers = new List<Decimal>{ null, 1, 2, 7, 2 };
    List<Edition__c> editions = new List<Edition__c>();
    for (Decimal value : numbers) {
      Edition__c edition = buildEdition('Número ' + value, null);
      edition.Collection__c = collection.Id;
      edition.Collection_Number__c = value;
      editions.add(edition);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      5,
      [SELECT COUNT() FROM Edition__c WHERE Collection__c = :collection.Id],
      'Deben guardarse las cinco ediciones'
    );
  }

  private static String bulkIsbn(Integer index) {
    return '978' + String.valueOf(1000000 + index);
  }

  @IsTest
  static void bulkDistinctIsbnsSave() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      editions.add(buildEdition('Bulk ' + i, bulkIsbn(i)));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben guardarse las 200 ediciones'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateIsbnOnly() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      String isbn = i == 199 ? bulkIsbn(0) : bulkIsbn(i);
      editions.add(buildEdition('Bulk ' + i, isbn));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    assertSuccess(results[0]);
    for (Integer i = 1; i < 199; i++) {
      Assert.isTrue(results[i].isSuccess(), 'Debe guardarse el índice ' + i);
    }
    assertValidationError(results[199], 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben guardarse 199 ediciones'
    );
  }

  private static final String DELETE_WITH_COPIES_MESSAGE = 'No se puede borrar esta edición porque tiene copias. Bórralas o asígnalas a otra edición antes de borrarla.';

  private static Shelf__c insertShelf() {
    House__c house = new House__c(Name = 'Casa');
    insert house;
    Room__c room = new Room__c(Name = 'Sala', House__c = house.Id);
    insert room;
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Estantería',
      Room__c = room.Id
    );
    insert bookcase;
    Shelf__c shelf = new Shelf__c(Name = 'Balda', Bookcase__c = bookcase.Id);
    insert shelf;
    return shelf;
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba rechazo al borrar');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'StatusCode inesperado: ' + error.getMessage()
    );
    Assert.isTrue(error.getFields().isEmpty(), 'El error no debe ser de campo');
    Assert.areEqual(
      DELETE_WITH_COPIES_MESSAGE,
      error.getMessage(),
      'Mensaje inesperado'
    );
  }

  @IsTest
  static void deleteEditionWithCopyIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Shelf__c shelf = insertShelf();
    Edition__c edition = buildEdition('E1', null);
    insert edition;
    Book__c book = new Book__c(Name = 'Libro', Skip_Author_Guard__c = true);
    insert book;
    insert new Book_Edition__c(Edition__c = edition.Id, Book__c = book.Id);
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = shelf.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Edition__c>{ edition },
      false
    )[0];
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'La edición debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c = :edition.Id],
      'El Libro-Edición debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Copy__c WHERE Edition__c = :edition.Id],
      'La copia debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteEditionWithoutCopiesSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Edition__c edition = buildEdition('E1', null);
    insert edition;
    Book__c book = new Book__c(Name = 'Libro', Skip_Author_Guard__c = true);
    insert book;
    insert new Book_Edition__c(Edition__c = edition.Id, Book__c = book.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Edition__c>{ edition },
      false
    )[0];
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'La edición no debe existir'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c WHERE Book__c = :book.Id],
      'El Libro-Edición no debe existir'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteEditionSucceedsAfterMovingCopy() {
    Shelf__c shelf = insertShelf();
    Edition__c first = buildEdition('E1', null);
    Edition__c second = buildEdition('E2', null);
    insert new List<Edition__c>{ first, second };
    Copy__c copy = new Copy__c(Edition__c = first.Id, Shelf__c = shelf.Id);
    insert copy;

    Test.startTest();
    copy.Edition__c = second.Id;
    Database.SaveResult updateResult = Database.update(
      new List<Copy__c>{ copy },
      false
    )[0];
    Database.DeleteResult result = Database.delete(
      new List<Edition__c>{ first },
      false
    )[0];
    Test.stopTest();

    assertSuccess(updateResult);
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :first.Id],
      'E1 no debe existir'
    );
    Assert.areEqual(
      second.Id,
      [SELECT Edition__c FROM Copy__c WHERE Id = :copy.Id].Edition__c,
      'La copia debe estar en E2'
    );
  }

  @IsTest
  static void deleteEditionSucceedsAfterDeletingCopy() {
    Shelf__c shelf = insertShelf();
    Edition__c edition = buildEdition('E1', null);
    insert edition;
    Copy__c copy = new Copy__c(Edition__c = edition.Id, Shelf__c = shelf.Id);
    insert copy;

    Test.startTest();
    delete copy;
    Database.DeleteResult result = Database.delete(
      new List<Edition__c>{ edition },
      false
    )[0];
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'La edición no debe existir'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyEditionsWithCopies() {
    Shelf__c shelf = insertShelf();
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      editions.add(buildEdition('Bulk ' + i, bulkIsbn(i)));
    }
    insert editions;
    List<Copy__c> copies = new List<Copy__c>();
    for (Integer i = 0; i < 200; i += 2) {
      copies.add(new Copy__c(Edition__c = editions[i].Id, Shelf__c = shelf.Id));
    }
    insert copies;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(editions, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Debe borrarse el índice ' + i + ': ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben quedar 100 ediciones'
    );
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Copy__c WHERE Shelf__c = :shelf.Id],
      'Deben quedar 100 copias'
    );
  }

  // ---- Control de alta directa ----

  private static final String GUARD_MESSAGE = 'Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.';

  private static void assertGuardRejected(Database.SaveResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'StatusCode inesperado: ' + error.getMessage()
    );
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser de registro, sin campo'
    );
    Assert.areEqual(GUARD_MESSAGE, error.getMessage(), 'Mensaje inesperado');
  }

  @IsTest
  static void insertWithoutSkipFlagIsRejected() {
    Edition__c edition = buildEdition('Sin marca', null);
    edition.Skip_Copy_Guard__c = false;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertGuardRejected(result);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c LIMIT 1000],
      'No debe existir ninguna edición'
    );
  }

  @IsTest
  static void insertWithSkipFlagSavesAndClearsFlag() {
    Edition__c edition = buildEdition('Con marca', null);
    edition.Skip_Copy_Guard__c = true;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertSuccess(result);
    Assert.isFalse(
      [
        SELECT Skip_Copy_Guard__c
        FROM Edition__c
        WHERE Id = :result.getId()
        LIMIT 1
      ]
      .Skip_Copy_Guard__c,
      'La marca no debe quedar guardada a verdadero'
    );
  }

  @IsTest
  static void updateClearsSkipFlag() {
    Edition__c edition = buildEdition('Con marca', null);
    insert edition;

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Edition__c>{
        new Edition__c(Id = edition.Id, Skip_Copy_Guard__c = true)
      },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.isFalse(
      [SELECT Skip_Copy_Guard__c FROM Edition__c WHERE Id = :edition.Id LIMIT 1]
      .Skip_Copy_Guard__c,
      'La marca no debe quedar guardada a verdadero tras actualizar'
    );
  }

  @IsTest
  static void bulkInsertWithoutSkipFlagIsRejected() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      Edition__c edition = buildEdition('Guard ' + i, null);
      edition.Skip_Copy_Guard__c = Math.mod(i, 2) == 0;
      editions.add(edition);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertSuccess(results[i]);
      } else {
        assertGuardRejected(results[i]);
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Guard %' LIMIT 1000],
      'Deben existir las 100 ediciones con marca'
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Edition__c
        WHERE Skip_Copy_Guard__c = TRUE
        LIMIT 1000
      ],
      'Ninguna edición debe quedar con la marca a verdadero'
    );
  }
}
