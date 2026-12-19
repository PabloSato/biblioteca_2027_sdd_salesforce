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

  private static Book__c reload(Id recordId) {
    return [
      SELECT Id, Name, Reading_Status__c, Is_Comic__c, Tags__c
      FROM Book__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void insertWithoutTitleFails() {
    TestDataFactory.insertDefaultAuthor();
    Test.startTest();
    Database.SaveResult nullTitle = tryInsert(null);
    Database.SaveResult emptyTitle = tryInsert('');
    Database.SaveResult blankTitle = tryInsert('   ');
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

  @IsTest
  static void updateToBlankTitleFails() {
    TestDataFactory.insertDefaultAuthor();
    Book__c record = insertOne('El Hobbit');

    Test.startTest();
    record.Name = '   ';
    Database.SaveResult result = Database.update(record, false);
    Test.stopTest();

    assertError(result, REQUIRED_MESSAGE);
    Assert.areEqual(
      'El Hobbit',
      reload(record.Id).Name,
      'El título guardado no debe cambiar'
    );
  }

  @IsTest
  static void titleIsStoredTrimmed() {
    TestDataFactory.insertDefaultAuthor();
    Book__c record = insertOne(' El Hobbit ');
    Assert.areEqual(
      'El Hobbit',
      reload(record.Id).Name,
      'El título debe guardarse sin espacios en los extremos'
    );

    Test.startTest();
    record.Name = ' El Silmarillion ';
    update record;
    Test.stopTest();

    Assert.areEqual(
      'El Silmarillion',
      reload(record.Id).Name,
      'El título actualizado debe guardarse recortado'
    );
  }

  @IsTest
  static void innerSpacesAreKept() {
    TestDataFactory.insertDefaultAuthor();
    Book__c record = insertOne('El  Hobbit');

    Assert.areEqual(
      'El  Hobbit',
      reload(record.Id).Name,
      'Los espacios interiores deben conservarse'
    );
  }

  @IsTest
  static void sameTitleTwiceIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Test.startTest();
    Database.SaveResult first = tryInsert('Dune');
    Database.SaveResult second = tryInsert('Dune');
    Database.SaveResult third = tryInsert('dune');
    Test.stopTest();

    assertSuccess(first);
    assertSuccess(second);
    assertSuccess(third);
    Assert.areEqual(
      3,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Los tres libros deben guardarse'
    );
  }

  @IsTest
  static void readingStatusDefaultsToPending() {
    TestDataFactory.insertDefaultAuthor();
    Book__c record = insertOne('Dune');

    Assert.areEqual(
      'Pending',
      reload(record.Id).Reading_Status__c,
      'Sin valor, el estado de lectura debe ser Pending'
    );
  }

  @IsTest
  static void clearingReadingStatusFails() {
    TestDataFactory.insertDefaultAuthor();
    Book__c record = insertOne('Dune');

    Test.startTest();
    record.Reading_Status__c = null;
    Database.SaveResult result = Database.update(record, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Vaciar el estado debe rechazarse');
    Assert.areEqual(
      'Pending',
      reload(record.Id).Reading_Status__c,
      'El estado guardado no debe cambiar'
    );
  }

  @IsTest
  static void isComicDefaultsToFalseAndIsIndependentOfTags() {
    TestDataFactory.insertDefaultAuthor();
    Book__c plain = insertOne('Dune');
    Assert.isFalse(
      reload(plain.Id).Is_Comic__c,
      'Es cómic debe ser false por defecto'
    );

    Book__c tagged = new Book__c(
      Name = 'Maus',
      Tags__c = 'Comic',
      Is_Comic__c = false,
      Skip_Author_Guard__c = true
    );
    insert tagged;
    Book__c taggedStored = reload(tagged.Id);
    Assert.areEqual('Comic', taggedStored.Tags__c, 'La etiqueta debe quedar');
    Assert.isFalse(taggedStored.Is_Comic__c, 'Es cómic debe seguir en false');

    Book__c flagged = new Book__c(
      Name = 'Watchmen',
      Is_Comic__c = true,
      Skip_Author_Guard__c = true
    );
    insert flagged;
    Book__c flaggedStored = reload(flagged.Id);
    Assert.isTrue(flaggedStored.Is_Comic__c, 'Es cómic debe seguir en true');
    Assert.isNull(flaggedStored.Tags__c, 'No debe añadirse ninguna etiqueta');
  }

  @IsTest
  static void bulkSameTitleAllSave() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> records = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(new Book__c(Name = 'Libro', Skip_Author_Guard__c = true));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Los 200 libros deben guardarse'
    );
  }

  @IsTest
  static void bulkRejectsOnlyBlankTitles() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> records = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      String title = Math.mod(i, 2) == 0 ? '  ' : ' Libro ' + i + ' ';
      records.add(new Book__c(Name = title, Skip_Author_Guard__c = true));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    Integer rejected = 0;
    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertError(results[i], REQUIRED_MESSAGE);
        rejected++;
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(100, rejected, 'Deben rechazarse 100 libros');
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Book__c WHERE Name LIKE 'Libro %' LIMIT 1000],
      'Los 100 libros válidos deben guardarse recortados'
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
  static void negativeNumberIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new Book__c(
        Name = 'Libro',
        Saga__c = saga.Id,
        Saga_Number__c = -1,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    assertOneError(result, MSG_NEGATIVE, 'Saga_Number__c');
    Assert.areEqual(0, countBooksInSaga(saga.Id), 'El libro no debe guardarse');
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
  static void bookWithoutSagaSaves() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = newUniverse('Universo A');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book__c>{
        new Book__c(
          Name = 'Solo universo',
          Universe__c = universe.Id,
          Skip_Author_Guard__c = true
        ),
        new Book__c(Name = 'Nada', Skip_Author_Guard__c = true)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Book__c first = reloadSaga(results[0].getId());
    Book__c second = reloadSaga(results[1].getId());
    Assert.areEqual(
      universe.Id,
      first.Universe__c,
      'Debe conservar el universo'
    );
    Assert.isNull(first.Unique_Key__c, 'Sin saga la clave debe ser nula');
    Assert.isNull(second.Unique_Key__c, 'Sin saga la clave debe ser nula');
  }

  @IsTest
  static void severalBrokenRulesShowAllErrors() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Universe__c universe = newUniverse('Universo A');

    Test.startTest();
    Database.SaveResult a = Database.insert(
      new Book__c(
        Name = 'Libro A',
        Saga__c = saga.Id,
        Universe__c = universe.Id,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Database.SaveResult b = Database.insert(
      new Book__c(
        Name = 'Libro B',
        Saga_Number__c = -1,
        Skip_Author_Guard__c = true
      ),
      false
    );
    Test.stopTest();

    Assert.isFalse(a.isSuccess(), 'El libro A debe rechazarse');
    Assert.areEqual(2, a.getErrors().size(), 'El libro A debe tener 2 errores');
    Map<String, String> fieldsA = new Map<String, String>();
    for (Database.Error error : a.getErrors()) {
      Assert.areEqual(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        error.getStatusCode(),
        'Código de estado inesperado'
      );
      Assert.areEqual(1, error.getFields().size(), 'Un solo campo por error');
      fieldsA.put(error.getMessage(), error.getFields()[0]);
    }
    Assert.areEqual(
      new Map<String, String>{
        MSG_NUMBER_REQUIRED => 'Saga_Number__c',
        MSG_OWN_UNIVERSE => 'Universe__c'
      },
      fieldsA,
      'Errores del libro A inesperados'
    );

    assertOneError(b, MSG_NUMBER_WITHOUT_SAGA, 'Saga_Number__c');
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
  static void uniqueKeyFollowsChanges() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c s1 = newSaga('Saga 1');
    Saga__c s2 = newSaga('Saga 2');
    Book__c book = new Book__c(
      Name = 'Libro',
      Saga__c = s1.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );
    insert book;

    Test.startTest();
    book.Saga_Number__c = 3;
    update book;
    Assert.areEqual(
      String.valueOf(s1.Id) + '|3.00',
      reloadSaga(book.Id).Unique_Key__c,
      'La clave debe seguir al número'
    );

    book.Saga__c = s2.Id;
    update book;
    Assert.areEqual(
      String.valueOf(s2.Id) + '|3.00',
      reloadSaga(book.Id).Unique_Key__c,
      'La clave debe seguir a la saga'
    );

    book.Saga__c = null;
    book.Saga_Number__c = null;
    update book;
    Test.stopTest();

    Assert.isNull(
      reloadSaga(book.Id).Unique_Key__c,
      'Sin saga la clave debe quedar nula'
    );
  }

  @IsTest
  static void failedSaveKeepsKey() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Universe__c universe = newUniverse('Universo A');
    Book__c book = new Book__c(
      Name = 'Libro',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );
    insert book;

    Test.startTest();
    book.Saga_Number__c = 2;
    book.Universe__c = universe.Id;
    Database.SaveResult result = Database.update(book, false);
    Test.stopTest();

    assertOneError(result, MSG_OWN_UNIVERSE, 'Universe__c');
    Book__c stored = reloadSaga(book.Id);
    Assert.areEqual(1, stored.Saga_Number__c, 'El número no debe cambiar');
    Assert.areEqual(
      String.valueOf(saga.Id) + '|1.00',
      stored.Unique_Key__c,
      'La clave no debe cambiar'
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
  static void editingBookWithoutChangingNumberSaves() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    Book__c book = new Book__c(
      Name = 'Libro',
      Saga__c = saga.Id,
      Saga_Number__c = 1,
      Skip_Author_Guard__c = true
    );
    insert book;

    Test.startTest();
    book.Name = 'Libro editado';
    Database.SaveResult result = Database.update(book, false);
    Test.stopTest();

    assertSuccess(result);
    Book__c stored = reloadSaga(book.Id);
    Assert.areEqual('Libro editado', stored.Name, 'El título debe cambiar');
    Assert.areEqual(
      String.valueOf(saga.Id) + '|1.00',
      stored.Unique_Key__c,
      'La clave no debe cambiar'
    );
  }

  @IsTest
  static void bulkDistinctNumbersSave() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 1; i <= 200; i++) {
      books.add(
        new Book__c(
          Name = 'Libro ' + i,
          Saga__c = saga.Id,
          Saga_Number__c = i,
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
    Assert.areEqual(200, countBooksInSaga(saga.Id), 'Deben guardarse los 200');
    Set<String> keys = new Set<String>();
    for (Book__c stored : [
      SELECT Unique_Key__c
      FROM Book__c
      WHERE Saga__c = :saga.Id
      LIMIT 1000
    ]) {
      keys.add(stored.Unique_Key__c);
    }
    for (Integer i = 1; i <= 200; i++) {
      Assert.isTrue(
        keys.contains(String.valueOf(saga.Id) + '|' + i + '.00'),
        'Falta la clave del número ' + i
      );
    }
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      Integer n = i == 199 ? 1 : i + 1;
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
    for (Integer i = 1; i < 199; i++) {
      assertSuccess(results[i]);
    }
    assertOneError(results[199], MSG_DUPLICATE, 'Saga_Number__c');
    Assert.areEqual(199, countBooksInSaga(saga.Id), 'Deben guardarse 199');
  }

  @IsTest
  static void bulkRejectsOnlyBrokenRules() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = newSaga('Saga A');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      Book__c book = new Book__c(
        Name = 'Libro ' + i,
        Saga__c = saga.Id,
        Skip_Author_Guard__c = true
      );
      if (Math.mod(i, 2) == 1) {
        book.Saga_Number__c = i;
      }
      books.add(book);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertOneError(results[i], MSG_NUMBER_REQUIRED, 'Saga_Number__c');
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(100, countBooksInSaga(saga.Id), 'Deben guardarse 100');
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

  @IsTest
  static void deleteBookWithEditionKeepsItsAuthors() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Las Dos Torres');
    Author__c author = new Author__c(Name = 'Tolkien');
    insert author;
    insert new Book_Author__c(Book__c = book.Id, Author__c = author.Id);
    Edition__c edition = newEdition('Edición A');
    insert new Book_Edition__c(Book__c = book.Id, Edition__c = edition.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlocked(result);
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
  static void deleteBookWithoutEditionsDeletesItsAuthorLinks() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('El Hobbit');
    Author__c author = new Author__c(Name = 'Tolkien');
    insert author;
    insert new Book_Author__c(Book__c = book.Id, Author__c = author.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar el libro: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro no debe existir'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c WHERE Book__c = :book.Id LIMIT 1],
      'No debe quedar ningún Libro-Autor del libro'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Author__c WHERE Id = :author.Id LIMIT 1],
      'El autor debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteBookSucceedsAfterRemovingFromEditions() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Las Dos Torres');
    Edition__c edition = newEdition('Edición A');
    Book_Edition__c link = new Book_Edition__c(
      Book__c = book.Id,
      Edition__c = edition.Id
    );
    insert link;

    Test.startTest();
    delete link;
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar el libro: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro no debe existir'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id LIMIT 1],
      'La edición debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyBooksWithEditions() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    Edition__c edition = newEdition('Edición A');
    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Integer i = 0; i < 200; i += 2) {
      links.add(
        new Book_Edition__c(Book__c = books[i].Id, Edition__c = edition.Id)
      );
    }
    insert links;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(books, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'El libro ' + i + ' debe borrarse: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Book__c WHERE Name LIKE 'Libro %' LIMIT 1000],
      'Deben quedar los 100 libros con edición'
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
  static void deletingDiscardedBookIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    Book_List__c bookList = newList('Lista A');
    insert new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = 1,
      Inclusion_Status__c = 'Discarded'
    );

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlockedWith(result, MSG_DELETE_IN_LISTS);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void bookInTwoListsGetsOneError() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    newItem(newList('Lista 1'), book, 1);
    newItem(newList('Lista 2'), book, 1);

    Test.startTest();
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlockedWith(result, MSG_DELETE_IN_LISTS);
    Assert.areEqual(
      2,
      [
        SELECT COUNT()
        FROM Book_List_Item__c
        WHERE Book__c = :book.Id
        LIMIT 1000
      ],
      'Los dos elementos deben seguir existiendo'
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

  @IsTest
  static void afterRemovingEditionsListsMessageAppears() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    Edition__c edition = newEdition('Edición A');
    Book_Edition__c link = new Book_Edition__c(
      Book__c = book.Id,
      Edition__c = edition.Id
    );
    insert link;
    newItem(newList('Lista A'), book, 1);

    Test.startTest();
    Database.DeleteResult first = Database.delete(book, false);
    assertDeleteBlockedWith(first, MSG_DELETE_BLOCKED);
    delete link;
    Database.DeleteResult second = Database.delete(book, false);
    Test.stopTest();

    assertDeleteBlockedWith(second, MSG_DELETE_IN_LISTS);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void afterRemovingFromListsBookIsDeleted() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = insertOne('Dune');
    Author__c author = new Author__c(Name = 'Herbert');
    insert author;
    insert new Book_Author__c(Book__c = book.Id, Author__c = author.Id);
    Book_List__c bookList = newList('Lista A');
    Book_List_Item__c item = newItem(bookList, book, 1);

    Test.startTest();
    delete item;
    Database.DeleteResult result = Database.delete(book, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar el libro: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro no debe existir'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c WHERE Book__c = :book.Id LIMIT 1],
      'No debe quedar ningún Libro-Autor del libro'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List__c WHERE Id = :bookList.Id LIMIT 1],
      'La lista debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyBooksInLists() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    Book_List__c bookList = newList('Lista A');
    List<Book_List_Item__c> items = new List<Book_List_Item__c>();
    Integer position = 1;
    for (Integer i = 0; i < 200; i += 2) {
      items.add(
        new Book_List_Item__c(
          Book_List__c = bookList.Id,
          Book__c = books[i].Id,
          Position__c = position
        )
      );
      position++;
    }
    insert items;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(books, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlockedWith(results[i], MSG_DELETE_IN_LISTS);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'El libro ' + i + ' debe borrarse: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Book__c WHERE Name LIKE 'Libro %' LIMIT 1000],
      'Deben quedar los 100 libros en listas'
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
  static void insertWithoutSkipFlagIsRejected() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book__c>{ new Book__c(Name = 'Libro') },
      false
    )[0];
    Test.stopTest();

    assertRecordError(result, MSG_GUARD);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'No debe existir ningún libro'
    );
  }

  @IsTest
  static void insertWithSkipFlagSavesAndClearsFlag() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book__c>{
        new Book__c(Name = 'Libro', Skip_Author_Guard__c = true)
      },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.isFalse(
      [
        SELECT Skip_Author_Guard__c
        FROM Book__c
        WHERE Id = :result.getId()
        LIMIT 1
      ]
      .Skip_Author_Guard__c,
      'La marca no debe quedar guardada a verdadero'
    );
  }

  @IsTest
  static void skipFlagInsertLinksDefaultAuthor() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book__c>{
        new Book__c(Name = 'Libro', Skip_Author_Guard__c = true)
      },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    List<Book_Author__c> links = [
      SELECT Author__c, Role__c
      FROM Book_Author__c
      WHERE Book__c = :result.getId()
      LIMIT 1000
    ];
    Assert.areEqual(
      1,
      links.size(),
      'El libro debe tener exactamente un autor'
    );
    Assert.areEqual(
      defaultAuthor.Id,
      links[0].Author__c,
      'El autor debe ser VV.AA.'
    );
    Assert.areEqual('Author', links[0].Role__c, 'El rol debe ser Author');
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
  static void updateClearsSkipFlag() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = new Book__c(Name = 'Libro', Skip_Author_Guard__c = true);
    insert book;

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book__c>{
        new Book__c(Id = book.Id, Skip_Author_Guard__c = true)
      },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.isFalse(
      [SELECT Skip_Author_Guard__c FROM Book__c WHERE Id = :book.Id LIMIT 1]
      .Skip_Author_Guard__c,
      'La marca no debe quedar guardada a verdadero tras actualizar'
    );
  }

  @IsTest
  static void bulkSkipFlagInsertLinksOneDefaultAuthorEach() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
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
    Assert.areEqual(200, links.size(), 'Debe haber 200 Libro-Autor');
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
    Assert.areEqual(200, bookIds.size(), 'Debe haber un vínculo por libro');
  }

  @IsTest
  static void bulkInsertWithoutSkipFlagIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(
        new Book__c(
          Name = 'Libro ' + i,
          Skip_Author_Guard__c = Math.mod(i, 2) == 0
        )
      );
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(books, false);
    Test.stopTest();

    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertSuccess(results[i]);
      } else {
        assertRecordError(results[i], MSG_GUARD);
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Deben existir los 100 libros con la marca'
    );
  }
}
