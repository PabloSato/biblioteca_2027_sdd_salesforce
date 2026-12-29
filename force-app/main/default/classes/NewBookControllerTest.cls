@IsTest
private class NewBookControllerTest {
  private static List<Author__c> insertAuthors(List<String> names) {
    List<Author__c> authors = new List<Author__c>();
    for (String name : names) {
      authors.add(new Author__c(Name = name));
    }
    insert authors;
    return authors;
  }

  private static Book__c newBook(String name) {
    return new Book__c(Name = name, Reading_Status__c = 'Pending');
  }

  private static Book_Author__c link(Id authorId, String role) {
    return new Book_Author__c(Author__c = authorId, Role__c = role);
  }

  private static List<List<String>> describeValues(
    Schema.DescribeFieldResult d
  ) {
    List<String> labels = new List<String>();
    List<String> values = new List<String>();
    for (Schema.PicklistEntry entry : d.getPicklistValues()) {
      if (entry.isActive()) {
        labels.add(entry.getLabel());
        values.add(entry.getValue());
      }
    }
    return new List<List<String>>{ labels, values };
  }

  private static void assertOptions(
    List<NewBookController.Option> actual,
    Schema.DescribeFieldResult d,
    String what
  ) {
    List<List<String>> expected = describeValues(d);
    Assert.areEqual(
      expected[0].size(),
      actual.size(),
      what + ': number of active values.'
    );
    for (Integer i = 0; i < actual.size(); i++) {
      Assert.areEqual(
        expected[0][i],
        actual[i].label,
        what + ': label at position ' + i
      );
      Assert.areEqual(
        expected[1][i],
        actual[i].value,
        what + ': value at position ' + i
      );
    }
  }

  @IsTest
  static void getFormDataReturnsActivePicklistValuesInOrder() {
    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    assertOptions(
      data.readingStatuses,
      Book__c.Reading_Status__c.getDescribe(),
      'readingStatuses'
    );
    assertOptions(data.tags, Book__c.Tags__c.getDescribe(), 'tags');
    assertOptions(data.roles, Book_Author__c.Role__c.getDescribe(), 'roles');
    Assert.isFalse(data.roles.isEmpty(), 'Roles must not be empty.');
  }

