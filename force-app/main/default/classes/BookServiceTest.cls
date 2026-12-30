@IsTest
private class BookServiceTest {
  private static final String VVAA_MISSING = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.';
  private static final String NO_SHELF = 'Indica la balda donde está la copia.';
  private static final String NO_BOOKS = 'Indica al menos un libro para la edición.';
  private static final String TITLE_REQUIRED = 'El título es obligatorio.';
  private static final String DUPLICATE_AUTHOR = 'Este autor ya está en este libro.';
  private static final String DUPLICATE_BOOK = 'Este libro ya está en esta edición.';
  private static final String BOOK_GUARD = 'Los libros solo se pueden crear con el alta de libros, no directamente.';
  private static final String BAD_ISBN = 'El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.';

  private static Shelf__c shelf;

  private static void insertLocations() {
    House__c house = new House__c(Name = 'House');
    insert house;
    Room__c room = new Room__c(Name = 'Room', House__c = house.Id);
    insert room;
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Bookcase',
      Room__c = room.Id
    );
    insert bookcase;
    shelf = new Shelf__c(Name = 'S1', Bookcase__c = bookcase.Id);
    insert shelf;
  }

  private static Author__c insertAuthor(String name) {
    Author__c author = new Author__c(Name = name);
    insert author;
    return author;
  }

  private static Edition__c newEdition(String name) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket'
    );
  }

  private static Book__c insertExistingBook(String name) {
    Book__c book = new Book__c(
      Name = name,
      Reading_Status__c = 'Pending',
      Skip_Author_Guard__c = true
    );
    insert book;
    return book;
  }

  private static List<Book_Author__c> linksOf(Id bookId) {
    return [
      SELECT Author__c, Role__c
      FROM Book_Author__c
      WHERE Book__c = :bookId
      ORDER BY Author__r.Name
    ];
  }

  private static Id defaultAuthorId() {
    return [SELECT Id FROM Author__c WHERE Code__c = 'VVAA' LIMIT 1].Id;
  }

  private static void assertNoEditionBlock(String context) {
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c],
      context + ': not a single Edition__c.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c],
      context + ': not a single Book_Edition__c.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Copy__c],
      context + ': not a single Copy__c.'
    );
  }

  @IsTest
  static void createBookWithAuthorsCreatesBookAndLinks() {
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');
    Author__c b = insertAuthor('B');
    Book__c book = new Book__c(Name = 'Libro', Subtitle__c = 'Subtítulo');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      book,
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author'),
        new Book_Author__c(Author__c = b.Id, Role__c = 'Illustrator')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isTrue(result.errors.isEmpty(), 'No errors expected.');
    Assert.isTrue(
      result.authorFailures.isEmpty(),
      'No author failures expected.'
    );
    Assert.isFalse(result.defaultAuthorLinked, 'VV.AA. must not be linked.');
    Assert.isNull(result.edition, 'No edition block was requested.');
    Book__c stored = [
      SELECT Name, Subtitle__c, Skip_Author_Guard__c
      FROM Book__c
      WHERE Id = :result.bookId
    ];
    Assert.areEqual('Libro', stored.Name, 'Stored name.');
    Assert.areEqual('Subtítulo', stored.Subtitle__c, 'Stored subtitle.');
    Assert.isFalse(
      stored.Skip_Author_Guard__c,
      'Skip flag must be stored false.'
    );
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(2, links.size(), 'Only the two real authors are linked.');
    Assert.areEqual(a.Id, links[0].Author__c, 'First link is A.');
    Assert.areEqual('Author', links[0].Role__c, 'A is Author.');
    Assert.areEqual(b.Id, links[1].Author__c, 'Second link is B.');
    Assert.areEqual('Illustrator', links[1].Role__c, 'B is Illustrator.');
  }

  @IsTest
  static void authorWithoutRoleGetsAuthor() {
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = null)
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(1, links.size(), 'One link expected.');
    Assert.areEqual(a.Id, links[0].Author__c, 'The link is A.');
    Assert.areEqual('Author', links[0].Role__c, 'Blank role saves as Author.');
  }

  @IsTest
  static void failedAuthorDoesNotStopOthers() {
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');
    Author__c c = insertAuthor('C');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author'),
        new Book_Author__c(Author__c = a.Id, Role__c = 'Illustrator'),
        new Book_Author__c(Author__c = c.Id, Role__c = 'Author')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(2, links.size(), 'A and C are saved.');
    Assert.areEqual(a.Id, links[0].Author__c, 'First link is A.');
    Assert.areEqual(c.Id, links[1].Author__c, 'Second link is C.');
    Assert.areEqual(1, result.authorFailures.size(), 'One failure expected.');
    BookService.AuthorFailure failure = result.authorFailures[0];
    Assert.areEqual(a.Id, failure.authorId, 'The failed author is A.');
    Assert.areEqual('Illustrator', failure.role, 'The attempted role.');
    Assert.areEqual(DUPLICATE_AUTHOR, failure.message, 'Failure message.');
    Assert.isFalse(result.defaultAuthorLinked, 'VV.AA. must not be linked.');
  }

  @IsTest
  static void noAuthorsLinksDefaultAuthor() {
    Author__c vvaa = TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isTrue(result.defaultAuthorLinked, 'VV.AA. must be linked.');
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(1, links.size(), 'Exactly one link.');
    Assert.areEqual(vvaa.Id, links[0].Author__c, 'The link is VV.AA.');
    Assert.areEqual('Author', links[0].Role__c, 'VV.AA. is Author.');
  }

  @IsTest
  static void allAuthorsFailLinksDefaultAuthor() {
    Author__c vvaa = TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Editor')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.areEqual(1, result.authorFailures.size(), 'One failure expected.');
    Assert.areEqual(a.Id, result.authorFailures[0].authorId, 'Failed author.');
    Assert.areEqual('Editor', result.authorFailures[0].role, 'Attempted role.');
    Assert.isFalse(
      String.isBlank(result.authorFailures[0].message),
      'The failure carries a message.'
    );
    Assert.isTrue(result.defaultAuthorLinked, 'VV.AA. must be linked.');
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(1, links.size(), 'Exactly one link.');
    Assert.areEqual(vvaa.Id, links[0].Author__c, 'The link is VV.AA.');
  }

  @IsTest
  static void noDefaultAuthorAndNoAuthorSavedCreatesNothing() {
    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book without VV.AA.');
    Assert.areEqual(
      new List<String>{ VVAA_MISSING },
      result.errors,
      'The VV.AA. missing message.'
    );
    Assert.areEqual(0, [SELECT COUNT() FROM Book__c], 'Not a single Book__c.');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c],
      'Not a single Book_Author__c.'
    );
  }

  @IsTest
  static void noDefaultAuthorAndAllAuthorsFailReturnsFailures() {
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Editor')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book without VV.AA.');
    Assert.areEqual(
      new List<String>{ VVAA_MISSING },
      result.errors,
      'The VV.AA. missing message.'
    );
    Assert.areEqual(1, result.authorFailures.size(), 'The failure is kept.');
    Assert.areEqual(a.Id, result.authorFailures[0].authorId, 'Failed author.');
    Assert.areEqual(0, [SELECT COUNT() FROM Book__c], 'Not a single Book__c.');
  }

  @IsTest
  static void noDefaultAuthorButRealAuthorSavedCreatesBook() {
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isFalse(result.defaultAuthorLinked, 'VV.AA. is not needed.');
    List<Book_Author__c> links = linksOf(result.bookId);
    Assert.areEqual(1, links.size(), 'Only A is linked.');
    Assert.areEqual(a.Id, links[0].Author__c, 'The link is A.');
  }

  @IsTest
  static void invalidBookCreatesNothing() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = ' '),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      newEdition('Edición'),
      shelf.Id
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book expected.');
    Assert.isTrue(
      result.errors.contains(TITLE_REQUIRED),
      'The title rule message expected: ' + result.errors
    );
    Assert.isNull(result.edition, 'No edition block expected.');
    Assert.areEqual(0, [SELECT COUNT() FROM Book__c], 'Not a single Book__c.');
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c],
      'Not a single Book_Author__c.'
    );
    assertNoEditionBlock('Invalid book');
  }

  @IsTest
  static void bookWithSeveralErrorsReturnsAll() {
    TestDataFactory.insertDefaultAuthor();

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = '', Saga_Number__c = 3),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book expected.');
    Assert.isTrue(
      result.errors.contains(TITLE_REQUIRED),
      'The title message expected: ' + result.errors
    );
    Assert.isTrue(
      result.errors.contains(
        'El número en la saga solo se puede indicar si el libro pertenece a una saga.'
      ),
      'The saga number message expected: ' + result.errors
    );
  }

  @IsTest
  static void createBookWithEditionBlock() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      newEdition('Edición'),
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isNotNull(result.edition, 'The edition result must exist.');
    Assert.isNotNull(result.edition.editionId, 'The edition must be created.');
    Assert.isNotNull(result.edition.copyId, 'The copy must be created.');
    Assert.isTrue(result.edition.errors.isEmpty(), 'No edition errors.');
    List<Book_Edition__c> bookEditions = [
      SELECT Book__c, Edition__c
      FROM Book_Edition__c
    ];
    Assert.areEqual(1, bookEditions.size(), 'One Book_Edition__c.');
    Assert.areEqual(result.bookId, bookEditions[0].Book__c, 'Its book.');
    Assert.areEqual(
      result.edition.editionId,
      bookEditions[0].Edition__c,
      'Its edition.'
    );
    Copy__c copy = [
      SELECT Edition__c, Shelf__c
      FROM Copy__c
      WHERE Id = :result.edition.copyId
    ];
    Assert.areEqual(result.edition.editionId, copy.Edition__c, 'Copy edition.');
    Assert.areEqual(shelf.Id, copy.Shelf__c, 'Copy shelf.');
    Edition__c stored = [
      SELECT Skip_Copy_Guard__c
      FROM Edition__c
      WHERE Id = :result.edition.editionId
    ];
    Assert.isFalse(
      stored.Skip_Copy_Guard__c,
      'Skip flag must be stored false.'
    );
  }

  @IsTest
  static void failedEditionBlockKeepsBookAndAuthors() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');
    Edition__c edition = newEdition('Edición');
    edition.ISBN__c = 'abc';

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      edition,
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must stay.');
    Assert.areEqual(1, linksOf(result.bookId).size(), 'Link A must stay.');
    Assert.isNotNull(result.edition, 'The edition result must exist.');
    Assert.isNull(result.edition.editionId, 'No edition Id.');
    Assert.isNull(result.edition.copyId, 'No copy Id.');
    Assert.isTrue(
      result.edition.errors.contains(BAD_ISBN),
      'The ISBN message expected: ' + result.edition.errors
    );
    assertNoEditionBlock('Failed block');
  }

  @IsTest
  static void editionBlockWithoutShelfCreatesNoBlock() {
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      newEdition('Edición'),
      null
    );
    Test.stopTest();

    Assert.isNotNull(result.bookId, 'The book must be created.');
    Assert.isNotNull(result.edition, 'The edition result must exist.');
    Assert.areEqual(
      new List<String>{ NO_SHELF },
      result.edition.errors,
      'The missing shelf message.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c],
      'Not a single Edition__c.'
    );
  }

  @IsTest
  static void guardStillAppliesAfterServiceCall() {
    TestDataFactory.insertDefaultAuthor();
    Author__c a = insertAuthor('A');
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'Libro'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = a.Id, Role__c = 'Author')
      },
      null,
      null
    );
    Assert.isNotNull(result.bookId, 'The book must be created.');

    Test.startTest();
    Database.SaveResult saveResult = Database.insert(
      new Book__c(Name = 'Directo'),
      false
    );
    Test.stopTest();

    Assert.isFalse(saveResult.isSuccess(), 'A direct insert must be rejected.');
    Assert.areEqual(
      BOOK_GUARD,
      saveResult.getErrors()[0].getMessage(),
      'The guard message.'
    );
  }

  @IsTest
  static void createEditionForExistingBooks() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Book__c b1 = insertExistingBook('B1');
    Book__c b2 = insertExistingBook('B2');

    Test.startTest();
    BookService.EditionResult result = BookService.createEdition(
      newEdition('Edición'),
      new List<Id>{ b1.Id, b2.Id },
      shelf.Id
    );
    Test.stopTest();

    Assert.isNotNull(result.editionId, 'The edition must be created.');
    Assert.isNotNull(result.copyId, 'The copy must be created.');
    Assert.isTrue(result.errors.isEmpty(), 'No errors expected.');
    List<Book_Edition__c> links = [
      SELECT Book__c
      FROM Book_Edition__c
      WHERE Edition__c = :result.editionId
    ];
    Set<Id> linked = new Set<Id>();
    for (Book_Edition__c link : links) {
      linked.add(link.Book__c);
    }
    Assert.areEqual(2, links.size(), 'Two Book_Edition__c.');
    Assert.isTrue(linked.contains(b1.Id), 'B1 linked.');
    Assert.isTrue(linked.contains(b2.Id), 'B2 linked.');
    List<Copy__c> copies = [
      SELECT Id, Shelf__c
      FROM Copy__c
      WHERE Edition__c = :result.editionId
    ];
    Assert.areEqual(1, copies.size(), 'One copy.');
    Assert.areEqual(result.copyId, copies[0].Id, 'The returned copy.');
    Assert.areEqual(shelf.Id, copies[0].Shelf__c, 'Copy shelf.');
  }

  @IsTest
  static void createEditionWithoutBooksCreatesNothing() {
    insertLocations();

    Test.startTest();
    BookService.EditionResult emptyList = BookService.createEdition(
      newEdition('Edición'),
      new List<Id>(),
      shelf.Id
    );
    BookService.EditionResult nullList = BookService.createEdition(
      newEdition('Edición'),
      null,
      shelf.Id
    );
    Test.stopTest();

    Assert.areEqual(
      new List<String>{ NO_BOOKS },
      emptyList.errors,
      'Message for an empty list.'
    );
    Assert.areEqual(
      new List<String>{ NO_BOOKS },
      nullList.errors,
      'Message for a null list.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c],
      'Not a single Edition__c.'
    );
  }

  @IsTest
  static void sameBookTwiceFailsWholeBlock() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Book__c b1 = insertExistingBook('B1');

    Test.startTest();
    BookService.EditionResult result = BookService.createEdition(
      newEdition('Edición'),
      new List<Id>{ b1.Id, b1.Id },
      shelf.Id
    );
    Test.stopTest();

    Assert.isNull(result.editionId, 'No edition Id.');
    Assert.isNull(result.copyId, 'No copy Id.');
    Assert.isTrue(
      result.errors.contains(DUPLICATE_BOOK),
      'The duplicate book message expected: ' + result.errors
    );
    assertNoEditionBlock('Same book twice');
  }

  @IsTest
  static void nonexistentShelfCreatesNothing() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Book__c b1 = insertExistingBook('B1');
    Id deletedShelfId = shelf.Id;
    delete shelf;

    Test.startTest();
    BookService.EditionResult result = BookService.createEdition(
      newEdition('Edición'),
      new List<Id>{ b1.Id },
      deletedShelfId
    );
    Test.stopTest();

    Assert.isFalse(result.errors.isEmpty(), 'An error message expected.');
    assertNoEditionBlock('Nonexistent shelf');
  }

  @IsTest
  static void duplicateTitleForAnAuthorRollsBackWholeCreation() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Author__c ana = insertAuthor('Ana Pérez');
    Author__c luis = insertAuthor('Luis Gil');
    Book__c existing = insertExistingBook('La Isla');
    insert new Book_Author__c(
      Book__c = existing.Id,
      Author__c = ana.Id,
      Role__c = 'Author'
    );
    String message = 'Ana Pérez ya tiene otro libro con este título: «La Isla».';

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(Name = 'la isla'),
      new List<Book_Author__c>{
        new Book_Author__c(Author__c = ana.Id, Role__c = 'Author'),
        new Book_Author__c(Author__c = luis.Id, Role__c = 'Author')
      },
      newEdition('Edición'),
      shelf.Id
    );
    Test.stopTest();

    Assert.isNull(result.bookId, 'No book expected.');
    Assert.areEqual(
      new List<String>{ message },
      result.errors,
      'The duplicate message, once.'
    );
    Assert.areEqual(1, result.authorFailures.size(), 'One failure expected.');
    Assert.areEqual(
      ana.Id,
      result.authorFailures[0].authorId,
      'The failed author is Ana.'
    );
    Assert.areEqual('Author', result.authorFailures[0].role, 'Its role.');
    Assert.areEqual(
      message,
      result.authorFailures[0].message,
      'The same message.'
    );
    Assert.isNull(result.edition, 'No edition block expected.');
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c],
      'Only the existing book remains.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c WHERE Book__c != :existing.Id],
      'No link of the new book remains (neither Luis nor VV.AA.).'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Author__c WHERE Author__c = :luis.Id],
      'Luis is not linked.'
    );
    assertNoEditionBlock('Duplicate title');
  }

  @IsTest
  static void createBookKeepsBothSagaNumbers() {
    TestDataFactory.insertDefaultAuthor();
    Saga__c saga = new Saga__c(Name = 'Saga A');
    insert saga;

    Test.startTest();
    BookService.BookResult result = BookService.createBook(
      new Book__c(
        Name = 'Libro',
        Saga__c = saga.Id,
        Saga_Number__c = 1,
        Saga_Number_End__c = 3
      ),
      new List<Book_Author__c>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isNotNull(
      result.bookId,
      'The book must be created: ' + result.errors
    );
    Book__c stored = [
      SELECT Saga_Number__c, Saga_Number_End__c
      FROM Book__c
      WHERE Id = :result.bookId
      LIMIT 1
    ];
    Assert.areEqual(1, stored.Saga_Number__c, 'Stored first number.');
    Assert.areEqual(3, stored.Saga_Number_End__c, 'Stored last number.');
  }

  @IsTest
  static void nullArgumentsDoNotThrow() {
    BookService.BookResult bookResult;
    BookService.EditionResult editionResult;

    Test.startTest();
    bookResult = BookService.createBook(null, null, null, null);
    editionResult = BookService.createEdition(null, null, null);
    Test.stopTest();

    Assert.isNull(bookResult.bookId, 'No book expected.');
    Assert.isTrue(
      bookResult.errors.contains(TITLE_REQUIRED),
      'The title message expected: ' + bookResult.errors
    );
    Assert.areEqual(
      new List<String>{ NO_BOOKS, NO_SHELF },
      editionResult.errors,
      'Both wrong-input messages, in order.'
    );
  }
}
