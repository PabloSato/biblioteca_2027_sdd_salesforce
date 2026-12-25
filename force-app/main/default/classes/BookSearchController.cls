/**
 * @description Read-only controller of the bookSearch LWC (Library_Home page).
 * Runs with the user's sharing and in user mode: it never writes anything.
 */
public with sharing class BookSearchController {
  /** One value of a dropdown: its label and its API value. */
  public class Option {
    @AuraEnabled
    public String label;
    @AuraEnabled
    public String value;

    public Option(String label, String value) {
      this.label = label;
      this.value = value;
    }
  }

  /** The values of the Etiqueta and Idioma dropdowns, without «Todas» / «Todos». */
  public class FilterOptions {
    @AuraEnabled
    public List<Option> tags = new List<Option>();
    @AuraEnabled
    public List<Option> languages = new List<Option>();
  }

  /**
   * @description Active values of Book__c.Tags__c and Edition__c.Languages__c, in the
   * org's order, read from the field describe (no SOQL).
   */
  @AuraEnabled
  public static FilterOptions getFilterOptions() {
    FilterOptions result = new FilterOptions();
    result.tags = activeOptions(
      Book__c.Tags__c.getDescribe().getPicklistValues()
    );
    result.languages = activeOptions(
      Edition__c.Languages__c.getDescribe().getPicklistValues()
    );
    return result;
  }

  private static List<Option> activeOptions(
    List<Schema.PicklistEntry> entries
  ) {
    List<Option> options = new List<Option>();
    for (Schema.PicklistEntry entry : entries) {
      if (entry.isActive()) {
        options.add(new Option(entry.getLabel(), entry.getValue()));
      }
    }
    return options;
  }
}
