@IsTest
private with sharing class AuthorTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe un autor con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Author__c insertOne(String name) {
    Author__c record = new Author__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Author__c>{ new Author__c(Name = name) },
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
  static void insertWithoutNameFails() {
    Test.startTest();
    Database.SaveResult nullName = tryInsert(null);
    Database.SaveResult blankName = tryInsert('   ');
    Test.stopTest();

    assertError(nullName, REQUIRED_MESSAGE);
    assertError(blankName, REQUIRED_MESSAGE);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Author__c LIMIT 1000],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void caseAccentAndOuterSpaceVariantsAreDuplicates() {
    insertOne('Tolkien');

    Test.startTest();
    Database.SaveResult lower = tryInsert('tolkien');
    Database.SaveResult spaced = tryInsert(' TOLKIÉN ');
    Test.stopTest();

    assertError(lower, DUPLICATE_MESSAGE);
    assertError(spaced, DUPLICATE_MESSAGE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Author__c LIMIT 1000],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('J.R.R. Tolkien');

    Test.startTest();
    Database.SaveResult result = tryInsert('J. R. R. Tolkien');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void nameIsStoredTrimmed() {
    Test.startTest();
    Author__c record = insertOne(' Ursula K. Le Guin ');
    Test.stopTest();

    Assert.areEqual(
      'Ursula K. Le Guin',
      [SELECT Name FROM Author__c WHERE Id = :record.Id].Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void renameToExistingNameFails() {
    insertOne('Tolkien');
    Author__c other = insertOne('Pratchett');

    Test.startTest();
    other.Name = 'tolkien';
    Database.SaveResult result = Database.update(
      new List<Author__c>{ other },
      false
    )[0];
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      'Pratchett',
      [SELECT Name FROM Author__c WHERE Id = :other.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void sameNameAsOtherObjectIsAllowed() {
    insert new Collection__c(Name = 'Mundodisco');

    Test.startTest();
    Database.SaveResult result = tryInsert('Mundodisco');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void optionalFieldsAreStored() {
    String biography = 'a'.repeat(32768);

    Test.startTest();
    Author__c record = new Author__c(
      Name = 'Tolkien',
      Alias__c = 'JRRT',
      Biography__c = biography
    );
    insert record;
    Test.stopTest();

    Author__c stored = [
      SELECT Alias__c, Biography__c
      FROM Author__c
      WHERE Id = :record.Id
    ];
    Assert.areEqual('JRRT', stored.Alias__c, 'El alias debe conservarse');
    Assert.areEqual(
      biography,
      stored.Biography__c,
      'La biografía debe conservarse sin cambios'
    );
  }

  private static List<Author__c> buildDistinct(Integer count) {
    List<Author__c> records = new List<Author__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(new Author__c(Name = 'Autor ' + i));
    }
    return records;
  }

  @IsTest
  static void bulkInsertOfDistinctNamesSucceeds() {
    List<Author__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Author__c LIMIT 1000],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkInsertRejectsLaterDuplicateOnly() {
    List<Author__c> records = buildDistinct(200);
    records[199].Name = 'AUTOR 0';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertError(results[i], DUPLICATE_MESSAGE);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Author__c LIMIT 1000],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Author__c WHERE Name = 'Autor 0' LIMIT 1000],
      'El índice 0 debe haberse guardado'
    );
  }

  private static final String DELETE_MESSAGE = 'No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.';

  private static Book_Author__c linkToNewBook(Id authorId) {
    Book__c book = new Book__c(
      Name = 'Libro ' + authorId,
      Skip_Author_Guard__c = true
    );
    insert book;
    Book_Author__c link = new Book_Author__c(
      Book__c = book.Id,
      Author__c = authorId
    );
    insert link;
    return link;
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Assert.areEqual(
      DELETE_MESSAGE,
      result.getErrors()[0].getMessage(),
      'Mensaje de error inesperado'
    );
  }

  @IsTest
  static void deleteAuthorInSomeBookIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Author__c author = insertOne('Tolkien');
    Book_Author__c link = linkToNewBook(author.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(author, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Author__c WHERE Id = :author.Id LIMIT 1],
      'El autor debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Author__c WHERE Id = :link.Id LIMIT 1],
      'El vínculo debe seguir existiendo'
    );
  }

  @IsTest
  static void deleteAuthorWithoutBooksSucceeds() {
    Author__c author = insertOne('Tolkien');

    Test.startTest();
    Database.DeleteResult result = Database.delete(author, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Author__c WHERE Id = :author.Id LIMIT 1],
      'El autor debe haberse borrado'
    );
  }

  @IsTest
  static void deleteSucceedsAfterRemovingLinks() {
    TestDataFactory.insertDefaultAuthor();
    Author__c author = insertOne('Tolkien');
    Book_Author__c link = linkToNewBook(author.Id);
    delete link;

    Test.startTest();
    Database.DeleteResult result = Database.delete(author, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Author__c WHERE Id = :author.Id LIMIT 1],
      'El autor debe haberse borrado'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyAuthorsInBooks() {
    Author__c defaultAuthor = TestDataFactory.insertDefaultAuthor();
    List<Author__c> authors = buildDistinct(200);
    insert authors;
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 200; i += 2) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Integer i = 0; i < 200; i += 2) {
      links.add(
        new Book_Author__c(Book__c = books[i / 2].Id, Author__c = authors[i].Id)
      );
    }
    insert links;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(authors, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Se esperaba borrar el índice ' + i + ': ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [
        SELECT COUNT()
        FROM Author__c
        WHERE Id != :defaultAuthor.Id
        LIMIT 1000
      ],
      'Deben quedar los 100 autores con libro'
    );
  }
}
