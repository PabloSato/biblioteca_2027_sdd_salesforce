@IsTest
private with sharing class BookTriggerTest {
  private static final String REQUIRED_MESSAGE = 'El título es obligatorio.';

  private static Book__c insertOne(String name) {
    Book__c record = new Book__c(Name = name);
    insert record;
    return record;
  }

  private static Database.SaveResult tryInsert(String name) {
    return Database.insert(
      new List<Book__c>{ new Book__c(Name = name) },
      false
    )[0];
  }

  private static void assertError(Database.SaveResult result, String message) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un rechazo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(message, error.getMessage(), 'Mensaje de error inesperado');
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

  private static Book__c reload(Id recordId) {
    return [
      SELECT Id, Name, Reading_Status__c, Is_Comic__c, Tags__c
      FROM Book__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void insertWithoutTitleFails() {
    Test.startTest();
    Database.SaveResult nullTitle = tryInsert(null);
    Database.SaveResult emptyTitle = tryInsert('');
    Database.SaveResult blankTitle = tryInsert('   ');
    Test.stopTest();

    assertError(nullTitle, REQUIRED_MESSAGE);
    assertError(emptyTitle, REQUIRED_MESSAGE);
    assertError(blankTitle, REQUIRED_MESSAGE);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'No debe haberse guardado ningún libro'
    );
  }

  @IsTest
  static void updateToBlankTitleFails() {
    Book__c record = insertOne('El Hobbit');

    Test.startTest();
    record.Name = '   ';
    Database.SaveResult result = Database.update(record, false);
    Test.stopTest();

    assertError(result, REQUIRED_MESSAGE);
    Assert.areEqual(
      'El Hobbit',
      reload(record.Id).Name,
      'El título guardado no debe cambiar'
    );
  }

  @IsTest
  static void titleIsStoredTrimmed() {
    Book__c record = insertOne(' El Hobbit ');
    Assert.areEqual(
      'El Hobbit',
      reload(record.Id).Name,
      'El título debe guardarse sin espacios en los extremos'
    );

    Test.startTest();
    record.Name = ' El Silmarillion ';
    update record;
    Test.stopTest();

    Assert.areEqual(
      'El Silmarillion',
      reload(record.Id).Name,
      'El título actualizado debe guardarse recortado'
    );
  }

  @IsTest
  static void innerSpacesAreKept() {
    Book__c record = insertOne('El  Hobbit');

    Assert.areEqual(
      'El  Hobbit',
      reload(record.Id).Name,
      'Los espacios interiores deben conservarse'
    );
  }

  @IsTest
  static void sameTitleTwiceIsAllowed() {
    Test.startTest();
    Database.SaveResult first = tryInsert('Dune');
    Database.SaveResult second = tryInsert('Dune');
    Database.SaveResult third = tryInsert('dune');
    Test.stopTest();

    assertSuccess(first);
    assertSuccess(second);
    assertSuccess(third);
    Assert.areEqual(
      3,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Los tres libros deben guardarse'
    );
  }

  @IsTest
  static void readingStatusDefaultsToPending() {
    Book__c record = insertOne('Dune');

    Assert.areEqual(
      'Pending',
      reload(record.Id).Reading_Status__c,
      'Sin valor, el estado de lectura debe ser Pending'
    );
  }

  @IsTest
  static void clearingReadingStatusFails() {
    Book__c record = insertOne('Dune');

    Test.startTest();
    record.Reading_Status__c = null;
    Database.SaveResult result = Database.update(record, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Vaciar el estado debe rechazarse');
    Assert.areEqual(
      'Pending',
      reload(record.Id).Reading_Status__c,
      'El estado guardado no debe cambiar'
    );
  }

  @IsTest
  static void isComicDefaultsToFalseAndIsIndependentOfTags() {
    Book__c plain = insertOne('Dune');
    Assert.isFalse(
      reload(plain.Id).Is_Comic__c,
      'Es cómic debe ser false por defecto'
    );

    Book__c tagged = new Book__c(
      Name = 'Maus',
      Tags__c = 'Comic',
      Is_Comic__c = false
    );
    insert tagged;
    Book__c taggedStored = reload(tagged.Id);
    Assert.areEqual('Comic', taggedStored.Tags__c, 'La etiqueta debe quedar');
    Assert.isFalse(taggedStored.Is_Comic__c, 'Es cómic debe seguir en false');

    Book__c flagged = new Book__c(Name = 'Watchmen', Is_Comic__c = true);
    insert flagged;
    Book__c flaggedStored = reload(flagged.Id);
    Assert.isTrue(flaggedStored.Is_Comic__c, 'Es cómic debe seguir en true');
    Assert.isNull(flaggedStored.Tags__c, 'No debe añadirse ninguna etiqueta');
  }

  @IsTest
  static void bulkSameTitleAllSave() {
    List<Book__c> records = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      records.add(new Book__c(Name = 'Libro'));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Book__c LIMIT 1000],
      'Los 200 libros deben guardarse'
    );
  }

  @IsTest
  static void bulkRejectsOnlyBlankTitles() {
    List<Book__c> records = new List<Book__c>();
    for (Integer i = 0; i < 200; i++) {
      String title = Math.mod(i, 2) == 0 ? '  ' : ' Libro ' + i + ' ';
      records.add(new Book__c(Name = title));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(records, false);
    Test.stopTest();

    Integer rejected = 0;
    for (Integer i = 0; i < 200; i++) {
      if (Math.mod(i, 2) == 0) {
        assertError(results[i], REQUIRED_MESSAGE);
        rejected++;
      } else {
        assertSuccess(results[i]);
      }
    }
    Assert.areEqual(100, rejected, 'Deben rechazarse 100 libros');
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Book__c WHERE Name LIKE 'Libro %' LIMIT 1000],
      'Los 100 libros válidos deben guardarse recortados'
    );
  }
}
