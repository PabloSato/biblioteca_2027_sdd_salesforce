@isTest
private class NewEditionControllerTest {
  // ---------- data helpers ----------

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

  private static void linkAuthors(Id bookId, List<Author__c> authors) {
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (Author__c author : authors) {
      links.add(
        new Book_Author__c(
          Book__c = bookId,
          Author__c = author.Id,
          Role__c = 'Author',
          Replace_Default_Author__c = true
        )
      );
    }
    insert links;
  }

  private static List<Book__c> newBooks(List<String> titles) {
    List<Book__c> records = new List<Book__c>();
    for (String title : titles) {
      records.add(new Book__c(Name = title, Skip_Author_Guard__c = true));
    }
    insert records;
    return records;
  }

  // 11 books whose normalized names sort: alfa, libro 01 ... libro 10
  private static List<Book__c> elevenBooks() {
    List<String> titles = new List<String>{ 'El Alfa Zzq' };
    for (Integer i = 1; i <= 10; i++) {
      titles.add('Libro ' + (i < 10 ? '0' : '') + i + ' Zzq');
    }
    return newBooks(titles);
  }

  private static Set<Id> idsOf(NewEditionController.BookSearchResult result) {
    Set<Id> ids = new Set<Id>();
    for (NewEditionController.BookOption option : result.books) {
      ids.add(option.id);
    }
    return ids;
  }

  // ---------- tests ----------

  @isTest
  static void c1AccentedAndUpperCaseWordsFindTheBook() {
    TestDataFactory.insertDefaultAuthor();
    Book__c hit = newBook('La Isla del Tesoro');
    newBook('El Faro');

    Test.startTest();
    NewEditionController.BookSearchResult result = NewEditionController.searchBooks(
      'ISLA tesóro',
      null
    );
    Test.stopTest();

    Assert.isTrue(result.searched, 'there were valid words');
    Assert.areEqual(1, result.books.size(), 'only the matching book');
    Assert.areEqual(hit.Id, result.books[0].id, 'id of the book');
    Assert.areEqual(
      [SELECT Name FROM Book__c WHERE Id = :hit.Id].Name,
      result.books[0].title,
      'title of the book'
    );
  }

  @isTest
  static void c2EachWordMatchesTitleOrAuthorNameOrAliasButNotSagaUniverseOrCollection() {
    TestDataFactory.insertDefaultAuthor();
    Book__c island = newBook('La Isla del Tesoro');
    linkAuthors(
      island.Id,
      new List<Author__c>{ newAuthor('Robert Louis Stevenson', 'RLS') }
    );
    newAuthor('J. R. R. Tolkien', null);

    Universe__c universe = new Universe__c(Name = 'Zorbalia Universe');
    insert universe;
    Saga__c saga = new Saga__c(
      Name = 'Zorbalia Saga',
      Universe__c = universe.Id
    );
    insert saga;
    Collection__c collection = new Collection__c(Name = 'Zorbalia Collection');
    insert collection;
    Book__c other = new Book__c(
      Name = 'Otro Titulo',
      Skip_Author_Guard__c = true,
      Saga__c = saga.Id,
      Saga_Number__c = 1
    );
    insert other;
    Edition__c edition = new Edition__c(
      Name = 'Edicion de prueba',
      Skip_Copy_Guard__c = true,
      Pages__c = 100,
      Edition_Type__c = 'Pocket',
      Languages__c = 'Spanish',
      Collection__c = collection.Id
    );
    insert edition;
    insert new Book_Edition__c(Book__c = other.Id, Edition__c = edition.Id);

    Test.startTest();
    NewEditionController.BookSearchResult byName = NewEditionController.searchBooks(
      'isla stevenson',
      null
    );
    NewEditionController.BookSearchResult byAlias = NewEditionController.searchBooks(
      'isla rls',
      null
    );
    NewEditionController.BookSearchResult noAuthor = NewEditionController.searchBooks(
      'isla tolkien',
      null
    );
    NewEditionController.BookSearchResult viaGroups = NewEditionController.searchBooks(
      'zorbalia',
      null
    );
    Test.stopTest();

    Assert.areEqual(
      new Set<Id>{ island.Id },
      idsOf(byName),
      'title word plus author name'
    );
    Assert.areEqual(
      new Set<Id>{ island.Id },
      idsOf(byAlias),
      'title word plus author alias'
    );
    Assert.areEqual(
      0,
      noAuthor.books.size(),
      'a word that matches no title and no author excludes the book'
    );
    Assert.areEqual(
      0,
      viaGroups.books.size(),
      'saga, universe and collection are not searched'
    );
  }

  @isTest
  static void c3ReturnsTenOrderedByNormalizedNameAndFlagsHasMore() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> eleven = elevenBooks();

    Test.startTest();
    NewEditionController.BookSearchResult over = NewEditionController.searchBooks(
      'zzq',
      null
    );
    delete eleven[10];
    NewEditionController.BookSearchResult exact = NewEditionController.searchBooks(
      'zzq',
      null
    );
    Test.stopTest();

