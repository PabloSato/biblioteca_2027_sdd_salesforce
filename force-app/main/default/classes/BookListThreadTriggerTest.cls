@IsTest
private with sharing class BookListThreadTriggerTest {
  private static final String NAME_DUPLICATE = 'Ya existe un hilo con ese nombre en esta lista.';
  private static final String NAME_REQUIRED = 'El nombre es obligatorio.';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static Book_List_Thread__c thread(
    Book_List__c bookList,
    String name
  ) {
    return new Book_List_Thread__c(Name = name, Book_List__c = bookList.Id);
  }

  private static Book_List_Thread__c savedThread(
    Book_List__c bookList,
    String name
  ) {
    Book_List_Thread__c record = thread(bookList, name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Book_List_Thread__c record) {
    return Database.insert(new List<Book_List_Thread__c>{ record }, false)[0];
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

  private static Book_List_Thread__c reload(Id recordId) {
    return [
      SELECT Name, Book_List__c, Description__c, Unique_Key__c
      FROM Book_List_Thread__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List__c bookList) {
    return [
      SELECT COUNT()
      FROM Book_List_Thread__c
      WHERE Book_List__c = :bookList.Id
      LIMIT 1000
    ];
  }

  @IsTest
  static void blankNameIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult nullName = tryInsert(thread(bookList, null));
    Database.SaveResult emptyName = tryInsert(thread(bookList, ''));
    Database.SaveResult blankName = tryInsert(thread(bookList, '   '));
    Test.stopTest();

    assertError(nullName, NAME_REQUIRED, 'Name');
    assertError(emptyName, NAME_REQUIRED, 'Name');
    assertError(blankName, NAME_REQUIRED, 'Name');
  }

  @IsTest
  static void duplicateNameInListIsRejected() {
    Book_List__c bookList = newList('L');
    savedThread(bookList, 'España');

    Test.startTest();
    Database.SaveResult result = tryInsert(thread(bookList, 'ESPAÑA'));
    Test.stopTest();

    assertError(result, NAME_DUPLICATE, 'Name');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primer hilo');
  }

  @IsTest
  static void renameToExistingNameIsRejected() {
    Book_List__c bookList = newList('L');
    savedThread(bookList, 'Uno');
    Book_List_Thread__c dos = savedThread(bookList, 'Dos');

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Book_List_Thread__c>{
        new Book_List_Thread__c(Id = dos.Id, Name = 'UNO')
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
  static void bulkRejectsLaterDuplicateOnly() {
    Book_List__c bookList = newList('L');
    List<Book_List_Thread__c> records = new List<Book_List_Thread__c>();
    for (Integer i = 0; i < 199; i++) {
      records.add(thread(bookList, 'Hilo ' + i));
    }
    records.add(thread(bookList, 'HILO 0'));

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < 199; i++) {
      assertSaved(results[i]);
    }
    assertError(results[199], NAME_DUPLICATE, 'Name');
    Assert.areEqual(199, countIn(bookList), 'Deben guardarse 199');
  }
}
