/**
 * @description Read-only controller of the bookSearch LWC (Library_Home page).
 * Runs with the user's sharing and in user mode: it never writes anything.
 */
public with sharing class BookSearchController {
  private static final Integer MAX_WORDS = 10;
  private static final Integer MIN_WORD_LENGTH = 2;
  private static final Integer PAGE_SIZE = 50;
  private static final String DEFAULT_COVER = '/resource/Default_Cover';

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

  /** One book of the gallery. */
  public class BookCard {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String coverUrl;
  }

  /** What a search returns: the real total and at most the first 50 books. */
  public class SearchResult {
    @AuraEnabled
    public Integer total = 0;
    @AuraEnabled
    public List<BookCard> books = new List<BookCard>();
  }

  /**
   * @description Books that match every search word of text, the tag and the language
   * (null or blank = «Todas» / «Todos»). With no word and no filter it returns nothing.
   * Read-only, in user mode.
   */
  @AuraEnabled
  public static SearchResult search(String text, String tag, String language) {
    SearchResult result = new SearchResult();
    List<String> words = searchWords(text);
    String tagValue = String.isBlank(tag) ? null : tag;
    String languageValue = String.isBlank(language) ? null : language;
    if (words.isEmpty() && tagValue == null && languageValue == null) {
      return result;
    }

    Map<String, Object> binds = new Map<String, Object>();
    Set<Id> candidates = null;
    for (String word : words) {
      candidates = booksMatching(likePattern(word), candidates);
      if (candidates.isEmpty()) {
        return result;
      }
    }
    if (candidates != null) {
      binds.put('candidates', candidates);
    }
    if (tagValue != null) {
      binds.put('tag', tagValue);
    }
    if (languageValue != null) {
      binds.put('language', languageValue);
    }
    String filter = booksWhere(binds);
    List<Book__c> books = (List<Book__c>) Database.queryWithBinds(
      'SELECT Id, Name, (SELECT Edition__r.Cover_URL__c FROM Book_Editions__r ' +
        'WHERE Is_Default__c = true LIMIT 1) FROM Book__c' +
        filter +
        ' ORDER BY Normalized_Name__c ASC, Name ASC, CreatedDate ASC LIMIT ' +
        PAGE_SIZE,
      binds,
      AccessLevel.USER_MODE
    );
    result.total = Database.countQueryWithBinds(
      'SELECT COUNT() FROM Book__c' + filter,
      binds,
      AccessLevel.USER_MODE
    );
    for (Book__c book : books) {
      result.books.add(toCard(book));
    }
    return result;
  }

  /** The search words: normalized, without edge signs, at least 2 characters, the first 10. */
  private static List<String> searchWords(String text) {
    List<String> words = new List<String>();
    String normalized = TextNormalizer.normalizeSearch(text);
    if (normalized == null) {
      return words;
    }
    for (String piece : normalized.split(' ')) {
      String word = TextNormalizer.stripSigns(piece);
      if (word.length() >= MIN_WORD_LENGTH) {
        words.add(word);
        if (words.size() == MAX_WORDS) {
          break;
        }
      }
    }
    return words;
  }

  /** LIKE «contains» pattern: the word is escaped (\ first, then % and _) so nothing is a wildcard. */
  private static String likePattern(String word) {
    return '%' +
      word.replace('\\', '\\\\').replace('%', '\\%').replace('_', '\\_') +
      '%';
  }

  /**
   * The books that meet one search word, by title, saga, universe, author or collection.
   * From the second word on, only among the books that are still candidates.
   */
  private static Set<Id> booksMatching(String pattern, Set<Id> candidates) {
    Map<String, Object> binds = new Map<String, Object>{ 'pattern' => pattern };
    String onBook = '';
    String onLink = '';
    if (candidates != null) {
      binds.put('candidates', candidates);
      onBook = ' AND Id IN :candidates';
      onLink = ' AND Book__c IN :candidates';
    }

    Set<Id> ids = new Set<Id>();
    for (
      SObject row : Database.queryWithBinds(
        'SELECT Id FROM Book__c WHERE (Normalized_Name__c LIKE :pattern ' +
          'OR Saga__r.Normalized_Name__c LIKE :pattern ' +
          'OR Universe__r.Normalized_Name__c LIKE :pattern ' +
          'OR Saga__r.Universe__r.Normalized_Name__c LIKE :pattern)' +
          onBook,
        binds,
        AccessLevel.USER_MODE
      )
    ) {
      ids.add(row.Id);
    }
    for (
      SObject row : Database.queryWithBinds(
        'SELECT Book__c FROM Book_Author__c WHERE ' +
          '(Author__r.Normalized_Name__c LIKE :pattern ' +
          'OR Author__r.Normalized_Alias__c LIKE :pattern)' +
          onLink,
        binds,
        AccessLevel.USER_MODE
      )
    ) {
      ids.add((Id) row.get('Book__c'));
    }
    for (
      SObject row : Database.queryWithBinds(
        'SELECT Book__c FROM Book_Edition__c WHERE ' +
          'Edition__r.Collection__r.Normalized_Name__c LIKE :pattern' +
          onLink,
        binds,
        AccessLevel.USER_MODE
      )
    ) {
      ids.add((Id) row.get('Book__c'));
    }
    return ids;
  }

  /**
   * WHERE of the list and of the count. One condition per bind present (candidates from the
   * words, tag, language), joined with AND. At most one semi-join (language).
   */
  private static String booksWhere(Map<String, Object> binds) {
    List<String> conditions = new List<String>();
    if (binds.containsKey('candidates')) {
      conditions.add('Id IN :candidates');
    }
    if (binds.containsKey('tag')) {
      conditions.add('Tags__c INCLUDES (:tag)');
    }
    if (binds.containsKey('language')) {
      conditions.add(
        'Id IN (SELECT Book__c FROM Book_Edition__c WHERE Edition__r.Languages__c INCLUDES (:language))'
      );
    }
    return ' WHERE ' + String.join(conditions, ' AND ');
  }

  private static BookCard toCard(Book__c book) {
    BookCard card = new BookCard();
    card.id = book.Id;
    card.name = book.Name;
    card.coverUrl = DEFAULT_COVER;
    // Misma regla que la fórmula Edition__c.Cover__c: si cambia la fórmula, cambia esto
    if (!book.Book_Editions__r.isEmpty()) {
      String url = book.Book_Editions__r[0].Edition__r.Cover_URL__c;
      if (String.isNotBlank(url)) {
        card.coverUrl = url;
      }
    }
    return card;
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
