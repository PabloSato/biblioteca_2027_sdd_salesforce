@IsTest
private with sharing class BookListPhaseTriggerTest {
  private static final String NAME_DUPLICATE = 'Ya existe una fase con ese nombre en esta lista.';
  private static final String NAME_REQUIRED = 'El nombre es obligatorio.';
  private static final String ORDER_INVALID = 'El orden debe ser un número entero mayor que 0.';
  private static final String ORDER_DUPLICATE = 'Ya existe una fase con ese orden en esta lista.';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static Book_List_Phase__c phase(
    Book_List__c bookList,
    String name,
    Decimal order
  ) {
    return new Book_List_Phase__c(
      Name = name,
      Book_List__c = bookList.Id,
      Order__c = order
    );
  }

  private static Book_List_Phase__c savedPhase(
    Book_List__c bookList,
    String name,
    Decimal order
  ) {
    Book_List_Phase__c record = phase(bookList, name, order);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(Book_List_Phase__c record) {
    return Database.insert(new List<Book_List_Phase__c>{ record }, false)[0];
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

  private static Book_List_Phase__c reload(Id phaseId) {
    return [
      SELECT
        Name,
        Book_List__c,
        Order__c,
        Description__c,
        Unique_Key__c,
        Order_Key__c
      FROM Book_List_Phase__c
      WHERE Id = :phaseId
      LIMIT 1
    ];
  }

  private static Integer countIn(Book_List__c bookList) {
    return [
      SELECT COUNT()
      FROM Book_List_Phase__c
      WHERE Book_List__c = :bookList.Id
      LIMIT 1000
    ];
  }

  // Name

  @IsTest
  static void nameIsTrimmed() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Phase__c record = savedPhase(bookList, ' Iniciación ', 1);
    Test.stopTest();

    Assert.areEqual(
      'Iniciación',
      reload(record.Id).Name,
      'El nombre debe guardarse sin espacios laterales'
    );
  }

  @IsTest
  static void blankNameIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult nullName = tryInsert(phase(bookList, null, 1));
    Database.SaveResult emptyName = tryInsert(phase(bookList, '', 2));
    Database.SaveResult blankName = tryInsert(phase(bookList, '   ', 3));
    Test.stopTest();

    assertError(nullName, NAME_REQUIRED, 'Name');
    assertError(emptyName, NAME_REQUIRED, 'Name');
    assertError(blankName, NAME_REQUIRED, 'Name');
  }

  @IsTest
  static void duplicateNameInListIsRejected() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Iniciación', 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'INICIACIÓN', 2));
    Test.stopTest();

    assertError(result, NAME_DUPLICATE, 'Name');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir la primera fase');
  }

  @IsTest
  static void accentsCount() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Iniciación', 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Iniciacion', 2));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir las dos fases');
  }

  @IsTest
  static void innerSpacesCount() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Fase uno', 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Fase  uno', 2));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(2, countIn(bookList), 'Deben coexistir las dos fases');
  }

  @IsTest
  static void sameNameInOtherListIsAllowed() {
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(phase(first, 'Iniciación', 1));
    Database.SaveResult resultTwo = tryInsert(phase(second, 'Iniciación', 1));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void renameToExistingNameIsRejected() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Uno', 1);
    Book_List_Phase__c second = savedPhase(bookList, 'Dos', 2);

    Test.startTest();
    Book_List_Phase__c change = new Book_List_Phase__c(
      Id = second.Id,
      Name = 'uno'
    );
    Database.SaveResult result = Database.update(
      new List<Book_List_Phase__c>{ change },
      false
    )[0];
    Test.stopTest();

    assertError(result, NAME_DUPLICATE, 'Name');
    Assert.areEqual('Dos', reload(second.Id).Name, 'El nombre no debe cambiar');
  }

  @IsTest
  static void uniqueKeyIsListPipeLowerName() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Phase__c record = savedPhase(bookList, ' Gran Final ', 1);
    Test.stopTest();

    String expected = String.valueOf(bookList.Id) + '|gran final';
    Assert.areEqual(
      18,
      String.valueOf(bookList.Id).length(),
      'Id de 18 caracteres'
    );
    Assert.areEqual(
      expected,
      reload(record.Id).Unique_Key__c,
      'Unique_Key__c debe ser Id de lista | nombre en minúsculas'
    );
  }

  // Order

  @IsTest
  static void zeroOrderIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Cero', 0));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void negativeOrderIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Negativo', -2));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void decimalOrderIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Decimal', 3.5));
    Test.stopTest();

    assertError(result, ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void wholeDecimalOrderIsValid() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Tres', 3.0));
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(
      String.valueOf(bookList.Id) + '|3',
      reload(result.getId()).Order_Key__c,
      'Order_Key__c debe ser Id de lista | 3'
    );
  }

  @IsTest
  static void duplicateOrderInListIsRejected() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Uno', 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Otra', 1));
    Test.stopTest();

    assertError(result, ORDER_DUPLICATE, 'Order__c');
    Assert.areEqual(1, countIn(bookList), 'Solo debe existir la primera fase');
  }

  @IsTest
  static void sameOrderInOtherListIsAllowed() {
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');

    Test.startTest();
    Database.SaveResult resultOne = tryInsert(phase(first, 'Uno', 1));
    Database.SaveResult resultTwo = tryInsert(phase(second, 'Uno', 1));
    Test.stopTest();

    assertSaved(resultOne);
    assertSaved(resultTwo);
  }

  @IsTest
  static void changeOrderToExistingIsRejected() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Uno', 1);
    Book_List_Phase__c second = savedPhase(bookList, 'Dos', 2);

    Test.startTest();
    Book_List_Phase__c change = new Book_List_Phase__c(
      Id = second.Id,
      Order__c = 1
    );
    Database.SaveResult result = Database.update(
      new List<Book_List_Phase__c>{ change },
      false
    )[0];
    Test.stopTest();

    assertError(result, ORDER_DUPLICATE, 'Order__c');
    Assert.areEqual(2, reload(second.Id).Order__c, 'El orden no debe cambiar');
  }

  @IsTest
  static void changeOrderToFreeValueSucceeds() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = savedPhase(bookList, 'Uno', 1);

    Test.startTest();
    Book_List_Phase__c change = new Book_List_Phase__c(
      Id = record.Id,
      Order__c = 10
    );
    Database.SaveResult result = Database.update(
      new List<Book_List_Phase__c>{ change },
      false
    )[0];
    Test.stopTest();

    assertSaved(result);
    Book_List_Phase__c stored = reload(record.Id);
    Assert.areEqual(10, stored.Order__c, 'El orden debe ser 10');
    Assert.isTrue(
      stored.Order_Key__c != null && stored.Order_Key__c.endsWith('|10'),
      'Order_Key__c debe terminar en |10: ' + stored.Order_Key__c
    );
  }

  @IsTest
  static void updateWithoutChangesSucceeds() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = savedPhase(bookList, 'Uno', 1);

    Test.startTest();
    Book_List_Phase__c change = new Book_List_Phase__c(
      Id = record.Id,
      Description__c = 'Nueva descripción'
    );
    Database.SaveResult result = Database.update(
      new List<Book_List_Phase__c>{ change },
      false
    )[0];
    Test.stopTest();

    assertSaved(result);
    Assert.areEqual(
      'Nueva descripción',
      reload(record.Id).Description__c,
      'La descripción debe actualizarse'
    );
  }

  @IsTest
  static void orderKeyIsListPipeInteger() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Book_List_Phase__c record = savedPhase(bookList, 'Siete', 7);
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(bookList.Id) + '|7',
      reload(record.Id).Order_Key__c,
      'Order_Key__c debe ser Id de lista | 7'
    );
  }

  @IsTest
  static void missingOrderIsRejected() {
    Book_List__c bookList = newList('L');

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'Sin orden', null));
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Sin orden no debe guardarse');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  @IsTest
  static void invalidOrderAndDuplicateNameShowTogether() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Uno', 1);

    Test.startTest();
    Database.SaveResult result = tryInsert(phase(bookList, 'uno', 0));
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
      NAME_DUPLICATE,
      messageByField.get('Name'),
      'Mensaje de nombre repetido en Name'
    );
    Assert.areEqual(
      ORDER_INVALID,
      messageByField.get('Order__c'),
      'Mensaje de orden inválido en Order__c'
    );
  }

  // Keys, list, bulk

  @IsTest
  static void manualKeysAreOverwritten() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = phase(bookList, 'Clave', 4);
    record.Unique_Key__c = 'manual';
    record.Order_Key__c = 'manual';

    Test.startTest();
    insert record;
    Test.stopTest();

    String expectedUnique = String.valueOf(bookList.Id) + '|clave';
    String expectedOrder = String.valueOf(bookList.Id) + '|4';
    Book_List_Phase__c stored = reload(record.Id);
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

    update new Book_List_Phase__c(
      Id = record.Id,
      Unique_Key__c = 'otro',
      Order_Key__c = 'otro'
    );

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
  static void listCannotBeChanged() {
    Book_List__c first = newList('L1');
    Book_List__c second = newList('L2');
    Book_List_Phase__c record = savedPhase(first, 'Uno', 1);

    Boolean saved = false;
    Test.startTest();
    try {
      Book_List_Phase__c change = new Book_List_Phase__c(
        Id = record.Id,
        Book_List__c = second.Id
      );
      saved = Database.update(new List<Book_List_Phase__c>{ change }, false)[0]
        .isSuccess();
    } catch (SObjectException e) {
      saved = false;
    }
    Test.stopTest();

    Assert.isFalse(saved, 'La lista no debe poder cambiarse');
    Assert.areEqual(
      first.Id,
      reload(record.Id).Book_List__c,
      'La fase sigue en la lista original'
    );
  }

  @IsTest
  static void deletingListDeletesPhases() {
    Book_List__c bookList = newList('L');
    savedPhase(bookList, 'Uno', 1);
    savedPhase(bookList, 'Dos', 2);

    Test.startTest();
    delete bookList;
    Test.stopTest();

    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Phase__c
        WHERE Name IN ('Uno', 'Dos')
        LIMIT 1000
      ],
      'Las fases deben borrarse con la lista'
    );
  }

  @IsTest
  static void bulkDistinctSave() {
    Book_List__c bookList = newList('L');
    List<Book_List_Phase__c> records = new List<Book_List_Phase__c>();
    for (Integer i = 1; i <= 200; i++) {
      records.add(phase(bookList, 'Fase ' + i, i));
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
    Book_List__c bookList = newList('L');
    List<Book_List_Phase__c> records = new List<Book_List_Phase__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(phase(bookList, 'Fase ' + i, i + 1));
    }
    records[198].Name = 'FASE 0';
    records[198].Order__c = 1000;
    records[199].Order__c = 1;

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 198) {
        assertError(results[i], NAME_DUPLICATE, 'Name');
      } else if (i == 199) {
        assertError(results[i], ORDER_DUPLICATE, 'Order__c');
      } else {
        assertSaved(results[i]);
      }
    }
    Assert.areEqual(198, countIn(bookList), 'Deben guardarse 198');
  }

  @IsTest
  static void bulkInvalidOrdersAreNotDuplicates() {
    Book_List__c bookList = newList('L');
    List<Book_List_Phase__c> records = new List<Book_List_Phase__c>{
      phase(bookList, 'Cero A', 0),
      phase(bookList, 'Cero B', 0)
    };

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    assertError(results[0], ORDER_INVALID, 'Order__c');
    assertError(results[1], ORDER_INVALID, 'Order__c');
    Assert.areEqual(0, countIn(bookList), 'No debe guardarse nada');
  }

  // Delete blocks

  private static final String DELETE_BLOCKED = 'No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra fase antes de borrarla.';

  private static Book_List_Item__c itemIn(
    Book_List__c bookList,
    Book_List_Phase__c phase,
    Book__c book,
    Decimal position
  ) {
    return new Book_List_Item__c(
      Book_List__c = bookList.Id,
      Book__c = book.Id,
      Position__c = position,
      Phase__c = phase.Id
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
  static void deletingPhaseWithBooksIsBlocked() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = savedPhase(bookList, 'Uno', 1);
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
      [SELECT COUNT() FROM Book_List_Phase__c WHERE Id = :record.Id LIMIT 1],
      'La fase debe seguir existiendo'
    );
    Assert.areEqual(
      record.Id,
      [SELECT Phase__c FROM Book_List_Item__c WHERE Id = :listItem.Id LIMIT 1]
      .Phase__c,
      'El libro sigue en la fase'
    );
  }

  @IsTest
  static void deletingPhaseWithoutBooksSucceeds() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = savedPhase(bookList, 'Uno', 1);

    Test.startTest();
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(0, countIn(bookList), 'La fase debe borrarse');
  }

  @IsTest
  static void deletingPhaseAfterMovingBooksSucceeds() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    Book_List_Phase__c record = savedPhase(bookList, 'Uno', 1);
    Book_List_Phase__c other = savedPhase(bookList, 'Dos', 2);
    Book__c book = new Book__c(Name = 'B', Skip_Author_Guard__c = true);
    insert book;
    Book_List_Item__c listItem = itemIn(bookList, record, book, 1);
    insert listItem;

    Test.startTest();
    update new Book_List_Item__c(Id = listItem.Id, Phase__c = other.Id);
    Database.DeleteResult result = Database.delete(record.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      other.Id,
      [SELECT Phase__c FROM Book_List_Item__c WHERE Id = :listItem.Id LIMIT 1]
      .Phase__c,
      'El libro debe estar en la otra fase'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyPhasesWithBooks() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = newList('L');
    List<Book_List_Phase__c> phases = new List<Book_List_Phase__c>();
    for (Integer i = 0; i < 200; i++) {
      phases.add(phase(bookList, 'Fase ' + i, i + 1));
    }
    insert phases;
    List<Book__c> books = new List<Book__c>();
    for (Integer i = 0; i < 100; i++) {
      books.add(new Book__c(Name = 'Libro ' + i, Skip_Author_Guard__c = true));
    }
    insert books;
    List<Book_List_Item__c> listItems = new List<Book_List_Item__c>();
    for (Integer i = 0; i < 100; i++) {
      listItems.add(itemIn(bookList, phases[i * 2], books[i], i + 1));
    }
    insert listItems;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(phases, false);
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
    Assert.areEqual(100, countIn(bookList), 'Deben quedar 100 fases');
  }
}
