@isTest
private class BookSearchControllerTest {
  @isTest
  static void filterOptionsAreTheActiveValuesOfTheOrgPicklists() {
    List<Schema.PicklistEntry> expectedTags = activeEntries(
      Book__c.Tags__c.getDescribe().getPicklistValues()
    );
    List<Schema.PicklistEntry> expectedLanguages = activeEntries(
      Edition__c.Languages__c.getDescribe().getPicklistValues()
    );

    Test.startTest();
    BookSearchController.FilterOptions result = BookSearchController.getFilterOptions();
    Test.stopTest();

    assertSameOptions('tags', expectedTags, result.tags);
    assertSameOptions('languages', expectedLanguages, result.languages);

    Assert.isTrue(
      containsOption(result.languages, 'Spanish', 'Castellano'),
      'languages must include Spanish / Castellano'
    );
    Assert.isTrue(
      containsOption(result.tags, 'Africa', 'África'),
      'tags must include Africa / África'
    );
  }

  // ---------- search: data helpers ----------

  private static Integer counter = 0;

  private static Book__c newBook(String title) {
    Book__c record = new Book__c(Name = title, Skip_Author_Guard__c = true);
    insert record;
    return record;
  }

  private static Author__c newAuthor(String name, String alias) {
    Author__c record = new Author__c(Name = name, Alias__c = alias);
    insert record;
    return record;
  }

  private static void linkAuthor(Id bookId, Id authorId) {
    insert new Book_Author__c(
      Book__c = bookId,
      Author__c = authorId,
      Role__c = 'Author',
      Replace_Default_Author__c = true
    );
  }

  private static Book__c newBookBy(String title, String authorName) {
    Book__c book = newBook(title);
    linkAuthor(book.Id, newAuthor(authorName, null).Id);
    return book;
  }

  private static void addEdition(Id bookId, Id collectionId, String coverUrl) {
    counter++;
    Edition__c edition = new Edition__c(
      Name = 'Edicion de prueba ' + counter,
      Skip_Copy_Guard__c = true,
      Pages__c = 100,
      Edition_Type__c = 'Pocket',
      Languages__c = 'Spanish',
      Collection__c = collectionId,
      Cover_URL__c = coverUrl
    );
    insert edition;
    insert new Book_Edition__c(Book__c = bookId, Edition__c = edition.Id);
  }

