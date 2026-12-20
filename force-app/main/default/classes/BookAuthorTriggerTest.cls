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

  @IsTest
  static void bulkReplaceFlag() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    Author__c author = newAuthor('Autor');
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Book__c book : books) {
      links.add(flaggedLink(book.Id, author.Id));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c = :defaultAuthor.Id
        LIMIT 1000
      ],
      'No debe quedar ningún vínculo con VV.AA.'
    );
    Assert.areEqual(
      200,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c = :author.Id
        LIMIT 1000
      ],
      'Deben existir 200 vínculos con el autor'
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Replace_Default_Author__c = TRUE
        LIMIT 1000
      ],
      'Ningún indicador debe quedar a verdadero'
    );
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

  @IsTest
  static void uniqueKeyRecomputedWhenAuthorChanges() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Author__c first = newAuthor('Autor 1');
    Author__c second = newAuthor('Autor 2');
    Book_Author__c link = newLink(book.Id, first.Id, null);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Author__c(Id = link.Id, Author__c = second.Id)
    );
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(
      String.valueOf(book.Id) + '|' + String.valueOf(second.Id),
      storedKey(link.Id),
      'La clave debe recalcularse con el nuevo autor'
    );
  }
}
