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
      other.Id => new Collection__c(Id = other.Id, Name = 'duplicado')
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

    Assert.areEqual('DUPLICADO', newVersion.Name, 'El nombre debe recortarse');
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
  static void inBatchDuplicateKeepsFirstOccurrence() {
    Collection__c first = new Collection__c(Name = 'Saga X');
    Collection__c second = new Collection__c(Name = ' saga x ');
    Collection__c third = new Collection__c(Name = 'Saga Y');

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ first, second, third },
      null,
      MESSAGE
    );
    Test.stopTest();

    Assert.isFalse(first.hasErrors(), 'La primera aparición debe aceptarse');
    Assert.isTrue(
      hasNameError(second, MESSAGE),
      'La segunda aparición debe rechazarse'
    );
    Assert.isFalse(third.hasErrors(), 'Un nombre distinto debe aceptarse');
  }

  @IsTest
  static void innerSpacesCount() {
    insert new Collection__c(Name = 'Sala de estar');
    Collection__c candidate = new Collection__c(Name = 'Sala  de estar');

    Test.startTest();
    RecordNameUniqueness.enforce(
      new List<Collection__c>{ candidate },
      null,
      MESSAGE
    );
    Test.stopTest();

    Assert.isFalse(
      candidate.hasErrors(),
      'Los espacios interiores deben contar como diferencia'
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

  @IsTest
  static void renameOwnNameWithOtherCasingIsAllowed() {
    Collection__c existing = new Collection__c(Name = 'Saga X');
    insert existing;

    Collection__c newVersion = new Collection__c(
      Id = existing.Id,
      Name = 'SAGA X'
    );
    Map<Id, SObject> oldMap = new Map<Id, SObject>{
      existing.Id => new Collection__c(Id = existing.Id, Name = 'Saga X')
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
      'El registro no debe compararse consigo mismo'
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
