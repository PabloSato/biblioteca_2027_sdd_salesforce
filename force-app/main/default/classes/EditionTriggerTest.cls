@IsTest
private class EditionTriggerTest {
  private static final String NAME_REQUIRED_MESSAGE = 'El nombre es obligatorio.';
  private static final String ISBN_FORMAT_MESSAGE = 'El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.';
  private static final String ISBN_DUPLICATE_MESSAGE = 'Ya existe una edición con ese ISBN.';
  private static final String PAGES_MESSAGE = 'Las páginas deben ser un número entero mayor que 0.';
  private static final String NUMBER_REQUIRES_COLLECTION_MESSAGE = 'El nº en la colección solo se puede indicar si la edición pertenece a una colección.';
  private static final String NUMBER_POSITIVE_MESSAGE = 'El nº en la colección debe ser un número entero mayor que 0.';
  private static final String ISBN_A = '9788497592208';
  private static final String ISBN_B = '9788437604947';

  private static Edition__c buildEdition(String name, String isbn) {
    return new Edition__c(
      Name = name,
      ISBN__c = isbn,
      Pages__c = 300,
      Edition_Type__c = 'Pocket'
    );
  }

  private static Collection__c insertCollection(String name) {
    Collection__c collection = new Collection__c(Name = name);
    insert collection;
    return collection;
  }

  private static Database.SaveResult tryInsert(Edition__c edition) {
    return Database.insert(new List<Edition__c>{ edition }, false)[0];
  }

  private static void assertSuccess(Database.SaveResult result) {
    Assert.isTrue(
      result.isSuccess(),
      'Se esperaba guardar correctamente: ' + result.getErrors()
    );
  }

