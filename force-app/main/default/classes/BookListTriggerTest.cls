@IsTest
private class BookListTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una lista con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Book_List__c insertOne(String name) {
    Book_List__c record = new Book_List__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Book_List__c>{ new Book_List__c(Name = name) },
      false
    )[0];
  }

  private static void assertNameError(
    Database.SaveResult result,
    String expectedMessage
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba rechazo del registro');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'El código debe ser FIELD_CUSTOM_VALIDATION_EXCEPTION'
    );
    Assert.areEqual(
      expectedMessage,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Name'),
      'El error debe estar en el campo Name'
    );
  }

  private static void assertDuplicateError(Database.SaveResult result) {
    assertNameError(result, DUPLICATE_MESSAGE);
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static List<Book_List__c> buildDistinct(Integer count) {
    List<Book_List__c> records = new List<Book_List__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Book_List__c(Name = 'Lista ' + String.valueOf(i).leftPad(3, '0'))
      );
    }
    return records;
  }

  @IsTest
  static void nameIsTrimmed() {
    Test.startTest();
    Book_List__c record = insertOne('  Lecturas de invierno  ');
    Test.stopTest();

    Assert.areEqual(
      'Lecturas de invierno',
      [SELECT Name FROM Book_List__c WHERE Id = :record.Id].Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void blankNameIsRejected() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Book_List__c>{
        new Book_List__c(Name = null),
        new Book_List__c(Name = ''),
        new Book_List__c(Name = '   ')
      },
      false
    );
    Test.stopTest();

    Assert.areEqual(3, results.size(), 'Deben volver tres resultados');
    for (Database.SaveResult result : results) {
      assertNameError(result, REQUIRED_MESSAGE);
    }
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List__c],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void duplicateNameIsRejected() {
    insertOne('Orden de lectura');

    Test.startTest();
    Database.SaveResult result = tryInsert('Orden de lectura');
    Test.stopTest();

    assertDuplicateError(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List__c],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void duplicateIgnoresCaseAndAccents() {
    insertOne('Lista de deseos');

    Test.startTest();
    Database.SaveResult result = tryInsert('LISTA DE DÉSEOS');
    Test.stopTest();

    assertDuplicateError(result);
  }

  @IsTest
  static void cedillaEqualsC() {
    insertOne('Caza');

    Test.startTest();
    Database.SaveResult result = tryInsert('Çaza');
    Test.stopTest();

    assertDuplicateError(result);
  }

  @IsTest
  static void enyeIsNotN() {
    insertOne('Año');

    Test.startTest();
    Database.SaveResult result = tryInsert('Ano');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('Ciencia ficción');

    Test.startTest();
    Database.SaveResult result = tryInsert('Ciencia  ficción');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void renameToExistingNameIsRejected() {
    insertOne('Primera');
    Book_List__c second = insertOne('Segunda');

    Test.startTest();
    second.Name = 'primera';
    Database.SaveResult result = Database.update(
      new List<Book_List__c>{ second },
      false
    )[0];
    Test.stopTest();

    assertDuplicateError(result);
    Assert.areEqual(
      'Segunda',
      [SELECT Name FROM Book_List__c WHERE Id = :second.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void updateKeepingOwnNameSucceeds() {
    Book_List__c record = insertOne('Primera');

    Test.startTest();
    record.Version__c = 'v2';
    Database.SaveResult result = Database.update(
      new List<Book_List__c>{ record },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(
      'v2',
      [SELECT Version__c FROM Book_List__c WHERE Id = :record.Id].Version__c,
      'La versión debe haberse guardado'
    );
  }

  @IsTest
  static void sameNameAsCollectionIsAllowed() {
    insert new Collection__c(Name = 'Clásicos');

    Test.startTest();
    Database.SaveResult result = tryInsert('Clásicos');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void descriptionAndVersionAreStored() {
    Test.startTest();
    Book_List__c record = new Book_List__c(
      Name = 'Con detalles',
      Description__c = '¿Qué es una novela?',
      Version__c = '2026-12'
    );
    insert record;
    Test.stopTest();

    Book_List__c stored = [
      SELECT Description__c, Version__c
      FROM Book_List__c
      WHERE Id = :record.Id
    ];
    Assert.areEqual(
      '¿Qué es una novela?',
      stored.Description__c,
      'La descripción debe guardarse'
    );
    Assert.areEqual('2026-12', stored.Version__c, 'La versión debe guardarse');
  }

  @IsTest
  static void versionLongerThan20IsRejected() {
    Test.startTest();
    Database.SaveResult result = Database.insert(
      new List<Book_List__c>{
        new Book_List__c(Name = 'Versión larga', Version__c = 'x'.repeat(21))
      },
      false
    )[0];
    Test.stopTest();

    Assert.isFalse(
      result.isSuccess(),
      'Una versión de 21 caracteres no debe guardarse'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List__c],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void bulkDistinctNamesSave() {
    List<Book_List__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Book_List__c],
      'Deben guardarse las 200'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateOnly() {
    List<Book_List__c> records = buildDistinct(200);
    records[199].Name = records[0].Name.toUpperCase();

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 199) {
        assertDuplicateError(results[i]);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Book_List__c],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book_List__c WHERE Name = 'Lista 000'],
      'El índice 0 debe haberse guardado'
    );
  }

  @IsTest
  static void deletingListDeletesEverythingInside() {
    TestDataFactory.insertDefaultAuthor();
    Book_List__c bookList = insertOne('Lista completa');
    List<Book__c> books = new List<Book__c>{
      new Book__c(Name = 'B1', Skip_Author_Guard__c = true),
      new Book__c(Name = 'B2', Skip_Author_Guard__c = true),
      new Book__c(Name = 'B3', Skip_Author_Guard__c = true)
    };
    insert books;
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
      items.add(
        new Book_List_Item__c(
          Book_List__c = bookList.Id,
          Book__c = books[i].Id,
          Position__c = i + 1,
          Phase__c = phases[Math.mod(i, 2)].Id,
          Lane__c = lanes[Math.mod(i, 2)].Id
        )
      );
    }
    insert items;
    List<Book_List_Thread__c> threads = new List<Book_List_Thread__c>{
      new Book_List_Thread__c(Name = 'H1', Book_List__c = bookList.Id),
      new Book_List_Thread__c(Name = 'H2', Book_List__c = bookList.Id)
    };
    insert threads;
    insert new List<Book_List_Thread_Item__c>{
      new Book_List_Thread_Item__c(
        Thread__c = threads[0].Id,
        Item__c = items[0].Id,
        Order__c = 1
      ),
      new Book_List_Thread_Item__c(
        Thread__c = threads[0].Id,
        Item__c = items[1].Id,
        Order__c = 2
      ),
      new Book_List_Thread_Item__c(
        Thread__c = threads[1].Id,
        Item__c = items[2].Id,
        Order__c = 1
      )
    };
    insert new List<Book_List_Item_Link__c>{
      new Book_List_Item_Link__c(
        Book_List__c = bookList.Id,
        Item_A__c = items[0].Id,
        Item_B__c = items[1].Id
      ),
      new Book_List_Item_Link__c(
        Book_List__c = bookList.Id,
        Item_A__c = items[1].Id,
        Item_B__c = items[2].Id
      )
    };

    Test.startTest();
    Database.DeleteResult result = Database.delete(bookList.Id, false);
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba borrar: ' + result.getErrors()
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List_Phase__c WHERE Id IN :phases LIMIT 100],
      'No deben quedar fases'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List_Lane__c WHERE Id IN :lanes LIMIT 100],
      'No deben quedar carriles'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List_Item__c WHERE Id IN :items LIMIT 100],
      'No deben quedar libros de la lista'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_List_Thread__c WHERE Id IN :threads LIMIT 100],
      'No deben quedar hilos'
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Thread_Item__c
        WHERE Thread__c IN :threads
        LIMIT 100
      ],
      'No deben quedar libros de hilo'
    );
    Assert.areEqual(
      0,
      [
        SELECT COUNT()
        FROM Book_List_Item_Link__c
        WHERE Item_A__c IN :items OR Book_List__c = :bookList.Id
        LIMIT 100
      ],
      'No deben quedar diálogos'
    );
    Assert.areEqual(
      3,
      [SELECT COUNT() FROM Book__c WHERE Id IN :books LIMIT 100],
      'Los tres libros deben seguir existiendo'
    );
  }
}
