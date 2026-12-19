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
