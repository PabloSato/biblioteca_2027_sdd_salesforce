@IsTest
private with sharing class AuthorHandlerTest {
  private static Author__c reload(Id authorId) {
    return [
      SELECT Alias__c, Normalized_Alias__c
      FROM Author__c
      WHERE Id = :authorId
      LIMIT 1
    ];
  }

  @IsTest
  static void aliasIsTitleCasedAndNormalizedAliasIsCalculated() {
    Author__c author = new Author__c(
      Name = 'Miguel de Cervantes',
      Alias__c = ' el manco de lepanto ',
      Normalized_Alias__c = 'x'
    );

    Test.startTest();
    insert author;
    Test.stopTest();

    Author__c stored = reload(author.Id);
    Assert.areEqual(
      'El Manco de Lepanto',
      stored.Alias__c,
      'Alias en title case'
    );
    Assert.areEqual(
      'manco de lepanto, el',
      stored.Normalized_Alias__c,
      'El normalizado puesto a mano debe sobrescribirse'
    );
  }

  @IsTest
  static void blankAliasLeavesBothFieldsEmpty() {
    Author__c author = new Author__c(
      Name = 'Miguel de Cervantes',
      Alias__c = ' ',
      Normalized_Alias__c = 'x'
    );

    Test.startTest();
    insert author;
    Test.stopTest();

    Author__c stored = reload(author.Id);
    Assert.isNull(stored.Alias__c, 'Un alias en blanco se guarda vacío');
    Assert.isNull(
      stored.Normalized_Alias__c,
      'El normalizado de un alias en blanco queda vacío'
    );
  }
}
