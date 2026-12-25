@IsTest
private class BookOwnershipTest {
  private static Book__c newBook(String name) {
    return new Book__c(
      Name = name,
      Reading_Status__c = 'Pending',
      Skip_Author_Guard__c = true
    );
  }

  private static Edition__c newEdition(String name) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
  }

  @IsTest
  static void recalculateFixesBothWaysAndSavesOnlyWhatChanges() {
    House__c house = new House__c(Name = 'House');
    insert house;
    Room__c room = new Room__c(Name = 'Room', House__c = house.Id);
    insert room;
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Bookcase',
      Room__c = room.Id
    );
    insert bookcase;
    Shelf__c shelf = new Shelf__c(Name = 'S1', Bookcase__c = bookcase.Id);
    insert shelf;
    TestDataFactory.insertDefaultAuthor();

    Book__c bookA = newBook('Book A');
    Book__c bookB = newBook('Book B');
    Book__c bookC = newBook('Book C');
    insert new List<Book__c>{ bookA, bookB, bookC };
    Edition__c edition1 = newEdition('Edition E1');
    Edition__c edition2 = newEdition('Edition E2');
    insert new List<Edition__c>{ edition1, edition2 };
    insert new List<Book_Edition__c>{
      new Book_Edition__c(Book__c = bookA.Id, Edition__c = edition1.Id),
      new Book_Edition__c(Book__c = bookC.Id, Edition__c = edition2.Id)
    };
    insert new List<Copy__c>{
      new Copy__c(Edition__c = edition1.Id, Shelf__c = shelf.Id),
      new Copy__c(Edition__c = edition2.Id, Shelf__c = shelf.Id)
    };
    update new List<Book__c>{
      new Book__c(Id = bookA.Id, Is_Owned__c = false),
      new Book__c(Id = bookB.Id, Is_Owned__c = true),
      new Book__c(Id = bookC.Id, Is_Owned__c = true)
    };

    Test.startTest();
    Integer rowsBefore = Limits.getDmlRows();
    Integer saved = BookOwnership.recalculate(
      new Set<Id>{ bookA.Id, bookB.Id, bookC.Id }
    );
    Integer rowsAfter = Limits.getDmlRows();
    Test.stopTest();

    Assert.areEqual(2, saved, 'Only the two wrong books must be saved.');
    Assert.areEqual(
      2,
      rowsAfter - rowsBefore,
      'Exactly two DML rows must be used.'
    );
    Map<Id, Book__c> books = new Map<Id, Book__c>(
      [
        SELECT Id, Is_Owned__c
        FROM Book__c
        WHERE Id IN :new Set<Id>{ bookA.Id, bookB.Id, bookC.Id }
      ]
    );
    Assert.isTrue(
      books.get(bookA.Id).Is_Owned__c,
      'A has a copy through E1: true.'
    );
    Assert.isFalse(books.get(bookB.Id).Is_Owned__c, 'B has no edition: false.');
    Assert.isTrue(
      books.get(bookC.Id).Is_Owned__c,
      'C has a copy through E2: stays true.'
    );
  }
}
