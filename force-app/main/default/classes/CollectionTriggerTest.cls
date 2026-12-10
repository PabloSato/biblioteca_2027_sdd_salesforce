@IsTest
private class CollectionTriggerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una colección con ese nombre.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static Collection__c insertOne(String name) {
    Collection__c record = new Collection__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Collection__c>{ new Collection__c(Name = name) },
      false
    )[0];
  }

  private static void assertDuplicateError(Database.SaveResult result) {
    Assert.isFalse(
      result.isSuccess(),
      'Se esperaba rechazo por nombre duplicado'
    );
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      DUPLICATE_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Name'),
      'El error debe estar en el campo Name'
    );
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static void assertRequiredError(Database.SaveResult result) {
    Assert.isFalse(result.isSuccess(), 'Sin nombre no debe guardarse');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      REQUIRED_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains('Name'),
      'El error debe estar en el campo Name'
    );
  }

  @IsTest
  static void insertWithoutNameFails() {
    Test.startTest();
    Database.SaveResult nullName = tryInsert(null);
    Database.SaveResult blankName = tryInsert('   ');
    Test.stopTest();

    assertRequiredError(nullName);
    assertRequiredError(blankName);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Collection__c],
      'No debe haberse guardado ningún registro'
    );
  }

  @IsTest
  static void renameToBlankFails() {
    Collection__c record = insertOne('Clásicos del Pensamiento');

    Test.startTest();
    record.Name = '  ';
    Database.SaveResult result = Database.update(
      new List<Collection__c>{ record },
      false
    )[0];
    Test.stopTest();

    assertRequiredError(result);
    Assert.areEqual(
      'Clásicos del Pensamiento',
      [SELECT Name FROM Collection__c WHERE Id = :record.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void nameIsStoredTrimmed() {
    Test.startTest();
    Collection__c record = insertOne('  Clásicos del Pensamiento  ');
    Test.stopTest();

    Collection__c stored = [
      SELECT Name
      FROM Collection__c
      WHERE Id = :record.Id
    ];
    Assert.areEqual(
      'Clásicos del Pensamiento',
      stored.Name,
      'El nombre debe guardarse recortado'
    );
  }

  @IsTest
  static void caseAccentAndOuterSpaceVariantsAreDuplicates() {
    insertOne('Clásicos del Pensamiento');

    Test.startTest();
    Database.SaveResult lower = tryInsert('clasicos del pensamiento');
    Database.SaveResult upper = tryInsert('CLÁSICOS DEL PENSAMIENTO');
    Database.SaveResult spaced = tryInsert(' Clásicos del Pensamiento ');
    Test.stopTest();

    assertDuplicateError(lower);
    assertDuplicateError(upper);
    assertDuplicateError(spaced);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void innerSpacesCount() {
    insertOne('Clásicos del Pensamiento');

    Test.startTest();
    Database.SaveResult result = tryInsert('Clásicos  del Pensamiento');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void enyeIsNotFoldedButCedillaAndUmlautAre() {
    insertOne('España');
    insertOne('Façade');
    insertOne('Über');

    Test.startTest();
    Database.SaveResult espana = tryInsert('Espana');
    Database.SaveResult facade = tryInsert('Facade');
    Database.SaveResult uber = tryInsert('uber');
    Test.stopTest();

    assertSuccess(espana);
    assertDuplicateError(facade);
    assertDuplicateError(uber);
  }

  @IsTest
  static void likeMetacharactersAreLiteral() {
    insertOne('100% Cómic');

    Test.startTest();
    Database.SaveResult underscore = tryInsert('100_ Comic');
    Database.SaveResult percent = tryInsert('100% comic');
    Test.stopTest();

    assertSuccess(underscore);
    assertDuplicateError(percent);
  }

  @IsTest
  static void renameToExistingNameFails() {
    insertOne('Clásicos del Pensamiento');
    Collection__c other = insertOne('Otra Colección');

    Test.startTest();
    other.Name = 'CLASICOS DEL PENSAMIENTO';
    Database.SaveResult result = Database.update(
      new List<Collection__c>{ other },
      false
    )[0];
    Test.stopTest();

    assertDuplicateError(result);
    Assert.areEqual(
      'Otra Colección',
      [SELECT Name FROM Collection__c WHERE Id = :other.Id].Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void renameToOwnNameWithOtherCasingSucceeds() {
    Collection__c record = insertOne('Clásicos del Pensamiento');

    Test.startTest();
    record.Name = 'CLÁSICOS DEL PENSAMIENTO';
    Database.SaveResult result = Database.update(
      new List<Collection__c>{ record },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Assert.areEqual(
      'CLÁSICOS DEL PENSAMIENTO',
      [SELECT Name FROM Collection__c WHERE Id = :record.Id].Name,
      'Debe guardarse el nuevo nombre tal cual'
    );
  }

  @IsTest
  static void updateWithoutNameChangeSucceeds() {
    Collection__c record = insertOne('Clásicos del Pensamiento');

    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Collection__c>{ record },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void swapNamesInOneUpdateSucceeds() {
    Collection__c first = insertOne('X');
    Collection__c second = insertOne('Y');

    Test.startTest();
    first.Name = 'Y';
    second.Name = 'X';
    List<Database.SaveResult> results = Database.update(
      new List<Collection__c>{ first, second },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(
      'Y',
      [SELECT Name FROM Collection__c WHERE Id = :first.Id].Name,
      'A debe llamarse Y'
    );
    Assert.areEqual(
      'X',
      [SELECT Name FROM Collection__c WHERE Id = :second.Id].Name,
      'B debe llamarse X'
    );
  }

  private static List<Collection__c> buildDistinct(Integer count) {
    List<Collection__c> records = new List<Collection__c>();
    for (Integer i = 0; i < count; i++) {
      records.add(
        new Collection__c(
          Name = 'Colección ' + String.valueOf(i).leftPad(3, '0')
        )
      );
    }
    return records;
  }

  @IsTest
  static void bulkInsertOfDistinctNamesSucceeds() {
    List<Collection__c> records = buildDistinct(200);

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Collection__c],
      'Deben guardarse los 200'
    );
  }

  @IsTest
  static void bulkInsertRejectsLaterDuplicateOnly() {
    List<Collection__c> records = buildDistinct(200);
    records[150].Name = ' COLECCION 010 ';

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (i == 150) {
        assertDuplicateError(results[i]);
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Collection__c],
      'Deben guardarse 199'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c WHERE Name = 'Colección 010'],
      'El índice 10 debe haberse guardado'
    );
  }
}
