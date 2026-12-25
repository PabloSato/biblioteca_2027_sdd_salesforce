@IsTest
private with sharing class BookDefaultEditionTest {
  private static Book__c newBook(String title) {
    Book__c record = new Book__c(Name = title, Skip_Author_Guard__c = true);
    insert record;
    return record;
  }

  private static Book_Edition__c newLink(
    Id editionId,
    Id bookId,
    Boolean isDefault,
    Datetime createdDate
  ) {
    Book_Edition__c record = new Book_Edition__c(
      Edition__c = editionId,
      Book__c = bookId,
      Is_Default__c = isDefault
    );
    insert record;
    Test.setCreatedDate(record.Id, createdDate);
    return record;
  }

  private static Boolean isDefault(Id linkId) {
    return [SELECT Is_Default__c FROM Book_Edition__c WHERE Id = :linkId]
    .Is_Default__c;
  }

  @IsTest
  static void fixesBrokenStatesAndSavesOnlyWhatChanges() {
    TestDataFactory.insertDefaultAuthor();
    Book__c bookA = newBook('Libro A');
    Book__c bookB = newBook('Libro B');
    Book__c bookC = newBook('Libro C');
    Book__c bookD = newBook('Libro D');
    Edition__c edition = new Edition__c(
      Name = 'Edición',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert edition;

    Datetime now = Datetime.now();
    BookDefaultEdition.saving = true;
    Book_Edition__c a1 = newLink(edition.Id, bookA.Id, false, now.addDays(-3));
    // Same edition cannot repeat a book: use extra editions for second links.
    Edition__c edition2 = new Edition__c(
      Name = 'Edición 2',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert edition2;
    Edition__c edition3 = new Edition__c(
      Name = 'Edición 3',
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
    insert edition3;
    Book_Edition__c a2 = newLink(edition2.Id, bookA.Id, false, now.addDays(-2));
    Book_Edition__c b1 = newLink(edition.Id, bookB.Id, false, now.addDays(-3));
    Book_Edition__c b2 = newLink(edition2.Id, bookB.Id, true, now.addDays(-2));
    Book_Edition__c b3 = newLink(edition3.Id, bookB.Id, true, now.addDays(-1));
    Book_Edition__c c1 = newLink(edition.Id, bookC.Id, true, now.addDays(-3));
    Book_Edition__c c2 = newLink(edition2.Id, bookC.Id, false, now.addDays(-2));
    BookDefaultEdition.saving = false;

    Test.startTest();
    Integer rowsBefore = Limits.getDmlRows();
    Integer saved = BookDefaultEdition.apply(
      new Set<Id>{ bookA.Id, bookB.Id, bookC.Id, bookD.Id }
    );
    Integer rowsUsed = Limits.getDmlRows() - rowsBefore;
    Test.stopTest();

    Assert.areEqual(
      2,
      saved,
      'Deben guardarse solo los 2 vínculos que cambian'
    );
    Assert.areEqual(
      2,
      rowsUsed,
      'El DML debe tocar exactamente 2 filas durante la llamada'
    );
    Assert.isTrue(isDefault(a1.Id), 'A1 (el más antiguo) debe quedar marcado');
    Assert.isFalse(isDefault(a2.Id), 'A2 no debe estar marcado');
    Assert.isTrue(isDefault(b2.Id), 'B2 (el más antiguo marcado) debe ganar');
    Assert.isFalse(isDefault(b1.Id), 'B1 no debe estar marcado');
    Assert.isFalse(isDefault(b3.Id), 'B3 debe quedar desmarcado');
    Assert.isTrue(isDefault(c1.Id), 'C1 se mantiene marcado');
    Assert.isFalse(isDefault(c2.Id), 'C2 se mantiene sin marcar');
    Assert.areEqual(
      0,
      BookDefaultEdition.apply(
        new Set<Id>{ bookA.Id, bookB.Id, bookC.Id, bookD.Id }
      ),
      'Una segunda llamada no debe guardar nada'
    );
  }
}
