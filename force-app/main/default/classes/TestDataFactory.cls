@IsTest
public with sharing class TestDataFactory {
  public static Author__c insertDefaultAuthor() {
    Author__c author = new Author__c(Name = 'VV.AA.', Code__c = 'VVAA');
    insert author;
    return author;
  }
}
