@IsTest
private with sharing class LatestAdditionsControllerTest {
  private static final String DEFAULT_COVER = '/resource/Default_Cover';
  private static final DateTime BASE_DATE = DateTime.now().addDays(-100);

  private static Book__c newBook(String name) {
    return new Book__c(Name = name, Skip_Author_Guard__c = true);
  }

  private static Edition__c newEdition(String name, String coverUrl) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Cover_URL__c = coverUrl,
      Skip_Copy_Guard__c = true
    );
  }

  private static Shelf__c insertShelf() {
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
    return shelf;
  }

  // Creation date of record i out of 14: 0..11 are distinct, 12 and 13 share the newest one.
  private static DateTime dateOf(Integer i) {
    return i >= 12 ? BASE_DATE.addDays(20) : BASE_DATE.addDays(i);
  }

  private static void setDates(List<SObject> records) {
    for (Integer i = 0; i < records.size(); i++) {
      Test.setCreatedDate(records[i].Id, dateOf(i));
    }
  }

  private static void assertOrder(
    List<LatestAdditionsController.Card> cards,
    List<SObject> records
  ) {
    // Expected: 13, 12 (same date, bigger Id first), 11, 10, ..., 2.
    Assert.areEqual(12, cards.size(), 'Debe devolver 12 tarjetas');
    for (Integer k = 0; k < 12; k++) {
      Integer expected = 13 - k;
      Assert.areEqual(
        records[expected].Id,
        cards[k].id,
        'Id inesperado en la posición ' + k
      );
    }
  }

  @IsTest
  static void latestBooksReturnsTwelveNewestFirst() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 14; i++) {
      books.add(newBook('Book ' + (i < 10 ? '0' : '') + i));
    }
    insert books;
    setDates(books);

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestBooks();
    Test.stopTest();

    assertOrder(cards, books);
    for (Integer k = 0; k < 12; k++) {
      Assert.areEqual(
        books[13 - k].Name,
        cards[k].name,
        'Nombre inesperado en la posición ' + k
      );
    }
  }

  @IsTest
  static void latestBooksCoverComesFromDefaultEdition() {
    TestDataFactory.insertDefaultAuthor();
    Book__c withCover = newBook('With cover');
    Book__c noUrl = newBook('No url');
    Book__c noEditions = newBook('No editions');
    insert new List<Book__c>{ withCover, noUrl, noEditions };
    Edition__c editionA = newEdition('Edition A', 'https://example.com/a.jpg');
    Edition__c editionB = newEdition('Edition B', 'https://example.com/b.jpg');
    Edition__c editionC = newEdition('Edition C', null);
    insert new List<Edition__c>{ editionA, editionB, editionC };
    Book_Edition__c markedLink = new Book_Edition__c(
      Book__c = withCover.Id,
      Edition__c = editionA.Id
    );
    insert markedLink;
    insert new Book_Edition__c(
      Book__c = withCover.Id,
      Edition__c = editionB.Id
    );
    Book_Edition__c noUrlLink = new Book_Edition__c(
      Book__c = noUrl.Id,
      Edition__c = editionC.Id
    );
    insert noUrlLink;
    Assert.isTrue(
      [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :markedLink.Id]
      .Is_Default__c,
      'Precondición: el primer vínculo debe quedar marcado'
    );
    Assert.isTrue(
      [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :noUrlLink.Id]
      .Is_Default__c,
      'Precondición: el vínculo único debe quedar marcado'
    );

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestBooks();
    Test.stopTest();

    Map<Id, String> coverByBook = new Map<Id, String>();
    for (LatestAdditionsController.Card card : cards) {
      coverByBook.put(card.id, card.coverUrl);
    }
    Assert.areEqual(3, cards.size(), 'Deben salir los tres libros');
    Assert.areEqual(
      'https://example.com/a.jpg',
      coverByBook.get(withCover.Id),
      'Portada de la edición marcada'
    );
    Assert.areEqual(
      DEFAULT_COVER,
      coverByBook.get(noUrl.Id),
      'Edición marcada sin URL: portada por defecto'
    );
    Assert.areEqual(
      DEFAULT_COVER,
      coverByBook.get(noEditions.Id),
      'Libro sin ediciones: portada por defecto'
    );
  }

  @IsTest
  static void latestEditionsReturnsTwelveNewestFirst() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 14; i++) {
      editions.add(newEdition('Edition ' + (i < 10 ? '0' : '') + i, null));
    }
    insert editions;
    setDates(editions);

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestEditions();
    Test.stopTest();

    assertOrder(cards, editions);
    for (Integer k = 0; k < 12; k++) {
      Assert.areEqual(
        editions[13 - k].Name,
        cards[k].name,
        'Nombre inesperado en la posición ' + k
      );
    }
  }

  @IsTest
  static void latestEditionsCoverFallsBackToDefault() {
    Edition__c withUrl = newEdition('With url', 'https://example.com/e.jpg');
    Edition__c noUrl = newEdition('No url', null);
    insert new List<Edition__c>{ withUrl, noUrl };

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestEditions();
    Test.stopTest();

    Map<Id, String> coverByEdition = new Map<Id, String>();
    for (LatestAdditionsController.Card card : cards) {
      coverByEdition.put(card.id, card.coverUrl);
    }
    Assert.areEqual(2, cards.size(), 'Deben salir las dos ediciones');
    Assert.areEqual(
      'https://example.com/e.jpg',
      coverByEdition.get(withUrl.Id),
      'Edición con URL'
    );
    Assert.areEqual(
      DEFAULT_COVER,
      coverByEdition.get(noUrl.Id),
      'Edición sin URL: portada por defecto'
    );
  }

  @IsTest
  static void latestCopiesReturnsTwelveNewestFirstEachCopyItsOwnCard() {
    Shelf__c shelf = insertShelf();
    Edition__c editionA = newEdition('Edition A', null);
    Edition__c editionB = newEdition('Edition B', null);
    insert new List<Edition__c>{ editionA, editionB };
    List<Copy__c> copies = new List<Copy__c>();
    for (Integer i = 0; i < 14; i++) {
      copies.add(
        new Copy__c(
          Edition__c = Math.mod(i, 2) == 0 ? editionA.Id : editionB.Id,
          Shelf__c = shelf.Id
        )
      );
    }
    insert copies;
    setDates(copies);

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestCopies();
    Test.stopTest();

    assertOrder(cards, copies);
  }

  @IsTest
  static void latestCopiesTextAndCover() {
    TestDataFactory.insertDefaultAuthor();
    Shelf__c shelf = insertShelf();
    Book__c bookOne = newBook('Only book');
    Book__c bookTwo = newBook('Anthology book 1');
    Book__c bookThree = newBook('Anthology book 2');
    insert new List<Book__c>{ bookOne, bookTwo, bookThree };
    Edition__c single = newEdition(
      'Single edition',
      'https://example.com/s.jpg'
    );
    Edition__c anthology = newEdition('Anthology edition', null);
    Edition__c orphan = newEdition(
      'Orphan edition',
      'https://example.com/o.jpg'
    );
    insert new List<Edition__c>{ single, anthology, orphan };
    insert new List<Book_Edition__c>{
      new Book_Edition__c(Book__c = bookOne.Id, Edition__c = single.Id),
      new Book_Edition__c(Book__c = bookTwo.Id, Edition__c = anthology.Id),
      new Book_Edition__c(Book__c = bookThree.Id, Edition__c = anthology.Id)
    };
    Copy__c copySingle = new Copy__c(
      Edition__c = single.Id,
      Shelf__c = shelf.Id
    );
    Copy__c copyAnthology = new Copy__c(
      Edition__c = anthology.Id,
      Shelf__c = shelf.Id
    );
    Copy__c copyOrphan = new Copy__c(
      Edition__c = orphan.Id,
      Shelf__c = shelf.Id
    );
    insert new List<Copy__c>{ copySingle, copyAnthology, copyOrphan };
    // Names are normalised on save: compare with the stored values.
    String storedBookName = [SELECT Name FROM Book__c WHERE Id = :bookOne.Id]
    .Name;
    String storedAnthologyName = [
      SELECT Name
      FROM Edition__c
      WHERE Id = :anthology.Id
    ]
    .Name;
    String storedOrphanName = [
      SELECT Name
      FROM Edition__c
      WHERE Id = :orphan.Id
    ]
    .Name;

    Test.startTest();
    List<LatestAdditionsController.Card> cards = LatestAdditionsController.getLatestCopies();
    Test.stopTest();

    Map<Id, LatestAdditionsController.Card> byId = new Map<Id, LatestAdditionsController.Card>();
    for (LatestAdditionsController.Card card : cards) {
      byId.put(card.id, card);
    }
    Assert.areEqual(3, cards.size(), 'Deben salir las tres copias');
    Assert.areEqual(
      storedBookName,
      byId.get(copySingle.Id).name,
      'Un solo libro: título del libro'
    );
    Assert.areEqual(
      'https://example.com/s.jpg',
      byId.get(copySingle.Id).coverUrl,
      'Portada de la edición'
    );
    Assert.areEqual(
      storedAnthologyName,
      byId.get(copyAnthology.Id).name,
      'Varios libros: nombre de la edición'
    );
    Assert.areEqual(
      DEFAULT_COVER,
      byId.get(copyAnthology.Id).coverUrl,
      'Edición sin URL: portada por defecto'
    );
    Assert.areEqual(
      storedOrphanName,
      byId.get(copyOrphan.Id).name,
      'Sin libros: nombre de la edición'
    );
    Assert.areEqual(
      'https://example.com/o.jpg',
      byId.get(copyOrphan.Id).coverUrl,
      'Portada de la edición sin libros'
    );
  }

  @IsTest
  static void userWithoutPermissionsGetsAnException() {
    Profile profile = [
      SELECT Id
      FROM Profile
      WHERE Name = 'Minimum Access - Salesforce'
      LIMIT 1
    ];
    User noAccess = new User(
      Alias = 'noacc',
      Email = 'noacc@example.com',
      EmailEncodingKey = 'UTF-8',
      LastName = 'NoAccess',
      LanguageLocaleKey = 'en_US',
      LocaleSidKey = 'en_US',
      ProfileId = profile.Id,
      TimeZoneSidKey = 'Europe/Madrid',
      Username = 'noacc' + System.currentTimeMillis() + '@example.com'
    );
    insert noAccess;

    Boolean booksFailed = false;
    Boolean editionsFailed = false;
    Boolean copiesFailed = false;
    Test.startTest();
    System.runAs(noAccess) {
      try {
        LatestAdditionsController.getLatestBooks();
      } catch (Exception e) {
        booksFailed = true;
      }
      try {
        LatestAdditionsController.getLatestEditions();
      } catch (Exception e) {
        editionsFailed = true;
      }
      try {
        LatestAdditionsController.getLatestCopies();
      } catch (Exception e) {
        copiesFailed = true;
      }
    }
    Test.stopTest();

    Assert.isTrue(booksFailed, 'getLatestBooks debe lanzar una excepción');
    Assert.isTrue(
      editionsFailed,
      'getLatestEditions debe lanzar una excepción'
    );
    Assert.isTrue(copiesFailed, 'getLatestCopies debe lanzar una excepción');
  }
}
