@IsTest
private with sharing class BookListThreadItemTriggerTest {
  private static final String OTHER_LIST = 'El libro tiene que ser de la misma lista que el hilo.';
  private static final String ITEM_DUPLICATE = 'Este libro ya está en este hilo.';
  private static final String ORDER_INVALID = 'El orden debe ser un número entero mayor que 0.';
  private static final String ORDER_DUPLICATE = 'Ya hay un libro con ese orden en este hilo.';

  private static Integer counter = 0;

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

  private static Book_List_Thread__c newThread(
    Book_List__c bookList,
    String name
  ) {
    Book_List_Thread__c thread = new Book_List_Thread__c(
      Name = name,
      Book_List__c = bookList.Id
    );
    insert thread;
    return thread;
  }

  private static Book_List_Item__c newItem(
    Book_List__c bookList,
    Book__c book
  ) {
    counter++;
    Book_List_Item__c record = new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = counter
    );
    insert record;
    return record;
  }

  private static Book_List_Item__c newItem(Book_List__c bookList) {
    return newItem(bookList, newBook('Libro ' + (counter + 1)));
  }

  private static List<Book_List_Item__c> newItems(
    Book_List__c bookList,
    Integer count
  ) {
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < count; i++) {
      counter++;
      books.add(
        new Book__c(Name = 'Libro lote ' + counter, Skip_Author_Guard__c = true)
      );
    }
    insert books;
    List<Book_List_Item__c> records = new List<Book_List_Item__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Book_List_Item__c(
          Book_List__c = bookList.Id,
          Book__c = books[i].Id,
          Position__c = i + 1
        )
      );
    }
    insert records;
    return records;
  }

  private static Book_List_Thread_Item__c threadItem(
    Book_List_Thread__c thread,
    Book_List_Item__c item,
    Decimal order
  ) {
    return new Book_List_Thread_Item__c(
      Thread__c = thread.Id,
      Item__c = item.Id,
      Order__c = order
    );
  }

  private static Book_List_Thread_Item__c savedThreadItem(
    Book_List_Thread__c thread,
    Book_List_Item__c item,
    Decimal order
  ) {
    Book_List_Thread_Item__c record = threadItem(thread, item, order);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(
    Book_List_Thread_Item__c record
  ) {
    return Database.insert(
      new List<Book_List_Thread_Item__c>{ record },
      false
    )[0];
  }

  private static Database.SaveResult tryUpdate(
    Book_List_Thread_Item__c change
  ) {
    return Database.update(
      new List<Book_List_Thread_Item__c>{ change },
      false
    )[0];
  }

  private static void assertSaved(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar: ' + result.getErrors()
    );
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

  private static Book_List_Thread_Item__c reload(Id recordId) {
    return [
      SELECT
        Name,
        Thread__c,
        Item__c,
        Order__c,
        Book_Title__c,
        Unique_Key__c,
        Order_Key__c
      FROM Book_List_Thread_Item__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List_Thread__c thread) {
    return [
      SELECT COUNT()
      FROM Book_List_Thread_Item__c
      WHERE Thread__c = :thread.Id
      LIMIT 1000
    ];
  }

  @IsTest
  static void nameIsAutoNumber() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, null);
    Test.stopTest();

    Assert.isTrue(
      Pattern.matches('LH-\\d{5,}', reload(record.Id).Name),
      'El número debe tener el formato LH- seguido de al menos 5 dígitos'
    );
  }

  @IsTest
  static void titleShowsBookName() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList, newBook('Rebeca'));

    Test.startTest();
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, null);
    Test.stopTest();

    Assert.areEqual(
      'Rebeca',
      reload(record.Id).Book_Title__c,
      'El título debe ser el del libro'
    );
  }

  @IsTest
  static void titleFollowsBookRename() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book__c book = newBook('Rebeca');
    Book_List_Item__c item = newItem(bookList, book);
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, null);

    Test.startTest();
    update new Book__c(Id = book.Id, Name = 'Rebecca');
    Test.stopTest();

    Assert.areEqual(
      'Rebecca',
      reload(record.Id).Book_Title__c,
      'El título debe seguir al nombre actual del libro'
    );
  }

  @IsTest
  static void titleFollowsItemBookChange() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList, newBook('Rebeca'));
    Book__c other = newBook('Jane Eyre');
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, null);

    Test.startTest();
    update new Book_List_Item__c(Id = item.Id, Book__c = other.Id);
    Test.stopTest();

    Assert.areEqual(
      'Jane Eyre',
      reload(record.Id).Book_Title__c,
      'El título debe seguir al libro actual del elemento'
    );
  }

  @IsTest
  static void itemFromOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Thread__c thread = newThread(first, 'T');
    Book_List_Item__c item = newItem(second);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, null));
    Test.stopTest();

    assertError(result, OTHER_LIST, 'Item__c');
    Assert.areEqual(0, countIn(thread), 'No debe guardarse nada');
  }

  @IsTest
  static void sameItemTwiceInThreadIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    savedThreadItem(thread, item, null);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, null));
    Test.stopTest();

    assertError(result, ITEM_DUPLICATE, 'Item__c');
    Assert.areEqual(1, countIn(thread), 'Solo debe existir el primero');
  }

  @IsTest
  static void sameItemInTwoThreadsIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread1 = newThread(bookList, 'T1');
    Book_List_Thread__c thread2 = newThread(bookList, 'T2');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(threadItem(thread1, item, null));
    Database.SaveResult resultTwo = tryInsert(threadItem(thread2, item, null));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void otherListIsNotCheckedAsRepeated() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Thread__c thread = newThread(first, 'T');
    Book_List_Item__c item = newItem(second);
    List<Book_List_Thread_Item__c> records = new List<Book_List_Thread_Item__c>{
      threadItem(thread, item, null),
      threadItem(thread, item, null)
    };

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    assertError(results[0], OTHER_LIST, 'Item__c');
    assertError(results[1], OTHER_LIST, 'Item__c');
    Assert.areEqual(0, countIn(thread), 'No debe guardarse nada');
  }

  @IsTest
  static void uniqueKeyIsThreadPipeItem() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, null);
    Test.stopTest();

    Assert.areEqual(
      18,
      String.valueOf(thread.Id).length(),
      'Id de 18 caracteres'
    );
    Assert.areEqual(
      String.valueOf(thread.Id) + '|' + String.valueOf(item.Id),
      reload(record.Id).Unique_Key__c,
      'Unique_Key__c debe ser Id de hilo | Id de elemento'
    );
  }

  @IsTest
  static void manualKeysAreOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    String expectedUnique =
      String.valueOf(thread.Id) +
      '|' +
      String.valueOf(item.Id);
    String expectedOrder = String.valueOf(thread.Id) + '|2';
    Book_List_Thread_Item__c record = threadItem(thread, item, 2);
    record.Unique_Key__c = 'manual';
    record.Order_Key__c = 'manual';

    Test.startTest();
    insert record;
    Book_List_Thread_Item__c stored = reload(record.Id);
    Assert.areEqual(
      expectedUnique,
      stored.Unique_Key__c,
      'Unique_Key__c calculada'
    );
    Assert.areEqual(
      expectedOrder,
      stored.Order_Key__c,
      'Order_Key__c calculada'
    );

    update new Book_List_Thread_Item__c(
      Id = record.Id,
      Unique_Key__c = 'otro',
      Order_Key__c = 'otro'
    );
    Test.stopTest();

    stored = reload(record.Id);
    Assert.areEqual(
      expectedUnique,
      stored.Unique_Key__c,
      'Unique_Key__c sigue calculada tras actualizar'
    );
    Assert.areEqual(
      expectedOrder,
      stored.Order_Key__c,
      'Order_Key__c sigue calculada tras actualizar'
    );
  }

  @IsTest
  static void manyWithoutOrderAreAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    List<Book_List_Item__c> items = newItems(bookList, 3);
    List<Book_List_Thread_Item__c> records = new List<Book_List_Thread_Item__c>();
    for (Book_List_Item__c item : items) {
      records.add(threadItem(thread, item, null));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSaved(result);
      Assert.isNull(
        reload(result.getId()).Order_Key__c,
        'Order_Key__c debe estar vacía sin orden'
      );
    }
    Assert.areEqual(3, countIn(thread), 'Deben guardarse los tres');
  }

  @IsTest
  static void manualOrderKeyWithoutOrderIsCleared() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    Book_List_Thread_Item__c record = threadItem(thread, item, null);
    record.Order_Key__c = 'manual';

    Test.startTest();
    insert record;
    Test.stopTest();

    Assert.isNull(
      reload(record.Id).Order_Key__c,
      'Order_Key__c debe quedar vacía sin orden'
    );
  }

  @IsTest
  static void zeroOrderIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, 0));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(thread), 'No debe guardarse nada');
  }

  @IsTest
  static void negativeOrderIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, -4));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(thread), 'No debe guardarse nada');
  }

  @IsTest
  static void decimalOrderIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, 1.5));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(thread), 'No debe guardarse nada');
  }

  @IsTest
  static void duplicateOrderInThreadIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item1 = newItem(bookList);
    Book_List_Item__c item2 = newItem(bookList);
    savedThreadItem(thread, item1, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item2, 1));
    Test.stopTest();

    assertError(result, ORDER_DUPLICATE, 'Order__c');
    Assert.areEqual(1, countIn(thread), 'Solo debe existir el primero');
  }

  @IsTest
  static void sameOrderInOtherThreadIsAllowed() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread1 = newThread(bookList, 'T1');
    Book_List_Thread__c thread2 = newThread(bookList, 'T2');
    Book_List_Item__c item1 = newItem(bookList);
    Book_List_Item__c item2 = newItem(bookList);

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(threadItem(thread1, item1, 1));
    Database.SaveResult resultTwo = tryInsert(threadItem(thread2, item2, 1));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void changeOrderToExistingIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item1 = newItem(bookList);
    Book_List_Item__c item2 = newItem(bookList);
    savedThreadItem(thread, item1, 1);
    Book_List_Thread_Item__c second = savedThreadItem(thread, item2, 2);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Thread_Item__c(Id = second.Id, Order__c = 1)
    );
    Test.stopTest();

    assertError(result, ORDER_DUPLICATE, 'Order__c');
    Assert.areEqual(2, reload(second.Id).Order__c, 'El orden no debe cambiar');
  }

  @IsTest
  static void clearingOrderSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, 3);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Thread_Item__c(Id = record.Id, Order__c = null)
    );
    Test.stopTest();

    assertSaved(result);
    Book_List_Thread_Item__c stored = reload(record.Id);
    Assert.isNull(stored.Order__c, 'El orden debe quedar vacío');
    Assert.isNull(stored.Order_Key__c, 'Order_Key__c debe quedar vacía');
  }

  @IsTest
  static void orderKeyIsThreadPipeInteger() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);

    Test.startTest();
    Book_List_Thread_Item__c record = savedThreadItem(thread, item, 5);
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(thread.Id) + '|5',
      reload(record.Id).Order_Key__c,
      'Order_Key__c debe ser Id de hilo | 5'
    );
  }

  @IsTest
  static void otherListAndInvalidOrderShowTogether() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Thread__c thread = newThread(first, 'T');
    Book_List_Item__c item = newItem(second);

    Test.startTest();
    Database.SaveResult result = tryInsert(threadItem(thread, item, 0));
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
      OTHER_LIST,
      messageByField.get('Item__c'),
      'Mensaje de otra lista en Item__c'
    );
    Assert.areEqual(
      ORDER_INVALID,
      messageByField.get('Order__c'),
      'Mensaje de orden inválido en Order__c'
    );
  }

  @IsTest
  static void threadAndItemCannotBeChanged() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread1 = newThread(bookList, 'T1');
    Book_List_Thread__c thread2 = newThread(bookList, 'T2');
    Book_List_Item__c item1 = newItem(bookList);
    Book_List_Item__c item2 = newItem(bookList);
    Book_List_Thread_Item__c record = savedThreadItem(thread1, item1, null);

    Boolean threadChanged = false;
    Boolean itemChanged = false;
    Test.startTest();
    try {
      Book_List_Thread_Item__c change = new Book_List_Thread_Item__c(
        Id = record.Id
      );
      change.Thread__c = thread2.Id;
      threadChanged = tryUpdate(change).isSuccess();
    } catch (SObjectException e) {
      threadChanged = false;
    }
    try {
      Book_List_Thread_Item__c change = new Book_List_Thread_Item__c(
        Id = record.Id
      );
      change.Item__c = item2.Id;
      itemChanged = tryUpdate(change).isSuccess();
    } catch (SObjectException e) {
      itemChanged = false;
    }
    Test.stopTest();

    Assert.isFalse(threadChanged, 'El hilo no debe poder cambiarse');
    Assert.isFalse(itemChanged, 'El elemento no debe poder cambiarse');
    Book_List_Thread_Item__c stored = reload(record.Id);
    Assert.areEqual(thread1.Id, stored.Thread__c, 'Sigue en el hilo original');
    Assert.areEqual(item1.Id, stored.Item__c, 'Sigue el elemento original');
  }

  @IsTest
  static void deletingItemDeletesItsThreadItems() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    savedThreadItem(thread, item, null);

    Test.startTest();
    Database.DeleteResult result = Database.delete(item.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(thread), 'No deben quedar libros del hilo');
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List_Thread__c WHERE Id = :thread.Id LIMIT 1],
      'El hilo debe seguir existiendo'
    );
  }

  @IsTest
  static void deletingThreadDeletesThreadItemsNotItems() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    Book_List_Item__c item = newItem(bookList);
    savedThreadItem(thread, item, null);

    Test.startTest();
    Database.DeleteResult result = Database.delete(thread.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Thread_Item__c
        WHERE Item__c = :item.Id
        LIMIT 1000
      ],
      'No deben quedar libros del hilo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List_Item__c WHERE Id = :item.Id LIMIT 1],
      'El elemento debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDistinctSave() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    List<Book_List_Item__c> items = newItems(bookList, 200);
    List<Book_List_Thread_Item__c> records = new List<Book_List_Thread_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(threadItem(thread, items[i], i + 1));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSaved(result);
    }
    Assert.areEqual(200, countIn(thread), 'Deben guardarse las 200');
  }

  @IsTest
  static void bulkRejectsLaterDuplicatesOnly() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Thread__c thread = newThread(bookList, 'T');
    List<Book_List_Item__c> items = newItems(bookList, 200);
    List<Book_List_Thread_Item__c> records = new List<Book_List_Thread_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(threadItem(thread, items[i], i + 1));
    }
    records[198].Item__c = items[0].Id;
    records[199].Order__c = 1;

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 198) {
        assertError(results[i], ITEM_DUPLICATE, 'Item__c');
      } else if (i == 199) {
        assertError(results[i], ORDER_DUPLICATE, 'Order__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(198, countIn(thread), 'Deben guardarse 198');
  }

  @IsTest
  static void bulkOtherList() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Thread__c thread = newThread(first, 'T');
    List<Book_List_Item__c> ownItems = newItems(first, 100);
    List<Book_List_Item__c> otherItems = newItems(second, 100);
    List<Book_List_Thread_Item__c> records = new List<Book_List_Thread_Item__c>();
    for (Integer i = 0; i < 200; i++) {
      Book_List_Item__c item = Math.mod(i, 2) == 0
        ? otherItems[i / 2]
        : ownItems[i / 2];
      records.add(threadItem(thread, item, i + 1));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertError(results[i], OTHER_LIST, 'Item__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(100, countIn(thread), 'Deben guardarse 100');
  }
}