  private static void assertResult(
    List<Id> expected,
    BookSearchController.SearchResult result,
    String message
  ) {
    Assert.areEqual(expected.size(), result.total, message + ': total');
    Assert.areEqual(
      expected.size(),
      result.books.size(),
      message + ': number of books'
    );
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i],
        result.books[i].id,
        message + ': book at position ' + i
      );
    }
  }

  private static void assertOnly(
    Book__c expected,
    String text,
    String message
  ) {
    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      text,
      null,
      null
    );
    Test.stopTest();
    assertResult(new List<Id>{ expected.Id }, result, message);
  }

  // ---------- search: tests ----------

  @isTest
  static void s1TitleMatches() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('La Isla Misteriosa');
    newBook('El Faro');
    assertOnly(hit, 'Misteriosa', 'title');
  }

  @isTest
  static void s2AuthorNameMatches() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBookBy('Libro Alfa', 'Julio Verne');
    newBookBy('Libro Beta', 'Otro Escritor');
    assertOnly(hit, 'verne', 'author name');
  }

  @isTest
  static void s3AuthorAliasMatches() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('Libro Alfa');
    linkAuthor(hit.Id, newAuthor('Escritor Uno', 'Cervantes').Id);
    newBookBy('Libro Beta', 'Escritor Dos');
    assertOnly(hit, 'cervantes', 'author alias');
  }

  @isTest
  static void s4SagaNameMatches() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = new Saga__c(Name = 'Mundodisco');
    insert saga;
    Book__c hit = new Book__c(
      Name = 'Libro Alfa',
      Skip_Author_Guard__c = true,
      Saga__c = saga.Id,
      Saga_Number__c = 1
    );
    insert hit;
    newBook('Libro Beta');
    assertOnly(hit, 'mundodisco', 'saga name');
  }

  @isTest
  static void s5OwnUniverseMatches() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = new Universe__c(Name = 'Cosmere');
    insert universe;
    Book__c hit = new Book__c(
      Name = 'Libro Alfa',
      Skip_Author_Guard__c = true,
      Universe__c = universe.Id
    );
    insert hit;
    newBook('Libro Beta');
    assertOnly(hit, 'cosmere', 'own universe');
  }

  @isTest
  static void s6SagaUniverseMatches() {
    TestDataFactory.insertDefaultAuthor();
    Universe__c universe = new Universe__c(Name = 'Cosmere');
    insert universe;
    Saga__c saga = new Saga__c(Name = 'Sagaprueba', Universe__c = universe.Id);
    insert saga;
    Book__c hit = new Book__c(
      Name = 'Libro Alfa',
      Skip_Author_Guard__c = true,
      Saga__c = saga.Id,
      Saga_Number__c = 1
    );
    insert hit;
    newBook('Libro Beta');
    assertOnly(hit, 'cosmere', 'saga universe');
  }

  @isTest
  static void s7CollectionMatches() {
    TestDataFactory.insertDefaultAuthor();
    Collection__c collection = new Collection__c(Name = 'Austral');
    insert collection;
    Book__c hit = newBook('Libro Alfa');
    addEdition(hit.Id, collection.Id, null);
    Book__c miss = newBook('Libro Beta');
    addEdition(miss.Id, null, null);
    assertOnly(hit, 'austral', 'collection');
  }

  @isTest
  static void s8WordMatchesInTheMiddle() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('La Isla Misteriosa');
    newBook('El Faro');
    assertOnly(hit, 'steri', 'contains');
  }

  @isTest
  static void s9WordsMayBeInDifferentFields() {
    TestDataFactory.insertDefaultAuthor();
    Author__c verne = newAuthor('Julio Verne', null);
    Book__c hit = newBook('La Isla Misteriosa');
    linkAuthor(hit.Id, verne.Id);
    newBookBy('La Isla del Tesoro', 'Robert Stevenson');
    Book__c journey = newBook('Viaje al Centro de la Tierra');
    linkAuthor(journey.Id, verne.Id);
    assertOnly(hit, 'verne isla', 'all words');
  }

  @isTest
  static void s10TextIsNormalized() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('La Isla Misteriosa');
    newBook('El Faro');
    assertOnly(hit, 'La ÍSLA', 'case, accent and article');
  }

  @isTest
  static void s11SignsAreStripped() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBookBy('La Isla Misteriosa', 'Julio Verne');
    newBookBy('El Faro', 'Otro Escritor');

    Test.startTest();
    BookSearchController.SearchResult byAuthor = BookSearchController.search(
      'verne,',
      null,
      null
    );
    BookSearchController.SearchResult byTitle = BookSearchController.search(
      '¿misteriosa?',
      null,
      null
    );
    Test.stopTest();

    assertResult(new List<Id>{ hit.Id }, byAuthor, 'verne,');
    assertResult(new List<Id>{ hit.Id }, byTitle, '¿misteriosa?');
  }

  @isTest
  static void s12ShortWordsAreDiscarded() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBookBy('La Isla Misteriosa', 'Julio Verne');
    newBookBy('El Faro', 'Otro Escritor');
    assertOnly(hit, 'verne y', 'short word');
  }

  @isTest
  static void s13TextWithoutSearchWordsReturnsNothingAndDoesNotQuery() {
    TestDataFactory.insertDefaultAuthor();
    newBook('La Isla Misteriosa');
    newBook('El Faro');

    Test.startTest();
    Integer before = Limits.getQueries();
    BookSearchController.SearchResult result = BookSearchController.search(
      'a',
      null,
      null
    );
    Integer after = Limits.getQueries();
    Test.stopTest();

    Assert.areEqual(0, result.total, 'total must be 0');
    Assert.areEqual(0, result.books.size(), 'books must be empty');
    Assert.areEqual(before, after, 'no query may run without search words');
  }

  @isTest
  static void s14OnlyTheFirstTenWordsAreUsed() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBookBy('La Isla Misteriosa', 'Julio Verne');
    newBookBy('El Faro', 'Otro Escritor');
    assertOnly(
      hit,
      'isla verne isla verne isla verne isla verne isla verne zzzz',
      'eleventh word ignored'
    );
  }

  @isTest
  static void s15PercentIsLiteral() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('100% Real');
    newBook('1000 Real');
    assertOnly(hit, '100%', 'percent');
  }

  @isTest
  static void s16UnderscoreIsLiteral() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('Archivo_Secreto');
    newBook('ArchivoXSecreto');
    assertOnly(hit, 'o_s', 'underscore');
  }

  @isTest
  static void s17BackslashIsLiteral() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('Barra\\Invertida');
    newBook('Barra Invertida');
    assertOnly(hit, 'a\\i', 'backslash');
  }

  @isTest
  static void s18CoverComesFromTheDefaultEditionOrDefaultCover() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Portada A');
    addEdition(bookA.Id, null, 'https://books.google.com/a.jpg');
    addEdition(bookA.Id, null, 'https://books.google.com/b.jpg');
    Book__c bookB = newBook('Portada B');
    addEdition(bookB.Id, null, null);
    Book__c bookC = newBook('Portada C');

    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      'portada',
      null,
      null
    );
    Test.stopTest();

    assertResult(
      new List<Id>{ bookA.Id, bookB.Id, bookC.Id },
      result,
      'covers'
    );
    Assert.areEqual(
      'https://books.google.com/a.jpg',
      result.books[0].coverUrl,
      'cover of the default edition'
    );
    Assert.areEqual(
      '/resource/Default_Cover',
      result.books[1].coverUrl,
      'blank cover URL falls back to the default cover'
    );
    Assert.areEqual(
      '/resource/Default_Cover',
      result.books[2].coverUrl,
      'a book without editions uses the default cover'
    );
  }

  @isTest
  static void s19OrderIsNormalizedNameThenNameThenCreatedDate() {
    TestDataFactory.insertDefaultAuthor();
    Book__c zeta = newBook('Zeta Prueba');
    Book__c cancion = newBook('Cancion Prueba');
    Book__c cancionAccent = newBook('Canción Prueba');
    Book__c duneNewer = newBook('Dune Prueba');
    Book__c duneOlder = newBook('Dune Prueba');
    Test.setCreatedDate(duneOlder.Id, Datetime.now().addDays(-10));
    Test.setCreatedDate(duneNewer.Id, Datetime.now().addDays(-1));

    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      'prueba',
      null,
      null
    );
    Test.stopTest();

    assertResult(
      new List<Id>{
        cancion.Id,
        cancionAccent.Id,
        duneOlder.Id,
        duneNewer.Id,
        zeta.Id
      },
      result,
      'order'
    );
  }

  @isTest
  static void s20MoreThanFiftyShowsFiftyAndRealTotal() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 1; i <= 55; i++) {
      books.add(
        new Book__c(
          Name = 'Libro Comun ' + String.valueOf(100 + i),
          Skip_Author_Guard__c = true
        )
      );
    }
    insert books;

    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      'comun',
      null,
      null
    );
    Test.stopTest();

    Assert.areEqual(55, result.total, 'total is the real total');
    Assert.areEqual(50, result.books.size(), 'at most 50 books');
    for (Integer i = 0; i < 50; i++) {
      Assert.areEqual(
        books[i].Id,
        result.books[i].id,
        'book at position ' + i + ' must be the first 50 of the order'
      );
    }
  }

  // ---------- filters: helpers and tests ----------

  private static Book__c newTaggedBook(String title, String tags) {
    Book__c record = new Book__c(
      Name = title,
      Skip_Author_Guard__c = true,
      Tags__c = tags
    );
    insert record;
    return record;
  }

  private static void addEditionIn(Id bookId, String languages) {
    counter++;
    Edition__c edition = new Edition__c(
      Name = 'Edicion de idioma ' + counter,
      Skip_Copy_Guard__c = true,
      Pages__c = 100,
      Edition_Type__c = 'Pocket',
      Languages__c = languages
    );
    insert edition;
    insert new Book_Edition__c(Book__c = bookId, Edition__c = edition.Id);
  }

  @isTest
  static void f1TagAloneFilters() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newTaggedBook('Libro A', 'Africa;AncientRome');
    newTaggedBook('Libro B', 'AncientRome');
    newBook('Libro C');

    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      null,
      'Africa',
      null
    );
    Test.stopTest();

    assertResult(new List<Id>{ bookA.Id }, result, 'tag alone');
  }

  @isTest
  static void f2LanguageAloneFilters() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    addEditionIn(bookA.Id, 'Spanish');
    addEditionIn(bookA.Id, 'English;French');
    Book__c bookB = newBook('Libro B');
    addEditionIn(bookB.Id, 'Spanish');
    newBook('Libro C');

    Test.startTest();
    BookSearchController.SearchResult french = BookSearchController.search(
      null,
      null,
      'French'
    );
    BookSearchController.SearchResult spanish = BookSearchController.search(
      null,
      null,
      'Spanish'
    );
    Test.stopTest();

    assertResult(new List<Id>{ bookA.Id }, french, 'French');
    assertResult(new List<Id>{ bookA.Id, bookB.Id }, spanish, 'Spanish');
  }

  @isTest
  static void f3TextTagAndLanguageCombine() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newTaggedBook('Libro prueba A', 'Africa');
    addEditionIn(bookA.Id, 'English');
    Book__c bookB = newTaggedBook('Libro prueba B', 'Africa');
    addEditionIn(bookB.Id, 'Spanish');
    Book__c bookC = newBook('Libro prueba C');
    addEditionIn(bookC.Id, 'English');
    Book__c bookD = newTaggedBook('Libro D', 'Africa');
    addEditionIn(bookD.Id, 'English');

    Test.startTest();
    BookSearchController.SearchResult result = BookSearchController.search(
      'prueba',
      'Africa',
      'English'
    );
    Test.stopTest();

    assertResult(new List<Id>{ bookA.Id }, result, 'combined');
  }

  private static List<Schema.PicklistEntry> activeEntries(
    List<Schema.PicklistEntry> entries
  ) {
    List<Schema.PicklistEntry> active = new List<Schema.PicklistEntry>();
    for (Schema.PicklistEntry entry : entries) {
      if (entry.isActive()) {
        active.add(entry);
      }
    }
    return active;
  }

  private static void assertSameOptions(
    String listName,
    List<Schema.PicklistEntry> expected,
    List<BookSearchController.Option> actual
  ) {
    Assert.areEqual(
      expected.size(),
      actual.size(),
      listName + ': number of options'
    );
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i].getLabel(),
        actual[i].label,
        listName + ': label at position ' + i
      );
      Assert.areEqual(
        expected[i].getValue(),
        actual[i].value,
        listName + ': value at position ' + i
      );
    }
  }

  private static Boolean containsOption(
    List<BookSearchController.Option> options,
    String value,
    String label
  ) {
    for (BookSearchController.Option option : options) {
      if (value.equals(option.value) && label.equals(option.label)) {
        return true;
      }
    }
    return false;
  }
}
