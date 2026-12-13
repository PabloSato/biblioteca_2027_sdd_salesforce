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
  static void nameIsTrimmed() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Thread__c record = savedThread(bookList, ' Autoras ');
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
  static void accentsCount() {
    Book_List__c bookList = newList('L');
    savedThread(bookList, 'Iniciación');

    Test.startTest();
    Database.SaveResult result = tryInsert(thread(bookList, 'Iniciacion'));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir los dos hilos');
  }

  @IsTest
  static void innerSpacesCount() {
    Book_List__c bookList = newList('L');
    savedThread(bookList, 'Línea uno');

    Test.startTest();
    Database.SaveResult result = tryInsert(thread(bookList, 'Línea  uno'));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir los dos hilos');
  }

  @IsTest
  static void sameNameInOtherListIsAllowed() {
    Book_List__c firstList = newList('L1');
    Book_List__c secondList = newList('L2');

    Test.startTest();
    Database.SaveResult first = tryInsert(thread(firstList, 'Autoras'));
    Database.SaveResult second = tryInsert(thread(secondList, 'Autoras'));
    Test.stopTest();

    assertSaved(first);
    assertSaved(second);
    Assert.areEqual(1, countIn(firstList), 'La lista 1 debe tener un hilo');
    Assert.areEqual(1, countIn(secondList), 'La lista 2 debe tener un hilo');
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
  static void uniqueKeyIsListPipeLowerName() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Thread__c record = savedThread(bookList, ' Mujeres Autoras ');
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
    Book_List_Thread__c record = new Book_List_Thread__c(
      Name = 'Clave',
      Book_List__c = bookList.Id,
      Unique_Key__c = 'manual'
    );
    insert record;
    String afterInsert = reload(record.Id).Unique_Key__c;
    update new Book_List_Thread__c(Id = record.Id, Unique_Key__c = 'otro');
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
    Book_List_Thread__c record = savedThread(firstList, 'Autoras');

    Test.startTest();
    try {
      Book_List_Thread__c change = new Book_List_Thread__c(Id = record.Id);
      change.Book_List__c = secondList.Id;
      Database.SaveResult result = Database.update(
        new List<Book_List_Thread__c>{ change },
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
    savedThread(bookList, 'Uno');
    savedThread(bookList, 'Dos');
    Assert.areEqual(2, countIn(bookList), 'Debe haber dos hilos antes');

    Test.startTest();
    delete bookList;
    Test.stopTest();

    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Thread__c
        WHERE Book_List__c = :bookList.Id
        LIMIT 1000
      ],
      'Borrar la lista debe borrar sus hilos'
    );
  }

  @IsTest
  static void bulkDistinctSave() {
    Book_List__c bookList = newList('L');
    List<Book_List_Thread__c> records = new List<Book_List_Thread__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(thread(bookList, 'Hilo ' + i));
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

  @IsTest
  static void phaseLaneAndThreadCanShareName() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult phaseResult = Database.insert(
      new List<Book_List_Phase__c>{
        new Book_List_Phase__c(
          Name = 'Comienzo',
          Book_List__c = bookList.Id,
          Order__c = 1
        )
      },
      false
    )[0];
    Database.SaveResult laneResult = Database.insert(
      new List<Book_List_Lane__c>{
        new Book_List_Lane__c(Name = 'Comienzo', Book_List__c = bookList.Id)
      },
      false
    )[0];
    Database.SaveResult threadResult = tryInsert(thread(bookList, 'Comienzo'));
    Test.stopTest();

    assertSaved(phaseResult);
    assertSaved(laneResult);
    assertSaved(threadResult);
  }
}
