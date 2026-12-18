@IsTest
private with sharing class BookListLaneTriggerTest {
  private static final String NAME_DUPLICATE = 'Ya existe un carril con ese nombre en esta lista.';
  private static final String NAME_REQUIRED = 'El nombre es obligatorio.';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static Book_List_Lane__c lane(Book_List__c bookList, String name) {
    return new Book_List_Lane__c(Name = name, Book_List__c = bookList.Id);
  }

  private static Book_List_Lane__c savedLane(
    Book_List__c bookList,
    String name
  ) {
    Book_List_Lane__c record = lane(bookList, name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Book_List_Lane__c record) {
    return Database.insert(new List<Book_List_Lane__c>{ record }, false)[0];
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

  private static void assertSaved(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar: ' + result.getErrors()
    );
  }

  private static Book_List_Lane__c reload(Id recordId) {
    return [
      SELECT Name, Book_List__c, Description__c, Unique_Key__c
      FROM Book_List_Lane__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List__c bookList) {
    return [
      SELECT COUNT()
      FROM Book_List_Lane__c
      WHERE Book_List__c = :bookList.Id
      LIMIT 1000
    ];
  }

  @IsTest
  static void nameIsTrimmed() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Lane__c record = savedLane(bookList, ' Autoras ');
    Test.stopTest();

    Assert.areEqual(
      'Autoras',
      reload(record.Id).Name,
      'El nombre debe guardarse sin espacios laterales'
    );
  }

  @IsTest
  static void blankNameIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult nullName = tryInsert(lane(bookList, null));
    Database.SaveResult emptyName = tryInsert(lane(bookList, ''));
    Database.SaveResult blankName = tryInsert(lane(bookList, '   '));
    Test.stopTest();

    assertError(nullName, NAME_REQUIRED, 'Name');
    assertError(emptyName, NAME_REQUIRED, 'Name');
    assertError(blankName, NAME_REQUIRED, 'Name');
  }

  @IsTest
  static void duplicateNameInListIsRejected() {
    Book_List__c bookList = newList('L');
    savedLane(bookList, 'España');

    Test.startTest();
    Database.SaveResult result = tryInsert(lane(bookList, 'ESPAÑA'));
    Test.stopTest();

    assertError(result, NAME_DUPLICATE, 'Name');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primer carril');
  }

  @IsTest
  static void accentsCount() {
    Book_List__c bookList = newList('L');
    savedLane(bookList, 'Iniciación');

    Test.startTest();
    Database.SaveResult result = tryInsert(lane(bookList, 'Iniciacion'));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir los dos carriles');
  }

  @IsTest
  static void innerSpacesCount() {
    Book_List__c bookList = newList('L');
    savedLane(bookList, 'Línea uno');

    Test.startTest();
    Database.SaveResult result = tryInsert(lane(bookList, 'Línea  uno'));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir los dos carriles');
  }

  @IsTest
  static void sameNameInOtherListIsAllowed() {
    Book_List__c firstList = newList('L1');
    Book_List__c secondList = newList('L2');

    Test.startTest();
    Database.SaveResult first = tryInsert(lane(firstList, 'Autoras'));
    Database.SaveResult second = tryInsert(lane(secondList, 'Autoras'));
    Test.stopTest();

    assertSaved(first);
    assertSaved(second);
    Assert.areEqual(1, countIn(firstList), 'La lista 1 debe tener un carril');
    Assert.areEqual(1, countIn(secondList), 'La lista 2 debe tener un carril');
  }

  @IsTest
  static void renameToExistingNameIsRejected() {
    Book_List__c bookList = newList('L');
    savedLane(bookList, 'Uno');
    Book_List_Lane__c dos = savedLane(bookList, 'Dos');

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book_List_Lane__c>{
        new Book_List_Lane__c(Id = dos.Id, Name = 'UNO')
      },
      false
    )[0];
    Test.stopTest();

    assertError(result, NAME_DUPLICATE, 'Name');
    Assert.areEqual(
      'Dos',
      reload(dos.Id).Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void uniqueKeyIsListPipeLowerName() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Lane__c record = savedLane(bookList, ' Mujeres Autoras ');
    Test.stopTest();

    String listId = String.valueOf(bookList.Id);
    Assert.areEqual(18, listId.length(), 'El Id de la lista debe ser de 18');
    Assert.areEqual(
      listId + '|mujeres autoras',
      reload(record.Id).Unique_Key__c,
      'La clave debe ser Id de lista | nombre en minúsculas'
    );
  }

  @IsTest
  static void manualKeyIsOverwritten() {
    Book_List__c bookList = newList('L');
    String expected = String.valueOf(bookList.Id) + '|clave';

    Test.startTest();
    Book_List_Lane__c record = new Book_List_Lane__c(
      Name = 'Clave',
      Book_List__c = bookList.Id,
      Unique_Key__c = 'manual'
    );
    insert record;
    String afterInsert = reload(record.Id).Unique_Key__c;
    update new Book_List_Lane__c(Id = record.Id, Unique_Key__c = 'otro');
    String afterUpdate = reload(record.Id).Unique_Key__c;
    Test.stopTest();

    Assert.areEqual(
      expected,
      afterInsert,
      'La clave manual debe sobrescribirse'
    );
    Assert.areEqual(
      expected,
      afterUpdate,
      'La clave manual en la edición debe sobrescribirse'
    );
  }

  @IsTest
  static void listCannotBeChanged() {
    Book_List__c firstList = newList('L1');
    Book_List__c secondList = newList('L2');
    Book_List_Lane__c record = savedLane(firstList, 'Autoras');

    Test.startTest();
    try {
      Book_List_Lane__c change = new Book_List_Lane__c(Id = record.Id);
      change.Book_List__c = secondList.Id;
      Database.SaveResult result = Database.update(
        new List<Book_List_Lane__c>{ change },
        false
      )[0];
      Assert.isFalse(result.isSuccess(), 'No debe poder cambiarse la lista');
    } catch (SObjectException e) {
      Assert.isNotNull(e.getMessage(), 'Se acepta la excepción de campo');
    }
    Test.stopTest();

    Assert.areEqual(
      firstList.Id,
      reload(record.Id).Book_List__c,
      'La lista no debe haber cambiado'
    );
  }

  @IsTest
  static void deletingListDeletesRecords() {
    Book_List__c bookList = newList('L');
    savedLane(bookList, 'Uno');
    savedLane(bookList, 'Dos');
    Assert.areEqual(2, countIn(bookList), 'Debe haber dos carriles antes');

    Test.startTest();
    delete bookList;
    Test.stopTest();

    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Lane__c
        WHERE Book_List__c = :bookList.Id
        LIMIT 1000
      ],
      'Borrar la lista debe borrar sus carriles'
    );
  }

  @IsTest
  static void bulkDistinctSave() {
    Book_List__c bookList = newList('L');
    List<Book_List_Lane__c> records = new List<Book_List_Lane__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(lane(bookList, 'Carril ' + i));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSaved(result);
    }
    Assert.areEqual(200, countIn(bookList), 'Deben guardarse los 200');
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    Book_List__c bookList = newList('L');
    List<Book_List_Lane__c> records = new List<Book_List_Lane__c>();
    for (Integer i = 0; i < 199; i++) {
      records.add(lane(bookList, 'Carril ' + i));
    }
    records.add(lane(bookList, 'CARRIL 0'));

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < 199; i++) {
      assertSaved(results[i]);
    }
    assertError(results[199], NAME_DUPLICATE, 'Name');
    Assert.areEqual(199, countIn(bookList), 'Deben guardarse 199');
  }

  // Delete blocks

  private static final String DELETE_BLOCKED = 'No se puede borrar este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de borrarlo.';

  private static Book_List_Item__c itemIn(
    Book_List__c bookList,
    Book_List_Lane__c laneRecord,
    Book__c book,
    Decimal position
  ) {
    return new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = position,
      Lane__c = laneRecord.Id
    );
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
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
      DELETE_BLOCKED,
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
  static void deletingLaneWithBooksIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Lane__c record = savedLane(bookList, 'Uno');
    Book__c book = new Book__c(Name = 'B', Skip_Author_Guard__c = true);
    insert book;
    Book_List_Item__c listItem = itemIn(bookList, record, book, 1);
    insert listItem;

    Test.startTest();
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List_Lane__c WHERE Id = :record.Id LIMIT 1],
      'El carril debe seguir existiendo'
    );
    Assert.areEqual(
      record.Id,
      [SELECT Lane__c FROM Book_List_Item__c WHERE Id = :listItem.Id LIMIT 1]
      .Lane__c,
      'El libro sigue en el carril'
    );
  }

  @IsTest
  static void deletingLaneWithoutBooksSucceeds() {
    Book_List__c bookList = newList('L');
    Book_List_Lane__c record = savedLane(bookList, 'Uno');

    Test.startTest();
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(bookList), 'El carril debe borrarse');
  }

  @IsTest
  static void deletingLaneAfterMovingBooksSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Lane__c record = savedLane(bookList, 'Uno');
    Book_List_Lane__c other = savedLane(bookList, 'Dos');
    Book__c book = new Book__c(Name = 'B', Skip_Author_Guard__c = true);
    insert book;
    Book_List_Item__c listItem = itemIn(bookList, record, book, 1);
    insert listItem;

    Test.startTest();
    update new Book_List_Item__c(Id = listItem.Id, Lane__c = other.Id);
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      other.Id,
      [SELECT Lane__c FROM Book_List_Item__c WHERE Id = :listItem.Id LIMIT 1]
      .Lane__c,
      'El libro debe estar en el otro carril'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyLanesWithBooks() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Lane__c> lanes = new List<Book_List_Lane__c>();
    for (Integer i = 0; i < 200; i++) {
      lanes.add(lane(bookList, 'Carril ' + i));
    }
    insert lanes;
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 100; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    List<Book_List_Item__c> listItems = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 100; i++) {
      listItems.add(itemIn(bookList, lanes[i * 2], books[i], i + 1));
    }
    insert listItems;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(lanes, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'Se esperaba borrar: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(100, countIn(bookList), 'Deben quedar 100 carriles');
  }
}
