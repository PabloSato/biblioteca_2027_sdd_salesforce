@IsTest
private with sharing class BookEditionTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Este libro ya está en esta edición.';

  private static Book__c newBook(String title) {
    Book__c record = new Book__c(Name = title, Skip_Author_Guard__c = true);
    insert record;
    return record;
  }

  private static Edition__c newEdition(String name) {
    Edition__c record = new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert record;
    return record;
  }

  private static Book_Edition__c newLink(Id editionId, Id bookId) {
    Book_Edition__c record = new Book_Edition__c(
      Edition__c = editionId,
      Book__c = bookId
    );
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Id editionId, Id bookId) {
    Book_Edition__c record = new Book_Edition__c(
      Edition__c = editionId,
      Book__c = bookId
    );
    return Database.insert(new List<Book_Edition__c>{ record }, false)[0];
  }

  private static Database.SaveResult tryUpdate(Book_Edition__c record) {
    return Database.update(new List<Book_Edition__c>{ record }, false)[0];
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static void assertRejected(Database.SaveResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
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
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de error inesperado'
    );
    Assert.areEqual(
      DUPLICATE_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Book__c'),
      'El error debe estar en el campo Book__c'
    );
  }

  private static Book_Edition__c reload(Id recordId) {
    return [
      SELECT Id, Name, Edition__c, Book__c, Unique_Key__c
      FROM Book_Edition__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static String expectedKey(Id editionId, Id bookId) {
    return String.valueOf(editionId) + '|' + String.valueOf(bookId);
  }

  @IsTest
  static void nameIsAutoNumber() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition = newEdition('Edición');

    Test.startTest();
    Book_Edition__c link = newLink(edition.Id, book.Id);
    Test.stopTest();

    Assert.isTrue(
      Pattern.matches('LE-\\d{4,}', reload(link.Id).Name),
      'El número debe tener el formato LE- seguido de al menos 4 dígitos'
    );
  }

  @IsTest
  static void anthologyWithTwoBooks() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book1 = newBook('Libro 1');
    Book__c book2 = newBook('Libro 2');
    Edition__c edition = newEdition('Antología');

    Test.startTest();
    assertSuccess(tryInsert(edition.Id, book1.Id));
    assertSuccess(tryInsert(edition.Id, book2.Id));
    Test.stopTest();

    Set<Id> bookIds = new Set<Id>();
    for (Book_Edition__c link : [
      SELECT Book__c
      FROM Book_Edition__c
      WHERE Edition__c = :edition.Id
    ]) {
      bookIds.add(link.Book__c);
    }
    Assert.areEqual(
      new Set<Id>{ book1.Id, book2.Id },
      bookIds,
      'La edición debe devolver los dos libros'
    );

    Edition__c fromEdition = [
      SELECT Id, (SELECT Book__c FROM Book_Editions__r)
      FROM Edition__c
      WHERE Id = :edition.Id
      LIMIT 1
    ];
    Assert.areEqual(
      2,
      fromEdition.Book_Editions__r.size(),
      'Book_Editions desde la edición debe devolver dos enlaces'
    );

    for (Book__c book : [
      SELECT Id, (SELECT Edition__c FROM Book_Editions__r)
      FROM Book__c
      WHERE Id IN :new List<Id>{ book1.Id, book2.Id }
    ]) {
      Assert.areEqual(
        1,
        book.Book_Editions__r.size(),
        'Cada libro debe ver un enlace'
      );
      Assert.areEqual(
        edition.Id,
        book.Book_Editions__r[0].Edition__c,
        'Cada libro debe ver la edición'
      );
    }
  }

  @IsTest
  static void sameBookInDifferentEditionsIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');

    Test.startTest();
    Database.SaveResult first = tryInsert(edition1.Id, book.Id);
    Database.SaveResult second = tryInsert(edition2.Id, book.Id);
    Test.stopTest();

    assertSuccess(first);
    assertSuccess(second);
  }

  @IsTest
  static void sameBookTwiceInEditionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition = newEdition('Edición');
    newLink(edition.Id, book.Id);

    Test.startTest();
    Database.SaveResult result = tryInsert(edition.Id, book.Id);
    Test.stopTest();

    assertDuplicate(result);
  }

  @IsTest
  static void changingBookToOneAlreadyInEditionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book1 = newBook('Libro 1');
    Book__c book2 = newBook('Libro 2');
    Edition__c edition = newEdition('Edición');
    newLink(edition.Id, book1.Id);
    Book_Edition__c link2 = newLink(edition.Id, book2.Id);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Edition__c(Id = link2.Id, Book__c = book1.Id)
    );
    Test.stopTest();

    assertDuplicate(result);
    Assert.areEqual(
      book2.Id,
      reload(link2.Id).Book__c,
      'El libro del enlace no debe cambiar'
    );
  }

  @IsTest
  static void changingBookToNewOneSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book1 = newBook('Libro 1');
    Book__c book3 = newBook('Libro 3');
    Edition__c edition = newEdition('Edición');
    Book_Edition__c link = newLink(edition.Id, book1.Id);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_Edition__c(Id = link.Id, Book__c = book3.Id)
    );
    Test.stopTest();

    assertSuccess(result);
    Book_Edition__c stored = reload(link.Id);
    Assert.areEqual(book3.Id, stored.Book__c, 'El libro debe haber cambiado');
    Assert.areEqual(
      expectedKey(edition.Id, book3.Id),
      stored.Unique_Key__c,
      'La clave debe recalcularse con el nuevo libro'
    );
  }

  @IsTest
  static void editionCannotBeChanged() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Book_Edition__c link = newLink(edition1.Id, book.Id);

    Test.startTest();
    Boolean rejected = false;
    try {
      link.Edition__c = edition2.Id;
      rejected = !tryUpdate(link).isSuccess();
    } catch (SObjectException e) {
      rejected = true;
    }
    Test.stopTest();

    Assert.isTrue(rejected, 'Cambiar la edición debe rechazarse');
    Assert.areEqual(
      edition1.Id,
      reload(link.Id).Edition__c,
      'La edición del enlace no debe cambiar'
    );
  }

  @IsTest
  static void missingBookIsRejected() {
    Edition__c edition = newEdition('Edición');

    Test.startTest();
    Database.SaveResult result = tryInsert(edition.Id, null);
    Test.stopTest();

    assertRejected(result);
  }

  @IsTest
  static void uniqueKeyIsEditionPipeBook() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition = newEdition('Edición');

    Test.startTest();
    Book_Edition__c link = newLink(edition.Id, book.Id);
    Test.stopTest();

    String key = reload(link.Id).Unique_Key__c;
    Assert.areEqual(
      expectedKey(edition.Id, book.Id),
      key,
      'La clave debe ser edición|libro'
    );
    Assert.areEqual(37, key.length(), 'Dos Ids de 18 caracteres y un |');
  }

  @IsTest
  static void manualUniqueKeyIsOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro');
    Edition__c edition = newEdition('Edición');
    String expected = expectedKey(edition.Id, book.Id);

    Test.startTest();
    Book_Edition__c record = new Book_Edition__c(
      Edition__c = edition.Id,
      Book__c = book.Id,
      Unique_Key__c = 'manual'
    );
    insert record;
    Assert.areEqual(
      expected,
      reload(record.Id).Unique_Key__c,
      'La clave manual debe sobrescribirse al insertar'
    );

    Book_Edition__c change = new Book_Edition__c(
      Id = record.Id,
      Unique_Key__c = 'otro'
    );
    update change;
    Test.stopTest();

    Assert.areEqual(
      expected,
      reload(record.Id).Unique_Key__c,
      'La clave manual debe sobrescribirse al actualizar'
    );
  }

  @IsTest
  static void deletingEditionDeletesLinksNotBooks() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book1 = newBook('Libro 1');
    Book__c book2 = newBook('Libro 2');
    Edition__c edition = newEdition('Edición');
    newLink(edition.Id, book1.Id);
    newLink(edition.Id, book2.Id);

    Test.startTest();
    delete edition;
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c = :edition.Id],
      'Los enlaces de la edición deben borrarse'
    );
    Assert.areEqual(
      2,
      [
        SELECT COUNT()
        FROM Book__c
        WHERE Id IN :new List<Id>{ book1.Id, book2.Id }
      ],
      'Los libros deben seguir existiendo'
    );
  }

  private static List<Book__c> newBooks(Integer count) {
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < count; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    return books;
  }

  @IsTest
  static void bulkDistinctPairsSave() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(200);
    Edition__c edition = newEdition('Edición');
    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Book__c book : books) {
      links.add(
        new Book_Edition__c(Edition__c = edition.Id, Book__c = book.Id)
      );
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    Integer saved = 0;
    for (Database.SaveResult result : results) {
      if (result.isSuccess()) {
        saved++;
      }
    }
    Assert.areEqual(200, saved, 'Los 200 enlaces deben guardarse');
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(199);
    Edition__c edition = newEdition('Edición');
    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Book__c book : books) {
      links.add(
        new Book_Edition__c(Edition__c = edition.Id, Book__c = book.Id)
      );
    }
    links.add(
      new Book_Edition__c(Edition__c = edition.Id, Book__c = books[0].Id)
    );

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(links, false);
    Test.stopTest();

    assertSuccess(results[0]);
    assertDuplicate(results[199]);
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c = :edition.Id],
      'Deben quedar 199 enlaces guardados'
    );
  }
}
