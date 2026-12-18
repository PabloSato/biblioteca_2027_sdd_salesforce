@IsTest
private with sharing class BookListItemLinkTriggerTest {
  private static final String MISSING_A = 'Indica el libro A.';
  private static final String MISSING_B = 'Indica el libro B.';
  private static final String A_OTHER_LIST = 'El libro A tiene que ser de esta lista.';
  private static final String B_OTHER_LIST = 'El libro B tiene que ser de esta lista.';
  private static final String SAME_ITEM = 'Un libro no puede dialogar consigo mismo.';
  private static final String PAIR_REPEATED = 'Estos dos libros ya dialogan en esta lista.';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static List<Book_List_Item__c> newItems(
    Book_List__c bookList,
    Integer count
  ) {
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < count; i++) {
      books.add(
        new Book__c(
          Name = 'Libro ' +
            String.valueOf(bookList.Name) +
            ' ' +
            String.valueOf(i),
          Skip_Author_Guard__c = true
        )
      );
    }
    insert books;
    return itemsFor(bookList, books);
  }

  private static List<Book_List_Item__c> itemsFor(
    Book_List__c bookList,
    List<Book__c> books
  ) {
    List<Book_List_Item__c> items = new List<Book_List_Item__c>();
    for (Integer i = 0; i < books.size(); i++) {
      items.add(
        new Book_List_Item__c(
          Book_List__c = bookList.Id,
          Book__c = books[i].Id,
          Position__c = i + 1
        )
      );
    }
    insert items;
    return items;
  }

  private static Book_List_Item_Link__c link(
    Book_List__c bookList,
    Book_List_Item__c itemA,
    Book_List_Item__c itemB
  ) {
    return new Book_List_Item_Link__c(
      Book_List__c = bookList.Id,
      Item_A__c = itemA == null ? null : itemA.Id,
      Item_B__c = itemB == null ? null : itemB.Id
    );
  }

  private static Book_List_Item_Link__c savedLink(
    Book_List__c bookList,
    Book_List_Item__c itemA,
    Book_List_Item__c itemB
  ) {
    Book_List_Item_Link__c record = link(bookList, itemA, itemB);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Book_List_Item_Link__c record) {
    return Database.insert(
      new List<Book_List_Item_Link__c>{ record },
      false
    )[0];
  }

  private static Database.SaveResult tryUpdate(Book_List_Item_Link__c change) {
    return Database.update(
      new List<Book_List_Item_Link__c>{ change },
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

  private static Map<String, String> twoErrors(Database.SaveResult result) {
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
    return messageByField;
  }

  private static Book_List_Item_Link__c reload(Id recordId) {
    return [
      SELECT
        Name,
        Book_List__c,
        Item_A__c,
        Item_B__c,
        Note__c,
        Book_A_Title__c,
        Book_B_Title__c,
        Unique_Key__c
      FROM Book_List_Item_Link__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List__c bookList) {
    return [
      SELECT COUNT()
      FROM Book_List_Item_Link__c
      WHERE Book_List__c = :bookList.Id
      LIMIT 1000
    ];
  }

  private static String sortedKey(Id first, Id second) {
    String a = String.valueOf(first);
    String b = String.valueOf(second);
    return a.compareTo(b) <= 0 ? a + '|' + b : b + '|' + a;
  }

  @IsTest
  static void nameIsAutoNumber() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);

    Test.startTest();
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);
    Test.stopTest();

    Assert.isTrue(
      Pattern.matches('LD-\\d{5,}', reload(record.Id).Name),
      'El número debe tener el formato LD- seguido de al menos 5 dígitos'
    );
  }

  @IsTest
  static void titlesShowBookNames() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = new List<Book__c>{
      new Book__c(Name = 'Rebeca', Skip_Author_Guard__c = true),
      new Book__c(Name = 'Jane Eyre', Skip_Author_Guard__c = true)
    };
    insert books;
    List<Book_List_Item__c> items = itemsFor(bookList, books);

    Test.startTest();
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);
    Test.stopTest();

    Book_List_Item_Link__c stored = reload(record.Id);
    Assert.areEqual('Rebeca', stored.Book_A_Title__c, 'Título A');
    Assert.areEqual('Jane Eyre', stored.Book_B_Title__c, 'Título B');
  }

  @IsTest
  static void titlesFollowBookRename() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book__c> books = new List<Book__c>{
      new Book__c(Name = 'Rebeca', Skip_Author_Guard__c = true),
      new Book__c(Name = 'Jane Eyre', Skip_Author_Guard__c = true)
    };
    insert books;
    List<Book_List_Item__c> items = itemsFor(bookList, books);
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    update new Book__c(Id = books[0].Id, Name = 'Rebecca');
    Test.stopTest();

    Assert.areEqual(
      'Rebecca',
      reload(record.Id).Book_A_Title__c,
      'El título A debe seguir el nuevo nombre'
    );
  }

  @IsTest
  static void missingAIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, null, items[1]));
    Test.stopTest();

    assertError(result, MISSING_A, 'Item_A__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void missingBIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, items[0], null));
    Test.stopTest();

    assertError(result, MISSING_B, 'Item_B__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void bothMissingShowTogether() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, null, null));
    Test.stopTest();

    Map<String, String> messageByField = twoErrors(result);
    Assert.areEqual(MISSING_A, messageByField.get('Item_A__c'), 'Mensaje en A');
    Assert.areEqual(MISSING_B, messageByField.get('Item_B__c'), 'Mensaje en B');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void clearingBOnUpdateIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item_Link__c(Id = record.Id, Item_B__c = null)
    );
    Test.stopTest();

    assertError(result, MISSING_B, 'Item_B__c');
    Assert.areEqual(
      items[1].Id,
      reload(record.Id).Item_B__c,
      'B debe seguir guardado'
    );
  }

  @IsTest
  static void aFromOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    List<Book_List_Item__c> itemsOne = newItems(first, 1);
    List<Book_List_Item__c> itemsTwo = newItems(second, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(
      link(first, itemsTwo[0], itemsOne[0])
    );
    Test.stopTest();

    assertError(result, A_OTHER_LIST, 'Item_A__c');
    Assert.areEqual(0, countIn(first), 'No debe guardarse nada');
  }

  @IsTest
  static void bFromOtherListIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    List<Book_List_Item__c> itemsOne = newItems(first, 1);
    List<Book_List_Item__c> itemsTwo = newItems(second, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(
      link(first, itemsOne[0], itemsTwo[0])
    );
    Test.stopTest();

    assertError(result, B_OTHER_LIST, 'Item_B__c');
    Assert.areEqual(0, countIn(first), 'No debe guardarse nada');
  }

  @IsTest
  static void sameItemIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, items[0], items[0]));
    Test.stopTest();

    assertError(result, SAME_ITEM, 'Item_B__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void otherListWinsOverSameItem() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    List<Book_List_Item__c> itemsTwo = newItems(second, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(
      link(first, itemsTwo[0], itemsTwo[0])
    );
    Test.stopTest();

    Map<String, String> messageByField = twoErrors(result);
    Assert.areEqual(
      A_OTHER_LIST,
      messageByField.get('Item_A__c'),
      'Mensaje en A'
    );
    Assert.areEqual(
      B_OTHER_LIST,
      messageByField.get('Item_B__c'),
      'Mensaje en B'
    );
  }

  @IsTest
  static void missingBAndAFromOtherListShowTogether() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    List<Book_List_Item__c> itemsTwo = newItems(second, 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(first, itemsTwo[0], null));
    Test.stopTest();

    Map<String, String> messageByField = twoErrors(result);
    Assert.areEqual(
      A_OTHER_LIST,
      messageByField.get('Item_A__c'),
      'Mensaje en A'
    );
    Assert.areEqual(MISSING_B, messageByField.get('Item_B__c'), 'Mensaje en B');
  }

  @IsTest
  static void differentPairsSave() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 3);

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(
      link(bookList, items[0], items[1])
    );
    Database.SaveResult resultTwo = tryInsert(
      link(bookList, items[0], items[2])
    );
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
    Assert.areEqual(2, countIn(bookList), 'Deben guardarse los dos');
  }

  @IsTest
  static void samePairIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, items[0], items[1]));
    Test.stopTest();

    assertError(result, PAIR_REPEATED, 'Item_B__c');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primero');
  }

  @IsTest
  static void reversedPairIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.SaveResult result = tryInsert(link(bookList, items[1], items[0]));
    Test.stopTest();

    assertError(result, PAIR_REPEATED, 'Item_B__c');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir el primero');
  }

  @IsTest
  static void changeBToRepeatPairIsRejected() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 3);
    savedLink(bookList, items[0], items[1]);
    Book_List_Item_Link__c second = savedLink(bookList, items[0], items[2]);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item_Link__c(Id = second.Id, Item_B__c = items[1].Id)
    );
    Test.stopTest();

    assertError(result, PAIR_REPEATED, 'Item_B__c');
    Assert.areEqual(
      items[2].Id,
      reload(second.Id).Item_B__c,
      'B no debe cambiar'
    );
  }

  @IsTest
  static void changeBToNewItemSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 4);
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.SaveResult result = tryUpdate(
      new Book_List_Item_Link__c(Id = record.Id, Item_B__c = items[3].Id)
    );
    Test.stopTest();

    assertSaved(result);
    Book_List_Item_Link__c stored = reload(record.Id);
    Assert.areEqual(items[3].Id, stored.Item_B__c, 'B debe cambiar');
    Assert.areEqual(
      sortedKey(items[0].Id, items[3].Id),
      stored.Unique_Key__c,
      'La clave debe recalcularse'
    );
  }

  @IsTest
  static void uniqueKeyIsSortedIds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 4);

    Test.startTest();
    Book_List_Item_Link__c one = savedLink(bookList, items[0], items[1]);
    Book_List_Item_Link__c two = savedLink(bookList, items[3], items[2]);
    Test.stopTest();

    Assert.areEqual(
      sortedKey(items[0].Id, items[1].Id),
      reload(one.Id).Unique_Key__c,
      'Clave del primer diálogo'
    );
    Assert.areEqual(
      sortedKey(items[3].Id, items[2].Id),
      reload(two.Id).Unique_Key__c,
      'Clave del segundo diálogo'
    );
  }

  @IsTest
  static void manualKeyIsOverwritten() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    String expected = sortedKey(items[0].Id, items[1].Id);
    Book_List_Item_Link__c record = link(bookList, items[0], items[1]);
    record.Unique_Key__c = 'manual';

    Test.startTest();
    insert record;
    Assert.areEqual(
      expected,
      reload(record.Id).Unique_Key__c,
      'La clave manual debe sobrescribirse'
    );
    update new Book_List_Item_Link__c(Id = record.Id, Unique_Key__c = 'otro');
    Test.stopTest();

    Assert.areEqual(
      expected,
      reload(record.Id).Unique_Key__c,
      'La clave sigue calculada tras actualizar'
    );
  }

  @IsTest
  static void listCannotBeChanged() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    List<Book_List_Item__c> items = newItems(first, 2);
    Book_List_Item_Link__c record = savedLink(first, items[0], items[1]);

    Boolean saved = false;
    Test.startTest();
    try {
      Book_List_Item_Link__c change = new Book_List_Item_Link__c(
        Id = record.Id
      );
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
      'El diálogo sigue en la lista original'
    );
  }

  @IsTest
  static void deletingLinkKeepsItems() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    Book_List_Item_Link__c record = savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(bookList), 'El diálogo debe borrarse');
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Book_List_Item__c WHERE Id IN :items LIMIT 10],
      'Los libros de la lista deben seguir existiendo'
    );
  }

  @IsTest
  static void deletingListDeletesLinks() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 2);
    savedLink(bookList, items[0], items[1]);

    Test.startTest();
    Database.DeleteResult result = Database.delete(bookList.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(bookList), 'No deben quedar diálogos');
  }

  @IsTest
  static void bulkDistinctPairsSave() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 400);
    List<Book_List_Item_Link__c> records = new List<Book_List_Item_Link__c>();
    for (Integer k = 0; k < 200; k++) {
      records.add(link(bookList, items[2 * k], items[2 * k + 1]));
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
  static void bulkRejectsLaterReversedDuplicateOnly() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Item__c> items = newItems(bookList, 400);
    List<Book_List_Item_Link__c> records = new List<Book_List_Item_Link__c>();
    for (Integer k = 0; k < 200; k++) {
      records.add(link(bookList, items[2 * k], items[2 * k + 1]));
    }
    records[199] = link(bookList, items[1], items[0]);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertError(results[i], PAIR_REPEATED, 'Item_B__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(199, countIn(bookList), 'Deben guardarse 199');
  }
}
