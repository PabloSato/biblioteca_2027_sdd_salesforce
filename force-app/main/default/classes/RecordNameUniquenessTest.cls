@IsTest
private class RecordNameUniquenessTest {
  private static final String MESSAGE = 'Mensaje de prueba duplicado';

  private static Boolean hasNameError(SObject record, String expectedMessage) {
    for (Database.Error error : record.getErrors()) {
      if (
        error.getMessage() == expectedMessage &&
        new Set<String>(error.getFields()).contains('Name')
      ) {
        return true;
      }
    }
    return false;
  }

  @IsTest
  static void unchangedNameIsNotRecheckedEvenIfDuplicateExists() {
    insert new Collection__c(Name = 'Duplicado');
    Collection__c other = new Collection__c(Name = 'Otro');
    insert other;

    // Simulate stored data that already contains a duplicate: old and new name are equal.
    Collection__c newVersion = new Collection__c(
      Id = other.Id,
      Name = 'duplicado'
    );
    Map<Id, SObject> oldMap = new Map<Id, SObject>{
      other.Id => new Collection__c(
        Id = other.Id,
        Name = 'duplicado',
        Normalized_Name__c = 'duplicado'
      )
    };

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ newVersion },
      oldMap,
      MESSAGE
    );
    Test.stopTest();

    Assert.isFalse(
      newVersion.hasErrors(),
      'Un nombre sin cambios no debe volver a comprobarse'
    );
  }

  @IsTest
  static void changedNameIsCheckedAgainstDatabase() {
    insert new Collection__c(Name = 'Duplicado');
    Collection__c other = new Collection__c(Name = 'Otro');
    insert other;

    Collection__c newVersion = new Collection__c(
      Id = other.Id,
      Name = '  DUPLICADO '
    );
    Map<Id, SObject> oldMap = new Map<Id, SObject>{
      other.Id => new Collection__c(Id = other.Id, Name = 'Otro')
    };

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ newVersion },
      oldMap,
      MESSAGE
    );
    Test.stopTest();

    Assert.areEqual(
      'Duplicado',
      newVersion.Name,
      'El nombre debe recortarse y pasarse a title case'
    );
    Assert.isTrue(
      hasNameError(newVersion, MESSAGE),
      'Debe marcarse el duplicado en Name con el mensaje recibido'
    );
  }

  @IsTest
  static void foldingTableIsApplied() {
    insert new Collection__c(Name = 'aaaaaa eeee iiii ooooo uuuu yy c ñ');

    Collection__c variant = new Collection__c(
      Name = 'ÁÀÂÄÃÅ ÉÈÊË ÍÌÎÏ ÓÒÔÖÕ ÚÙÛÜ ÝŸ Ç Ñ'
    );
    Collection__c enye = new Collection__c(
      Name = 'aaaaaa eeee iiii ooooo uuuu yy c n'
    );

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ variant, enye },
      null,
      MESSAGE
    );
    Test.stopTest();

    Assert.isTrue(
      hasNameError(variant, MESSAGE),
      'Todas las variantes acentuadas deben plegarse'
    );
    Assert.isFalse(enye.hasErrors(), 'La ñ no debe plegarse a n');
  }

  @IsTest
  static void innerSpaceRunsCountAsOne() {
    insert new Collection__c(Name = 'Sala de estar');
    Collection__c candidate = new Collection__c(Name = 'Sala  de estar');

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ candidate },
      null,
      MESSAGE
    );
    Test.stopTest();

    Assert.isTrue(
      hasNameError(candidate, MESSAGE),
      'Un tramo de espacios interiores cuenta como un solo espacio'
    );
  }

  @IsTest
  static void likeMetacharactersAreLiteral() {
    insert new Collection__c(Name = '100% Cómic');
    Collection__c underscore = new Collection__c(Name = '100_ Comic');
    Collection__c percent = new Collection__c(Name = '100% comic');

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ underscore, percent },
      null,
      MESSAGE
    );
    Test.stopTest();

    Assert.isFalse(
      underscore.hasErrors(),
      'El guion bajo no debe actuar como comodín'
    );
    Assert.isTrue(
      hasNameError(percent, MESSAGE),
      'El porcentaje literal debe detectar el duplicado'
    );
  }

  // ---- Comparación por el nombre normalizado (DML sobre Collection__c) ----

  private static final String COLLECTION_DUPLICATE = 'Ya existe una colección con ese nombre.';
  private static final String REQUIRED = 'El nombre es obligatorio.';

  private static void assertNameError(
    Database.SaveResult result,
    String message
  ) {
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

  private static Collection__c reload(Id recordId) {
    return [
      SELECT Name, Normalized_Name__c
      FROM Collection__c
      WHERE Id = :recordId
      LIMIT 1
    ];
  }

  @IsTest
  static void insertStoresTitleCaseAndOverwritesNormalizedName() {
    Collection__c record = new Collection__c(
      Name = ' la fundación ',
      Normalized_Name__c = 'x'
    );

    Test.startTest();
    insert record;
    Test.stopTest();

    Collection__c stored = reload(record.Id);
    Assert.areEqual('La Fundación', stored.Name, 'Nombre en title case');
    Assert.areEqual(
      'fundacion, la',
      stored.Normalized_Name__c,
      'El normalizado puesto a mano debe sobrescribirse'
    );
  }

  @IsTest
  static void updateWithoutRenamingRecalculatesNormalizedName() {
    Collection__c record = new Collection__c(Name = 'La Fundación');
    insert record;

    Test.startTest();
    update new Collection__c(Id = record.Id, Normalized_Name__c = 'x');
    Test.stopTest();

    Assert.areEqual(
      'fundacion, la',
      reload(record.Id).Normalized_Name__c,
      'El normalizado debe recalcularse aunque el nombre no cambie'
    );
  }

  @IsTest
  static void insertDuplicateByNormalizedNameIsRejected() {
    insert new Collection__c(Name = 'La Fundación');

    Test.startTest();
    Database.SaveResult result = Database.insert(
      new Collection__c(Name = 'la  fundacion'),
      false
    );
    Test.stopTest();

    assertNameError(result, COLLECTION_DUPLICATE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c LIMIT 1000],
      'Solo debe existir el original'
    );
  }

  @IsTest
  static void inSameLoadFirstOneWins() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Collection__c>{
        new Collection__c(Name = 'La Fundación'),
        new Collection__c(Name = 'la  fundacion')
      },
      false
    );
    Test.stopTest();

    Assert.isTrue(
      results[0].isSuccess(),
      'El primero debe guardarse: ' + results[0].getErrors()
    );
    assertNameError(results[1], COLLECTION_DUPLICATE);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c LIMIT 1000],
      'Solo debe guardarse el primero'
    );
  }

  @IsTest
  static void updateToUsedNameIsRejected() {
    insert new Collection__c(Name = 'La Fundación');
    Collection__c trantor = new Collection__c(Name = 'Trantor');
    insert trantor;

    Test.startTest();
    Database.SaveResult result = Database.update(
      new Collection__c(Id = trantor.Id, Name = 'la  fundacion'),
      false
    );
    Test.stopTest();

    assertNameError(result, COLLECTION_DUPLICATE);
    Assert.areEqual(
      'Trantor',
      reload(trantor.Id).Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void emptyNamesAreRejectedAsRequired() {
    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Collection__c>{
        new Collection__c(Name = ''),
        new Collection__c(Name = ' \t ')
      },
      false
    );
    Test.stopTest();

    assertNameError(results[0], REQUIRED);
    assertNameError(results[1], REQUIRED);
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Collection__c LIMIT 1000],
      'No debe guardarse ninguno'
    );
  }

  @IsTest
  static void resavingWithoutRenamingIsNotRejected() {
    Collection__c record = new Collection__c(Name = 'La Fundación');
    insert record;

    Test.startTest();
    Database.SaveResult result = Database.update(
      new Collection__c(Id = record.Id, Name = 'La Fundación'),
      false
    );
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'No debe chocar consigo mismo: ' + result.getErrors()
    );
  }

  @IsTest
  static void swapNamesInOneUpdateIsAllowed() {
    Collection__c a = new Collection__c(Name = 'X');
    Collection__c b = new Collection__c(Name = 'Y');
    insert new List<Collection__c>{ a, b };

    Collection__c newA = new Collection__c(Id = a.Id, Name = 'Y');
    Collection__c newB = new Collection__c(Id = b.Id, Name = 'X');
    Map<Id, SObject> oldMap = new Map<Id, SObject>{
      a.Id => new Collection__c(Id = a.Id, Name = 'X'),
      b.Id => new Collection__c(Id = b.Id, Name = 'Y')
    };

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ newA, newB },
      oldMap,
      MESSAGE
    );
    Test.stopTest();

    Assert.isFalse(
      newA.hasErrors(),
      'El primer registro no debe tener errores'
    );
    Assert.isFalse(
      newB.hasErrors(),
      'El segundo registro no debe tener errores'
    );
  }

  @IsTest
  static void blankNamesGetRequiredErrorAndEmptyListIsNoOp() {
    Collection__c blank = new Collection__c(Name = '   ');
    Collection__c nullName = new Collection__c();

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ blank, nullName },
      null,
      MESSAGE
    );
    RecordNameUniqueness.enforce(new List<Collection__c>(), null, MESSAGE);
    Test.stopTest();

    Assert.isTrue(
      String.isBlank(blank.Name) && blank.Name != '   ',
      'Un nombre de solo espacios queda vacío'
    );
    Assert.isTrue(
      hasNameError(blank, 'El nombre es obligatorio.'),
      'Un nombre vacío debe rechazarse'
    );
    Assert.isFalse(
      hasNameError(blank, MESSAGE),
      'Un nombre vacío no es un duplicado'
    );
    Assert.isTrue(
      hasNameError(nullName, 'El nombre es obligatorio.'),
      'Un nombre nulo debe rechazarse'
    );
  }
}
