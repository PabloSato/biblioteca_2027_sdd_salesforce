@IsTest
private class EditionTriggerTest {
  private static final String NAME_REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String ISBN_FORMAT_MESSAGE = 'El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.';
  private static final String ISBN_DUPLICATE_MESSAGE = 'Ya existe una edición con ese ISBN.';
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
  static void blankNameIsRejected() {
    Test.startTest();
    Database.SaveResult result = tryInsert(buildEdition(' \t ', null));
    Test.stopTest();

    assertValidationError(result, 'Name', NAME_REQUIRED_MESSAGE);
  }

  private static Edition__c reloadName(Id recordId) {
    return [
      SELECT Id, Name, Normalized_Name__c
      FROM Edition__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void insertStoresTitleCaseAndNormalizedName() {
    Test.startTest();
    Database.SaveResult result = tryInsert(
      buildEdition('edición de BOLSILLO', null)
    );
    Test.stopTest();

    assertSuccess(result);
    Edition__c stored = reloadName(result.getId());
    Assert.areEqual(
      'Edición de Bolsillo',
      stored.Name,
      'El nombre debe quedar en title case'
    );
    Assert.areEqual(
      'edicion de bolsillo',
      stored.Normalized_Name__c,
      'El nombre normalizado debe calcularse'
    );
  }

  @IsTest
  static void updateWithoutChangingNameRecalculatesNormalizedName() {
    Edition__c edition = buildEdition('edición de BOLSILLO', null);
    insert edition;

    Test.startTest();
    update new Edition__c(Id = edition.Id, Normalized_Name__c = 'basura');
    Test.stopTest();

    Assert.areEqual(
      'edicion de bolsillo',
      reloadName(edition.Id).Normalized_Name__c,
      'El valor manual debe sobrescribirse'
    );
  }

  @IsTest
  static void editionNamesAreNotUnique() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('La Edición', null),
        buildEdition('la edicion', null)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(
      'edicion, la',
      reloadName(results[0].getId()).Normalized_Name__c,
      'Normalizado de la primera'
    );
    Assert.areEqual(
      'edicion, la',
      reloadName(results[1].getId()).Normalized_Name__c,
      'Normalizado de la segunda'
    );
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

  private static String bulkIsbn(Integer index) {
    return '978' + String.valueOf(1000000 + index);
  }

  @IsTest
  static void bulkRejectsLaterDuplicateIsbnOnly() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 3; i++) {
      String isbn = i == 2 ? bulkIsbn(0) : bulkIsbn(i);
      editions.add(buildEdition('Bulk ' + i, isbn));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    assertValidationError(results[2], 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben guardarse 2 ediciones'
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
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer k = 0; k < 100; k++) {
      books.add(
        new Book__c(Name = 'Libro lote ' + k, Skip_Author_Guard__c = true)
      );
    }
    insert books;
    List<Book_Edition__c> oddLinks = new List<Book_Edition__c>();
    for (Integer k = 0; k < 100; k++) {
      oddLinks.add(
        new Book_Edition__c(
          Book__c = books[k].Id,
          Edition__c = editions[2 * k + 1].Id,
          Is_Default__c = true
        )
      );
    }
    insert oddLinks;
    List<Book_Edition__c> evenLinks = new List<Book_Edition__c>();
    for (Integer k = 0; k < 100; k++) {
      evenLinks.add(
        new Book_Edition__c(
          Book__c = books[k].Id,
          Edition__c = editions[2 * k].Id,
          Is_Default__c = false
        )
      );
    }
    insert evenLinks;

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
    Map<Id, List<Book_Edition__c>> linksByBook = new Map<Id, List<Book_Edition__c>>();
    for (Book_Edition__c link : [
      SELECT Id, Book__c, Edition__c, Is_Default__c
      FROM Book_Edition__c
      WHERE Book__c IN :books
    ]) {
      if (!linksByBook.containsKey(link.Book__c)) {
        linksByBook.put(link.Book__c, new List<Book_Edition__c>());
      }
      linksByBook.get(link.Book__c).add(link);
    }
    for (Integer k = 0; k < 100; k++) {
      List<Book_Edition__c> links = linksByBook.get(books[k].Id);
      Assert.areEqual(
        1,
        links.size(),
        'El libro ' + k + ' debe tener un vínculo'
      );
      Assert.areEqual(
        editions[2 * k].Id,
        links[0].Edition__c,
        'El vínculo que queda es el de la edición par, libro ' + k
      );
      Assert.isTrue(
        links[0].Is_Default__c,
        'El vínculo que queda debe estar marcado, libro ' + k
      );
    }
  }

  @IsTest
  static void deleteAnthologyWithoutCopiesMovesDefaultMarks() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = new Book__c(Name = 'Libro A', Skip_Author_Guard__c = true);
    Book__c bookB = new Book__c(Name = 'Libro B', Skip_Author_Guard__c = true);
    Book__c bookC = new Book__c(Name = 'Libro C', Skip_Author_Guard__c = true);
    insert new List<Book__c>{ bookA, bookB, bookC };
    Edition__c anthology = buildEdition('Antologia', null);
    Edition__c editionA2 = buildEdition('Edicion A2', null);
    Edition__c editionA3 = buildEdition('Edicion A3', null);
    Edition__c editionB0 = buildEdition('Edicion B0', null);
    insert new List<Edition__c>{ anthology, editionA2, editionA3, editionB0 };

    insert new Book_Edition__c(
      Book__c = bookA.Id,
      Edition__c = anthology.Id,
      Is_Default__c = true
    );
    Book_Edition__c linkA2 = new Book_Edition__c(
      Book__c = bookA.Id,
      Edition__c = editionA2.Id,
      Is_Default__c = false
    );
    insert linkA2;
    Book_Edition__c linkA3 = new Book_Edition__c(
      Book__c = bookA.Id,
      Edition__c = editionA3.Id,
      Is_Default__c = false
    );
    insert linkA3;
    Book_Edition__c linkB0 = new Book_Edition__c(
      Book__c = bookB.Id,
      Edition__c = editionB0.Id,
      Is_Default__c = true
    );
    insert linkB0;
    insert new Book_Edition__c(
      Book__c = bookB.Id,
      Edition__c = anthology.Id,
      Is_Default__c = false
    );
    insert new Book_Edition__c(
      Book__c = bookC.Id,
      Edition__c = anthology.Id,
      Is_Default__c = true
    );

    Test.startTest();
    delete anthology;
    Test.stopTest();

    Assert.isTrue(
      [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :linkA2.Id]
      .Is_Default__c,
      'A2, el más antiguo que queda de A, debe quedar marcado'
    );
    Assert.isFalse(
      [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :linkA3.Id]
      .Is_Default__c,
      'A3 no debe quedar marcado'
    );
    Assert.isTrue(
      [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :linkB0.Id]
      .Is_Default__c,
      'B0 debe seguir marcado'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c WHERE Book__c = :bookC.Id],
      'El libro C no debe tener vínculos'
    );
  }

  @IsTest
  static void changingCollectionDeletesPreviousEmptiedCollection() {
    Collection__c collection1 = new Collection__c(Name = 'Colección 1');
    Collection__c collection2 = new Collection__c(Name = 'Colección 2');
    insert new List<Collection__c>{ collection1, collection2 };
    Edition__c edition1 = buildEdition('E1', null);
    edition1.Collection__c = collection1.Id;
    Edition__c edition2 = buildEdition('E2', null);
    edition2.Collection__c = collection2.Id;
    insert new List<Edition__c>{ edition1, edition2 };

    Test.startTest();
    update new Edition__c(Id = edition1.Id, Collection__c = collection2.Id);
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Collection__c WHERE Id = :collection1.Id],
      'La colección anterior vacía debe borrarse'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c WHERE Id = :collection2.Id],
      'La colección nueva debe seguir existiendo'
    );
    Assert.areEqual(
      collection2.Id,
      [SELECT Collection__c FROM Edition__c WHERE Id = :edition1.Id]
      .Collection__c,
      'La edición debe estar en la colección nueva'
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
}
