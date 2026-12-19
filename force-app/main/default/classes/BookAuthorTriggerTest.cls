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
    for (Integer i = 0; i < 200; i++) {
      authors.add(new Author__c(Name = 'Autor ' + i));
    }
    insert authors;
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Integer i = 0; i < 200; i++) {
      Id authorId = i == 199 ? authors[0].Id : authors[i].Id;
      links.add(new Book_Author__c(Book__c = book.Id, Author__c = authorId));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertDuplicate(results[i]);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [
        SELECT COUNT()
        FROM Book_Author__c
        WHERE Author__c != :defaultAuthor.Id
        LIMIT 1000
      ],
      'Deben guardarse 199 vínculos'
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
