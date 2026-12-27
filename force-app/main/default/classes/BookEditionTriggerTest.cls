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
    Book__c otherBook = newBook('Libro B');
    Book_Edition__c link = newLink(edition.Id, book.Id);
    newLink(edition.Id, otherBook.Id);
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
    Assert.areEqual(
      199,
      [
        SELECT COUNT()
        FROM Book_Edition__c
        WHERE Edition__c = :edition.Id AND Is_Default__c = TRUE
      ],
      'Los 199 vínculos guardados deben quedar marcados por defecto'
    );
  }

  private static Book_Edition__c newMarkedLink(
    Id editionId,
    Id bookId,
    Boolean isDefault
  ) {
    Book_Edition__c record = new Book_Edition__c(
      Edition__c = editionId,
      Book__c = bookId,
      Is_Default__c = isDefault
    );
    insert record;
    return record;
  }

  private static Boolean isDefault(Id linkId) {
    return [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :linkId]
    .Is_Default__c;
  }

  @IsTest
  static void firstLinkOfBookIsMarkedAutomatically() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition = newEdition('Edición E');

    Test.startTest();
    Book_Edition__c link = newLink(edition.Id, book.Id);
    Test.stopTest();

    Assert.isTrue(isDefault(link.Id), 'El primer vínculo debe quedar marcado');
  }

  @IsTest
  static void severalFirstLinksAtOnceMarkTheFirstOne() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Edition__c edition3 = newEdition('Edición 3');
    List<Book_Edition__c> links = new List<Book_Edition__c>{
      new Book_Edition__c(Edition__c = edition1.Id, Book__c = book.Id),
      new Book_Edition__c(Edition__c = edition2.Id, Book__c = book.Id),
      new Book_Edition__c(Edition__c = edition3.Id, Book__c = book.Id)
    };

    Test.startTest();
    insert links;
    Test.stopTest();

    Assert.isTrue(isDefault(links[0].Id), 'El primero de la lista debe ganar');
    Assert.isFalse(isDefault(links[1].Id), 'El segundo no debe estar marcado');
    Assert.isFalse(isDefault(links[2].Id), 'El tercero no debe estar marcado');
  }

  @IsTest
  static void addingUnmarkedLinkKeepsExistingMark() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Book_Edition__c link1 = newMarkedLink(edition1.Id, book.Id, true);

    Test.startTest();
    Book_Edition__c link2 = newMarkedLink(edition2.Id, book.Id, false);
    Test.stopTest();

    Assert.isTrue(isDefault(link1.Id), 'L1 debe seguir marcado');
    Assert.isFalse(isDefault(link2.Id), 'L2 no debe marcarse');
  }

  @IsTest
  static void managerCreatingMarkedLinkMovesTheMark() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Book_Edition__c link1 = newMarkedLink(edition1.Id, book.Id, true);

    Id profileId = [
      SELECT Id
      FROM Profile
      WHERE Name = 'Minimum Access - Salesforce'
      LIMIT 1
    ]
    .Id;
    Id permissionSetId = [
      SELECT Id
      FROM PermissionSet
      WHERE Name = 'LibraryManager'
      LIMIT 1
    ]
    .Id;
    String uniqueName =
      'mgr' + String.valueOf(Crypto.getRandomInteger()).replace('-', '');
    User manager = new User(
      Alias = 'mgr',
      Email = uniqueName + '@example.com',
      Username = uniqueName + '@example.com.biblioteca',
      LastName = 'Manager',
      ProfileId = profileId,
      TimeZoneSidKey = 'Europe/Madrid',
      LocaleSidKey = 'es_ES',
      EmailEncodingKey = 'UTF-8',
      LanguageLocaleKey = 'en_US'
    );
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert manager;
      insert new PermissionSetAssignment(
        AssigneeId = manager.Id,
        PermissionSetId = permissionSetId
      );
    }

    Book_Edition__c link2 = new Book_Edition__c(
      Edition__c = edition2.Id,
      Book__c = book.Id,
      Is_Default__c = true
    );
    Test.startTest();
    System.runAs(manager) {
      insert link2;
    }
    Test.stopTest();

    Assert.isTrue(isDefault(link2.Id), 'L2 debe quedarse con la marca');
    Assert.isFalse(isDefault(link1.Id), 'L1 debe desmarcarse solo');
  }

  @IsTest
  static void twoMarkedLinksInSameInsertOldestWins() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Edition__c edition3 = newEdition('Edición 3');
    Book_Edition__c link1 = newMarkedLink(edition1.Id, book.Id, true);
    List<Book_Edition__c> links = new List<Book_Edition__c>{
      new Book_Edition__c(
        Edition__c = edition2.Id,
        Book__c = book.Id,
        Is_Default__c = true
      ),
      new Book_Edition__c(
        Edition__c = edition3.Id,
        Book__c = book.Id,
        Is_Default__c = true
      )
    };

    Test.startTest();
    insert links;
    Test.stopTest();

    Assert.isTrue(isDefault(links[0].Id), 'L2 (el primero) debe ganar');
    Assert.isFalse(isDefault(link1.Id), 'L1 debe desmarcarse');
    Assert.isFalse(isDefault(links[1].Id), 'L3 debe desmarcarse');
  }

  @IsTest
  static void deletingMarkedLinkMarksOldestByDateNotById() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Edition__c edition3 = newEdition('Edición 3');
    Book__c otherBook = newBook('Libro B');
    Book_Edition__c link1 = newMarkedLink(edition1.Id, book.Id, true);
    Book_Edition__c link2 = newMarkedLink(edition2.Id, book.Id, false);
    Book_Edition__c link3 = newMarkedLink(edition3.Id, book.Id, false);
    newLink(edition1.Id, otherBook.Id);
    Datetime now = Datetime.now();
    Test.setCreatedDate(link1.Id, now.addDays(-3));
    Test.setCreatedDate(link3.Id, now.addDays(-2));
    Test.setCreatedDate(link2.Id, now.addDays(-1));

    Test.startTest();
    delete link1;
    Test.stopTest();

    Assert.isTrue(
      isDefault(link3.Id),
      'L3 (más antiguo por fecha) debe marcarse'
    );
    Assert.isFalse(isDefault(link2.Id), 'L2 no debe marcarse');
  }

  @IsTest
  static void anthologyMarksOnlyBookWithoutLinks() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Edition__c edition0 = newEdition('Edición 0');
    Edition__c edition = newEdition('Antología');
    Book_Edition__c linkB0 = newMarkedLink(edition0.Id, bookB.Id, true);
    List<Book_Edition__c> links = new List<Book_Edition__c>{
      new Book_Edition__c(Edition__c = edition.Id, Book__c = bookA.Id),
      new Book_Edition__c(Edition__c = edition.Id, Book__c = bookB.Id)
    };

    Test.startTest();
    insert links;
    Test.stopTest();

    Assert.isTrue(isDefault(links[0].Id), 'A-E debe quedar marcado');
    Assert.isFalse(isDefault(links[1].Id), 'B-E no debe marcarse');
    Assert.isTrue(isDefault(linkB0.Id), 'B0 debe seguir marcado');
  }

  @IsTest
  static void markingAnotherLinkByHandUnmarksThePrevious() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book_Edition__c l1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c l2 = newMarkedLink(newEdition('E2').Id, bookA.Id, false);

    Test.startTest();
    update new Book_Edition__c(Id = l2.Id, Is_Default__c = true);
    Test.stopTest();

    Assert.isTrue(isDefault(l2.Id), 'L2 debe quedar marcado');
    Assert.isFalse(isDefault(l1.Id), 'L1 debe desmarcarse solo');
  }

  @IsTest
  static void unmarkingTheMarkedLinkPassesMarkToOldest() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book_Edition__c l1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c l2 = newMarkedLink(newEdition('E2').Id, bookA.Id, false);
    Book_Edition__c l3 = newMarkedLink(newEdition('E3').Id, bookA.Id, false);

    Test.startTest();
    update new Book_Edition__c(Id = l1.Id, Is_Default__c = false);
    Test.stopTest();

    Assert.isTrue(
      isDefault(l2.Id),
      'L2 (el más antiguo restante) debe marcarse'
    );
    Assert.isFalse(isDefault(l1.Id), 'L1 debe quedar desmarcado');
    Assert.isFalse(isDefault(l3.Id), 'L3 no debe marcarse');
  }

  @IsTest
  static void unmarkingTheOnlyLinkMarksItAgain() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book_Edition__c l1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);

    Test.startTest();
    update new Book_Edition__c(Id = l1.Id, Is_Default__c = false);
    Test.stopTest();

    Assert.isTrue(isDefault(l1.Id), 'L1 debe volver a marcarse solo');
  }

  @IsTest
  static void movingMarkedLinkToBookWithMarkedLinkKeepsDestinationMark() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Book_Edition__c x = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c a2 = newMarkedLink(newEdition('E2').Id, bookA.Id, false);
    Book_Edition__c b1 = newMarkedLink(newEdition('E3').Id, bookB.Id, true);

    Test.startTest();
    update new Book_Edition__c(Id = x.Id, Book__c = bookB.Id);
    Test.stopTest();

    Assert.isFalse(isDefault(x.Id), 'X debe llegar desmarcado');
    Assert.isTrue(isDefault(b1.Id), 'B1 debe conservar la marca');
    Assert.isTrue(isDefault(a2.Id), 'A2 debe recibir la marca del origen');
  }

  @IsTest
  static void movingAndMarkingInSameSaveTakesTheMarkFromDestination() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Book_Edition__c a1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c x = newMarkedLink(newEdition('E2').Id, bookA.Id, false);
    Book_Edition__c b1 = newMarkedLink(newEdition('E3').Id, bookB.Id, true);

    Test.startTest();
    update new Book_Edition__c(
      Id = x.Id,
      Book__c = bookB.Id,
      Is_Default__c = true
    );
    Test.stopTest();

    Assert.isTrue(isDefault(x.Id), 'X debe quedar marcado');
    Assert.isFalse(isDefault(b1.Id), 'B1 debe desmarcarse solo');
    Assert.isTrue(isDefault(a1.Id), 'A1 debe seguir marcado');
  }

  @IsTest
  static void movingLinkToBookWithoutLinksMarksIt() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Book_Edition__c a1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c x = newMarkedLink(newEdition('E2').Id, bookA.Id, false);

    Test.startTest();
    update new Book_Edition__c(Id = x.Id, Book__c = bookB.Id);
    Test.stopTest();

    Assert.isTrue(isDefault(x.Id), 'X debe quedar marcado en el libro vacío');
    Assert.isTrue(isDefault(a1.Id), 'A1 debe seguir marcado');
  }

  @IsTest
  static void twoMarkedInSameUpdateOldestWins() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book_Edition__c l1 = newMarkedLink(newEdition('E1').Id, bookA.Id, true);
    Book_Edition__c l2 = newMarkedLink(newEdition('E2').Id, bookA.Id, false);
    Book_Edition__c l3 = newMarkedLink(newEdition('E3').Id, bookA.Id, false);

    Test.startTest();
    update new List<Book_Edition__c>{
      new Book_Edition__c(Id = l2.Id, Is_Default__c = true),
      new Book_Edition__c(Id = l3.Id, Is_Default__c = true)
    };
    Test.stopTest();

    Assert.isTrue(isDefault(l2.Id), 'L2 (el más antiguo) debe ganar');
    Assert.isFalse(isDefault(l1.Id), 'L1 debe desmarcarse');
    Assert.isFalse(isDefault(l3.Id), 'L3 debe desmarcarse');
  }

  @IsTest
  static void editingLinkWithoutChangesFixesTheBook() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Edition__c e1 = newEdition('E1');
    Edition__c e2 = newEdition('E2');
    BookDefaultEdition.saving = true;
    Book_Edition__c l1 = newMarkedLink(e1.Id, bookA.Id, false);
    Book_Edition__c l2 = newMarkedLink(e2.Id, bookA.Id, false);
    BookDefaultEdition.saving = false;

    Test.startTest();
    update new Book_Edition__c(Id = l2.Id);
    Test.stopTest();

    Assert.isTrue(isDefault(l1.Id), 'L1 (el más antiguo) debe marcarse');
    Assert.isFalse(isDefault(l2.Id), 'L2 no debe marcarse');
  }

  private static final String LAST_BOOK_MESSAGE = 'Una edición siempre tiene al menos un libro: no se puede quitar el último.';

  private static void assertLastBookRejected(Database.DeleteResult result) {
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
    Assert.isTrue(
      error.getFields().isEmpty(),
      'Debe ser un error del registro, sin campo'
    );
    Assert.areEqual(
      LAST_BOOK_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
  }

  private static Integer countLinks(Id editionId) {
    return [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c = :editionId];
  }

  @IsTest
  static void deletingTheOnlyLinkOfEditionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro A');
    Edition__c edition = newEdition('Edición E');
    Book_Edition__c link = newLink(edition.Id, book.Id);

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(
      new List<Book_Edition__c>{ link },
      false
    );
    Test.stopTest();

    assertLastBookRejected(results[0]);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Edition__c WHERE Id = :link.Id],
      'El Libro-Edición debe seguir existiendo'
    );
  }

  @IsTest
  static void deletingOneOfTwoLinksOfEditionIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Edition__c edition = newEdition('Edición E');
    Book_Edition__c linkA = newLink(edition.Id, bookA.Id);
    Book_Edition__c linkB = newLink(edition.Id, bookB.Id);

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(
      new List<Book_Edition__c>{ linkA },
      false
    );
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess(), 'El borrado debe tener éxito');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c WHERE Id = :linkA.Id],
      'El Libro-Edición borrado no debe existir'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Edition__c WHERE Id = :linkB.Id],
      'El otro Libro-Edición debe seguir existiendo'
    );
  }

  @IsTest
  static void deletingAllLinksOfOneEditionAndOneOfAnotherInSameOperation() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Edition__c edition1 = newEdition('Edición 1');
    Edition__c edition2 = newEdition('Edición 2');
    Book_Edition__c e1a = newLink(edition1.Id, bookA.Id);
    Book_Edition__c e1b = newLink(edition1.Id, bookB.Id);
    Book_Edition__c e2a = newLink(edition2.Id, bookA.Id);
    Book_Edition__c e2b = newLink(edition2.Id, bookB.Id);

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(
      new List<Book_Edition__c>{ e1a, e1b, e2a },
      false
    );
    Test.stopTest();

    assertLastBookRejected(results[0]);
    assertLastBookRejected(results[1]);
    Assert.isTrue(results[2].isSuccess(), 'El de la edición 2 debe borrarse');
    Assert.areEqual(
      2,
      countLinks(edition1.Id),
      'Los dos de la edición 1 deben seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_Edition__c WHERE Id = :e2b.Id],
      'La edición 2 debe conservar el otro'
    );
    Assert.areEqual(
      1,
      countLinks(edition2.Id),
      'La edición 2 debe quedarse con un solo vínculo'
    );
  }

  @IsTest
  static void bulkDeletingOneLinkOfEach200EditionsSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(2);
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      editions.add(
        new Edition__c(
          Name = 'Edición ' + i,
          Pages__c = 300,
          Edition_Type__c = 'Pocket',
          Skip_Copy_Guard__c = true
        )
      );
    }
    insert editions;
    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Edition__c edition : editions) {
      links.add(
        new Book_Edition__c(Edition__c = edition.Id, Book__c = books[0].Id)
      );
      links.add(
        new Book_Edition__c(Edition__c = edition.Id, Book__c = books[1].Id)
      );
    }
    insert links;
    List<Book_Edition__c> toDelete = new List<Book_Edition__c>();
    for (Integer i = 0; i < links.size(); i += 2) {
      toDelete.add(links[i]);
    }

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(toDelete, false);
    Test.stopTest();

    Integer succeeded = 0;
    for (Database.DeleteResult result : results) {
      if (result.isSuccess()) {
        succeeded++;
      }
    }
    Assert.areEqual(200, succeeded, 'Los 200 borrados deben tener éxito');
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c IN :editions],
      'Deben quedar 200 Libro-Edición'
    );
    Assert.areEqual(
      200,
      [
          SELECT COUNT_DISTINCT(Edition__c)
          FROM Book_Edition__c
          WHERE Edition__c IN :editions
        ][0]
        .get('expr0'),
      'Debe quedar uno por edición'
    );
  }
}