  @IsTest
  static void getFormDataListsDefaultAuthorFirstThenByNormalizedName() {
    Author__c vvaa = TestDataFactory.insertDefaultAuthor();
    List<Author__c> inserted = insertAuthors(
      new List<String>{ 'Gamma', 'Beta', 'El Alfa' }
    );

    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    List<Author__c> expected = [
      SELECT Id, Name
      FROM Author__c
      WHERE Id IN :inserted
      ORDER BY Normalized_Name__c
    ];
    Assert.areEqual(
      4,
      data.authors.size(),
      'VV.AA. plus the three authors must be listed.'
    );
    Assert.areEqual(vvaa.Id, data.authors[0].value, 'VV.AA. must come first.');
    Assert.areEqual(
      'VV.AA.',
      data.authors[0].label,
      'VV.AA. label is its Name.'
    );
    List<String> literalOrder = new List<String>{ 'El Alfa', 'Beta', 'Gamma' };
    for (Integer i = 0; i < literalOrder.size(); i++) {
      Assert.areEqual(
        literalOrder[i],
        data.authors[i + 1].label,
        'Normalized order must be El Alfa, Beta, Gamma at position ' + (i + 1)
      );
    }
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i].Id,
        data.authors[i + 1].value,
        'Author at position ' + (i + 1) + ' must follow Normalized_Name__c.'
      );
      Assert.areEqual(
        expected[i].Name,
        data.authors[i + 1].label,
        'Label must be the Name at position ' + (i + 1)
      );
    }
  }

  @IsTest
  static void getFormDataListsSagasByNormalizedNameWithUniverseName() {
    Universe__c universe = new Universe__c(Name = 'Middle Earth');
    insert universe;
    List<Saga__c> toInsert = new List<Saga__c>{
      new Saga__c(Name = 'Gamma'),
      new Saga__c(Name = 'Beta', Universe__c = universe.Id),
      new Saga__c(Name = 'El Alfa')
    };
    insert toInsert;

    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    List<Saga__c> expected = [
      SELECT Id, Name
      FROM Saga__c
      WHERE Id IN :toInsert
      ORDER BY Normalized_Name__c
    ];
    Assert.areEqual(3, data.sagas.size(), 'The three sagas must be listed.');
    List<String> literalOrder = new List<String>{ 'El Alfa', 'Beta', 'Gamma' };
    for (Integer i = 0; i < literalOrder.size(); i++) {
      Assert.areEqual(
        literalOrder[i],
        data.sagas[i].label,
        'Normalized order must be El Alfa, Beta, Gamma at position ' + i
      );
      Assert.areEqual(
        expected[i].Id,
        data.sagas[i].value,
        'Saga at position ' + i + ' must follow Normalized_Name__c.'
      );
    }
    Assert.areEqual(
      'Middle Earth',
      data.sagas[1].universeName,
      'The saga with a universe must carry its name.'
    );
    Assert.isNull(
      data.sagas[0].universeName,
      'A saga without universe has no universeName.'
    );
    Assert.isNull(
      data.sagas[2].universeName,
      'A saga without universe has no universeName.'
    );
  }

  @IsTest
  static void getFormDataListsUniversesByNormalizedName() {
    List<Universe__c> toInsert = new List<Universe__c>{
      new Universe__c(Name = 'Gamma'),
      new Universe__c(Name = 'Beta'),
      new Universe__c(Name = 'El Alfa')
    };
    insert toInsert;

    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    List<Universe__c> expected = [
      SELECT Id, Name
      FROM Universe__c
      WHERE Id IN :toInsert
      ORDER BY Normalized_Name__c
    ];
    Assert.areEqual(
      3,
      data.universes.size(),
      'The three universes must be listed.'
    );
    List<String> literalOrder = new List<String>{ 'El Alfa', 'Beta', 'Gamma' };
    for (Integer i = 0; i < literalOrder.size(); i++) {
      Assert.areEqual(
        literalOrder[i],
        data.universes[i].label,
        'Normalized order must be El Alfa, Beta, Gamma at position ' + i
      );
      Assert.areEqual(
        expected[i].Id,
        data.universes[i].value,
        'Value must be the Id at position ' + i
      );
    }
  }

  @IsTest
  static void saveBookCreatesBookWithItsAuthors() {
    TestDataFactory.insertDefaultAuthor();
    List<Author__c> authors = insertAuthors(
      new List<String>{ 'Author One', 'Author Two' }
    );

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('the lonely island'),
      new List<Book_Author__c>{
        link(authors[0].Id, 'Author'),
        link(authors[1].Id, 'Illustrator')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Book__c saved = [SELECT Name FROM Book__c WHERE Id = :result.bookId];
    Assert.areEqual(
      saved.Name,
      result.bookName,
      'bookName must be the name as saved by the org.'
    );
    Assert.areNotEqual(
      'the lonely island',
      result.bookName,
      'The org must have applied the title format.'
    );
    Assert.isTrue(result.errors.isEmpty(), 'No errors expected.');
    Assert.isTrue(result.authorFailures.isEmpty(), 'No author failures.');
    Assert.isTrue(result.editionErrors.isEmpty(), 'No edition errors.');
    Assert.isFalse(result.defaultAuthorLinked, 'VV.AA. must not be linked.');
    List<Book_Author__c> links = [
      SELECT Author__c, Role__c
      FROM Book_Author__c
      WHERE Book__c = :result.bookId
      ORDER BY Role__c
    ];
    Assert.areEqual(2, links.size(), 'Both authors must be linked.');
    Map<Id, String> roles = new Map<Id, String>();
    for (Book_Author__c ba : links) {
      roles.put(ba.Author__c, ba.Role__c);
    }
    Assert.areEqual('Author', roles.get(authors[0].Id), 'First author role.');
    Assert.areEqual(
      'Illustrator',
      roles.get(authors[1].Id),
      'Second author role.'
    );
  }

  @IsTest
  static void saveBookWithoutAuthorsLinksDefaultAuthor() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('Book Without Authors'),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isTrue(
      result.defaultAuthorLinked,
      'defaultAuthorLinked must be true.'
    );
  }

  @IsTest
  static void saveBookWithBlankTitleReturnsOrgMessage() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('   '),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book must be created.');
    Assert.isNull(result.bookName, 'bookName must be null.');
    Assert.isTrue(
      result.errors.contains('El título es obligatorio.'),
      'errors must carry the org message: ' + result.errors
    );
    Assert.areEqual(0, [SELECT COUNT() FROM Book__c], 'No book must exist.');
  }

  @IsTest
  static void saveBookWithRepeatedAuthorReportsAuthorFailure() {
    TestDataFactory.insertDefaultAuthor();
    List<Author__c> authors = insertAuthors(new List<String>{ 'Repeated' });

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('Repeated Author Book'),
      new List<Book_Author__c>{
        link(authors[0].Id, 'Author'),
        link(authors[0].Id, 'Author')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.areEqual(
      1,
      result.authorFailures.size(),
      'One author link must fail.'
    );
    Assert.areEqual(
      authors[0].Id,
      result.authorFailures[0].authorId,
      'The failure must name the repeated author.'
    );
    Assert.isTrue(
      String.isNotBlank(result.authorFailures[0].message),
      'The failure message must not be empty.'
    );
  }

  @IsTest
  static void saveBookWithEditionCreatesEditionAndCopy() {
    TestDataFactory.insertDefaultAuthor();
    List<Author__c> authors = insertAuthors(
      new List<String>{ 'Edition Author' }
    );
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

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('Book With Edition'),
      new List<Book_Author__c>{ link(authors[0].Id, 'Author') },
      new Edition__c(
        Name = 'Edition Of Book',
        Pages__c = 300,
        Edition_Type__c = 'Pocket'
      ),
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isTrue(result.editionErrors.isEmpty(), 'No edition errors.');
    List<Book_Edition__c> bookEditions = [
      SELECT Edition__c
      FROM Book_Edition__c
      WHERE Book__c = :result.bookId
    ];
    Assert.areEqual(1, bookEditions.size(), 'The book must have one edition.');
    List<Copy__c> copies = [
      SELECT Shelf__c
      FROM Copy__c
      WHERE Edition__c = :bookEditions[0].Edition__c
    ];
    Assert.areEqual(1, copies.size(), 'The edition must have one copy.');
    Assert.areEqual(
      shelf.Id,
      copies[0].Shelf__c,
      'The copy must be on the shelf.'
    );
  }

  @IsTest
  static void saveBookWithMalformedIsbnReportsEditionErrors() {
    TestDataFactory.insertDefaultAuthor();
    List<Author__c> authors = insertAuthors(new List<String>{ 'Isbn Author' });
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

    Test.startTest();
    NewBookController.SaveResult result = NewBookController.saveBook(
      newBook('Book Bad Isbn'),
      new List<Book_Author__c>{ link(authors[0].Id, 'Author') },
      new Edition__c(
        Name = 'Bad Isbn Edition',
        Pages__c = 300,
        Edition_Type__c = 'Pocket',
        ISBN__c = '123'
      ),
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Boolean found = false;
    for (String message : result.editionErrors) {
      if (message.contains('El ISBN debe tener 10 caracteres')) {
        found = true;
      }
    }
    Assert.isTrue(
      found,
      'editionErrors must carry the ISBN_Format message: ' +
      result.editionErrors
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c],
      'No edition must remain.'
    );
  }

  private static void assertOrdered(
    List<NewBookController.Option> actual,
    List<SObject> expected,
    String parentField,
    String what
  ) {
    Assert.areEqual(expected.size(), actual.size(), what + ': size.');
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i].Id,
        actual[i].value,
        what + ': value at position ' + i + ' must follow Normalized_Name__c.'
      );
      Assert.areEqual(
        (String) expected[i].get('Name'),
        actual[i].label,
        what + ': label at position ' + i
      );
      if (parentField != null) {
        Assert.areEqual(
          (Id) expected[i].get(parentField),
          actual[i].parentId,
          what + ': parentId at position ' + i
        );
      }
    }
  }

  @IsTest
  static void getFormDataListsEditionTypesAndLanguagesInOrder() {
    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    assertOptions(
      data.editionTypes,
      Edition__c.Edition_Type__c.getDescribe(),
      'editionTypes'
    );
    assertOptions(
      data.languages,
      Edition__c.Languages__c.getDescribe(),
      'languages'
    );
    Assert.isFalse(data.editionTypes.isEmpty(), 'Edition types not empty.');
    Assert.isFalse(data.languages.isEmpty(), 'Languages not empty.');
  }

  @IsTest
  static void getFormDataListsCollectionsAndLocationTreeByNormalizedName() {
    insert new List<Collection__c>{
      new Collection__c(Name = 'Gamma'),
      new Collection__c(Name = 'Beta'),
      new Collection__c(Name = 'El Alfa')
    };
    List<House__c> houses = new List<House__c>{
      new House__c(Name = 'Gamma'),
      new House__c(Name = 'El Alfa')
    };
    insert houses;
    // Every name is unique within its list, so Normalized_Name__c has no ties.
    List<Room__c> rooms = new List<Room__c>();
    Integer n = 0;
    for (House__c h : houses) {
      n++;
      rooms.add(new Room__c(Name = 'Gamma ' + n, House__c = h.Id));
      rooms.add(new Room__c(Name = 'El Alfa ' + n, House__c = h.Id));
      rooms.add(new Room__c(Name = 'Beta ' + n, House__c = h.Id));
    }
    insert rooms;
    List<Bookcase__c> bookcases = new List<Bookcase__c>();
    n = 0;
    for (Room__c r : rooms) {
      n++;
      bookcases.add(new Bookcase__c(Name = 'Gamma ' + n, Room__c = r.Id));
      bookcases.add(new Bookcase__c(Name = 'El Alfa ' + n, Room__c = r.Id));
    }
    insert bookcases;
    List<Shelf__c> shelves = new List<Shelf__c>();
    n = 0;
    for (Bookcase__c b : bookcases) {
      n++;
      shelves.add(new Shelf__c(Name = 'Gamma ' + n, Bookcase__c = b.Id));
      shelves.add(new Shelf__c(Name = 'El Alfa ' + n, Bookcase__c = b.Id));
    }
    insert shelves;

    Test.startTest();
    NewBookController.FormData data = NewBookController.getFormData();
    Test.stopTest();

    Assert.areEqual(3, data.collections.size(), 'Three collections.');
    Assert.areEqual('El Alfa', data.collections[0].label, 'First collection.');
    Assert.areEqual('Beta', data.collections[1].label, 'Second collection.');
    Assert.areEqual('Gamma', data.collections[2].label, 'Third collection.');
    assertOrdered(
      data.collections,
      [SELECT Id, Name FROM Collection__c ORDER BY Normalized_Name__c],
      null,
      'collections'
    );
    assertOrdered(
      data.houses,
      [SELECT Id, Name FROM House__c ORDER BY Normalized_Name__c],
      null,
      'houses'
    );
    assertOrdered(
      data.rooms,
      [SELECT Id, Name, House__c FROM Room__c ORDER BY Normalized_Name__c],
      'House__c',
      'rooms'
    );
    assertOrdered(
      data.bookcases,
      [
        SELECT Id, Name, Room__c
        FROM Bookcase__c
        ORDER BY Normalized_Name__c
      ],
      'Room__c',
      'bookcases'
    );
    assertOrdered(
      data.shelves,
      [SELECT Id, Name, Bookcase__c FROM Shelf__c ORDER BY Normalized_Name__c],
      'Bookcase__c',
      'shelves'
    );
    Assert.areEqual('El Alfa', data.houses[0].label, 'Houses by normalized.');
    Assert.areEqual('Gamma', data.houses[1].label, 'Houses by normalized.');
    Assert.areEqual(6, data.rooms.size(), 'Six rooms.');
    Assert.areEqual('El Alfa 1', data.rooms[0].label, 'Rooms literal order 0.');
    Assert.areEqual('El Alfa 2', data.rooms[1].label, 'Rooms literal order 1.');
    Assert.areEqual('Beta 1', data.rooms[2].label, 'Rooms literal order 2.');
    Assert.areEqual('Beta 2', data.rooms[3].label, 'Rooms literal order 3.');
    Assert.areEqual('Gamma 1', data.rooms[4].label, 'Rooms literal order 4.');
    Assert.areEqual('Gamma 2', data.rooms[5].label, 'Rooms literal order 5.');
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

  private static Id saveExistingBook() {
    TestDataFactory.insertDefaultAuthor();
    NewBookController.SaveResult saved = NewBookController.saveBook(
      newBook('Existing Book'),
      new List<Book_Author__c>(),
      null,
      null
    );
    Assert.isNotNull(saved.bookId, 'Setup: the book must be created.');
    return saved.bookId;
  }

  @IsTest
  static void saveEditionCreatesEditionLinkAndCopyForExistingBook() {
    Id bookId = saveExistingBook();
    Shelf__c shelf = insertShelf();

    Test.startTest();
    NewBookController.EditionSaveResult result = NewBookController.saveEdition(
      new Edition__c(
        Name = 'Fixed Edition',
        Pages__c = 300,
        Edition_Type__c = 'Pocket'
      ),
      bookId,
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.editionId, 'The edition must be created.');
    Assert.isTrue(result.errors.isEmpty(), 'No errors: ' + result.errors);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :result.editionId],
      'The edition must exist.'
    );
    Assert.areEqual(
      1,
      [
        SELECT COUNT()
        FROM Book_Edition__c
        WHERE Edition__c = :result.editionId AND Book__c = :bookId
      ],
      'The edition must be linked to the book.'
    );
    List<Copy__c> copies = [
      SELECT Shelf__c
      FROM Copy__c
      WHERE Edition__c = :result.editionId
    ];
    Assert.areEqual(1, copies.size(), 'The edition must have one copy.');
    Assert.areEqual(
      shelf.Id,
      copies[0].Shelf__c,
      'The copy must be on the shelf.'
    );
  }

  @IsTest
  static void saveEditionWithMalformedIsbnReturnsOrgMessageAndCreatesNothing() {
    Id bookId = saveExistingBook();
    Shelf__c shelf = insertShelf();

    Test.startTest();
    NewBookController.EditionSaveResult result = NewBookController.saveEdition(
      new Edition__c(
        Name = 'Bad Isbn Edition',
        Pages__c = 300,
        Edition_Type__c = 'Pocket',
        ISBN__c = '123'
      ),
      bookId,
      shelf.Id
    );
    Test.stopTest();

    Assert.isNull(result.editionId, 'No edition must be created.');
    Boolean found = false;
    for (String message : result.errors) {
      if (message.contains('El ISBN debe tener 10 caracteres')) {
        found = true;
      }
    }
    Assert.isTrue(
      found,
      'errors must carry the ISBN_Format message: ' + result.errors
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c],
      'No edition must remain.'
    );
    Assert.areEqual(0, [SELECT COUNT() FROM Copy__c], 'No copy must remain.');
  }

  @IsTest
  static void createOptionCreatesAuthorAndReturnsAuthorsWithDefaultFirst() {
    Author__c vvaa = TestDataFactory.insertDefaultAuthor();
    insertAuthors(new List<String>{ 'Zeta Writer', 'Alfa Writer' });

    Test.startTest();
    NewBookController.CreateResult result = NewBookController.createOption(
      'Author__c',
      'julio verne',
      null
    );
    Test.stopTest();

    Assert.isNull(result.error, 'No error expected: ' + result.error);
    Assert.isNotNull(result.id, 'The author must be created.');
    List<Author__c> saved = [
      SELECT Name
      FROM Author__c
      WHERE Id = :result.id
    ];
    Assert.areEqual(1, saved.size(), 'The author must exist in the org.');
    Assert.areEqual(
      'Julio Verne',
      result.name,
      'name must be the title-formatted Name.'
    );
    Assert.isTrue(
      saved[0].Name.equals(result.name),
      'name must be the Name as saved.'
    );
    Assert.areEqual(
      vvaa.Id,
      result.options[0].value,
      'VV.AA. must come first in options.'
    );
    List<Author__c> expected = [
      SELECT Id, Name
      FROM Author__c
      WHERE Id != :vvaa.Id
      ORDER BY Normalized_Name__c
    ];
    Assert.areEqual(
      expected.size() + 1,
      result.options.size(),
      'options must hold VV.AA. plus every other author.'
    );
    Boolean found = false;
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i].Id,
        result.options[i + 1].value,
        'Author at position ' + (i + 1) + ' must follow Normalized_Name__c.'
      );
      if (expected[i].Id == result.id) {
        found = true;
      }
    }
    Assert.isTrue(found, 'options must contain the new author.');
  }

  @IsTest
  static void createOptionCreatesSagaInUniverseAndReturnsUniverseName() {
    Universe__c universe = new Universe__c(Name = 'Middle Earth');
    insert universe;
    insert new List<Saga__c>{
      new Saga__c(Name = 'Zeta Saga'),
      new Saga__c(Name = 'Alfa Saga')
    };

    Test.startTest();
    NewBookController.CreateResult result = NewBookController.createOption(
      'Saga__c',
      'the ring',
      universe.Id
    );
    Test.stopTest();

    Assert.isNull(result.error, 'No error expected: ' + result.error);
    Assert.isNotNull(result.id, 'The saga must be created.');
    Saga__c saved = [
      SELECT Name, Universe__c
      FROM Saga__c
      WHERE Id = :result.id
    ];
    Assert.areEqual(
      universe.Id,
      saved.Universe__c,
      'The saga must belong to the universe.'
    );
    Assert.areEqual(saved.Name, result.name, 'name must be the saved Name.');
    Assert.areEqual(3, result.options.size(), 'options must list every saga.');
    Boolean found = false;
    for (NewBookController.Option option : result.options) {
      if (option.value == result.id) {
        found = true;
        Assert.areEqual(
          'Middle Earth',
          option.universeName,
          'The new option must carry the universe name.'
        );
      }
    }
    Assert.isTrue(found, 'options must contain the new saga.');
  }

  @IsTest
  static void createOptionCreatesRoomInItsHouseAndListsOnlyThatHouseRooms() {
    List<House__c> houses = new List<House__c>{
      new House__c(Name = 'House A'),
      new House__c(Name = 'House B')
    };
    insert houses;
    insert new List<Room__c>{
      new Room__c(Name = 'Zeta Room', House__c = houses[0].Id),
      new Room__c(Name = 'Alfa Room', House__c = houses[0].Id),
      new Room__c(Name = 'Other Room', House__c = houses[1].Id)
    };

    Test.startTest();
    NewBookController.CreateResult result = NewBookController.createOption(
      'Room__c',
      'living room',
      houses[0].Id
    );
    Test.stopTest();

    Assert.isNull(result.error, 'No error expected: ' + result.error);
    Assert.isNotNull(result.id, 'The room must be created.');
    Room__c saved = [SELECT Name, House__c FROM Room__c WHERE Id = :result.id];
    Assert.areEqual(
      houses[0].Id,
      saved.House__c,
      'The room must be in house A.'
    );
    Assert.areEqual(saved.Name, result.name, 'name must be the saved Name.');
    assertOrdered(
      result.options,
      [
        SELECT Id, Name, House__c
        FROM Room__c
        WHERE House__c = :houses[0].Id
        ORDER BY Normalized_Name__c
      ],
      'House__c',
      'options'
    );
    Assert.areEqual(3, result.options.size(), 'Only the rooms of house A.');
  }

  @IsTest
  static void createOptionWithUsedNameReturnsOrgMessageAndCreatesNothing() {
    insert new Collection__c(Name = 'Fantasy');

    Test.startTest();
    NewBookController.CreateResult result = NewBookController.createOption(
      'Collection__c',
      'fantasy',
      null
    );
    Test.stopTest();

    Assert.isNull(result.id, 'No id must be returned.');
    Assert.isNull(result.name, 'No name must be returned.');
    Assert.isNull(result.options, 'No options must be returned.');
    Assert.areEqual(
      'Ya existe una colección con ese nombre.',
      result.error,
      'error must be the org message.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c],
      'Only the earlier collection must exist.'
    );
  }

  @IsTest
  static void createOptionWithUnsupportedObjectThrowsAndCreatesNothing() {
    Boolean thrown = false;

    Test.startTest();
    try {
      NewBookController.createOption('Book__c', 'X', null);
    } catch (Exception e) {
      thrown = true;
    }
    Test.stopTest();

    Assert.isTrue(thrown, 'An unsupported object must throw an exception.');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c],
      'No book must be created.'
    );
  }

  private class IsbnMock implements HttpCalloutMock {
    private String responseBody;

    public IsbnMock(String responseBody) {
      this.responseBody = responseBody;
    }

    public HttpResponse respond(HttpRequest req) {
      HttpResponse res = new HttpResponse();
      res.setStatusCode(200);
      res.setBody(responseBody);
      return res;
    }
  }

  private static String volumes(String volumeInfo) {
    return '{"totalItems":1,"items":[{"volumeInfo":' + volumeInfo + '}]}';
  }

  @IsTest
  static void searchIsbnReadsFirstResultOfGoogle() {
    String json =
      '{"totalItems":2,"items":[' +
      '{"volumeInfo":{"title":"Don Quijote","subtitle":"Primera parte",' +
      '"description":"<p>Un <b>hidalgo</b> manchego.</p>","pageCount":320,' +
      '"language":"es","imageLinks":{"thumbnail":"http://books.google.com/t.jpg",' +
      '"smallThumbnail":"http://books.google.com/s.jpg"}}},' +
      '{"volumeInfo":{"title":"Otro Libro","pageCount":10,"language":"en"}}]}';
    Test.setMock(HttpCalloutMock.class, new IsbnMock(json));

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '978-84 376'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Don Quijote', result.title, 'title of the first item');
    Assert.areEqual('Primera parte', result.subtitle, 'subtitle');
    Assert.isNotNull(result.description, 'description must be filled');
    Assert.isFalse(
      result.description.contains('<'),
      'description must have no HTML tags: ' + result.description
    );
    Assert.isTrue(
      result.description.contains('hidalgo') &&
      result.description.contains('manchego'),
      'description must keep the text: ' + result.description
    );
    Assert.areEqual(320, result.pages, 'pages');
    Assert.areEqual(
      'https://books.google.com/t.jpg',
      result.coverUrl,
      'coverUrl must be the thumbnail over https'
    );
    Assert.areEqual('Spanish', result.language, 'language API value');
    Assert.areEqual('97884376', result.isbn, 'isbn without dashes or spaces');
    Assert.isNotNull(result.authors, 'authors is never null');
    Assert.isTrue(result.authors.isEmpty(), 'No authors in the response.');
  }

  @IsTest
  static void searchIsbnLeavesMissingFieldsNullAndIgnoresUnknownLanguage() {
    String json = volumes(
      '{"title":"Solo Titulo","language":"de","imageLinks":{"smallThumbnail":"http://books.google.com/s.jpg"}}'
    );
    Test.setMock(HttpCalloutMock.class, new IsbnMock(json));

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Solo Titulo', result.title, 'title');
    Assert.isNull(result.subtitle, 'subtitle must be null');
    Assert.isNull(result.description, 'description must be null');
    Assert.isNull(result.pages, 'pages must be null');
    Assert.areEqual(
      'https://books.google.com/s.jpg',
      result.coverUrl,
      'coverUrl falls back to smallThumbnail over https'
    );
    Assert.isNull(result.language, 'language outside the org must be null');
    Assert.isNotNull(result.authors, 'authors is never null');
    Assert.isTrue(result.authors.isEmpty(), 'authors must be empty');
  }

  @IsTest
  static void searchIsbnWithFoundButNoItemsReturnsKo() {
    Test.setMock(HttpCalloutMock.class, new IsbnMock('{"totalItems":1}'));

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual('KO', result.status, 'FOUND without volumeInfo is KO.');
  }

  @IsTest
  static void searchIsbnNotFoundReturnsNoData() {
    Test.setMock(HttpCalloutMock.class, new IsbnMock('{"totalItems":0}'));

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual('NOT_FOUND', result.status, 'status');
    Assert.isNull(result.title, 'title');
    Assert.isNull(result.subtitle, 'subtitle');
    Assert.isNull(result.description, 'description');
    Assert.isNull(result.pages, 'pages');
    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.isNull(result.isbn, 'isbn');
    Assert.isNull(result.language, 'language');
    Assert.isNotNull(result.authors, 'authors is never null');
    Assert.isTrue(result.authors.isEmpty(), 'authors must be empty');
  }

  @IsTest
  static void searchIsbnMatchesAuthorByNormalizedName() {
    List<Author__c> authors = insertAuthors(new List<String>{ 'Julio Verne' });
    Test.setMock(
      HttpCalloutMock.class,
      new IsbnMock(
        volumes('{"title":"T","authors":[" JULIO verne ","Desconocido"]}')
      )
    );

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual(2, result.authors.size(), 'One entry per Google author.');
    Assert.areEqual(
      ' JULIO verne ',
      result.authors[0].googleName,
      'googleName as received'
    );
    Assert.areEqual(
      authors[0].Id,
      result.authors[0].authorId,
      'First author found by name.'
    );
    Assert.areEqual(
      'Desconocido',
      result.authors[1].googleName,
      'googleName of the second'
    );
    Assert.isNull(result.authors[1].authorId, 'Unknown author has no Id.');
  }

  @IsTest
  static void searchIsbnMatchesAuthorByUniqueAlias() {
    Author__c author = new Author__c(
      Name = 'Samuel Clemens',
      Alias__c = 'Mark Twain'
    );
    insert author;
    Test.setMock(
      HttpCalloutMock.class,
      new IsbnMock(volumes('{"title":"T","authors":["mark twain"]}'))
    );

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual(1, result.authors.size(), 'One author.');
    Assert.areEqual(
      author.Id,
      result.authors[0].authorId,
      'Author found by its alias.'
    );
  }

  @IsTest
  static void searchIsbnIgnoresRepeatedAliasAndPrefersNameOverAlias() {
    List<Author__c> toInsert = new List<Author__c>{
      new Author__c(Name = 'Author One', Alias__c = 'X'),
      new Author__c(Name = 'Author Two', Alias__c = 'X'),
      new Author__c(Name = 'Y'),
      new Author__c(Name = 'Author Three', Alias__c = 'Y')
    };
    insert toInsert;
    Test.setMock(
      HttpCalloutMock.class,
      new IsbnMock(volumes('{"title":"T","authors":["X","Y"]}'))
    );

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788437604947'
    );
    Test.stopTest();

    Assert.areEqual(2, result.authors.size(), 'Two Google authors.');
    Assert.isNull(
      result.authors[0].authorId,
      'An alias shared by two authors matches none.'
    );
    Assert.areEqual(
      toInsert[2].Id,
      result.authors[1].authorId,
      'The author named Y wins over the alias Y.'
    );
  }

  private class CoverMock implements HttpCalloutMock {
    public List<HttpRequest> requests = new List<HttpRequest>();
    public Integer googleCode = 200;
    public String googleBody;
    private Integer openLibraryCode;
    private String openLibraryBody;

    public CoverMock(
      String googleBody,
      Integer openLibraryCode,
      String openLibraryBody
    ) {
      this.googleBody = googleBody;
      this.openLibraryCode = openLibraryCode;
      this.openLibraryBody = openLibraryBody;
    }

    public HttpResponse respond(HttpRequest req) {
      requests.add(req);
      Boolean openLibrary = req.getEndpoint()
        .startsWith('callout:OpenLibrary/');
      HttpResponse res = new HttpResponse();
      res.setStatusCode(openLibrary ? openLibraryCode : googleCode);
      res.setBody(openLibrary ? openLibraryBody : googleBody);
      return res;
    }

    public List<String> openLibraryEndpoints() {
      List<String> endpoints = new List<String>();
      for (HttpRequest req : requests) {
        if (req.getEndpoint().startsWith('callout:OpenLibrary/')) {
          endpoints.add(req.getEndpoint());
        }
      }
      return endpoints;
    }
  }

  private static final String OPEN_LIBRARY_COVER = 'https://covers.openlibrary.org/b/id/1046541-L.jpg';
  private static final String OPEN_LIBRARY_BOOK = '{"ISBN:9788401462238":{"cover":{"large":"https://covers.openlibrary.org/b/id/1046541-L.jpg"}}}';

  @IsTest
  static void searchIsbnKeepsGoogleCoverWithoutAskingOpenLibrary() {
    CoverMock mock = new CoverMock(
      volumes(
        '{"title":"T","imageLinks":{"thumbnail":"http://books.google.com/t.jpg"}}'
      ),
      200,
      OPEN_LIBRARY_BOOK
    );
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual(
      'https://books.google.com/t.jpg',
      result.coverUrl,
      'coverUrl must be the Google one'
    );
    Assert.areEqual(1, mock.requests.size(), 'Only one request');
    Assert.isTrue(
      mock.requests[0].getEndpoint().startsWith('callout:GoogleBooks/'),
      'The only request goes to Google: ' + mock.requests[0].getEndpoint()
    );
  }

  @IsTest
  static void searchIsbnFillsMissingCoverFromOpenLibrary() {
    CoverMock mock = new CoverMock(
      volumes('{"title":"Google Title","pageCount":320}'),
      200,
      OPEN_LIBRARY_BOOK
    );
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '978-84-01-46223-8'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Google Title', result.title, 'title from Google');
    Assert.areEqual(320, result.pages, 'pages from Google');
    Assert.areEqual(
      OPEN_LIBRARY_COVER,
      result.coverUrl,
      'coverUrl must be the Open Library one'
    );
    List<String> endpoints = mock.openLibraryEndpoints();
    Assert.areEqual(1, endpoints.size(), 'One request to Open Library');
    Assert.isTrue(
      endpoints[0].contains('bibkeys=ISBN:9788401462238&'),
      'Open Library is asked with the clean ISBN: ' + endpoints[0]
    );
  }

  @IsTest
  static void searchIsbnLeavesCoverEmptyWhenNeitherServiceHasOne() {
    CoverMock mock = new CoverMock(
      volumes('{"title":"Google Title","pageCount":320}'),
      200,
      '{}'
    );
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Google Title', result.title, 'title from Google');
    Assert.areEqual(320, result.pages, 'pages from Google');
    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(
      1,
      mock.openLibraryEndpoints().size(),
      'One request to Open Library'
    );
  }

  @IsTest
  static void searchIsbnKeepsGoogleDataWhenOpenLibraryFails() {
    CoverMock mock = new CoverMock(
      volumes('{"title":"Google Title","pageCount":320}'),
      503,
      OPEN_LIBRARY_BOOK
    );
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Google Title', result.title, 'title from Google');
    Assert.areEqual(320, result.pages, 'pages from Google');
    Assert.isNull(result.coverUrl, 'coverUrl');
  }

  @IsTest
  static void searchIsbnFillsDataFromOpenLibraryWhenGoogleHasNoBook() {
    List<Author__c> authors = insertAuthors(new List<String>{ 'Carl Sagan' });
    String openLibraryBody =
      '{"ISBN:9788401462238":{"title":"Contacto","subtitle":"Una novela",' +
      '"authors":[{"name":"Carl Sagan"},{"name":"Ann Druyan"}],' +
      '"number_of_pages":448,' +
      '"cover":{"large":"' +
      OPEN_LIBRARY_COVER +
      '"}}}';
    CoverMock mock = new CoverMock('{"totalItems":0}', 200, openLibraryBody);
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '978-84-01-46223-8'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Contacto', result.title, 'title');
    Assert.areEqual('Una novela', result.subtitle, 'subtitle');
    Assert.areEqual(448, result.pages, 'pages');
    Assert.areEqual(OPEN_LIBRARY_COVER, result.coverUrl, 'coverUrl');
    Assert.areEqual('9788401462238', result.isbn, 'isbn');
    Assert.isNull(result.description, 'description must be null');
    Assert.isNull(result.language, 'language must be null');
    Assert.areEqual(2, result.authors.size(), 'Both authors');
    Assert.areEqual(
      'Carl Sagan',
      result.authors[0].googleName,
      'name of the first author'
    );
    Assert.areEqual(
      authors[0].Id,
      result.authors[0].authorId,
      'The first author is in the org.'
    );
    Assert.areEqual(
      'Ann Druyan',
      result.authors[1].googleName,
      'name of the second author'
    );
    Assert.isNull(
      result.authors[1].authorId,
      'The second author is not in the org.'
    );
    Assert.areEqual(
      1,
      mock.openLibraryEndpoints().size(),
      'One request to Open Library'
    );
  }

  @IsTest
  static void searchIsbnUsesOpenLibraryTitleOnlyWhenGoogleReturnsError() {
    CoverMock mock = new CoverMock(
      '{}',
      200,
      '{"ISBN:9788401462238":{"title":"Contacto"}}'
    );
    mock.googleCode = 503;
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Contacto', result.title, 'title');
    Assert.isNull(result.subtitle, 'subtitle must be null');
    Assert.isNull(result.pages, 'pages must be null');
    Assert.isNull(result.coverUrl, 'coverUrl must be null');
    Assert.isNotNull(result.authors, 'authors is never null');
    Assert.isTrue(result.authors.isEmpty(), 'authors must be empty');
  }

  @IsTest
  static void searchIsbnUsesOpenLibraryWhenGoogleBringsNoBook() {
    CoverMock mock = new CoverMock(
      '{"totalItems":1}',
      200,
      '{"ISBN:9788401462238":{"title":"Contacto"}}'
    );
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('FOUND', result.status, 'status');
    Assert.areEqual('Contacto', result.title, 'title from Open Library');
  }

  @IsTest
  static void searchIsbnReturnsKoWhenGoogleFailsAndOpenLibraryHasNoBook() {
    CoverMock mock = new CoverMock('{}', 200, '{}');
    mock.googleCode = 503;
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('KO', result.status, 'status');
  }

  @IsTest
  static void searchIsbnReturnsKoWhenGoogleHasNoBookAndOpenLibraryFails() {
    CoverMock mock = new CoverMock('{"totalItems":0}', 503, OPEN_LIBRARY_BOOK);
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult result = NewBookController.searchIsbn(
      '9788401462238'
    );
    Test.stopTest();

    Assert.areEqual('KO', result.status, 'status');
  }

  @IsTest
  static void searchIsbnWithoutIsbnReturnsKoWithoutAnyRequest() {
    CoverMock mock = new CoverMock('{"totalItems":0}', 200, '{}');
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    NewBookController.IsbnResult withNull = NewBookController.searchIsbn(null);
    NewBookController.IsbnResult withSeparators = NewBookController.searchIsbn(
      ' - '
    );
    Test.stopTest();

    Assert.areEqual('KO', withNull.status, 'status for null');
    Assert.areEqual('KO', withSeparators.status, 'status for separators only');
    Assert.areEqual(0, mock.requests.size(), 'No request at all');
  }
}