    Assert.areEqual(10, over.books.size(), 'ten books with eleven matches');
    Assert.isTrue(over.hasMore, 'hasMore with eleven matches');
    Assert.areEqual(
      eleven[0].Id,
      over.books[0].id,
      'El Alfa (alfa) goes first by normalized name'
    );
    Assert.areEqual(eleven[1].Id, over.books[1].id, 'then Libro 01');
    Assert.areEqual(10, exact.books.size(), 'ten books with ten matches');
    Assert.isFalse(exact.hasMore, 'no hasMore with exactly ten matches');
  }

  @isTest
  static void c4ExcludedIdsDoNotAppearNorCountForTheTenNorHasMore() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> eleven = elevenBooks();
    Id excluded = eleven[5].Id;

    Test.startTest();
    NewEditionController.BookSearchResult result = NewEditionController.searchBooks(
      'zzq',
      new List<Id>{ excluded }
    );
    Test.stopTest();

    Set<Id> ids = idsOf(result);
    Assert.areEqual(10, result.books.size(), 'the other ten books');
    Assert.isFalse(ids.contains(excluded), 'the excluded book is absent');
    Assert.isFalse(result.hasMore, 'excluded book does not count for hasMore');
  }

  @isTest
  static void c5AuthorsAreJoinedByNormalizedNameOfTheAuthor() {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Libro Compartido');
    linkAuthors(
      book.Id,
      new List<Author__c>{
        newAuthor('Zoe Pérez', null),
        newAuthor('Ana Ruiz', null)
      }
    );

    Test.startTest();
    NewEditionController.BookSearchResult result = NewEditionController.searchBooks(
      'compartido',
      null
    );
    Test.stopTest();

    Assert.areEqual(1, result.books.size(), 'the book is found');
    Assert.areEqual(
      'Ana Ruiz, Zoe Pérez',
      result.books[0].authors,
      'authors ordered and joined'
    );
  }

  @isTest
  static void c6NoValidWordMeansNotSearched() {
    TestDataFactory.insertDefaultAuthor();
    newBook('El Libro A');

    Test.startTest();
    NewEditionController.BookSearchResult empty = NewEditionController.searchBooks(
      '',
      null
    );
    NewEditionController.BookSearchResult oneChar = NewEditionController.searchBooks(
      'a',
      null
    );
    Test.stopTest();

    for (
      NewEditionController.BookSearchResult result : new List<NewEditionController.BookSearchResult>{
        empty,
        oneChar
      }
    ) {
      Assert.isFalse(result.searched, 'no valid word: not searched');
      Assert.areEqual(0, result.books.size(), 'no valid word: no books');
    }
  }

  private static Shelf__c newShelf() {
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

  @isTest
  static void c7SaveEditionCreatesEditionBookLinksAndCopy() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(
      new List<String>{ 'Primer Libro', 'Segundo Libro' }
    );
    Shelf__c shelf = newShelf();
    Edition__c edition = new Edition__c(
      Name = 'Edicion Nueva',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      ISBN__c = '9780306406157'
    );

    Test.startTest();
    NewEditionController.EditionSaveResult result = NewEditionController.saveEdition(
      edition,
      new List<Id>{ books[0].Id, books[1].Id },
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.editionId, 'the edition id is returned');
    Assert.isTrue(result.errors.isEmpty(), 'no errors');
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :result.editionId],
      'the edition exists'
    );
    Set<Id> linked = new Set<Id>();
    for (Book_Edition__c link : [
      SELECT Book__c
      FROM Book_Edition__c
      WHERE Edition__c = :result.editionId
    ]) {
      linked.add(link.Book__c);
    }
    Assert.areEqual(
      new Set<Id>{ books[0].Id, books[1].Id },
      linked,
      'one Book_Edition__c per chosen book'
    );
    List<Copy__c> copies = [
      SELECT Shelf__c
      FROM Copy__c
      WHERE Edition__c = :result.editionId
    ];
    Assert.areEqual(1, copies.size(), 'one copy');
    Assert.areEqual(shelf.Id, copies[0].Shelf__c, 'the copy is on the shelf');
  }

  @isTest
  static void c8SaveEditionWithBadIsbnReturnsMessageAndCreatesNothing() {
    TestDataFactory.insertDefaultAuthor();
    List<Book__c> books = newBooks(new List<String>{ 'Libro Uno' });
    Shelf__c shelf = newShelf();
    Edition__c edition = new Edition__c(
      Name = 'Edicion Mala',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      ISBN__c = '12-34'
    );

    Test.startTest();
    NewEditionController.EditionSaveResult result = NewEditionController.saveEdition(
      edition,
      new List<Id>{ books[0].Id },
      shelf.Id
    );
    Test.stopTest();

    Assert.isNull(result.editionId, 'no edition id');
    Assert.isTrue(
      result.errors.contains(
        'El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.'
      ),
      'the ISBN_Format message is returned: ' + result.errors
    );
    Assert.areEqual(0, [SELECT COUNT() FROM Edition__c], 'no edition');
    Assert.areEqual(0, [SELECT COUNT() FROM Book_Edition__c], 'no link');
    Assert.areEqual(0, [SELECT COUNT() FROM Copy__c], 'no copy');
  }
}
