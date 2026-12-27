/**
 * @description Controller of the newEdition LWC («Nueva edición» screen). Runs with the
 * user's sharing and in user mode.
 */
public with sharing class NewEditionController {
  private static final Integer MAX_WORDS = 10;
  private static final Integer MIN_WORD_LENGTH = 2;
  private static final Integer PAGE_SIZE = 10;
  // One more than the page, to know whether there are more books.
  private static final Integer FETCH_LIMIT = PAGE_SIZE + 1;

  /** One book offered by the search: its Id, its title and its authors' names. */
  public class BookOption {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String title;
    @AuraEnabled
    public String authors;
  }

  /**
   * What a search returns. searched is false when text had no valid search word; hasMore
   * is true when more than 10 books match (the excluded ones do not count).
   */
  public class BookSearchResult {
    @AuraEnabled
    public Boolean searched = false;
    @AuraEnabled
    public List<BookOption> books = new List<BookOption>();
    @AuraEnabled
    public Boolean hasMore = false;
  }

  /** What saveEdition created; editionId is null when the edition was not created. */
  public class EditionSaveResult {
    @AuraEnabled
    public Id editionId;
    @AuraEnabled
    public List<String> errors = new List<String>();
  }

  /**
   * @description Creates an edition with its books and its copy through
   * BookService.createEdition, all or nothing.
   */
  @AuraEnabled
  public static EditionSaveResult saveEdition(
    Edition__c edition,
    List<Id> bookIds,
    Id shelfId
  ) {
    BookService.EditionResult created = BookService.createEdition(
      edition,
      bookIds,
      shelfId
    );
    EditionSaveResult result = new EditionSaveResult();
    result.editionId = created.editionId;
    result.errors = created.errors;
    return result;
  }

  /**
   * @description Books whose title, or whose authors' name or alias, contain every search
   * word of text, without the books in excludedIds. Read-only, in user mode.
   */
  @AuraEnabled
  public static BookSearchResult searchBooks(
    String text,
    List<Id> excludedIds
  ) {
    BookSearchResult result = new BookSearchResult();
    List<String> words = searchWords(text);
    if (words.isEmpty()) {
      return result;
    }
    result.searched = true;

    Set<Id> candidates = null;
    for (String word : words) {
      candidates = booksMatching(likePattern(word), candidates);
      if (candidates.isEmpty()) {
        return result;
      }
    }

    Set<Id> excluded = excludedIds == null
      ? new Set<Id>()
      : new Set<Id>(excludedIds);
    List<Book__c> books = [
      SELECT Id, Name
      FROM Book__c
      WHERE Id IN :candidates AND Id NOT IN :excluded
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC, CreatedDate ASC
      LIMIT :FETCH_LIMIT
    ];
    result.hasMore = books.size() > PAGE_SIZE;

    List<BookOption> options = new List<BookOption>();
    Set<Id> shownIds = new Set<Id>();
    for (Integer i = 0; i < books.size() && i < PAGE_SIZE; i++) {
      BookOption option = new BookOption();
      option.id = books[i].Id;
      option.title = books[i].Name;
      options.add(option);
      shownIds.add(books[i].Id);
    }
    Map<Id, List<String>> authorNames = authorNamesOf(shownIds);
    for (BookOption option : options) {
      List<String> names = authorNames.get(option.id);
      option.authors = names == null ? '' : String.join(names, ', ');
    }
    result.books = options;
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
   * The books that meet one search word, by title or by the name or alias of an author.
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
        'SELECT Id FROM Book__c WHERE Normalized_Name__c LIKE :pattern' +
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
    return ids;
  }

  /** The names of the authors of each book, by the author's normalized name. */
  private static Map<Id, List<String>> authorNamesOf(Set<Id> bookIds) {
    Map<Id, List<String>> names = new Map<Id, List<String>>();
    for (Book_Author__c link : [
      SELECT Book__c, Author__r.Name
      FROM Book_Author__c
      WHERE Book__c IN :bookIds
      WITH USER_MODE
      ORDER BY Author__r.Normalized_Name__c ASC, Author__r.Name ASC
    ]) {
      if (!names.containsKey(link.Book__c)) {
        names.put(link.Book__c, new List<String>());
      }
      names.get(link.Book__c).add(link.Author__r.Name);
    }
    return names;
  }
}
