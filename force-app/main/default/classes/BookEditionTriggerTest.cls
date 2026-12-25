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

  private static Id newShelfId() {
    House__c house = new House__c(Name = 'House');
    insert house;
    Room__c room = new Room__c(Name = 'Room', House__c = house.Id);
    insert room;
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Bookcase',
      Room__c = room.Id
    );
    insert bookcase;
    Shelf__c shelf = new Shelf__c(Name = 'S1', Bookcase__c = bookcase.Id);
    insert shelf;
    return shelf.Id;
  }

  private static Boolean isOwned(Id bookId) {
    return [SELECT Is_Owned__c FROM Book__c WHERE Id = :bookId LIMIT 1]
    .Is_Owned__c;
  }

  @IsTest
  static void linkingBookToEditionWithCopySetsBookOwned() {
    TestDataFactory.insertDefaultAuthor();
    Id shelfId = newShelfId();
    Book__c book = newBook('Libro A');
    Edition__c edition = newEdition('Edición E');
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = shelfId);
    update new Book__c(Id = book.Id, Is_Owned__c = false);

    Test.startTest();
    newLink(edition.Id, book.Id);
    Test.stopTest();

    Assert.isTrue(
      isOwned(book.Id),
      'El libro debe quedar como "Lo tengo" al vincularlo a una edición con copia'
    );
  }

  @IsTest
  static void unlinkingOnlyEditionWithCopyClearsBookOwned() {
    TestDataFactory.insertDefaultAuthor();
    Id shelfId = newShelfId();
    Book__c book = newBook('Libro A');
    Edition__c edition = newEdition('Edición E');
    Book_Edition__c link = newLink(edition.Id, book.Id);
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = shelfId);
    update new Book__c(Id = book.Id, Is_Owned__c = true);

    Test.startTest();
    delete link;
    Test.stopTest();

    Assert.isFalse(
      isOwned(book.Id),
      'El libro debe dejar de ser "Lo tengo" al borrar su único vínculo'
    );
  }

  @IsTest
  static void changingLinkBookRecalculatesOldAndNewBook() {
    TestDataFactory.insertDefaultAuthor();
    Id shelfId = newShelfId();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Edition__c edition = newEdition('Edición E');
    Book_Edition__c link = newLink(edition.Id, bookA.Id);
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = shelfId);
    update new List<Book__c>{
      new Book__c(Id = bookA.Id, Is_Owned__c = true),
      new Book__c(Id = bookB.Id, Is_Owned__c = false)
    };

    Test.startTest();
    update new Book_Edition__c(Id = link.Id, Book__c = bookB.Id);
    Test.stopTest();

    Assert.isFalse(
      isOwned(bookA.Id),
      'El libro antiguo debe dejar de ser "Lo tengo"'
    );
    Assert.isTrue(isOwned(bookB.Id), 'El libro nuevo debe pasar a "Lo tengo"');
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

  private static List<Book__c> newBooks(Integer count) {
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < count; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    return books;
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(199);
    Edition__c edition = newEdition('Edición');
    insert new Copy__c(Edition__c = edition.Id, Shelf__c = newShelfId());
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
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Book__c WHERE Id IN :books AND Is_Owned__c = TRUE],
      'Los 199 libros vinculados deben ser "Lo tengo"'
    );
  }
}