  private static void assertRejected(
    Database.SaveResult result,
    StatusCode expectedCode,
    String field,
    String message
  ) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba rechazo en ' + field);
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error: ' + result.getErrors()
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      expectedCode,
      error.getStatusCode(),
      'StatusCode inesperado: ' + error.getMessage()
    );
    Assert.isTrue(
      new Set<String>(error.getFields()).contains(field),
      'El error debe estar en el campo ' + field
    );
    if (message != null) {
      Assert.areEqual(message, error.getMessage(), 'Mensaje inesperado');
    }
  }

  private static void assertValidationError(
    Database.SaveResult result,
    String field,
    String message
  ) {
    assertRejected(
      result,
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      field,
      message
    );
  }

  @IsTest
  static void nameIsTrimmed() {
    Test.startTest();
    Database.SaveResult result = tryInsert(
      buildEdition('  Cien años de soledad  ', null)
    );
    Test.stopTest();

    assertSuccess(result);
    Edition__c stored = [
      SELECT Name
      FROM Edition__c
      WHERE Id = :result.getId()
    ];
    Assert.areEqual(
      'Cien años de soledad',
      stored.Name,
      'El nombre debe guardarse sin espacios laterales'
    );
  }

  @IsTest
  static void blankNameIsRejected() {
    Test.startTest();
    Database.SaveResult result = tryInsert(buildEdition('   ', null));
    Test.stopTest();

    assertValidationError(result, 'Name', NAME_REQUIRED_MESSAGE);
  }

  @IsTest
  static void sameNameIsAllowed() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('Cien años de soledad', null),
        buildEdition('Cien años de soledad', null)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Edition__c WHERE Name = 'Cien años de soledad'],
      'Deben existir las dos ediciones'
    );
  }

  @IsTest
  static void validIsbnsSave() {
    List<String> isbns = new List<String>{
      '8437604947',
      '843760494X',
      '9788437604947'
    };
    List<Edition__c> editions = new List<Edition__c>();
    for (String isbn : isbns) {
      editions.add(buildEdition('Edición ' + isbn, isbn));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    Set<String> stored = new Set<String>();
    for (Edition__c e : [
      SELECT ISBN__c
      FROM Edition__c
      WHERE ISBN__c IN :isbns
    ]) {
      stored.add(e.ISBN__c);
    }
    for (Integer i = 0; i < results.size(); i++) {
      assertSuccess(results[i]);
      Assert.isTrue(
        stored.contains(isbns[i]),
        'El ISBN debe guardarse tal cual: ' + isbns[i]
      );
    }
  }

  @IsTest
  static void malformedIsbnIsRejected() {
    List<String> malformed = new List<String>{
      '843760494x',
      '84-376-0494-7',
      '97884376049',
      '978843760494 ',
      '84376049X7'
    };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (String isbn : malformed) {
      results.add(tryInsert(buildEdition('Mal formado', isbn)));
    }
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      assertValidationError(results[i], 'ISBN__c', ISBN_FORMAT_MESSAGE);
    }
  }

  @IsTest
  static void editionsWithoutIsbnAreAllowed() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('Sin ISBN uno', null),
        buildEdition('Sin ISBN dos', null)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertSuccess(results[1]);
  }

  @IsTest
  static void duplicateIsbnIsRejected() {
    insert buildEdition('E1', ISBN_A);

    Test.startTest();
    Database.SaveResult result = tryInsert(buildEdition('E2', ISBN_A));
    Test.stopTest();

    assertValidationError(result, 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
  }

  @IsTest
  static void changingIsbnToTakenOneIsRejected() {
    Edition__c first = buildEdition('E1', ISBN_A);
    Edition__c second = buildEdition('E2', ISBN_B);
    insert new List<Edition__c>{ first, second };

    second.ISBN__c = ISBN_A;
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Edition__c>{ second },
      false
    )[0];
    Test.stopTest();

    assertValidationError(result, 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
    Assert.areEqual(
      ISBN_B,
      [SELECT ISBN__c FROM Edition__c WHERE Id = :second.Id].ISBN__c,
      'E2 debe conservar su ISBN'
    );
  }

  @IsTest
  static void editingOtherFieldsSaves() {
    Edition__c edition = buildEdition('E1', ISBN_A);
    insert edition;

    edition.Pages__c = 450;
    Test.startTest();
    Database.SaveResult result = Database.update(
      new List<Edition__c>{ edition },
      false
    )[0];
    Test.stopTest();

    assertSuccess(result);
    Edition__c stored = [
      SELECT Pages__c, ISBN__c
      FROM Edition__c
      WHERE Id = :edition.Id
    ];
    Assert.areEqual(450, stored.Pages__c, 'Las páginas deben actualizarse');
    Assert.areEqual(ISBN_A, stored.ISBN__c, 'El ISBN no debe cambiar');
  }

  @IsTest
  static void malformedDuplicateIsbnShowsOnlyFormatError() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Edition__c>{
        buildEdition('M1', '843760494x'),
        buildEdition('M2', '843760494x')
      },
      false
    );
    Test.stopTest();

    assertValidationError(results[0], 'ISBN__c', ISBN_FORMAT_MESSAGE);
    assertValidationError(results[1], 'ISBN__c', ISBN_FORMAT_MESSAGE);
  }

  @IsTest
  static void pagesMustBePositiveInteger() {
    List<Decimal> invalid = new List<Decimal>{ 0, -5, 2.5 };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (Decimal pages : invalid) {
      Edition__c edition = buildEdition('Páginas', null);
      edition.Pages__c = pages;
      results.add(tryInsert(edition));
    }
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertValidationError(result, 'Pages__c', PAGES_MESSAGE);
    }
  }

  @IsTest
  static void pagesAreRequired() {
    Edition__c edition = buildEdition('Sin páginas', null);
    edition.Pages__c = null;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertRejected(result, StatusCode.REQUIRED_FIELD_MISSING, 'Pages__c', null);
  }

  @IsTest
  static void editionTypeIsRequired() {
    Edition__c edition = buildEdition('Sin tipo', null);
    edition.Edition_Type__c = null;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertRejected(
      result,
      StatusCode.REQUIRED_FIELD_MISSING,
      'Edition_Type__c',
      null
    );
  }

  @IsTest
  static void languagesDefaultToSpanish() {
    Edition__c edition = buildEdition('Idiomas', null);

    Test.startTest();
    insert edition;
    Test.stopTest();

    Assert.areEqual(
      'Spanish',
      [SELECT Languages__c FROM Edition__c WHERE Id = :edition.Id].Languages__c,
      'Idiomas debe valer Spanish por defecto'
    );
  }

  @IsTest
  static void collectionNumberWithoutCollectionIsRejected() {
    Edition__c edition = buildEdition('Sin colección', null);
    edition.Collection_Number__c = 3;

    Test.startTest();
    Database.SaveResult result = tryInsert(edition);
    Test.stopTest();

    assertValidationError(
      result,
      'Collection_Number__c',
      NUMBER_REQUIRES_COLLECTION_MESSAGE
    );
  }

  @IsTest
  static void collectionNumberMustBePositiveInteger() {
    Collection__c collection = insertCollection('Austral');
    List<Decimal> invalid = new List<Decimal>{ 0, -1, 1.5 };

    Test.startTest();
    List<Database.SaveResult> results = new List<Database.SaveResult>();
    for (Decimal value : invalid) {
      Edition__c edition = buildEdition('Con colección', null);
      edition.Collection__c = collection.Id;
      edition.Collection_Number__c = value;
      results.add(tryInsert(edition));
    }
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertValidationError(
        result,
        'Collection_Number__c',
        NUMBER_POSITIVE_MESSAGE
      );
    }
  }

  @IsTest
  static void collectionNumberIsOptionalAndNotUnique() {
    Collection__c collection = insertCollection('Austral');
    List<Decimal> numbers = new List<Decimal>{ null, 1, 2, 7, 2 };
    List<Edition__c> editions = new List<Edition__c>();
    for (Decimal value : numbers) {
      Edition__c edition = buildEdition('Número ' + value, null);
      edition.Collection__c = collection.Id;
      edition.Collection_Number__c = value;
      editions.add(edition);
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      5,
      [SELECT COUNT() FROM Edition__c WHERE Collection__c = :collection.Id],
      'Deben guardarse las cinco ediciones'
    );
  }

  private static String bulkIsbn(Integer index) {
    return '978' + String.valueOf(1000000 + index);
  }

  @IsTest
  static void bulkDistinctIsbnsSave() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      editions.add(buildEdition('Bulk ' + i, bulkIsbn(i)));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    for (Database.SaveResult result : results) {
      assertSuccess(result);
    }
    Assert.areEqual(
      200,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben guardarse las 200 ediciones'
    );
  }

  @IsTest
  static void bulkRejectsLaterDuplicateIsbnOnly() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      String isbn = i == 199 ? bulkIsbn(0) : bulkIsbn(i);
      editions.add(buildEdition('Bulk ' + i, isbn));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(editions, false);
    Test.stopTest();

    assertSuccess(results[0]);
    for (Integer i = 1; i < 199; i++) {
      Assert.isTrue(results[i].isSuccess(), 'Debe guardarse el índice ' + i);
    }
    assertValidationError(results[199], 'ISBN__c', ISBN_DUPLICATE_MESSAGE);
    Assert.areEqual(
      199,
      [SELECT COUNT() FROM Edition__c WHERE Name LIKE 'Bulk %'],
      'Deben guardarse 199 ediciones'
    );
  }
}
