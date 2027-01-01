@IsTest
private with sharing class BookAuthorTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Este autor ya está en este libro.';

  private static Book__c newBook(String title) {
    Book__c record = new Book__c(Name = title, Skip_Author_Guard__c = true);
    insert record;
    return record;
  }

  private static Author__c newAuthor(String name) {
    Author__c record = new Author__c(Name = name);
    insert record;
    return record;
  }

  private static Book_Author__c newLink(Id bookId, Id authorId, String role) {
    Book_Author__c record = new Book_Author__c(
      Book__c = bookId,
      Author__c = authorId
    );
    if (role != null) {
      record.Role__c = role;
    }
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(
    Id bookId,
    Id authorId,
    String role
  ) {
    Book_Author__c record = new Book_Author__c(
      Book__c = bookId,
      Author__c = authorId
    );
    if (role != null) {
      record.Role__c = role;
    }
    return Database.insert(new List<Book_Author__c>{ record }, false)[0];
  }

  private static Database.SaveResult tryUpdate(Book_Author__c record) {
    return Database.update(new List<Book_Author__c>{ record }, false)[0];
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static void assertDuplicate(Database.SaveResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      DUPLICATE_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Author__c'),
      'El error debe estar en el campo Author__c'
    );
  }

  private static Book_Author__c reload(Id recordId) {
    return [
      SELECT Id, Name, Book__c, Author__c, Role__c
      FROM Book_Author__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void sameAuthorTwiceInSameBookIsRejected() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    newLink(book.Id, author.Id, 'Author');

    Test.startTest();
    Database.SaveResult result = tryInsert(book.Id, author.Id, 'Illustrator');
    Test.stopTest();

    assertDuplicate(result);
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c != :defaultAuthor.Id
        LIMIT 1000
      ],
      'Solo debe existir el vínculo original'
    );
  }

  @IsTest
  static void sameAuthorInDifferentBooksIsAllowed() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c firstBook = newBook('Libro 1');
    Book__c secondBook = newBook('Libro 2');
    Author__c author = newAuthor('Autor');
    newLink(firstBook.Id, author.Id, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(secondBook.Id, author.Id, null);
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(
      2,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c != :defaultAuthor.Id
        LIMIT 1000
      ],
      'Deben existir ambos vínculos'
    );
  }

  @IsTest
  static void changingAuthorToOneAlreadyInBookIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');
    newLink(book.Id, first.Id, null);
    Book_Author__c link = newLink(book.Id, second.Id, null);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Author__c(Id = link.Id, Author__c = first.Id)
    );
    Test.stopTest();

    assertDuplicate(result);
    Assert.areEqual(
      second.Id,
      reload(link.Id).Author__c,
      'El autor no debe haber cambiado'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    List<Author__c> authors = new List<Author__c>();
    for (Integer i = 0; i < 2; i++) {
      authors.add(new Author__c(Name = 'Autor ' + i));
    }
    insert authors;
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Integer i = 0; i < 3; i++) {
      Id authorId = i == 2 ? authors[0].Id : authors[i].Id;
      links.add(new Book_Author__c(Book__c = book.Id, Author__c = authorId));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 2) {
        assertDuplicate(results[i]);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      2,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c != :defaultAuthor.Id
        LIMIT 1000
      ],
      'Deben guardarse 2 vínculos'
    );
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c = :authors[0].Id AND Author__c != :defaultAuthor.Id
        LIMIT 1000
      ],
      'El índice 0 debe haberse guardado'
    );
  }

  private static Book_Author__c flaggedLink(Id bookId, Id authorId) {
    return new Book_Author__c(
      Book__c = bookId,
      Author__c = authorId,
      Replace_Default_Author__c = true
    );
  }

  private static Set<Id> authorsOf(Id bookId) {
    Set<Id> result = new Set<Id>();
    for (Book_Author__c link : [
      SELECT Author__c
      FROM Book_Author__c
      WHERE Book__c = :bookId
      LIMIT 1000
    ]) {
      result.add(link.Author__c);
    }
    return result;
  }

  private static void assertAuthors(
    Id bookId,
    Set<Id> expected,
    String message
  ) {
    Set<Id> actual = authorsOf(bookId);
    Assert.areEqual(expected.size(), actual.size(), message + ' (cantidad)');
    Assert.isTrue(actual.containsAll(expected), message + ' (contenido)');
  }

  @IsTest
  static void replaceFlagRemovesDefaultAuthor() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    Book_Author__c link = flaggedLink(book.Id, author.Id);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book_Author__c>{ link },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ author.Id },
      'Solo debe quedar el autor nuevo'
    );
    Assert.isFalse(
      [
        SELECT Replace_Default_Author__c
        FROM Book_Author__c
        WHERE Id = :link.Id
        LIMIT 1
      ]
      .Replace_Default_Author__c,
      'El indicador debe guardarse a falso'
    );
  }

  @IsTest
  static void withoutFlagDefaultAuthorStays() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');

    Test.startTest();
    Database.SaveResult result = tryInsert(book.Id, author.Id, null);
    Test.stopTest();

    assertSuccess(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ defaultAuthor.Id, author.Id },
      'Deben coexistir VV.AA. y el autor'
    );
  }

  @IsTest
  static void updateClearsReplaceFlagAndKeepsLinks() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    Book_Author__c link = newLink(book.Id, author.Id, null);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Author__c(Id = link.Id, Replace_Default_Author__c = true)
    );
    Test.stopTest();

    assertSuccess(result);
    Assert.isFalse(
      [
        SELECT Replace_Default_Author__c
        FROM Book_Author__c
        WHERE Id = :link.Id
        LIMIT 1
      ]
      .Replace_Default_Author__c,
      'El indicador debe volver a falso'
    );
    assertAuthors(
      book.Id,
      new Set<Id>{ defaultAuthor.Id, author.Id },
      'La edición no debe quitar vínculos'
    );
  }

  @IsTest
  static void replaceFlagWithoutDefaultAuthorLinkDoesNothing() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');
    insert flaggedLink(book.Id, first.Id);
    assertAuthors(
      book.Id,
      new Set<Id>{ first.Id },
      'Tras el primer alta solo debe quedar el primer autor'
    );

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book_Author__c>{ flaggedLink(book.Id, second.Id) },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ first.Id, second.Id },
      'Deben quedar ambos autores'
    );
  }

  @IsTest
  static void replaceFlagOnDefaultAuthorItselfDoesNothing() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    insert flaggedLink(book.Id, author.Id);
    assertAuthors(
      book.Id,
      new Set<Id>{ author.Id },
      'Tras el primer alta solo debe quedar el autor'
    );

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book_Author__c>{ flaggedLink(book.Id, defaultAuthor.Id) },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ author.Id, defaultAuthor.Id },
      'Deben quedar el autor y VV.AA.'
    );
  }

  @IsTest
  static void failedLinkKeepsDefaultAuthor() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    newLink(book.Id, author.Id, null);

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book_Author__c>{ flaggedLink(book.Id, author.Id) },
      false
    )[0];
    Test.stopTest();

    assertDuplicate(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ defaultAuthor.Id, author.Id },
      'VV.AA. y el autor deben seguir'
    );
  }

  @IsTest
  static void twoFlaggedLinksInOneInsertRemoveDefaultAuthorOnce() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book_Author__c>{
        flaggedLink(book.Id, first.Id),
        flaggedLink(book.Id, second.Id)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    assertAuthors(
      book.Id,
      new Set<Id>{ first.Id, second.Id },
      'Deben quedar solo los dos autores nuevos'
    );
  }

  private static final String LAST_DEFAULT_MESSAGE = 'Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.';
  private static final String NO_DEFAULT_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.';

  private static Book_Author__c linkOf(Id bookId, Id authorId) {
    return [
      SELECT Id
      FROM Book_Author__c
      WHERE Book__c = :bookId AND Author__c = :authorId
      LIMIT 1
    ];
  }

  private static void assertDeleted(Database.DeleteResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar correctamente: ' + result.getErrors()
    );
  }

  private static void assertDeleteRejected(
    Database.DeleteResult result,
    String message
  ) {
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
      'Código de estado inesperado'
    );
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser de registro, no de campo'
    );
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
  }

  private static void assertOnlyDefaultAuthorLink(
    Id bookId,
    Id defaultAuthorId
  ) {
    List<Book_Author__c> links = [
      SELECT Author__c, Role__c
      FROM Book_Author__c
      WHERE Book__c = :bookId
      LIMIT 1000
    ];
    Assert.areEqual(1, links.size(), 'Debe quedar exactamente un vínculo');
    Assert.areEqual(
      defaultAuthorId,
      links[0].Author__c,
      'El vínculo debe ser el de VV.AA.'
    );
    Assert.areEqual('Author', links[0].Role__c, 'El rol debe ser Author');
  }

  @IsTest
  static void deleteLastRealAuthorLinksDefaultAuthor() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    insert flaggedLink(book.Id, author.Id);
    Book_Author__c link = linkOf(book.Id, author.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Book_Author__c>{ link },
      false
    )[0];
    Test.stopTest();

    assertDeleted(result);
    assertOnlyDefaultAuthorLink(book.Id, defaultAuthor.Id);
  }

  @IsTest
  static void deleteOnlyDefaultAuthorIsBlocked() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Book_Author__c link = linkOf(book.Id, defaultAuthor.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Book_Author__c>{ link },
      false
    )[0];
    Test.stopTest();

    assertDeleteRejected(result, LAST_DEFAULT_MESSAGE);
    assertOnlyDefaultAuthorLink(book.Id, defaultAuthor.Id);
  }

  @IsTest
  static void deleteLastAuthorWithoutDefaultAuthorIsBlocked() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    insert flaggedLink(book.Id, author.Id);
    delete defaultAuthor;
    Book_Author__c link = linkOf(book.Id, author.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Book_Author__c>{ link },
      false
    )[0];
    Test.stopTest();

    assertDeleteRejected(result, NO_DEFAULT_MESSAGE);
    assertAuthors(
      book.Id,
      new Set<Id>{ author.Id },
      'El vínculo del autor debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteDefaultAuthorWithOtherAuthorsSucceeds() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    newLink(book.Id, author.Id, null);
    Book_Author__c link = linkOf(book.Id, defaultAuthor.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Book_Author__c>{ link },
      false
    )[0];
    Test.stopTest();

    assertDeleted(result);
    assertAuthors(
      book.Id,
      new Set<Id>{ author.Id },
      'Solo debe quedar el autor'
    );
  }

  @IsTest
  static void deleteAllRealAuthorsAtOnceLinksOneDefaultAuthor() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');
    insert flaggedLink(book.Id, first.Id);
    newLink(book.Id, second.Id, null);
    List<Book_Author__c> links = [
      SELECT Id
      FROM Book_Author__c
      WHERE Book__c = :book.Id
      LIMIT 1000
    ];
    Assert.areEqual(2, links.size(), 'Preparación: deben existir 2 vínculos');

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(links, false);
    Test.stopTest();

    assertDeleted(results[0]);
    assertDeleted(results[1]);
    assertOnlyDefaultAuthorLink(book.Id, defaultAuthor.Id);
  }

  @IsTest
  static void deleteAllAuthorsIncludingDefaultRejectsOnlyDefault() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');
    newLink(book.Id, first.Id, null);
    newLink(book.Id, second.Id, null);
    List<Book_Author__c> links = [
      SELECT Id, Author__c
      FROM Book_Author__c
      WHERE Book__c = :book.Id
      LIMIT 1000
    ];
    Assert.areEqual(3, links.size(), 'Preparación: deben existir 3 vínculos');

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(links, false);
    Test.stopTest();

    for (Integer i = 0; i < links.size(); i++) {
      if (links[i].Author__c == defaultAuthor.Id) {
        assertDeleteRejected(results[i], LAST_DEFAULT_MESSAGE);
      } else {
        assertDeleted(results[i]);
      }
    }
    assertOnlyDefaultAuthorLink(book.Id, defaultAuthor.Id);
  }

  private static String storedKey(Id recordId) {
    return [
      SELECT Unique_Key__c
      FROM Book_Author__c
      WHERE Id = :recordId
      LIMIT 1
    ]
    .Unique_Key__c;
  }

  @IsTest
  static void uniqueKeyIsBookPipeAuthor() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');

    Test.startTest();
    Book_Author__c link = newLink(book.Id, author.Id, null);
    Test.stopTest();

    String expected = String.valueOf(book.Id) + '|' + String.valueOf(author.Id);
    String actual = storedKey(link.Id);
    Assert.areEqual(
      expected,
      actual,
      'La clave debe ser Id del libro | Id del autor'
    );
    Assert.areEqual(37, actual.length(), 'Dos Ids de 18 caracteres y un |');
  }

  @IsTest
  static void manualUniqueKeyIsOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c author = newAuthor('Autor');
    String expected = String.valueOf(book.Id) + '|' + String.valueOf(author.Id);

    Test.startTest();
    Book_Author__c link = new Book_Author__c(
      Book__c = book.Id,
      Author__c = author.Id,
      Unique_Key__c = 'manual'
    );
    insert link;
    String afterInsert = storedKey(link.Id);
    update new Book_Author__c(Id = link.Id, Unique_Key__c = 'otro');
    String afterUpdate = storedKey(link.Id);
    Test.stopTest();

    Assert.areEqual(
      expected,
      afterInsert,
      'El valor manual del alta debe sustituirse por la clave calculada'
    );
    Assert.areEqual(
      expected,
      afterUpdate,
      'El valor manual de la edición debe sustituirse por la clave calculada'
    );
  }

  // ---- Libros duplicados por autor ----

  private static String duplicateTitleMessage(String author, String title) {
    return author + ' ya tiene otro libro con este título: «' + title + '».';
  }

  private static void assertDuplicateTitle(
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
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser de registro, sin campo'
    );
  }

  private static Integer countLinks(Id authorId) {
    return [
      SELECT COUNT()
      FROM Book_Author__c
      WHERE Author__c = :authorId
      LIMIT 1000
    ];
  }

  @IsTest
  static void insertLinkToSecondBookWithSameTitleIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBook('La Isla');
    Book__c second = newBook('la isla');
    newLink(first.Id, ana.Id, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(second.Id, ana.Id, null);
    Test.stopTest();

    assertDuplicateTitle(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual(
      1,
      countLinks(ana.Id),
      'Solo debe existir el primer vínculo'
    );
  }

  @IsTest
  static void changingAuthorToOneWithSameTitleBookIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Author__c luis = newAuthor('Luis Gil');
    Book__c first = newBook('La Isla');
    Book__c second = newBook('la isla');
    newLink(first.Id, ana.Id, null);
    Book_Author__c link = newLink(second.Id, luis.Id, null);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Author__c(Id = link.Id, Author__c = ana.Id)
    );
    Test.stopTest();

    assertDuplicateTitle(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual(
      luis.Id,
      reload(link.Id).Author__c,
      'El autor no debe haber cambiado'
    );
  }

  @IsTest
  static void defaultAuthorInTwoBooksWithSameTitleIsAllowed() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    newBook('La Isla');
    newBook('la isla');
    Test.stopTest();

    Assert.areEqual(
      2,
      countLinks(defaultAuthor.Id),
      'VV.AA. debe quedar vinculado a los dos libros'
    );
  }

  @IsTest
  static void sameBatchSecondBookWithSameTitleIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBook('La Isla');
    Book__c second = newBook('la isla');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book_Author__c>{
        new Book_Author__c(Book__c = first.Id, Author__c = ana.Id),
        new Book_Author__c(Book__c = second.Id, Author__c = ana.Id)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertDuplicateTitle(
      results[1],
      duplicateTitleMessage('Ana Pérez', 'La Isla')
    );
    Assert.areEqual(1, countLinks(ana.Id), 'Solo debe guardarse el primero');
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c = :ana.Id AND Book__c = :first.Id
        LIMIT 1
      ],
      'El vínculo guardado debe ser el del primer libro'
    );
  }

  private static Book__c newBookWith(
    String title,
    String subtitle,
    Boolean isComic
  ) {
    Book__c record = new Book__c(
      Name = title,
      Subtitle__c = subtitle,
      Is_Comic__c = isComic,
      Skip_Author_Guard__c = true
    );
    insert record;
    return record;
  }

  @IsTest
  static void comicWithSameTitleAsBookOfSameAuthorIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c book = newBookWith('La Isla', null, false);
    Book__c comic = newBookWith('La Isla', null, true);
    newLink(book.Id, ana.Id, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(comic.Id, ana.Id, null);
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(2, countLinks(ana.Id), 'Deben guardarse los dos vínculos');
  }

  @IsTest
  static void sameTitleWithDifferentSubtitlesInOneLoadIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBookWith('Inventario Uno', 'Primera Parte', false);
    Book__c second = newBookWith('Inventario Uno', 'Segunda Parte', false);
    Book__c third = newBookWith('Inventario Uno', null, false);
    newLink(first.Id, ana.Id, null);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book_Author__c>{
        new Book_Author__c(Book__c = second.Id, Author__c = ana.Id),
        new Book_Author__c(Book__c = third.Id, Author__c = ana.Id)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(3, countLinks(ana.Id), 'Deben guardarse los tres vínculos');
  }

  @IsTest
  static void comicWithSameTitleAndSubtitleIgnoringAccentsIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBookWith('Inventario Uno', 'La Búsqueda', true);
    Book__c second = newBookWith('Inventario Uno', 'la busqueda', true);
    newLink(first.Id, ana.Id, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(second.Id, ana.Id, null);
    Test.stopTest();

    assertDuplicateTitle(
      result,
      'Ana Pérez ya tiene otro cómic con este título y subtítulo: «Inventario Uno: La Búsqueda».'
    );
    Assert.areEqual(
      1,
      countLinks(ana.Id),
      'Solo debe existir el primer vínculo'
    );
  }

  @IsTest
  static void sameLoadDuplicateNamesFirstBookTitleAndSubtitle() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBookWith('Inventario Uno', 'La Búsqueda', false);
    Book__c second = newBookWith('Inventario Uno', 'la busqueda', false);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book_Author__c>{
        new Book_Author__c(Book__c = first.Id, Author__c = ana.Id),
        new Book_Author__c(Book__c = second.Id, Author__c = ana.Id)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertDuplicateTitle(
      results[1],
      'Ana Pérez ya tiene otro libro con este título y subtítulo: «Inventario Uno: La Búsqueda».'
    );
    Assert.areEqual(1, countLinks(ana.Id), 'Solo debe guardarse el primero');
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c = :ana.Id AND Book__c = :first.Id
        LIMIT 1
      ],
      'El vínculo guardado debe ser el del primer libro'
    );
  }

  @IsTest
  static void linkingSecondComicWithSameTitleIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    Book__c first = newBookWith('La Isla', null, true);
    Book__c second = newBookWith('La Isla', null, true);
    newLink(first.Id, ana.Id, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(second.Id, ana.Id, null);
    Test.stopTest();

    assertDuplicateTitle(
      result,
      'Ana Pérez ya tiene otro cómic con este título: «La Isla».'
    );
    Assert.areEqual(
      1,
      countLinks(ana.Id),
      'Solo debe existir el primer vínculo'
    );
  }

  @IsTest
  static void linkNamesFirstCollidingTitleInAlphabeticalOrder() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    // La regla impide crear el choque directamente: se restaura un borrado
    Book__c accented = newBook('La Ísla');
    newLink(accented.Id, ana.Id, null);
    delete accented;
    Book__c plain = newBook('La Isla');
    newLink(plain.Id, ana.Id, null);
    undelete accented;
    Assert.areEqual(
      2,
      countLinks(ana.Id),
      'Preparación: Ana debe tener los dos libros que chocan'
    );
    Book__c third = newBook('La Isla');

    Test.startTest();
    Database.SaveResult result = tryInsert(third.Id, ana.Id, null);
    Test.stopTest();

    assertDuplicateTitle(result, duplicateTitleMessage('Ana Pérez', 'La Isla'));
    Assert.areEqual(
      2,
      countLinks(ana.Id),
      'No debe guardarse el tercer vínculo'
    );
  }

  @IsTest
  static void bulkInsertOf200LinksToDistinctTitlesSavesAll() {
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = newAuthor('Ana Pérez');
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(new Book__c(Name = 'Título ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Book__c book : books) {
      links.add(new Book_Author__c(Book__c = book.Id, Author__c = ana.Id));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      countLinks(ana.Id),
      'Deben guardarse los 200 vínculos'
    );
  }
}
