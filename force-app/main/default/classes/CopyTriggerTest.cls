@IsTest
private class CopyTriggerTest {
  private static Shelf__c shelf1;
  private static Shelf__c shelf2;

  private static void insertLocations() {
    House__c house = new House__c(Name = 'House');
    insert house;
    Room__c room = new Room__c(Name = 'Room', House__c = house.Id);
    insert room;
    Bookcase__c bookcase = new Bookcase__c(
      Name = 'Bookcase',
      Room__c = room.Id
    );
    insert bookcase;
    shelf1 = new Shelf__c(Name = 'S1', Bookcase__c = bookcase.Id);
    shelf2 = new Shelf__c(Name = 'S2', Bookcase__c = bookcase.Id);
    insert new List<Shelf__c>{ shelf1, shelf2 };
  }

  private static Edition__c newEdition(String name) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      Skip_Copy_Guard__c = true
    );
  }

  private static Copy__c newCopy(Id editionId, Id shelfId) {
    return new Copy__c(Edition__c = editionId, Shelf__c = shelfId);
  }

  private static Integer countEditions(Set<Id> ids) {
    return [SELECT COUNT() FROM Edition__c WHERE Id IN :ids];
  }

  @IsTest
  static void deleteLastCopyDeletesEdition() {
    insertLocations();
    TestDataFactory.insertDefaultAuthor();
    Book__c book = new Book__c(
      Name = 'Book B',
      Reading_Status__c = 'Pending',
      Skip_Author_Guard__c = true
    );
    insert book;
    Edition__c edition = newEdition('Edition E');
    insert edition;
    insert new Book_Edition__c(Book__c = book.Id, Edition__c = edition.Id);
    Copy__c copy = newCopy(edition.Id, shelf1.Id);
    insert copy;

    Test.startTest();
    delete copy;
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'The edition must be deleted with its last copy.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Book_Edition__c WHERE Edition__c = :edition.Id],
      'The Book_Edition__c must be deleted in cascade.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Book__c WHERE Id = :book.Id],
      'The book must stay.'
    );
  }

  @IsTest
  static void deleteCopyWithOtherCopiesKeepsEdition() {
    insertLocations();
    Edition__c edition = newEdition('Edition E');
    insert edition;
    Copy__c copy1 = newCopy(edition.Id, shelf1.Id);
    Copy__c copy2 = newCopy(edition.Id, shelf1.Id);
    insert new List<Copy__c>{ copy1, copy2 };

    Test.startTest();
    delete copy1;
    Test.stopTest();

    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'The edition must stay while it still has copies.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Copy__c WHERE Edition__c = :edition.Id],
      'The edition must keep one copy.'
    );
  }

  @IsTest
  static void moveLastCopyDeletesSourceEdition() {
    insertLocations();
    Edition__c edition1 = newEdition('Edition E1');
    Edition__c edition2 = newEdition('Edition E2');
    insert new List<Edition__c>{ edition1, edition2 };
    Copy__c copy1 = newCopy(edition1.Id, shelf1.Id);
    Copy__c copy2 = newCopy(edition2.Id, shelf1.Id);
    insert new List<Copy__c>{ copy1, copy2 };

    Test.startTest();
    update new Copy__c(Id = copy1.Id, Edition__c = edition2.Id);
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition1.Id],
      'The source edition must be deleted.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition2.Id],
      'The target edition must stay.'
    );
    Assert.areEqual(
      edition2.Id,
      [SELECT Edition__c FROM Copy__c WHERE Id = :copy1.Id].Edition__c,
      'The copy must be in the target edition.'
    );
  }

  @IsTest
  static void changingOnlyShelfKeepsEdition() {
    insertLocations();
    Edition__c edition = newEdition('Edition E');
    insert edition;
    Copy__c copy = newCopy(edition.Id, shelf1.Id);
    insert copy;

    Test.startTest();
    update new Copy__c(Id = copy.Id, Shelf__c = shelf2.Id);
    Test.stopTest();

    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'The edition must stay when only the shelf changes.'
    );
  }

  @IsTest
  static void deleteAllCopiesOfEditionAtOnceDeletesItOnce() {
    insertLocations();
    Edition__c edition = newEdition('Edition E');
    insert edition;
    Copy__c copy1 = newCopy(edition.Id, shelf1.Id);
    Copy__c copy2 = newCopy(edition.Id, shelf1.Id);
    insert new List<Copy__c>{ copy1, copy2 };

    Test.startTest();
    List<Database.DeleteResult> results = Database.delete(
      new List<Copy__c>{ copy1, copy2 },
      false
    );
    Test.stopTest();

    Assert.isTrue(
      results[0].isSuccess(),
      'The first copy delete must succeed.'
    );
    Assert.isTrue(
      results[1].isSuccess(),
      'The second copy delete must succeed.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'The edition must be deleted.'
    );
  }

  @IsTest
  static void bulkMoveDeletesEachSourceEdition() {
    insertLocations();
    List<Collection__c> sourceCollections = new List<Collection__c>();
    for (Integer i = 0; i < 200; i++) {
      sourceCollections.add(new Collection__c(Name = 'Source Col ' + i));
    }
    Collection__c targetCollection = new Collection__c(Name = 'Target Col');
    insert sourceCollections;
    insert targetCollection;
    List<Edition__c> sources = new List<Edition__c>();
    for (Integer i = 0; i < 200; i++) {
      Edition__c source = newEdition('Source ' + i);
      source.Collection__c = sourceCollections[i].Id;
      sources.add(source);
    }
    Edition__c target = newEdition('Target');
    target.Collection__c = targetCollection.Id;
    insert sources;
    insert target;

    List<Copy__c> copies = new List<Copy__c>();
    for (Edition__c source : sources) {
      copies.add(newCopy(source.Id, shelf1.Id));
    }
    insert copies;
    insert newCopy(target.Id, shelf1.Id);

    List<Copy__c> moves = new List<Copy__c>();
    for (Copy__c copy : copies) {
      moves.add(new Copy__c(Id = copy.Id, Edition__c = target.Id));
    }

    Test.startTest();
    List<Database.SaveResult> results = Database.update(moves, false);
    Test.stopTest();

    Integer successes = 0;
    for (Database.SaveResult result : results) {
      if (result.isSuccess()) {
        successes++;
      }
    }
    Assert.areEqual(200, successes, 'All 200 moves must succeed.');
    Set<Id> sourceIds = new Map<Id, Edition__c>(sources).keySet();
    Set<Id> sourceCollectionIds = new Map<Id, Collection__c>(sourceCollections)
      .keySet();
    Assert.areEqual(
      0,
      countEditions(sourceIds),
      'The 200 source editions must be deleted.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :target.Id],
      'The target edition must stay.'
    );
    Assert.areEqual(
      201,
      [SELECT COUNT() FROM Copy__c WHERE Edition__c = :target.Id],
      'The target edition must have 201 copies.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Collection__c WHERE Id IN :sourceCollectionIds],
      'The 200 source collections must be deleted.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c WHERE Id = :targetCollection.Id],
      'The target collection must stay.'
    );
  }

  @IsTest
  static void deleteLastCopyDeletesEditionAndItsEmptiedCollection() {
    insertLocations();
    Collection__c collection = new Collection__c(Name = 'Collection C');
    insert collection;
    Edition__c edition = newEdition('Edition E');
    edition.Collection__c = collection.Id;
    insert edition;
    Copy__c copy = newCopy(edition.Id, shelf1.Id);
    insert copy;

    Test.startTest();
    delete copy;
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition.Id],
      'The edition must be deleted with its last copy.'
    );
    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Collection__c WHERE Id = :collection.Id],
      'The collection must be deleted when its last edition is deleted.'
    );
  }

  @IsTest
  static void deleteLastCopyKeepsCollectionWithOtherEditions() {
    insertLocations();
    Collection__c collection = new Collection__c(Name = 'Collection C');
    insert collection;
    Edition__c edition1 = newEdition('Edition E1');
    edition1.Collection__c = collection.Id;
    Edition__c edition2 = newEdition('Edition E2');
    edition2.Collection__c = collection.Id;
    insert new List<Edition__c>{ edition1, edition2 };
    Copy__c copy1 = newCopy(edition1.Id, shelf1.Id);
    Copy__c copy2 = newCopy(edition2.Id, shelf1.Id);
    insert new List<Copy__c>{ copy1, copy2 };

    Test.startTest();
    delete copy1;
    Test.stopTest();

    Assert.areEqual(
      0,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition1.Id],
      'The edition without copies must be deleted.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Edition__c WHERE Id = :edition2.Id],
      'The other edition must stay.'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Collection__c WHERE Id = :collection.Id],
      'The collection must stay while it has editions.'
    );
  }
}
