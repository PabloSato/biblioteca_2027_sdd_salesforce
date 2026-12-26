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
}
