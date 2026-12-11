public with sharing class BookHandler {
  private static final String REQUIRED_MESSAGE = 'El título es obligatorio.';

  public static void trimAndRequireTitle(List<Book__c> newRecords) {
    for (Book__c record : newRecords) {
      if (record.Name != null) {
        record.Name = record.Name.trim();
      }
      if (String.isBlank(record.Name)) {
        record.Name.addError(REQUIRED_MESSAGE);
      }
    }
  }
}
