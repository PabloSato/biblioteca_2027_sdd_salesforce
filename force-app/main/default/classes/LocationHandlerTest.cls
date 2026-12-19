@IsTest
private with sharing class LocationHandlerTest {
  private static final String DUPLICATE_MESSAGE = 'Ya existe una habitación con ese nombre en esta casa.';
  private static final String DELETE_MESSAGE = 'No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.';
  private static final String REQUIRED_MESSAGE = 'El nombre es obligatorio.';

  private static House__c newHouse(String name) {
    House__c house = new House__c(Name = name);
    insert house;
    return house;
  }

  private static Room__c insertRoom(House__c house, String name) {
    Room__c room = new Room__c(Name = name, House__c = house.Id);
    insert room;
    return room;
  }

  private static Database.SaveResult tryInsert(House__c house, String name) {
    return Database.insert(
      new List<Room__c>{ new Room__c(Name = name, House__c = house.Id) },
      false
    )[0];
  }

  private static Database.SaveResult tryUpdate(Room__c room) {
    return Database.update(new List<Room__c>{ room }, false)[0];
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

  private static Room__c reload(Id roomId) {
    return [
      SELECT Name, House__c, Unique_Key__c
      FROM Room__c
      WHERE Id = :roomId
    ];
  }

  @IsTest
  static void keyHasParentIdAndLowercasedTrimmedName() {
    House__c house = newHouse('H');

    Test.startTest();
    Room__c room = insertRoom(house, ' Salón ');
    Test.stopTest();

    Room__c stored = reload(room.Id);
    Assert.areEqual('Salón', stored.Name, 'El nombre debe guardarse recortado');
    Assert.areEqual(
      String.valueOf(house.Id) + '|salón',
      stored.Unique_Key__c,
      'Clave inesperada'
    );
    Assert.areEqual(
      18,
      stored.Unique_Key__c.substringBefore('|').length(),
      'El Id de la clave debe tener 18 caracteres'
    );
  }

  @IsTest
  static void userValueIsOverwrittenOnInsert() {
    House__c house = newHouse('H');

    Test.startTest();
    Room__c room = new Room__c(
      Name = 'Salón',
      House__c = house.Id,
      Unique_Key__c = 'basura'
    );
    insert room;
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(house.Id) + '|salón',
      reload(room.Id).Unique_Key__c,
      'La clave del usuario debe sobrescribirse'
    );
  }

  @IsTest
  static void userValueIsOverwrittenOnUpdate() {
    House__c house = newHouse('H');
    Room__c room = insertRoom(house, 'Salón');

    Test.startTest();
    room.Unique_Key__c = 'basura';
    update room;
    Test.stopTest();

    Assert.areEqual(
      String.valueOf(house.Id) + '|salón',
      reload(room.Id).Unique_Key__c,
      'La clave del usuario debe sobrescribirse'
    );
  }

  @IsTest
  static void caseAndOuterSpacesAreIgnored() {
    House__c house = newHouse('H');
    insertRoom(house, 'Salón');

    Test.startTest();
    Database.SaveResult upper = tryInsert(house, 'SALÓN');
    Database.SaveResult spaced = tryInsert(house, ' salón ');
    Test.stopTest();

    assertError(upper, DUPLICATE_MESSAGE);
    assertError(spaced, DUPLICATE_MESSAGE);
  }

  @IsTest
  static void accentsCount() {
    House__c house = newHouse('H');
    insertRoom(house, 'Salón');

    Test.startTest();
    Database.SaveResult result = tryInsert(house, 'Salon');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void innerSpacesCount() {
    House__c house = newHouse('H');
    insertRoom(house, 'Sala de estar');

    Test.startTest();
    Database.SaveResult result = tryInsert(house, 'Sala  de estar');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void sameNameInDifferentParentIsAllowed() {
    House__c house1 = newHouse('H1');
    House__c house2 = newHouse('H2');
    insertRoom(house1, 'Salón');

    Test.startTest();
    Database.SaveResult result = tryInsert(house2, 'Salón');
    Test.stopTest();

    assertSuccess(result);
  }

  @IsTest
  static void renameToSiblingNameIsRejected() {
    House__c house = newHouse('H');
    insertRoom(house, 'Salón');
    Room__c kitchen = insertRoom(house, 'Cocina');

    Test.startTest();
    kitchen.Name = 'salón';
    Database.SaveResult result = tryUpdate(kitchen);
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      'Cocina',
      reload(kitchen.Id).Name,
      'El nombre no debe haber cambiado'
    );
  }

  @IsTest
  static void renameChangingOnlyCaseOfItselfIsAllowed() {
    House__c house = newHouse('H');
    Room__c room = insertRoom(house, 'Salón');
    String keyBefore = reload(room.Id).Unique_Key__c;

    Test.startTest();
    room.Name = 'SALÓN';
    Database.SaveResult result = tryUpdate(room);
    Test.stopTest();

    assertSuccess(result);
    Room__c stored = reload(room.Id);
    Assert.areEqual('SALÓN', stored.Name, 'El nombre debe haber cambiado');
    Assert.areEqual(keyBefore, stored.Unique_Key__c, 'La clave no cambia');
  }

  @IsTest
  static void renameRecomputesKey() {
    House__c house = newHouse('H');
    Room__c room = insertRoom(house, 'Salón');

    Test.startTest();
    room.Name = 'Despacho';
    update room;
    Test.stopTest();

    Assert.isTrue(
      reload(room.Id).Unique_Key__c.endsWith('|despacho'),
      'La clave debe recalcularse con el nuevo nombre'
    );
  }

  @IsTest
  static void moveToParentWithSameNameIsRejected() {
    House__c house1 = newHouse('H1');
    House__c house2 = newHouse('H2');
    insertRoom(house1, 'Salón');
    Room__c moving = insertRoom(house2, 'Salón');

    Test.startTest();
    moving.House__c = house1.Id;
    Database.SaveResult result = tryUpdate(moving);
    Test.stopTest();

    assertError(result, DUPLICATE_MESSAGE);
    Assert.areEqual(
      house2.Id,
      reload(moving.Id).House__c,
      'La habitación debe seguir en la casa 2'
    );
  }

  @IsTest
  static void moveToParentWithoutSameNameSucceeds() {
    House__c house1 = newHouse('H1');
    House__c house2 = newHouse('H2');
    Room__c room = insertRoom(house1, 'Salón');

    Test.startTest();
    room.House__c = house2.Id;
    Database.SaveResult result = tryUpdate(room);
    Test.stopTest();

    assertSuccess(result);
    Assert.isTrue(
      reload(room.Id).Unique_Key__c.startsWith(String.valueOf(house2.Id) + '|'),
      'La clave debe llevar el Id de la nueva casa'
    );
  }

  @IsTest
  static void blankNameGetsOnlyRequiredError() {
    House__c house = newHouse('H');

    Test.startTest();
    Database.SaveResult result = tryInsert(house, '   ');
    Test.stopTest();

    assertError(result, REQUIRED_MESSAGE);
  }

  @IsTest
  static void inBatchDuplicateKeepsFirstOccurrence() {
    House__c house = newHouse('H');

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(
      new List<Room__c>{
        new Room__c(Name = 'Salón', House__c = house.Id),
        new Room__c(Name = ' SALÓN ', House__c = house.Id),
        new Room__c(Name = 'Cocina', House__c = house.Id)
      },
      false
    );
    Test.stopTest();

    assertSuccess(results[0]);
    assertError(results[1], DUPLICATE_MESSAGE);
    assertSuccess(results[2]);
    Assert.areEqual(
      2,
      [SELECT COUNT() FROM Room__c WHERE House__c = :house.Id LIMIT 1000],
      'Solo deben guardarse dos habitaciones'
    );
  }

  private static void assertDeleteBlocked(Database.DeleteResult result) {
    Assert.isFalse(result.isSuccess(), 'Se esperaba un bloqueo');
    Assert.areEqual(
      1,
      result.getErrors().size(),
      'Se esperaba exactamente un error'
    );
    Database.Error error = result.getErrors()[0];
    Assert.areEqual(
      StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
      error.getStatusCode(),
      'Código de error inesperado'
    );
    Assert.isTrue(
      error.getFields().isEmpty(),
      'El error debe ser del registro'
    );
    Assert.areEqual(DELETE_MESSAGE, error.getMessage(), 'Mensaje inesperado');
  }

  @IsTest
  static void deleteBlocksOnlyRecordsWithChildren() {
    House__c house = newHouse('H');
    Room__c room1 = insertRoom(house, 'Salón');
    Room__c room2 = insertRoom(house, 'Cocina');
    insert new Bookcase__c(Name = 'E1', Room__c = room1.Id);

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(
      new List<Room__c>{ room1, room2 },
      false
    );
    Test.stopTest();

    assertDeleteBlocked(results[0]);
    Assert.isTrue(
      results[1].isSuccess(),
      'La habitación sin hijos debe borrarse'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Room__c WHERE Id = :room1.Id LIMIT 1],
      'La habitación con estanterías debe seguir existiendo'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Room__c WHERE Id = :room2.Id LIMIT 1],
      'La habitación sin hijos no debe existir'
    );
  }

  @IsTest
  static void recordWithSeveralChildrenGetsOneError() {
    House__c house = newHouse('H');
    Room__c room1 = insertRoom(house, 'Salón');
    insert new List<Bookcase__c>{
      new Bookcase__c(Name = 'E1', Room__c = room1.Id),
      new Bookcase__c(Name = 'E2', Room__c = room1.Id)
    };

    Test.startTest();
    Database.DeleteResult result = Database.delete(room1.Id, false);
    Test.stopTest();

    assertDeleteBlocked(result);
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Room__c WHERE Id = :room1.Id LIMIT 1],
      'La habitación debe seguir existiendo'
    );
  }
}
