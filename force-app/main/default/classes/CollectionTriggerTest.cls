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

  private static final String DELETE_MESSAGE = 'No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra colección antes de borrarla.';

  private static Edition__c buildEdition(String name, Id collectionId) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Collection__c = collectionId,
      Skip_Copy_Guard__c = true
    );
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(
      result.isSuccess(),
      'Se esperaba rechazo al borrar la colección con ediciones'
    );
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'El código debe ser FIELD_CUSTOM_VALIDATION_EXCEPTION, no DELETE_FAILED'
    );
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser a nivel de registro, sin campo'
    );
    Assert.areEqual(
      DELETE_MESSAGE,
      error.getMessage(),
      'Mensaje de error inesperado'
    );
  }

  @IsTest
  static void deleteCollectionWithEditionIsBlocked() {
    Collection__c collection = insertOne('Austral');
    insert buildEdition('Rayuela', collection.Id);

    Test.startTest();
    Database.DeleteResult result = Database.delete(
      new List<Collection__c>{ collection },
      false
    )[0];
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c WHERE Id = :collection.Id],
      'La colección debe seguir existiendo'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Collection__c = :collection.Id],
      'La edición debe seguir existiendo'
    );
  }

  @IsTest
  static void bulkDeleteBlocksOnlyCollectionsWithEditions() {
    List<Collection__c> collections = buildDistinct(200);
    insert collections;
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < collections.size(); i += 2) {
      editions.add(buildEdition('Edición ' + i, collections[i].Id));
    }
    insert editions;

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(collections, false);
    Test.stopTest();

    for (Integer i = 0; i < results.size(); i++) {
      if (Math.mod(i, 2) == 0) {
        assertDeleteBlocked(results[i]);
      } else {
        Assert.isTrue(
          results[i].isSuccess(),
          'El índice ' + i + ' debe borrarse: ' + results[i].getErrors()
        );
      }
    }
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Collection__c],
      'Deben quedar 100 colecciones'
    );
    Assert.areEqual(
      100,
      [SELECT COUNT() FROM Edition__c WHERE Collection__c != NULL],
      'Las 100 ediciones deben seguir existiendo'
    );
  }
}
