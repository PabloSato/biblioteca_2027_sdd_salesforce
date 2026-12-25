@isTest
private class BookSearchControllerTest {
  @isTest
  static void filterOptionsAreTheActiveValuesOfTheOrgPicklists() {
    List<Schema.PicklistEntry> expectedTags = activeEntries(
      Book__c.Tags__c.getDescribe().getPicklistValues()
    );
    List<Schema.PicklistEntry> expectedLanguages = activeEntries(
      Edition__c.Languages__c.getDescribe().getPicklistValues()
    );

    Test.startTest();
    BookSearchController.FilterOptions result = BookSearchController.getFilterOptions();
    Test.stopTest();

    assertSameOptions('tags', expectedTags, result.tags);
    assertSameOptions('languages', expectedLanguages, result.languages);

    Assert.isTrue(
      containsOption(result.languages, 'Spanish', 'Español'),
      'languages must include Spanish / Español'
    );
    Assert.isTrue(
      containsOption(result.tags, 'Africa', 'África'),
      'tags must include Africa / África'
    );
  }

  private static List<Schema.PicklistEntry> activeEntries(
    List<Schema.PicklistEntry> entries
  ) {
    List<Schema.PicklistEntry> active = new List<Schema.PicklistEntry>();
    for (Schema.PicklistEntry entry : entries) {
      if (entry.isActive()) {
        active.add(entry);
      }
    }
    return active;
  }

  private static void assertSameOptions(
    String listName,
    List<Schema.PicklistEntry> expected,
    List<BookSearchController.Option> actual
  ) {
    Assert.areEqual(
      expected.size(),
      actual.size(),
      listName + ': number of options'
    );
    for (Integer i = 0; i < expected.size(); i++) {
      Assert.areEqual(
        expected[i].getLabel(),
        actual[i].label,
        listName + ': label at position ' + i
      );
      Assert.areEqual(
        expected[i].getValue(),
        actual[i].value,
        listName + ': value at position ' + i
      );
    }
  }

  private static Boolean containsOption(
    List<BookSearchController.Option> options,
    String value,
    String label
  ) {
    for (BookSearchController.Option option : options) {
      if (value.equals(option.value) && label.equals(option.label)) {
        return true;
      }
    }
    return false;
  }
}
