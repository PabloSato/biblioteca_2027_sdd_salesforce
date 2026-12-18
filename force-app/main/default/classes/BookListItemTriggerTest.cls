@IsTest
private with sharing class BookListItemTriggerTest {
  private static final String BOOK_DUPLICATE = 'Este libro ya está en esta lista.';
  private static final String POSITION_INVALID = 'La posición debe ser un número entero mayor que 0.';
  private static final String POSITION_DUPLICATE = 'Ya hay un libro en esa posición en esta lista.';
  private static final String PHASE_OTHER_LIST = 'La fase tiene que ser de esta lista.';
  private static final String LANE_OTHER_LIST = 'El carril tiene que ser de esta lista.';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static Book__c newBook(String title) {
    Book__c book = new Book__c(Name = title, Skip_Author_Guard__c = true);
    insert book;
    return book;
  }

  private static List<Book__c> newBooks(Integer count) {
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < count; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    return books;
  }

  private static Book_List_Phase__c newPhase(
    Book_List__c bookList,
    String name
  ) {
    Book_List_Phase__c phase = new Book_List_Phase__c(
      Name = name,
      Book_List__c = bookList.Id,
      Order__c = 1
    );
    insert phase;
    return phase;
  }

  private static Book_List_Lane__c newLane(Book_List__c bookList, String name) {
    Book_List_Lane__c lane = new Book_List_Lane__c(
      Name = name,
      Book_List__c = bookList.Id
    );
    insert lane;
    return lane;
  }

  private static Book_List_Item__c item(
    Book_List__c bookList,
    Book__c book,
    Decimal position
  ) {
    return new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = position
    );
  }

  private static Book_List_Item__c savedItem(
    Book_List__c bookList,
    Book__c book,
    Decimal position
  ) {
    Book_List_Item__c record = item(bookList, book, position);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Book_List_Item__c record) {
    return Database.insert(new List<Book_List_Item__c>{ record }, false)[0];
  }

  private static Database.SaveResult tryUpdate(Book_List_Item__c change) {
    return Database.update(new List<Book_List_Item__c>{ change }, false)[0];
  }

  private static void assertSaved(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar: ' + result.getErrors()
    );
  }

  private static void assertNotSaved(Database.SaveResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
  }

  private static void assertError(
    Database.SaveResult result,
    String message,
    String field
  ) {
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
      'Código de estado inesperado'
    );
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
    Assert.isTrue(
      new Set<String>(error.getFields()).contains(field),
      'El error debe estar en el campo ' + field
    );
  }

  private static Book_List_Item__c reload(Id recordId) {
    return [
      SELECT
        Name,
        Book_List__c,
        Book__c,
        Position__c,
        Inclusion_Status__c,
        Phase__c,
        Lane__c,
        Unique_Key__c,
        Position_Key__c
      FROM Book_List_Item__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List__c bookList) {
    return [
      SELECT COUNT()
      FROM Book_List_Item__c
      WHERE Book_List__c = :bookList.Id
      LIMIT 1000
    ];
  }

  @IsTest
  static void nameIsAutoNumber() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Book_List_Item__c record = savedItem(bookList, book, 1);
    Test.stopTest();

    Assert.isTrue(
      Pattern.matches('LI-\\d{5,}', reload(record.Id).Name),
      'El número debe tener el formato LI- seguido de al menos 5 dígitos'
    );
  }

  @IsTest
  static void inclusionStatusDefaultsToIncluded() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Book_List_Item__c record = savedItem(bookList, book, 1);
    Test.stopTest();

    Assert.areEqual(
      'Included',
      reload(record.Id).Inclusion_Status__c,
      'El estado por defecto debe ser Included'
    );
  }

  @IsTest
  static void everyInclusionStatusSaves() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = newBooks(4);
    List<String> statuses = new List<String>{
      'Included',
      'Candidate',
      'Extra',
      'Discarded'
    };
    List<Book_List_Item__c> records = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 4; i++) {
      Book_List_Item__c record = item(bookList, books[i], i + 1);
      record.Inclusion_Status__c = statuses[i];
      records.add(record);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSaved(result);
    }
    Assert.areEqual(4, countIn(bookList), 'Deben guardarse los cuatro');
  }

  @IsTest
  static void unknownInclusionStatusIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    Book_List_Item__c record = item(bookList, book, 1);
    record.Inclusion_Status__c = 'Wishlist';

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    assertNotSaved(result);
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void missingBookIsRejected() {
    Book_List__c bookList = newList('L');
    Book_List_Item__c record = new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Position__c = 1
    );

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    assertNotSaved(result);
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void missingPositionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, null));
    Test.stopTest();

    assertNotSaved(result);
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void sameBookTwiceInListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    savedItem(bookList, book, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, 2));
    Test.stopTest();

    assertError(result, BOOK_DUPLICATE, 'Book__c');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primero');
  }

  @IsTest
  static void sameBookInOtherListIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(item(first, book, 1));
    Database.SaveResult resultTwo = tryInsert(item(second, book, 1));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void changeBookToOneAlreadyInListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book1 = newBook('B1');
    Book__c book2 = newBook('B2');
    savedItem(bookList, book1, 1);
    Book_List_Item__c second = savedItem(bookList, book2, 2);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item__c(Id = second.Id, Book__c = book1.Id)
    );
    Test.stopTest();

    assertError(result, BOOK_DUPLICATE, 'Book__c');
    Assert.areEqual(
      book2.Id,
      reload(second.Id).Book__c,
      'El libro no debe cambiar'
    );
  }

  @IsTest
  static void changeBookToNewOneSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book1 = newBook('B1');
    Book__c book3 = newBook('B3');
    Book_List_Item__c record = savedItem(bookList, book1, 1);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item__c(Id = record.Id, Book__c = book3.Id)
    );
    Test.stopTest();

    assertSaved(result);
    Book_List_Item__c stored = reload(record.Id);
    Assert.areEqual(book3.Id, stored.Book__c, 'El libro debe cambiar');
    Assert.areEqual(
      String.valueOf(bookList.Id) + '|' + String.valueOf(book3.Id),
      stored.Unique_Key__c,
      'La clave debe recalcularse con el nuevo libro'
    );
  }

  @IsTest
  static void uniqueKeyIsListPipeBook() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Book_List_Item__c record = savedItem(bookList, book, 1);
    Test.stopTest();

    Assert.areEqual(
      18,
      String.valueOf(bookList.Id).length(),
      'Id de 18 caracteres'
    );
    Assert.areEqual(
      String.valueOf(bookList.Id) + '|' + String.valueOf(book.Id),
      reload(record.Id).Unique_Key__c,
      'Unique_Key__c debe ser Id de lista | Id de libro'
    );
  }

  @IsTest
  static void zeroPositionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, 0));
    Test.stopTest();

    assertError(result, POSITION_INVALID, 'Position__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void negativePositionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, -1));
    Test.stopTest();

    assertError(result, POSITION_INVALID, 'Position__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void decimalPositionIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, 2.5));
    Test.stopTest();

    assertError(result, POSITION_INVALID, 'Position__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void duplicatePositionInListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book1 = newBook('B1');
    Book__c book2 = newBook('B2');
    savedItem(bookList, book1, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book2, 1));
    Test.stopTest();

    assertError(result, POSITION_DUPLICATE, 'Position__c');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primero');
  }

  @IsTest
  static void samePositionInOtherListIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book1 = newBook('B1');
    Book__c book2 = newBook('B2');

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(item(first, book1, 1));
    Database.SaveResult resultTwo = tryInsert(item(second, book2, 1));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void changePositionToExistingIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book1 = newBook('B1');
    Book__c book2 = newBook('B2');
    savedItem(bookList, book1, 1);
    Book_List_Item__c second = savedItem(bookList, book2, 2);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item__c(Id = second.Id, Position__c = 1)
    );
    Test.stopTest();

    assertError(result, POSITION_DUPLICATE, 'Position__c');
    Assert.areEqual(
      2,
      reload(second.Id).Position__c,
      'La posición no debe cambiar'
    );
  }

  @IsTest
  static void positionKeyIsListPipeInteger() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Book_List_Item__c record = savedItem(bookList, book, 30);
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(bookList.Id) + '|30',
      reload(record.Id).Position_Key__c,
      'Position_Key__c debe ser Id de lista | 30'
    );
  }

  @IsTest
  static void manualKeysAreOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    String expectedUnique =
      String.valueOf(bookList.Id) +
      '|' +
      String.valueOf(book.Id);
    String expectedPosition = String.valueOf(bookList.Id) + '|4';
    Book_List_Item__c record = item(bookList, book, 4);
    record.Unique_Key__c = 'manual';
    record.Position_Key__c = 'manual';

    Test.startTest();
    insert record;
    Book_List_Item__c stored = reload(record.Id);
    Assert.areEqual(
      expectedUnique,
      stored.Unique_Key__c,
      'Unique_Key__c calculada'
    );
    Assert.areEqual(
      expectedPosition,
      stored.Position_Key__c,
      'Position_Key__c calculada'
    );

    update new Book_List_Item__c(
      Id = record.Id,
      Unique_Key__c = 'otro',
      Position_Key__c = 'otro'
    );
    Test.stopTest();

    stored = reload(record.Id);
    Assert.areEqual(
      expectedUnique,
      stored.Unique_Key__c,
      'Unique_Key__c sigue calculada tras actualizar'
    );
    Assert.areEqual(
      expectedPosition,
      stored.Position_Key__c,
      'Position_Key__c sigue calculada tras actualizar'
    );
  }

  @IsTest
  static void discardedItemStays() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    Book_List_Item__c record = savedItem(bookList, book, 1);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item__c(Id = record.Id, Inclusion_Status__c = 'Discarded')
    );
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(
      'Discarded',
      reload(record.Id).Inclusion_Status__c,
      'El estado debe ser Discarded y el elemento seguir existiendo'
    );
  }

  @IsTest
  static void noPhaseNoLaneSaves() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, 1));
    Test.stopTest();

    assertSaved(result);
    Book_List_Item__c stored = reload(result.getId());
    Assert.isNull(stored.Phase__c, 'Sin fase');
    Assert.isNull(stored.Lane__c, 'Sin carril');
  }

  @IsTest
  static void phaseAndLaneOfSameListSave() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    Book_List_Phase__c phase = newPhase(bookList, 'P');
    Book_List_Lane__c lane = newLane(bookList, 'C');
    Book_List_Item__c record = item(bookList, book, 1);
    record.Phase__c = phase.Id;
    record.Lane__c = lane.Id;

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    assertSaved(result);
    Book_List_Item__c stored = reload(result.getId());
    Assert.areEqual(phase.Id, stored.Phase__c, 'Fase guardada');
    Assert.areEqual(lane.Id, stored.Lane__c, 'Carril guardado');
  }

  @IsTest
  static void phaseFromOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');
    Book_List_Phase__c phase = newPhase(second, 'P');
    Book_List_Item__c record = item(first, book, 1);
    record.Phase__c = phase.Id;

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    assertError(result, PHASE_OTHER_LIST, 'Phase__c');
    Assert.areEqual(0, countIn(first), 'No debe guardarse nada');
  }

  @IsTest
  static void laneFromOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');
    Book_List_Lane__c lane = newLane(second, 'C');
    Book_List_Item__c record = item(first, book, 1);
    record.Lane__c = lane.Id;

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    assertError(result, LANE_OTHER_LIST, 'Lane__c');
    Assert.areEqual(0, countIn(first), 'No debe guardarse nada');
  }

  @IsTest
  static void changePhaseToOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');
    Book_List_Phase__c phase = newPhase(second, 'P');
    Book_List_Item__c record = savedItem(first, book, 1);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item__c(Id = record.Id, Phase__c = phase.Id)
    );
    Test.stopTest();

    assertError(result, PHASE_OTHER_LIST, 'Phase__c');
    Assert.isNull(reload(record.Id).Phase__c, 'La fase no debe cambiar');
  }

  @IsTest
  static void phaseAndLaneFromOtherListShowTogether() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');
    Book_List_Phase__c phase = newPhase(second, 'P');
    Book_List_Lane__c lane = newLane(second, 'C');
    Book_List_Item__c record = item(first, book, 1);
    record.Phase__c = phase.Id;
    record.Lane__c = lane.Id;

    Test.startTest();
    Database.SaveResult result = tryInsert(record);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(2, result.getErrors().size(), 'Se esperaban dos errores');
    Map<String, String> messageByField = new Map<String, String>();
    for (Database.Error error : result.getErrors()) {
      Assert.areEqual(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        error.getStatusCode(),
        'Código de estado inesperado'
      );
      Assert.areEqual(1, error.getFields().size(), 'Un campo por error');
      messageByField.put(error.getFields()[0], error.getMessage());
    }
    Assert.areEqual(
      PHASE_OTHER_LIST,
      messageByField.get('Phase__c'),
      'Mensaje de fase en Phase__c'
    );
    Assert.areEqual(
      LANE_OTHER_LIST,
      messageByField.get('Lane__c'),
      'Mensaje de carril en Lane__c'
    );
  }

  @IsTest
  static void invalidPositionAndRepeatedBookShowTogether() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    savedItem(bookList, book, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(item(bookList, book, 0));
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(2, result.getErrors().size(), 'Se esperaban dos errores');
    Map<String, String> messageByField = new Map<String, String>();
    for (Database.Error error : result.getErrors()) {
      Assert.areEqual(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        error.getStatusCode(),
        'Código de estado inesperado'
      );
      Assert.areEqual(1, error.getFields().size(), 'Un campo por error');
      messageByField.put(error.getFields()[0], error.getMessage());
    }
    Assert.areEqual(
      BOOK_DUPLICATE,
      messageByField.get('Book__c'),
      'Mensaje de libro repetido en Book__c'
    );
    Assert.areEqual(
      POSITION_INVALID,
      messageByField.get('Position__c'),
      'Mensaje de posición inválida en Position__c'
    );
  }

  @IsTest
  static void listCannotBeChanged() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book__c book = newBook('B');
    Book_List_Item__c record = savedItem(first, book, 1);

    Boolean saved = false;
    Test.startTest();
    try {
      Book_List_Item__c change = new Book_List_Item__c(Id = record.Id);
      change.Book_List__c = second.Id;
      saved = tryUpdate(change).isSuccess();
    } catch (SObjectException e) {
      saved = false;
    }
    Test.stopTest();

    Assert.isFalse(saved, 'La lista no debe poder cambiarse');
    Assert.areEqual(
      first.Id,
      reload(record.Id).Book_List__c,
      'El elemento sigue en la lista original'
    );
  }

  @IsTest
  static void deletingItemDirectlySucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book__c book = newBook('B');
    Book_List_Item__c record = savedItem(bookList, book, 1);

    Test.startTest();
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(bookList), 'El elemento debe borrarse');
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id LIMIT 1],
      'El libro debe seguir existiendo'
    );
  }

  @IsTest
  static void deletingListWithPhasesLanesAndItemsDeletesAll() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = newBooks(3);
    List<Book_List_Phase__c> phases = new List<Book_List_Phase__c>{
      new Book_List_Phase__c(
        Name = 'P1',
        Book_List__c = bookList.Id,
        Order__c = 1
      ),
      new Book_List_Phase__c(
        Name = 'P2',
        Book_List__c = bookList.Id,
        Order__c = 2
      )
    };
    insert phases;
    List<Book_List_Lane__c> lanes = new List<Book_List_Lane__c>{
      new Book_List_Lane__c(Name = 'C1', Book_List__c = bookList.Id),
      new Book_List_Lane__c(Name = 'C2', Book_List__c = bookList.Id)
    };
    insert lanes;
    List<Book_List_Item__c> items = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 3; i++) {
      Book_List_Item__c record = item(bookList, books[i], i + 1);
      record.Phase__c = phases[Math.mod(i, 2)].Id;
      record.Lane__c = lanes[Math.mod(i, 2)].Id;
      items.add(record);
    }
    insert items;

    Test.startTest();
    Database.DeleteResult result = Database.delete(bookList.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Phase__c
        WHERE Book_List__c = :bookList.Id
        LIMIT 1000
      ],
      'No deben quedar fases'
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Lane__c
        WHERE Book_List__c = :bookList.Id
        LIMIT 1000
      ],
      'No deben quedar carriles'
    );
    Assert.areEqual(0, countIn(bookList), 'No deben quedar elementos');
    Assert.areEqual(
      3,
      [SELECT COUNT() FROM Book__c WHERE Id IN :books LIMIT 1000],
      'Los tres libros deben seguir existiendo'
    );
  }

  @IsTest
  static void bulkDistinctSave() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = newBooks(200);
    List<Book_List_Item__c> records = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(item(bookList, books[i], i + 1));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSaved(result);
    }
    Assert.areEqual(200, countIn(bookList), 'Deben guardarse las 200');
  }

  @IsTest
  static void bulkRejectsLaterDuplicatesOnly() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = newBooks(200);
    List<Book_List_Item__c> records = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(item(bookList, books[i], i + 1));
    }
    records[198].Book__c = books[0].Id;
    records[199].Position__c = 1;

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 198) {
        assertError(results[i], BOOK_DUPLICATE, 'Book__c');
      } else if (i == 199) {
        assertError(results[i], POSITION_DUPLICATE, 'Position__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(198, countIn(bookList), 'Deben guardarse 198');
  }

  @IsTest
  static void bulkInvalidPositionsAreNotDuplicates() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = newBooks(2);
    List<Book_List_Item__c> records = new List<Book_List_Item__c>{
      item(bookList, books[0], 0),
      item(bookList, books[1], 0)
    };

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    assertError(results[0], POSITION_INVALID, 'Position__c');
    assertError(results[1], POSITION_INVALID, 'Position__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void bulkPhaseFromOtherList() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Phase__c phaseOwn = newPhase(first, 'P1');
    Book_List_Phase__c phaseOther = newPhase(second, 'P2');
    List<Book__c> books = newBooks(200);
    List<Book_List_Item__c> records = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      Book_List_Item__c record = item(first, books[i], i + 1);
      record.Phase__c = Math.mod(i, 2) == 0 ? phaseOther.Id : phaseOwn.Id;
      records.add(record);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertError(results[i], PHASE_OTHER_LIST, 'Phase__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(100, countIn(first), 'Deben guardarse 100');
  }

  private static final String LINKED_MESSAGE = 'No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus diálogos.';

  private static List<Book_List_Item__c> savedItems(
    Book_List__c bookList,
    Integer count
  ) {
    List<Book__c> books = newBooks(count);
    List<Book_List_Item__c> items = new List<Book_List_Item__c>();
    for (Integer i = 0; i < count; i++) {
      items.add(item(bookList, books[i], i + 1));
    }
    insert items;
    return items;
  }

  private static Book_List_Item_Link__c savedLink(
    Book_List__c bookList,
    Book_List_Item__c itemA,
    Book_List_Item__c itemB
  ) {
    Book_List_Item_Link__c record = new Book_List_Item_Link__c(
      Book_List__c = bookList.Id,
      Item_A__c = itemA.Id,
      Item_B__c = itemB.Id
    );
    insert record;
    return record;
  }

  private static void assertLinkedDeleteBlocked(Database.DeleteResult result) {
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
      'Código de estado inesperado'
    );
    Assert.areEqual(
      LINKED_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.areEqual(
      0,
      error.getFields().size(),
      'El error debe ser a nivel de registro'
    );
  }

  @IsTest
  static void deletingItemLinkedAsAIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = savedItems(bookList, 2);
    Book_List_Item_Link__c linkRecord = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.DeleteResult result = Database.delete(items[0].Id, false);
    Test.stopTest();

    assertLinkedDeleteBlocked(result);
    Assert.areEqual(2, countIn(bookList), 'El libro debe seguir existiendo');
    Assert.areEqual(
      items[0].Id,
      [
        SELECT Item_A__c
        FROM Book_List_Item_Link__c
        WHERE Id = :linkRecord.Id
        LIMIT 1
      ]
      .Item_A__c,
      'El libro A del diálogo no debe cambiar'
    );
  }

  @IsTest
  static void deletingItemLinkedAsBIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = savedItems(bookList, 2);
    Book_List_Item_Link__c linkRecord = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.DeleteResult result = Database.delete(items[1].Id, false);
    Test.stopTest();

    assertLinkedDeleteBlocked(result);
    Assert.areEqual(2, countIn(bookList), 'El libro debe seguir existiendo');
    Assert.areEqual(
      items[1].Id,
      [
        SELECT Item_B__c
        FROM Book_List_Item_Link__c
        WHERE Id = :linkRecord.Id
        LIMIT 1
      ]
      .Item_B__c,
      'El libro B del diálogo no debe cambiar'
    );
  }

  @IsTest
  static void itemInSeveralLinksGetsOneError() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = savedItems(bookList, 3);
    savedLink(bookList, items[0], items[1]);
    savedLink(bookList, items[2], items[0]);

    Test.startTest();
    Database.DeleteResult result = Database.delete(items[0].Id, false);
    Test.stopTest();

    assertLinkedDeleteBlocked(result);
    Assert.areEqual(3, countIn(bookList), 'Ningún libro debe borrarse');
  }

  @IsTest
  static void deletingItemAfterDeletingLinksSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = savedItems(bookList, 2);
    Book_List_Item_Link__c linkRecord = savedLink(bookList, items[0], items[1]);
    delete linkRecord;

    Test.startTest();
    Database.DeleteResult result = Database.delete(items[0].Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(1, countIn(bookList), 'Debe quedar solo el otro libro');
  }

  @IsTest
  static void bulkDeleteBlocksOnlyItemsWithLinks() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = savedItems(bookList, 200);
    List<Book_List_Item_Link__c> links = new List<Book_List_Item_Link__c>();
    for (Integer k = 0; k < 50; k++) {
      links.add(
        new Book_List_Item_Link__c(
          Book_List__c = bookList.Id,
          Item_A__c = items[2 * k].Id,
          Item_B__c = items[2 * k + 1].Id
        )
      );
    }
    insert links;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(items, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i < 100) {
        assertLinkedDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Se esperaba borrar: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(100, countIn(bookList), 'Deben quedar 100');
  }
}
