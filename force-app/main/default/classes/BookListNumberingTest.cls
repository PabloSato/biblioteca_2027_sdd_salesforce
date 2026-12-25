@IsTest
private with sharing class BookListNumberingTest {
  private static final String INVALID = 'Número inválido de prueba';
  private static final String DUPLICATE = 'Número repetido de prueba';

  private static Book_List__c newList(String name) {
    Book_List__c bookList = new Book_List__c(Name = name);
    insert bookList;
    return bookList;
  }

  private static Book_List_Phase__c insertPhase(
    Book_List__c bookList,
    String name,
    Decimal order
  ) {
    Book_List_Phase__c phase = new Book_List_Phase__c(
      Name = name,
      Book_List__c = bookList.Id,
      Order__c = order
    );
    insert phase;
    return phase;
  }

  private static Book_List_Phase__c memoryPhase(
    Book_List__c bookList,
    Decimal order
  ) {
    return new Book_List_Phase__c(Book_List__c = bookList.Id, Order__c = order);
  }

  private static Book_List_Phase__c reload(Id phaseId) {
    return [
      SELECT Id, Book_List__c, Order__c, Order_Key__c
      FROM Book_List_Phase__c
      WHERE Id = :phaseId
    ];
  }

  private static void enforce(
    List<Book_List_Phase__c> records,
    Map<Id, SObject> oldMap
  ) {
    BookListNumbering.enforceUniquePositiveInteger(
      records,
      oldMap,
      Book_List_Phase__c.Book_List__c,
      Book_List_Phase__c.Order__c,
      Book_List_Phase__c.Order_Key__c,
      INVALID,
      DUPLICATE
    );
  }

  private static Boolean hasOrderError(SObject record, String expectedMessage) {
    for (Database.Error error : record.getErrors()) {
      if (
        error.getMessage().equals(expectedMessage) &&
        new Set<String>(error.getFields()).contains('Order__c')
      ) {
        return true;
      }
    }
    return false;
  }

  @IsTest
  static void keyIsParentPipeInteger() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c p1 = memoryPhase(bookList, 3.0);
    Book_List_Phase__c p2 = memoryPhase(bookList, 7);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ p1, p2 }, null);
    enforce(new List<Book_List_Phase__c>(), null);
    Test.stopTest();

    Assert.isFalse(
      p1.hasErrors(),
      'El primer número válido no debe tener errores'
    );
    Assert.isFalse(
      p2.hasErrors(),
      'El segundo número válido no debe tener errores'
    );
    Assert.areEqual(
      String.valueOf(bookList.Id) + '|3',
      p1.Order_Key__c,
      'Clave inesperada para 3.0'
    );
    Assert.areEqual(
      String.valueOf(bookList.Id) + '|7',
      p2.Order_Key__c,
      'Clave inesperada para 7'
    );
  }

  @IsTest
  static void invalidNumberIsRejected() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c a = memoryPhase(bookList, 0);
    Book_List_Phase__c b = memoryPhase(bookList, -2);
    Book_List_Phase__c c = memoryPhase(bookList, 3.5);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ a, b, c }, null);
    Test.stopTest();

    for (Book_List_Phase__c phase : new List<Book_List_Phase__c>{ a, b, c }) {
      Assert.isTrue(
        hasOrderError(phase, INVALID),
        'Debe rechazarse el número ' + phase.Order__c
      );
      Assert.isNull(phase.Order_Key__c, 'Un número inválido no lleva clave');
    }
  }

  @IsTest
  static void invalidNumbersAreNotCheckedAsRepeated() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c a = memoryPhase(bookList, 0);
    Book_List_Phase__c b = memoryPhase(bookList, 0);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ a, b }, null);
    Test.stopTest();

    for (Book_List_Phase__c phase : new List<Book_List_Phase__c>{ a, b }) {
      Assert.areEqual(
        1,
        phase.getErrors().size(),
        'Debe haber exactamente un error'
      );
      Assert.isTrue(
        hasOrderError(phase, INVALID),
        'Debe ser el error de número inválido'
      );
      Assert.isFalse(
        hasOrderError(phase, DUPLICATE),
        'No debe marcarse como repetido'
      );
    }
  }

  @IsTest
  static void inBatchDuplicateKeepsFirstOccurrence() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c a = memoryPhase(bookList, 1);
    Book_List_Phase__c b = memoryPhase(bookList, 1);
    Book_List_Phase__c c = memoryPhase(bookList, 2);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ a, b, c }, null);
    Test.stopTest();

    Assert.isFalse(a.hasErrors(), 'La primera aparición debe aceptarse');
    Assert.isTrue(hasOrderError(b, DUPLICATE), 'La segunda debe rechazarse');
    Assert.isFalse(c.hasErrors(), 'Un número distinto debe aceptarse');
  }

  @IsTest
  static void databaseDuplicateIsRejected() {
    Book_List__c bookList = newList('L');
    insertPhase(bookList, 'Uno', 1);
    Book_List_Phase__c candidate = memoryPhase(bookList, 1);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ candidate }, null);
    Test.stopTest();

    Assert.isTrue(
      hasOrderError(candidate, DUPLICATE),
      'Debe rechazarse un número ya usado en la lista'
    );
  }

  @IsTest
  static void sameNumberInOtherParentIsAllowed() {
    Book_List__c list1 = newList('L1');
    Book_List__c list2 = newList('L2');
    insertPhase(list1, 'Uno', 1);
    Book_List_Phase__c candidate = memoryPhase(list2, 1);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ candidate }, null);
    Test.stopTest();

    Assert.isFalse(
      candidate.hasErrors(),
      'El mismo número en otra lista debe permitirse'
    );
  }

  @IsTest
  static void unchangedKeyIsNotRechecked() {
    Book_List__c bookList = newList('L');
    insertPhase(bookList, 'A', 1);
    Book_List_Phase__c stored = insertPhase(bookList, 'B', 2);

    Book_List_Phase__c newVersion = reload(stored.Id);
    newVersion.Order__c = 1;
    Book_List_Phase__c oldVersion = reload(stored.Id);
    oldVersion.Order_Key__c = String.valueOf(bookList.Id) + '|1';

    Test.startTest();
    enforce(
      new List<Book_List_Phase__c>{ newVersion },
      new Map<Id, SObject>{ stored.Id => oldVersion }
    );
    Test.stopTest();

    Assert.isFalse(
      newVersion.hasErrors(),
      'Una clave sin cambios no debe volver a comprobarse'
    );
  }

  @IsTest
  static void changedNumberIsCheckedAgainstDatabase() {
    Book_List__c bookList = newList('L');
    insertPhase(bookList, 'A', 1);
    Book_List_Phase__c stored = insertPhase(bookList, 'B', 2);

    Book_List_Phase__c newVersion = reload(stored.Id);
    newVersion.Order__c = 1;
    Book_List_Phase__c oldVersion = reload(stored.Id);

    Test.startTest();
    enforce(
      new List<Book_List_Phase__c>{ newVersion },
      new Map<Id, SObject>{ stored.Id => oldVersion }
    );
    Test.stopTest();

    Assert.isTrue(
      hasOrderError(newVersion, DUPLICATE),
      'Un número cambiado a uno ya usado debe rechazarse'
    );
  }

  @IsTest
  static void manualKeyIsOverwritten() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c phase = memoryPhase(bookList, 4);
    phase.Order_Key__c = 'manual';

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ phase }, null);
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(bookList.Id) + '|4',
      phase.Order_Key__c,
      'La clave manual debe sobrescribirse'
    );
  }

  @IsTest
  static void emptyNumberGetsNoKeyAndIsNotChecked() {
    Book_List__c bookList = newList('L');
    Book_List_Phase__c a = memoryPhase(bookList, null);
    a.Order_Key__c = 'manual';
    Book_List_Phase__c b = memoryPhase(bookList, null);

    Test.startTest();
    enforce(new List<Book_List_Phase__c>{ a, b }, null);
    Test.stopTest();

    Assert.isFalse(a.hasErrors(), 'Sin número no debe haber errores (a)');
    Assert.isFalse(b.hasErrors(), 'Sin número no debe haber errores (b)');
    Assert.isNull(a.Order_Key__c, 'Sin número la clave manual debe borrarse');
    Assert.isNull(b.Order_Key__c, 'Sin número no debe haber clave');
  }
}
