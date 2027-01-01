@IsTest
private with sharing class BookTriggerTest {
  private static final String REQUIRED_MESSAGE = 'El título es obligatorio.';

  private static Book__c insertOne(String name) {
    Book__c record = new Book__c(Name = name, Skip_Author_Guard__c = true);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Book__c>{
        new Book__c(Name = name, Skip_Author_Guard__c = true)
      },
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
  static void insertWithoutTitleFails() {
    TestDataFactory.insertDefaultAuthor();
    Test.startTest();
    Database.SaveResult nullTitle = tryInsert(null);
    Database.SaveResult emptyTitle = tryInsert('');
    Database.SaveResult blankTitle = tryInsert(' \t ');
    Test.stopTest();

    assertError(nullTitle, REQUIRED_MESSAGE);
    assertError(emptyTitle, REQUIRED_MESSAGE);
    assertError(blankTitle, REQUIRED_MESSAGE);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'No debe haberse guardado ningún libro'
    );
  }

  // ---- Título en title case, título normalizado y subtítulo ----

  private static Book__c reloadTitle(Id recordId) {
    return [
      SELECT Id, Name, Normalized_Name__c, Subtitle__c
      FROM Book__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void insertStoresTitleCaseAndNormalizedTitle() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Book__c book = insertOne(' lA iSla\tDeL tEsOrO ');
    Test.stopTest();

    Book__c stored = reloadTitle(book.Id);
    Assert.areEqual(
      'La Isla del Tesoro',
      stored.Name,
      'El título debe quedar en title case'
    );
    Assert.areEqual(
      'isla del tesoro, la',
      stored.Normalized_Name__c,
      'El título normalizado debe calcularse'
    );
  }

  @IsTest
  static void updateWithoutChangingTitleRecalculatesNormalizedTitle() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('La Isla del Tesoro');

    Test.startTest();
    update new Book__c(Id = book.Id, Normalized_Name__c = 'basura');
    Test.stopTest();

    Book__c stored = reloadTitle(book.Id);
    Assert.areEqual(
      'isla del tesoro, la',
      stored.Normalized_Name__c,
      'El valor manual debe sobrescribirse'
    );
    Assert.areEqual(
      'La Isla del Tesoro',
      stored.Name,
      'El título no debe cambiar'
    );
  }

  @IsTest
  static void subtitleIsTitleCasedAndBlankSavesEmpty() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Book__c withSubtitle = new Book__c(
      Name = 'Libro uno',
      Subtitle__c = 'el regreso del rey',
      Skip_Author_Guard__c = true
    );
    Book__c blankSubtitle = new Book__c(
      Name = 'Libro dos',
      Subtitle__c = ' \t ',
      Skip_Author_Guard__c = true
    );
    insert new List<Book__c>{ withSubtitle, blankSubtitle };
    Test.stopTest();

    Assert.areEqual(
      'El Regreso del Rey',
      reloadTitle(withSubtitle.Id).Subtitle__c,
      'El subtítulo debe quedar en title case'
    );
    Assert.isNull(
      reloadTitle(blankSubtitle.Id).Subtitle__c,
      'Un subtítulo solo con espacios debe guardarse vacío'
    );
  }

  // ---- Saga, número en la saga, universo propio y clave única ----

  private static final String MSG_NUMBER_REQUIRED = 'Si el libro pertenece a una saga, indica su número en la saga.';
  private static final String MSG_NUMBER_WITHOUT_SAGA = 'El número en la saga solo se puede indicar si el libro pertenece a una saga.';
  private static final String MSG_OWN_UNIVERSE = 'Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.';
  private static final String MSG_NEGATIVE = 'El número en la saga no puede ser negativo.';
  private static final String MSG_DUPLICATE = 'Ya existe un libro con ese número en esta saga.';

  private static Saga__c newSaga(String name) {
    Saga__c saga = new Saga__c(Name = name);
    insert saga;
    return saga;
  }

  private static Universe__c newUniverse(String name) {
    Universe__c universe = new Universe__c(Name = name);
    insert universe;
    return universe;
  }

  private static Book__c reloadSaga(Id recordId) {
    return [
      SELECT Id, Name, Saga__c, Saga_Number__c, Universe__c, Unique_Key__c
      FROM Book__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static void assertErrors(
    Database.SaveResult result,
    Map<String, String> fieldByMessage
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      fieldByMessage.size(),
      result.getErrors().size(),
      'Número de errores inesperado: ' + result.getErrors()
    );
    Set<String> found = new Set<String>();
    for (Database.Error error : result.getErrors()) {
      Assert.areEqual(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        error.getStatusCode(),
        'Código de estado inesperado: ' + error.getMessage()
      );
      Assert.isTrue(
        fieldByMessage.containsKey(error.getMessage()),
        'Mensaje inesperado: ' + error.getMessage()
      );
      Assert.isTrue(
        new Set<String>(error.getFields())
          .contains(fieldByMessage.get(error.getMessage())),
        'El error debe estar en el campo ' +
        fieldByMessage.get(error.getMessage())
      );
      found.add(error.getMessage());
    }
    Assert.areEqual(
      fieldByMessage.keySet(),
      found,
      'Deben devolverse todos los mensajes esperados'
    );
  }

  private static void assertOneError(
    Database.SaveResult result,
    String message,
    String field
  ) {
    assertErrors(result, new Map<String, String>{ message => field });
  }

  private static Integer countBooksInSaga(Id sagaId) {
    return [SELECT COUNT() FROM Book__c WHERE Saga__c = :sagaId LIMIT 1000];
  }

  @IsTest
  static void sagaWithoutNumberIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new Book__c(
        Name = 'Libro',
        Saga__c = saga.Id,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_NUMBER_REQUIRED, 'Saga_Number__c');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'El libro no debe guardarse'
    );
  }

  @IsTest
  static void numberWithoutSagaIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Test.startTest();
    Database.SaveResult result = Database.insert(
      new Book__c(
        Name = 'Libro',
        Saga_Number__c = 1,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_NUMBER_WITHOUT_SAGA, 'Saga_Number__c');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'El libro no debe guardarse'
    );
  }

  @IsTest
  static void sagaBookWithOwnUniverseIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo A');
    Saga__c withUniverse = new Saga__c(
      Name = 'Saga con universo',
      Universe__c = universe.Id
    );
    insert withUniverse;
    Saga__c withoutUniverse = newSaga('Saga sin universo');

    Test.startTest();
    Database.SaveResult a = Database.insert(
      new Book__c(
        Name = 'Libro A',
        Saga__c = withUniverse.Id,
        Saga_Number__c = 1,
        Universe__c = universe.Id,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Database.SaveResult b = Database.insert(
      new Book__c(
        Name = 'Libro B',
        Saga__c = withoutUniverse.Id,
        Saga_Number__c = 1,
        Universe__c = universe.Id,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    assertOneError(a, MSG_OWN_UNIVERSE, 'Universe__c');
    assertOneError(b, MSG_OWN_UNIVERSE, 'Universe__c');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Ningún libro debe guardarse'
    );
  }

  @IsTest
  static void zeroAndDecimalsAreAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Decimal> numbers = new List<Decimal>{ 0, 0.5, 2.5, 7 };
    List<Book__c> books = new List<Book__c>();
    for (Decimal n : numbers) {
      books.add(
        new Book__c(
          Name = 'Libro ' + n,
          Saga__c = saga.Id,
          Saga_Number__c = n,
          Skip_Author_Guard__c = true
        )
      );
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      4,
      countBooksInSaga(saga.Id),
      'Deben guardarse los 4 libros'
    );
  }

  @IsTest
  static void negativeNumberIsNotCheckedForDuplicates() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        new Book__c(
          Name = 'Libro 1',
          Saga__c = saga.Id,
          Saga_Number__c = -1,
          Skip_Author_Guard__c = true
        ),
        new Book__c(
          Name = 'Libro 2',
          Saga__c = saga.Id,
          Saga_Number__c = -1,
          Skip_Author_Guard__c = true
        )
      },
      false
    );
    Test.stopTest();

    assertOneError(results[0], MSG_NEGATIVE, 'Saga_Number__c');
    assertOneError(results[1], MSG_NEGATIVE, 'Saga_Number__c');
    Assert.areEqual(
      0,
      countBooksInSaga(saga.Id),
      'Ningún libro debe guardarse'
    );
  }

  @IsTest
  static void uniqueKeyHasAgreedFormat() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Book__c b1 = new Book__c(
      Name = 'L1',
      Saga__c = saga.Id,
      Saga_Number__c = 2.5,
      Skip_Author_Guard__c = true
    );
    Book__c b2 = new Book__c(
      Name = 'L2',
      Saga__c = saga.Id,
      Saga_Number__c = 0,
      Skip_Author_Guard__c = true
    );
    Book__c b3 = new Book__c(
      Name = 'L3',
      Saga__c = saga.Id,
      Saga_Number__c = 7,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    insert new List<Book__c>{ b1, b2, b3 };
    Test.stopTest();

    String prefix = String.valueOf(saga.Id);
    Assert.areEqual(18, prefix.length(), 'El Id debe tener 18 caracteres');
    Assert.areEqual(
      prefix + '|2.50',
      reloadSaga(b1.Id).Unique_Key__c,
      'Clave 2.5'
    );
    Assert.areEqual(
      prefix + '|0.00',
      reloadSaga(b2.Id).Unique_Key__c,
      'Clave 0'
    );
    Assert.areEqual(
      prefix + '|7.00',
      reloadSaga(b3.Id).Unique_Key__c,
      'Clave 7'
    );
  }

  @IsTest
  static void uniqueKeyUsesRoundedNumber() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Book__c book = new Book__c(
      Name = 'Libro',
      Saga__c = saga.Id,
      Saga_Number__c = 2.555,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    insert book;
    Test.stopTest();

    Book__c stored = reloadSaga(book.Id);
    Assert.areEqual(2.56, stored.Saga_Number__c, 'El número debe redondearse');
    Assert.areEqual(
      String.valueOf(saga.Id) + '|2.56',
      stored.Unique_Key__c,
      'La clave debe usar el número redondeado'
    );
  }

  @IsTest
  static void uniqueKeyIsAlwaysOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    String expected = String.valueOf(saga.Id) + '|1.00';
    Book__c book = new Book__c(
      Name = 'Libro',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Unique_Key__c = 'manual',
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    insert book;
    Assert.areEqual(
      expected,
      reloadSaga(book.Id).Unique_Key__c,
      'La clave manual debe sobrescribirse al insertar'
    );

    book.Unique_Key__c = 'otro';
    update book;
    Assert.areEqual(
      expected,
      reloadSaga(book.Id).Unique_Key__c,
      'La clave manual debe sobrescribirse al editar'
    );

    Book__c noSaga = new Book__c(
      Name = 'Sin saga',
      Unique_Key__c = 'manual',
      Skip_Author_Guard__c = true
    );
    insert noSaga;
    Test.stopTest();

    Assert.isNull(
      reloadSaga(noSaga.Id).Unique_Key__c,
      'Sin saga la clave debe quedar nula'
    );
  }

  @IsTest
  static void sameNumberInSameSagaIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    insert new Book__c(
      Name = 'A',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new Book__c(
        Name = 'B',
        Saga__c = saga.Id,
        Saga_Number__c = 1,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areNotEqual(
      StatusCode.DUPLICATE_VALUE,
      result.getErrors()[0].getStatusCode(),
      'No debe surgir DUPLICATE_VALUE'
    );
    Assert.areEqual(1, countBooksInSaga(saga.Id), 'Solo A debe estar guardado');
  }

  @IsTest
  static void changingToTakenNumberIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Book__c a = new Book__c(
      Name = 'A',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );
    Book__c b = new Book__c(
      Name = 'B',
      Saga__c = saga.Id,
      Saga_Number__c = 2,
      Skip_Author_Guard__c = true
    );
    insert new List<Book__c>{ a, b };

    Test.startTest();
    b.Saga_Number__c = 1;
    Database.SaveResult result = Database.update(b, false);
    Test.stopTest();

    assertOneError(result, MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areNotEqual(
      StatusCode.DUPLICATE_VALUE,
      result.getErrors()[0].getStatusCode(),
      'No debe surgir DUPLICATE_VALUE'
    );
    Assert.areEqual(
      2,
      reloadSaga(b.Id).Saga_Number__c,
      'B debe seguir con el número 2'
    );
  }

  @IsTest
  static void sameNumberInDifferentSagasIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c s1 = newSaga('Saga 1');
    Saga__c s2 = newSaga('Saga 2');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        new Book__c(
          Name = 'A',
          Saga__c = s1.Id,
          Saga_Number__c = 1,
          Skip_Author_Guard__c = true
        ),
        new Book__c(
          Name = 'B',
          Saga__c = s2.Id,
          Saga_Number__c = 1,
          Skip_Author_Guard__c = true
        )
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(1, countBooksInSaga(s1.Id), 'Un libro en la saga 1');
    Assert.areEqual(1, countBooksInSaga(s2.Id), 'Un libro en la saga 2');
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 3; i++) {
      Integer n = i == 2 ? 1 : i + 1;
      books.add(
        new Book__c(
          Name = 'Libro ' + i,
          Saga__c = saga.Id,
          Saga_Number__c = n,
          Skip_Author_Guard__c = true
        )
      );
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    assertOneError(results[2], MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areEqual(2, countBooksInSaga(saga.Id), 'Deben guardarse 2');
  }

  // ---- Rango en el número de la saga ----

  private static final String MSG_RANGE_ORDER = 'El último número del rango debe ser mayor que el primero.';

  private static Book__c rangeBook(
    String name,
    Id sagaId,
    Decimal firstNumber,
    Decimal lastNumber
  ) {
    return new Book__c(
      Name = name,
      Saga__c = sagaId,
      Saga_Number__c = firstNumber,
      Saga_Number_End__c = lastNumber,
      Skip_Author_Guard__c = true
    );
  }

  @IsTest
  static void rangeEndNotGreaterThanStartIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        rangeBook('Libro 3-1', saga.Id, 3, 1),
        rangeBook('Libro 3-3', saga.Id, 3, 3)
      },
      false
    );
    Test.stopTest();

    assertOneError(results[0], MSG_RANGE_ORDER, 'Saga_Number_End__c');
    assertOneError(results[1], MSG_RANGE_ORDER, 'Saga_Number_End__c');
    Assert.areEqual(
      0,
      countBooksInSaga(saga.Id),
      'Ningún libro debe guardarse'
    );
  }

  @IsTest
  static void negativeRangeShowsOnlyNegativeError() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    Database.SaveResult result = Database.insert(
      rangeBook('Libro', saga.Id, -1, -2),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_NEGATIVE, 'Saga_Number__c');
    Assert.areEqual(0, countBooksInSaga(saga.Id), 'El libro no debe guardarse');
  }

  @IsTest
  static void numbersAndRangesOverlappingARangeAreAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    insert rangeBook('Libro 1-3', saga.Id, 1, 3);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        rangeBook('Libro 1', saga.Id, 1, null),
        rangeBook('Libro 2', saga.Id, 2, null),
        rangeBook('Libro 3', saga.Id, 3, null),
        rangeBook('Libro 1-2', saga.Id, 1, 2),
        rangeBook('Libro 2-4', saga.Id, 2, 4)
      },
      false
    );
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      6,
      countBooksInSaga(saga.Id),
      'Deben guardarse los 6 libros'
    );
  }

  @IsTest
  static void sameRangeInSameSagaIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    insert rangeBook('Libro A', saga.Id, 1, 3);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      rangeBook('Libro B', saga.Id, 1, 3),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areEqual(1, countBooksInSaga(saga.Id), 'Solo A debe estar guardado');
  }

  @IsTest
  static void rangeNumbersAreRoundedBeforeTheRules() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Book__c rounded = rangeBook('Libro A', saga.Id, 1, 2.555);

    Test.startTest();
    Database.SaveResult saved = Database.insert(rounded, false);
    Database.SaveResult rejected = Database.insert(
      rangeBook('Libro B', saga.Id, 1, 1.004),
      false
    );
    Test.stopTest();

    assertSuccess(saved);
    Book__c stored = [
      SELECT Saga_Number_End__c, Unique_Key__c
      FROM Book__c
      WHERE Id = :saved.getId()
      LIMIT 1
    ];
    Assert.areEqual(
      2.56,
      stored.Saga_Number_End__c,
      'El último número debe redondearse'
    );
    Assert.areEqual(
      String.valueOf(saga.Id) + '|1.00|2.56',
      stored.Unique_Key__c,
      'La clave debe incluir los dos números redondeados'
    );
    assertOneError(rejected, MSG_RANGE_ORDER, 'Saga_Number_End__c');
  }

  @IsTest
  static void sagaNumberRangeShowsStoredNumbers() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Book__c> books = new List<Book__c>{
      rangeBook('Libro A', saga.Id, 2, null),
      rangeBook('Libro B', saga.Id, 1, 3),
      rangeBook('Libro C', saga.Id, 2.5, null),
      rangeBook('Libro D', saga.Id, 0.5, 10),
      rangeBook('Libro E', saga.Id, 0, null),
      rangeBook('Libro F', null, null, null)
    };
    List<String> expected = new List<String>{
      '2',
      '1-3',
      '2,5',
      '0,5-10',
      '0',
      null
    };

    Test.startTest();
    insert books;
    Test.stopTest();

    Map<Id, Book__c> stored = new Map<Id, Book__c>(
      [
        SELECT Saga_Number_Range__c
        FROM Book__c
        WHERE Id IN :books
        LIMIT 10
      ]
    );
    for (Integer i = 0; i < books.size(); i++) {
      Assert.areEqual(
        expected[i],
        stored.get(books[i].Id).Saga_Number_Range__c,
        'Números en la saga de ' + books[i].Name
      );
    }
  }

  @IsTest
  static void reversedRangeWithoutSagaShowsMissingSagaOnBothNumbers() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Database.SaveResult result = Database.insert(
      rangeBook('Libro', null, 3, 1),
      false
    );
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      2,
      result.getErrors().size(),
      'Se esperaban dos errores: ' + result.getErrors()
    );
    Set<String> fields = new Set<String>();
    for (Database.Error error : result.getErrors()) {
      Assert.areEqual(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        error.getStatusCode(),
        'Código de estado inesperado: ' + error.getMessage()
      );
      Assert.areEqual(
        MSG_NUMBER_WITHOUT_SAGA,
        error.getMessage(),
        'Mensaje inesperado'
      );
      fields.addAll(error.getFields());
    }
    Assert.areEqual(
      new Set<String>{ 'Saga_Number__c', 'Saga_Number_End__c' },
      fields,
      'Debe haber un error en cada número'
    );
  }

  @IsTest
  static void zeroToZeroRangeIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    Database.SaveResult result = Database.insert(
      rangeBook('Libro', saga.Id, 0, 0),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_RANGE_ORDER, 'Saga_Number_End__c');
    Assert.areEqual(0, countBooksInSaga(saga.Id), 'El libro no debe guardarse');
  }

  @IsTest
  static void repeatedZeroInSameSagaIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    insert rangeBook('Libro A', saga.Id, 0, null);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      rangeBook('Libro B', saga.Id, 0, null),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areEqual(
      1,
      countBooksInSaga(saga.Id),
      'En la saga debe quedar un solo libro'
    );
  }

  @IsTest
  static void sameInvalidRangeTwiceInOneLoadShowsOnlyOrderError() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        rangeBook('Libro A', saga.Id, 3, 1),
        rangeBook('Libro B', saga.Id, 3, 1)
      },
      false
    );
    Test.stopTest();

    assertOneError(results[0], MSG_RANGE_ORDER, 'Saga_Number_End__c');
    assertOneError(results[1], MSG_RANGE_ORDER, 'Saga_Number_End__c');
    Assert.areEqual(
      0,
      countBooksInSaga(saga.Id),
      'Ningún libro debe guardarse'
    );
  }

  // ---- Borrado de libros con ediciones ----

  private static final String MSG_DELETE_BLOCKED = 'No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.';

  private static Edition__c newEdition(String name) {
    Edition__c edition = new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert edition;
    return edition;
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo del borrado');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de estado inesperado: ' + error.getMessage()
    );
    Assert.areNotEqual(
      StatusCode.DELETE_FAILED,
      error.getStatusCode(),
      'No debe surgir DELETE_FAILED'
    );
    Assert.areEqual(
      0,
      error.getFields().size(),
      'El error debe ser de registro, sin campo'
    );
    Assert.areEqual(
      MSG_DELETE_BLOCKED,
      error.getMessage(),
      'Mensaje inesperado'
    );
  }

  @IsTest
  static void deleteBookWithEditionIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Las Dos Torres');
    Edition__c edition = newEdition('Edición A');
    insert new Book_Edition__c(Book__c = book.Id, Edition__c = edition.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Edition__c WHERE Book__c = :book.Id LIMIT 1],
      'El vínculo con la edición debe seguir existiendo'
    );
  }

  // ---- Borrado de libros que están en listas ----

  private static final String MSG_DELETE_IN_LISTS = 'No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.';

  private static Book_List__c newList(String name) {
    Book_List__c list1 = new Book_List__c(Name = name);
    insert list1;
    return list1;
  }

  private static Book_List_Item__c newItem(
    Book_List__c bookList,
    Book__c book,
    Integer position
  ) {
    Book_List_Item__c item = new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = position
    );
    insert item;
    return item;
  }

  private static void assertDeleteBlockedWith(
    Database.DeleteResult result,
    String message
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo del borrado');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de estado inesperado: ' + error.getMessage()
    );
    Assert.areEqual(
      0,
      error.getFields().size(),
      'El error debe ser de registro, sin campo'
    );
    Assert.areEqual(message, error.getMessage(), 'Mensaje inesperado');
  }

  @IsTest
  static void deletingBookInListIsBlocked() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    Author__c author = new Author__c(Name = 'Herbert');
    insert author;
    insert new Book_Author__c(Book__c = book.Id, Author__c = author.Id);
    Book_List__c bookList = newList('Lista A');
    Book_List_Item__c item = newItem(bookList, book, 1);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlockedWith(result, MSG_DELETE_IN_LISTS);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List_Item__c WHERE Id = :item.Id LIMIT 1],
      'El elemento de lista debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Book__c = :book.Id AND Author__c != :defaultAuthor.Id
        LIMIT 1
      ],
      'El Libro-Autor debe seguir existiendo'
    );
  }

  @IsTest
  static void bookWithEditionsAndListsShowsOnlyEditionsMessage() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    Edition__c edition = newEdition('Edición A');
    insert new Book_Edition__c(Book__c = book.Id, Edition__c = edition.Id);
    newItem(newList('Lista A'), book, 1);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlockedWith(result, MSG_DELETE_BLOCKED);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
  }

  // ---- Control de alta directa y VV.AA. automático ----

  private static final String MSG_GUARD = 'Los libros solo se pueden crear con el alta de libros, no directamente.';
  private static final String MSG_NO_DEFAULT_AUTHOR = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.';

  private static void assertRecordError(
    Database.SaveResult result,
    String message
  ) {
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
      'Código de estado inesperado: ' + error.getMessage()
    );
    Assert.areEqual(
      0,
      error.getFields().size(),
      'El error debe ser de registro, sin campo'
    );
    Assert.areEqual(message, error.getMessage(), 'Mensaje inesperado');
  }

  @IsTest
  static void skipFlagInsertWithoutDefaultAuthorIsRejected() {
    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book__c>{
        new Book__c(Name = 'Libro', Skip_Author_Guard__c = true)
      },
      false
    )[0];
    Test.stopTest();

    assertRecordError(result, MSG_NO_DEFAULT_AUTHOR);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'No debe existir ningún libro'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c LIMIT 1000],
      'No debe existir ningún Libro-Autor'
    );
  }

  @IsTest
  static void bulkSkipFlagInsertLinksOneDefaultAuthorEach() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 3; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book__c
        WHERE Skip_Author_Guard__c = TRUE
        LIMIT 1000
      ],
      'Ningún libro debe quedar con la marca a verdadero'
    );
    List<Book_Author__c> links = [
      SELECT Book__c, Author__c, Role__c
      FROM Book_Author__c
      LIMIT 1000
    ];
    Assert.areEqual(3, links.size(), 'Debe haber 3 Libro-Autor');
    Set<Id> bookIds = new Set<Id>();
    for (Book_Author__c link : links) {
      Assert.areEqual(
        defaultAuthor.Id,
        link.Author__c,
        'Todos deben ser de VV.AA.'
      );
      Assert.areEqual('Author', link.Role__c, 'El rol debe ser Author');
      bookIds.add(link.Book__c);
    }
    Assert.areEqual(3, bookIds.size(), 'Debe haber un vínculo por libro');
  }

  @IsTest
  static void bulkInsertWithoutSkipFlagIsRejected() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 3; i++) {
      books.add(
        new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = i != 1)
      );
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    assertSuccess(results[0]);
    assertRecordError(results[1], MSG_GUARD);
    assertSuccess(results[2]);
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Deben existir los 2 libros con la marca'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c WHERE Name = 'Libro 1' LIMIT 1000],
      'El título del libro rechazado no debe guardarse'
    );
    List<Book_Author__c> links = [
      SELECT Book__c, Author__c, Role__c
      FROM Book_Author__c
      LIMIT 1000
    ];
    Assert.areEqual(2, links.size(), 'Debe haber 2 Libro-Autor');
    Set<Id> bookIds = new Set<Id>();
    for (Book_Author__c link : links) {
      Assert.areEqual(
        defaultAuthor.Id,
        link.Author__c,
        'Todos deben ser de VV.AA.'
      );
      Assert.areEqual('Author', link.Role__c, 'El rol debe ser Author');
      bookIds.add(link.Book__c);
    }
    Assert.areEqual(
      new Set<Id>{ results[0].getId(), results[2].getId() },
      bookIds,
      'Cada libro guardado debe tener su vínculo'
    );
  }

  // ---- Libros duplicados por autor ----

  private static Author__c newAuthorNamed(String name) {
    Author__c author = new Author__c(Name = name);
    insert author;
    return author;
  }

  private static void linkAuthor(Id bookId, Id authorId) {
    insert new Book_Author__c(Book__c = bookId, Author__c = authorId);
  }

  private static String storedName(Id bookId) {
    return [SELECT Name FROM Book__c WHERE Id = :bookId LIMIT 1].Name;
  }

  private static String duplicateTitleMessage(String author, String title) {
    return author + ' ya tiene otro libro con este título: «' + title + '».';
  }

  @IsTest
  static void renameToTitleOfOtherBookOfSameAuthorIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c isla = insertOne('La Isla');
    Book__c faro = insertOne('El Faro');
    linkAuthor(isla.Id, ana.Id);
    linkAuthor(faro.Id, ana.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = faro.Id, Name = 'la isla') },
      false
    )[0];
    Test.stopTest();

    assertError(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual(
      'El Faro',
      storedName(faro.Id),
      'El título no debe cambiar'
    );
  }

  private static Book__c insertWith(
    String name,
    String subtitle,
    Boolean isComic
  ) {
    Book__c record = new Book__c(
      Name = name,
      Subtitle__c = subtitle,
      Is_Comic__c = isComic,
      Skip_Author_Guard__c = true
    );
    insert record;
    return record;
  }

  private static Boolean storedIsComic(Id bookId) {
    return [SELECT Is_Comic__c FROM Book__c WHERE Id = :bookId LIMIT 1]
    .Is_Comic__c;
  }

  @IsTest
  static void renameToTitleKeptByLaterBookOfSameLoadIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c faro = insertWith('El Faro', 'Búsqueda del Norte', false);
    Book__c isla = insertWith('La Isla', 'Búsqueda del Norte', false);
    linkAuthor(isla.Id, ana.Id);
    linkAuthor(faro.Id, ana.Id);

    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Book__c>{
        new Book__c(Id = faro.Id, Name = 'La Isla'),
        new Book__c(Id = isla.Id, Subtitle__c = 'Busqueda del Norte')
      },
      false
    );
    Test.stopTest();

    assertError(
      results[0],
      'Ana Pérez ya tiene otro libro con este título y subtítulo: «La Isla: Busqueda del Norte».'
    );
    assertSuccess(results[1]);
    Assert.areEqual(
      'El Faro',
      storedName(faro.Id),
      'El título del rechazado no debe cambiar'
    );
    Assert.areEqual(
      'Busqueda del Norte',
      reloadTitle(isla.Id).Subtitle__c,
      'El subtítulo sin tilde debe guardarse'
    );
  }

  @IsTest
  static void swappingComicFlagBetweenSameTitleBooksInOneLoadSavesBoth() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c comic = insertWith('La Isla', null, true);
    Book__c book = insertWith('La Isla', null, false);
    linkAuthor(comic.Id, ana.Id);
    linkAuthor(book.Id, ana.Id);

    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Book__c>{
        new Book__c(Id = comic.Id, Is_Comic__c = false),
        new Book__c(Id = book.Id, Is_Comic__c = true)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.isFalse(storedIsComic(comic.Id), 'El cómic debe pasar a libro');
    Assert.isTrue(storedIsComic(book.Id), 'El libro debe pasar a cómic');
  }

  @IsTest
  static void uncheckingComicIntoSameTitleBookIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c comic = insertWith('La Isla', null, true);
    Book__c book = insertWith('La Isla', null, false);
    linkAuthor(comic.Id, ana.Id);
    linkAuthor(book.Id, ana.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = comic.Id, Is_Comic__c = false) },
      false
    )[0];
    Test.stopTest();

    assertError(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.isTrue(storedIsComic(comic.Id), 'Debe seguir siendo cómic');
  }

  @IsTest
  static void renameNamesFirstCollidingTitleInAlphabeticalOrder() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    // La regla impide crear el choque directamente: se restaura un borrado
    Book__c accented = insertOne('La Ísla');
    linkAuthor(accented.Id, ana.Id);
    delete accented;
    Book__c plain = insertOne('La Isla');
    linkAuthor(plain.Id, ana.Id);
    undelete accented;
    Book__c third = insertOne('El Faro');
    linkAuthor(third.Id, ana.Id);
    Assert.areEqual(
      3,
      [SELECT COUNT() FROM Book_Author__c WHERE Author__c = :ana.Id LIMIT 10],
      'Preparación: Ana debe tener los tres libros'
    );

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = third.Id, Name = 'La Isla') },
      false
    )[0];
    Test.stopTest();

    assertError(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual(
      'El Faro',
      storedName(third.Id),
      'El título no debe cambiar'
    );
  }

  @IsTest
  static void changingSubtitleToOneOfSameTitleBookIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c first = insertWith('Inventario Uno', 'Primera Parte', false);
    Book__c second = insertWith('Inventario Uno', 'Segunda Parte', false);
    linkAuthor(first.Id, ana.Id);
    linkAuthor(second.Id, ana.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{
        new Book__c(Id = second.Id, Subtitle__c = 'Primera Parte')
      },
      false
    )[0];
    Test.stopTest();

    assertError(
      result,
      'Ana Pérez ya tiene otro libro con este título y subtítulo: «Inventario Uno: Primera Parte».'
    );
    Assert.areEqual(
      'Segunda Parte',
      reloadTitle(second.Id).Subtitle__c,
      'El subtítulo no debe cambiar'
    );
  }

  @IsTest
  static void severalAuthorsWithSameComicAndSubtitleAreListed() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Author__c luis = newAuthorNamed('Luis Gil');
    Book__c anaComic = insertWith('Inventario Uno', 'Primera Parte', true);
    Book__c luisComic = insertWith('Inventario Uno', 'Primera Parte', true);
    Book__c shared = insertWith('El Faro', 'Primera Parte', true);
    linkAuthor(anaComic.Id, ana.Id);
    linkAuthor(luisComic.Id, luis.Id);
    linkAuthor(shared.Id, ana.Id);
    linkAuthor(shared.Id, luis.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = shared.Id, Name = 'Inventario Uno') },
      false
    )[0];
    Test.stopTest();

    assertError(
      result,
      'Ya hay otros cómics con este título y subtítulo: Ana Pérez («Inventario Uno: Primera Parte»); Luis Gil («Inventario Uno: Primera Parte»).'
    );
    Assert.areEqual(
      'El Faro',
      storedName(shared.Id),
      'El título no debe cambiar'
    );
  }

  @IsTest
  static void severalAuthorsAreSortedIgnoringAccents() {
    TestDataFactory.insertDefaultAuthor();
    Author__c alvaro = newAuthorNamed('Álvaro Ruiz');
    Author__c luis = newAuthorNamed('Luis Gil');
    Book__c alvaroBook = insertOne('La Isla');
    Book__c luisBook = insertOne('La Isla');
    Book__c shared = insertOne('El Faro');
    linkAuthor(alvaroBook.Id, alvaro.Id);
    linkAuthor(luisBook.Id, luis.Id);
    linkAuthor(shared.Id, luis.Id);
    linkAuthor(shared.Id, alvaro.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = shared.Id, Name = 'La Isla') },
      false
    )[0];
    Test.stopTest();

    assertError(
      result,
      'Ya hay otros libros con este título: Álvaro Ruiz («La Isla»); Luis Gil («La Isla»).'
    );
    Assert.areEqual(
      'El Faro',
      storedName(shared.Id),
      'El título no debe cambiar'
    );
  }

  @IsTest
  static void sameBatchSecondRenameToSameTitleIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c first = insertOne('Libro A');
    Book__c second = insertOne('Libro B');
    linkAuthor(first.Id, ana.Id);
    linkAuthor(second.Id, ana.Id);

    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Book__c>{
        new Book__c(Id = first.Id, Name = 'La Isla'),
        new Book__c(Id = second.Id, Name = 'la isla')
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertError(results[1], duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual('La Isla', storedName(first.Id), 'El primero se renombra');
    Assert.areEqual('Libro B', storedName(second.Id), 'El segundo no cambia');
  }

  @IsTest
  static void renameOfDefaultAuthorBookToSameTitleIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    insertOne('La Isla');
    Book__c faro = insertOne('El Faro');

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{ new Book__c(Id = faro.Id, Name = 'la isla') },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(
      'La Isla',
      storedName(faro.Id),
      'El título nuevo se guarda'
    );
  }

  @IsTest
  static void loadMixingOwnAuthorAndDefaultAuthorBooksSavesAll() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    Book__c faro = insertOne('El Faro');
    Book__c first = insertOne('Antología Uno');
    Book__c second = insertOne('Antología Dos');
    linkAuthor(faro.Id, ana.Id);

    Test.startTest();
    List<Database.SaveResult> results = Database.update(
      new List<Book__c>{
        new Book__c(Id = faro.Id, Name = 'La Isla'),
        new Book__c(Id = first.Id, Subtitle__c = 'Segunda Parte'),
        new Book__c(Id = second.Id, Name = 'Antología Tres')
      },
      false
    );
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual('La Isla', storedName(faro.Id), 'El Faro se renombra');
    Assert.areEqual(
      'Antología Uno',
      storedName(first.Id),
      'El título de la primera antología no cambia'
    );
    Assert.areEqual(
      'Antología Tres',
      storedName(second.Id),
      'La segunda antología se renombra'
    );
    Assert.areEqual(
      'Segunda Parte',
      reloadTitle(first.Id).Subtitle__c,
      'El subtítulo nuevo debe guardarse'
    );
  }

  @IsTest
  static void bulkRenameOf200BooksToDistinctTitlesSavesAll() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthorNamed('Ana Pérez');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Book__c book : books) {
      links.add(new Book_Author__c(Book__c = book.Id, Author__c = ana.Id));
    }
    insert links;
    List<Book__c> changes = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      changes.add(new Book__c(Id = books[i].Id, Name = 'Nuevo ' + i));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.update(changes, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Book__c WHERE Name LIKE 'Nuevo %' LIMIT 1000],
      'Deben renombrarse los 200 libros'
    );
  }

  // ---- Borrado automático de sagas y universos vacíos ----

  private static Saga__c newSagaIn(String name, Id universeId) {
    Saga__c saga = new Saga__c(Name = name, Universe__c = universeId);
    insert saga;
    return saga;
  }

  private static Book__c newBookInSaga(
    String name,
    Id sagaId,
    Decimal sagaNumber
  ) {
    Book__c book = new Book__c(
      Name = name,
      Saga__c = sagaId,
      Saga_Number__c = sagaNumber,
      Skip_Author_Guard__c = true
    );
    insert book;
    return book;
  }

  private static Boolean sagaExists(Id sagaId) {
    return [SELECT COUNT() FROM Saga__c WHERE Id = :sagaId LIMIT 1] == 1;
  }

  private static Boolean universeExists(Id universeId) {
    return [SELECT COUNT() FROM Universe__c WHERE Id = :universeId LIMIT 1] ==
      1;
  }

  @IsTest
  static void deletingLastBookOfSagaDeletesSagaAndUniverse() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo U');
    Saga__c saga = newSagaIn('Saga S', universe.Id);
    Book__c bookA = newBookInSaga('Libro A', saga.Id, 1);

    Test.startTest();
    delete bookA;
    Test.stopTest();

    Assert.isFalse(sagaExists(saga.Id), 'La saga vacía debe borrarse');
    Assert.isFalse(
      universeExists(universe.Id),
      'El universo que se queda vacío debe borrarse'
    );
  }

  @IsTest
  static void deletingBookKeepsSagaWithOtherBooks() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga S');
    Book__c bookA = newBookInSaga('Libro A', saga.Id, 1);
    newBookInSaga('Libro B', saga.Id, 2);

    Test.startTest();
    delete bookA;
    Test.stopTest();

    Assert.isTrue(sagaExists(saga.Id), 'La saga con otro libro debe seguir');
  }

  @IsTest
  static void movingBookToAnotherSagaDeletesPreviousEmptySaga() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga1 = newSaga('Saga 1');
    Saga__c saga2 = newSaga('Saga 2');
    Book__c bookA = newBookInSaga('Libro A', saga1.Id, 1);
    newBookInSaga('Libro B', saga2.Id, 1);

    Test.startTest();
    update new Book__c(Id = bookA.Id, Saga__c = saga2.Id, Saga_Number__c = 2);
    Test.stopTest();

    Assert.isFalse(
      sagaExists(saga1.Id),
      'La saga anterior vacía debe borrarse'
    );
    Assert.isTrue(sagaExists(saga2.Id), 'La saga nueva debe seguir');
    Assert.areEqual(
      saga2.Id,
      reloadSaga(bookA.Id).Saga__c,
      'El libro debe estar en la saga nueva'
    );
  }

  @IsTest
  static void swappingBooksBetweenSagasInOneUpdateKeepsBothSagas() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga1 = newSaga('Saga 1');
    Saga__c saga2 = newSaga('Saga 2');
    Book__c bookA = newBookInSaga('Libro A', saga1.Id, 1);
    Book__c bookB = newBookInSaga('Libro B', saga2.Id, 1);

    Test.startTest();
    update new List<Book__c>{
      new Book__c(Id = bookA.Id, Saga__c = saga2.Id),
      new Book__c(Id = bookB.Id, Saga__c = saga1.Id)
    };
    Test.stopTest();

    Assert.isTrue(sagaExists(saga1.Id), 'La saga 1 debe seguir existiendo');
    Assert.isTrue(sagaExists(saga2.Id), 'La saga 2 debe seguir existiendo');
  }

  @IsTest
  static void deletingLastBookWithOwnUniverseDeletesUniverse() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo U');
    Book__c bookA = new Book__c(
      Name = 'Libro A',
      Universe__c = universe.Id,
      Skip_Author_Guard__c = true
    );
    insert bookA;

    Test.startTest();
    delete bookA;
    Test.stopTest();

    Assert.isFalse(
      universeExists(universe.Id),
      'El universo sin contenido debe borrarse'
    );
  }

  @IsTest
  static void movingLastBookFromSagaToOwnUniverseDeletesSagaKeepsUniverse() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo U');
    Saga__c saga = newSagaIn('Saga S', universe.Id);
    Book__c bookA = newBookInSaga('Libro A', saga.Id, 1);

    Test.startTest();
    update new Book__c(
      Id = bookA.Id,
      Saga__c = null,
      Saga_Number__c = null,
      Universe__c = universe.Id
    );
    Test.stopTest();

    Assert.isFalse(sagaExists(saga.Id), 'La saga vacía debe borrarse');
    Assert.isTrue(
      universeExists(universe.Id),
      'El universo con el libro propio debe seguir'
    );
  }

  @IsTest
  static void universeWithOwnBookSurvivesWhenItsSagaIsEmptied() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo U');
    Saga__c saga1 = newSagaIn('Saga 1', universe.Id);
    Book__c bookA = newBookInSaga('Libro A', saga1.Id, 1);
    insert new Book__c(
      Name = 'Libro X',
      Universe__c = universe.Id,
      Skip_Author_Guard__c = true
    );

    Test.startTest();
    delete bookA;
    Test.stopTest();

    Assert.isFalse(sagaExists(saga1.Id), 'La saga vacía debe borrarse');
    Assert.isTrue(
      universeExists(universe.Id),
      'El universo con libro propio debe seguir'
    );
  }

  @IsTest
  static void untouchedEmptySagaOfSameUniverseSurvives() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo U');
    Saga__c saga1 = newSagaIn('Saga 1', universe.Id);
    Saga__c saga0 = newSagaIn('Saga 0', universe.Id);
    Book__c bookA = newBookInSaga('Libro A', saga1.Id, 1);

    Test.startTest();
    delete bookA;
    Test.stopTest();

    Assert.isFalse(
      sagaExists(saga1.Id),
      'La saga que pierde su libro se borra'
    );
    Assert.isTrue(
      sagaExists(saga0.Id),
      'La saga vacía que no ha perdido nada debe seguir'
    );
    Assert.isTrue(
      universeExists(universe.Id),
      'El universo con una saga debe seguir'
    );
  }

  @IsTest
  static void bulkDeleteOf200BooksDeletesTheirSagasAndUniverses() {
    TestDataFactory.insertDefaultAuthor();
    List<Universe__c> universes = new List<Universe__c>();
    for (Integer i = 0; i < 200; i++) {
      universes.add(
        new Universe__c(Name = 'Universo ' + String.valueOf(i).leftPad(3, '0'))
      );
    }
    insert universes;
    List<Saga__c> sagas = new List<Saga__c>();
    for (Integer i = 0; i < 200; i++) {
      sagas.add(
        new Saga__c(
          Name = 'Saga ' + String.valueOf(i).leftPad(3, '0'),
          Universe__c = universes[i].Id
        )
      );
    }
    insert sagas;
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(
        new Book__c(
          Name = 'Libro ' + String.valueOf(i).leftPad(3, '0'),
          Saga__c = sagas[i].Id,
          Saga_Number__c = 1,
          Skip_Author_Guard__c = true
        )
      );
    }
    insert books;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(books, false);
    Test.stopTest();

    for (Database.DeleteResult result : results) {
      Assert.isTrue(
        result.isSuccess(),
        'Se esperaba borrar correctamente: ' + result.getErrors()
      );
    }
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Saga__c LIMIT 1000],
      'No debe quedar ninguna de las 200 sagas'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Universe__c LIMIT 1000],
      'No debe quedar ninguno de los 200 universos'
    );
  }
}
