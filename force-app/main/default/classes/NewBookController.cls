/**
 * @description Controller of the newBook LWC («Nuevo libro» screen). Runs with the user's
 * sharing and in user mode. It creates books only through BookService.createBook.
 */
public with sharing class NewBookController {
  /** One value of a dropdown or list. parentId and universeName are used by later tasks. */
  public class Option {
    @AuraEnabled
    public String label;
    @AuraEnabled
    public String value;
    @AuraEnabled
    public Id parentId;
    @AuraEnabled
    public String universeName;
  }

  /** Everything the screen needs to draw itself. */
  public class FormData {
    @AuraEnabled
    public List<Option> readingStatuses = new List<Option>();
    @AuraEnabled
    public List<Option> tags = new List<Option>();
    @AuraEnabled
    public List<Option> roles = new List<Option>();
    @AuraEnabled
    public List<Option> authors = new List<Option>();
    @AuraEnabled
    public List<Option> sagas = new List<Option>();
    @AuraEnabled
    public List<Option> universes = new List<Option>();
    @AuraEnabled
    public List<Option> editionTypes = new List<Option>();
    @AuraEnabled
    public List<Option> languages = new List<Option>();
    @AuraEnabled
    public List<Option> collections = new List<Option>();
    @AuraEnabled
    public List<Option> houses = new List<Option>();
    @AuraEnabled
    public List<Option> rooms = new List<Option>();
    @AuraEnabled
    public List<Option> bookcases = new List<Option>();
    @AuraEnabled
    public List<Option> shelves = new List<Option>();
  }

  /** An author link that was not saved, and why. */
  public class AuthorFailure {
    @AuraEnabled
    public Id authorId;
    @AuraEnabled
    public String message;
  }

  /** What saveBook created and, for what was not, why. */
  public class SaveResult {
    @AuraEnabled
    public Id bookId;
    @AuraEnabled
    public String bookName;
    @AuraEnabled
    public List<String> errors = new List<String>();
    @AuraEnabled
    public List<AuthorFailure> authorFailures = new List<AuthorFailure>();
    @AuraEnabled
    public Boolean defaultAuthorLinked = false;
    @AuraEnabled
    public List<String> editionErrors = new List<String>();
  }

  /** What saveEdition created; editionId is null when the edition was not created. */
  public class EditionSaveResult {
    @AuraEnabled
    public Id editionId;
    @AuraEnabled
    public List<String> errors = new List<String>();
  }

  /** What createOption created: the record and the whole list of its level, or the error. */
  public class CreateResult {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String error;
    @AuraEnabled
    public List<Option> options;
  }

  /**
   * An author named by Google Books or Open Library and, if the org has it, the Id of
   * that author. googleName holds the name, whichever service gave it.
   */
  public class AuthorProposal {
    @AuraEnabled
    public String googleName;
    @AuraEnabled
    public Id authorId;
  }

  /**
   * What searchIsbn read from Google Books or, failing that, Open Library. Missing values
   * are null; authors is never null.
   */
  public class IsbnResult {
    @AuraEnabled
    public String status;
    @AuraEnabled
    public String title;
    @AuraEnabled
    public String subtitle;
    @AuraEnabled
    public String description;
    @AuraEnabled
    public Integer pages;
    @AuraEnabled
    public String coverUrl;
    @AuraEnabled
    public String isbn;
    @AuraEnabled
    public String language;
    @AuraEnabled
    public List<AuthorProposal> authors = new List<AuthorProposal>();
  }

  private static final String DEFAULT_AUTHOR_CODE = 'VVAA';
  private static final Integer MAX_OPTIONS = 5000;
  private static final String STATUS_FOUND = 'FOUND';
  private static final String STATUS_NOT_FOUND = 'NOT_FOUND';
  private static final String STATUS_KO = 'KO';
  // Google's language codes the org has, as the API values of Edition__c.Languages__c.
  private static final Map<String, String> GOOGLE_LANGUAGES = new Map<String, String>{
    'es' => 'Spanish',
    'ca' => 'Catalan',
    'en' => 'English',
    'fr' => 'French',
    'la' => 'Latin'
  };

  /**
   * @description Active values of Book__c.Reading_Status__c, Book__c.Tags__c and
   * Book_Author__c.Role__c (field describe, org order) and the authors: VV.AA. first, the
   * rest by Normalized_Name__c. Read-only, in user mode.
   */
  @AuraEnabled
  public static FormData getFormData() {
    FormData data = new FormData();
    data.readingStatuses = activeOptions(
      Book__c.Reading_Status__c.getDescribe().getPicklistValues()
    );
    data.tags = activeOptions(
      Book__c.Tags__c.getDescribe().getPicklistValues()
    );
    data.roles = activeOptions(
      Book_Author__c.Role__c.getDescribe().getPicklistValues()
    );
    data.authors = authorOptions();
    data.sagas = sagaOptions();
    data.universes = universeOptions();
    data.editionTypes = activeOptions(
      Edition__c.Edition_Type__c.getDescribe().getPicklistValues()
    );
    data.languages = activeOptions(
      Edition__c.Languages__c.getDescribe().getPicklistValues()
    );
    data.collections = collectionOptions();
    data.houses = houseOptions();
    data.rooms = roomOptions();
    data.bookcases = bookcaseOptions();
    data.shelves = shelfOptions();
    return data;
  }

  /**
   * @description Creates the book through BookService.createBook and translates its
   * result. A book that is created is kept even if some author or the edition fails.
   * @param book Book fields.
   * @param authors Author links (Author__c, Role__c); may be null or empty.
   * @param edition Optional edition of the block.
   * @param shelfId Shelf of the copy of the block.
   * @return What was created and, for what was not, why.
   */
  @AuraEnabled
  public static SaveResult saveBook(
    Book__c book,
    List<Book_Author__c> authors,
    Edition__c edition,
    Id shelfId
  ) {
    BookService.BookResult created = BookService.createBook(
      book,
      authors,
      edition,
      shelfId
    );
    SaveResult result = new SaveResult();
    result.bookId = created.bookId;
    result.errors = created.errors;
    result.defaultAuthorLinked = created.defaultAuthorLinked;
    for (BookService.AuthorFailure source : created.authorFailures) {
      AuthorFailure failure = new AuthorFailure();
      failure.authorId = source.authorId;
      failure.message = source.message;
      result.authorFailures.add(failure);
    }
    if (created.edition != null) {
      result.editionErrors = created.edition.errors;
    }
    if (created.bookId != null) {
      result.bookName = [
        SELECT Name
        FROM Book__c
        WHERE Id = :created.bookId
        WITH USER_MODE
      ][0]
      .Name;
    }
    return result;
  }

  /**
   * @description Creates an edition with its copy for a book that already exists, through
   * BookService.createEdition, all or nothing.
   * @param edition Edition fields.
   * @param bookId Existing book of the edition.
   * @param shelfId Shelf of the copy.
   * @return The edition Id, or the error messages.
   */
  @AuraEnabled
  public static EditionSaveResult saveEdition(
    Edition__c edition,
    Id bookId,
    Id shelfId
  ) {
    BookService.EditionResult created = BookService.createEdition(
      edition,
      new List<Id>{ bookId },
      shelfId
    );
    EditionSaveResult result = new EditionSaveResult();
    result.editionId = created.editionId;
    result.errors = created.errors;
    return result;
  }

  /**
   * @description Creates one record of a level that the screen lets the owner create on
   * the fly, in user mode, and returns the whole list of that level.
   * @param objectApiName Author__c, Saga__c, Universe__c, Collection__c, House__c,
   * Room__c, Bookcase__c or Shelf__c; any other throws and creates nothing.
   * @param name Name of the new record.
   * @param parentId House, room, bookcase or universe of the new record; ignored by the rest.
   * @return The new record and its level's options, or the error.
   */
  @AuraEnabled
  public static CreateResult createOption(
    String objectApiName,
    String name,
    Id parentId
  ) {
    SObject record;
    switch on objectApiName {
      when 'Author__c' {
        record = new Author__c(Name = name);
      }
      when 'Saga__c' {
        record = new Saga__c(Name = name, Universe__c = parentId);
      }
      when 'Universe__c' {
        record = new Universe__c(Name = name);
      }
      when 'Collection__c' {
        record = new Collection__c(Name = name);
      }
      when 'House__c' {
        record = new House__c(Name = name);
      }
      when 'Room__c' {
        record = new Room__c(Name = name, House__c = parentId);
      }
      when 'Bookcase__c' {
        record = new Bookcase__c(Name = name, Room__c = parentId);
      }
      when 'Shelf__c' {
        record = new Shelf__c(Name = name, Bookcase__c = parentId);
      }
      when else {
        throw new AuraHandledException('Objeto no admitido.');
      }
    }

    CreateResult result = new CreateResult();
    Database.SaveResult saved = Database.insert(
      record,
      false,
      AccessLevel.USER_MODE
    );
    if (!saved.isSuccess()) {
      List<String> messages = new List<String>();
      for (Database.Error error : saved.getErrors()) {
        messages.add(error.getMessage());
      }
      result.error = String.join(messages, ' ');
      return result;
    }

    result.id = record.Id;
    result.options = levelOptions(objectApiName, parentId);
    for (Option created : result.options) {
      if (created.value == String.valueOf(record.Id)) {
        result.name = created.label;
      }
    }
    return result;
  }

  /**
   * @description Looks the ISBN up in Google Books through GoogleBooksService and reads
   * the first result; a book without cover gets the one of Open Library, if it has one.
   * If Google does not give the book, the data comes from Open Library. Never throws for
   * a bad answer of either: it comes back as KO.
   * @param isbn ISBN as typed, with or without hyphens and spaces.
   * @return FOUND with the data and the authors matched to the org; NOT_FOUND if both
   * answered and neither knows the ISBN; KO otherwise.
   */
  @AuraEnabled
  public static IsbnResult searchIsbn(String isbn) {
    GoogleBooksService.Result google = GoogleBooksService.searchByIsbn(isbn);
    Map<String, Object> volume = google.status == STATUS_FOUND
      ? firstVolumeInfo(google.body)
      : null;
    String cleaned = isbn == null ? '' : isbn.replaceAll('[\\s-]', '');
    if (volume == null) {
      return openLibraryResult(cleaned, google.status == STATUS_NOT_FOUND);
    }

    IsbnResult result = new IsbnResult();
    result.status = STATUS_FOUND;
    result.title = textOf(volume.get('title'));
    result.subtitle = textOf(volume.get('subtitle'));
    result.description = plainText(textOf(volume.get('description')));
    result.pages = integerOf(volume.get('pageCount'));
    result.coverUrl = coverOf(volume.get('imageLinks'));
    result.language = GOOGLE_LANGUAGES.get(textOf(volume.get('language')));
    result.isbn = cleaned;
    if (result.coverUrl == null) {
      result.coverUrl = OpenLibraryService.findCover(result.isbn).coverUrl;
    }
    result.authors = authorProposals(volume.get('authors'));
    return result;
  }

  // The answer when Google does not give the book. It is NOT_FOUND only if Google and Open
  // Library both answered that they do not know the ISBN.
  private static IsbnResult openLibraryResult(
    String isbn,
    Boolean unknownToGoogle
  ) {
    IsbnResult result = new IsbnResult();
    result.status = STATUS_KO;
    if (String.isEmpty(isbn)) {
      return result;
    }
    OpenLibraryService.Book book = OpenLibraryService.findBook(isbn);
    if (book.found) {
      result.status = STATUS_FOUND;
      result.title = book.title;
      result.subtitle = book.subtitle;
      result.pages = book.pages;
      result.coverUrl = book.coverUrl;
      result.isbn = isbn;
      result.authors = authorProposals(book.authorNames);
    } else if (book.answered && unknownToGoogle) {
      result.status = STATUS_NOT_FOUND;
    }
    return result;
  }

  // items[0].volumeInfo of Google's answer, or null if it cannot be read.
  // Public: FindCoversController reads Google's cover with the same rule.
  public static Map<String, Object> firstVolumeInfo(String body) {
    try {
      Object parsed = JSON.deserializeUntyped(body);
      if (!(parsed instanceof Map<String, Object>)) {
        return null;
      }
      Object items = ((Map<String, Object>) parsed).get('items');
      if (
        !(items instanceof List<Object>) || ((List<Object>) items).isEmpty()
      ) {
        return null;
      }
      Object first = ((List<Object>) items)[0];
      if (!(first instanceof Map<String, Object>)) {
        return null;
      }
      Object volume = ((Map<String, Object>) first).get('volumeInfo');
      return volume instanceof Map<String, Object>
        ? (Map<String, Object>) volume
        : null;
    } catch (JSONException e) {
      return null;
    }
  }

  // A non-blank String, trimmed; anything else is null.
  private static String textOf(Object value) {
    if (!(value instanceof String)) {
      return null;
    }
    String text = ((String) value).trim();
    return String.isEmpty(text) ? null : text;
  }

  private static Integer integerOf(Object value) {
    if (value instanceof Integer) {
      return (Integer) value;
    }
    if (value instanceof Decimal) {
      return ((Decimal) value).intValue();
    }
    return null;
  }

  // Google's description comes with HTML: paragraphs and line breaks become new lines,
  // any other tag is dropped.
  private static String plainText(String html) {
    if (html == null) {
      return null;
    }
    String text = html.replaceAll('(?i)<br\\s*/?>|</p>', '\n')
      .replaceAll('<[^>]*>', '')
      .trim();
    return String.isEmpty(text) ? null : text;
  }

  // thumbnail, or smallThumbnail if there is none, always over https.
  public static String coverOf(Object imageLinks) {
    if (!(imageLinks instanceof Map<String, Object>)) {
      return null;
    }
    Map<String, Object> links = (Map<String, Object>) imageLinks;
    String url = textOf(links.get('thumbnail'));
    if (url == null) {
      url = textOf(links.get('smallThumbnail'));
    }
    return url?.replaceFirst('^(?i)http://', 'https://');
  }

  // One proposal per name the service gives, in its order. Each is matched to an author of the
  // org by normalized name; if none, by normalized alias, only when exactly one author has it.
  private static List<AuthorProposal> authorProposals(Object names) {
    List<AuthorProposal> proposals = new List<AuthorProposal>();
    if (!(names instanceof List<Object>)) {
      return proposals;
    }
    Set<String> keys = new Set<String>();
    for (Object entry : (List<Object>) names) {
      String name = entry instanceof String ? (String) entry : null;
      if (String.isBlank(name)) {
        continue;
      }
      AuthorProposal proposal = new AuthorProposal();
      proposal.googleName = name;
      proposals.add(proposal);
      keys.add(TextNormalizer.normalize(name));
    }
    if (proposals.isEmpty()) {
      return proposals;
    }

    Map<String, Id> byName = new Map<String, Id>();
    for (Author__c author : [
      SELECT Normalized_Name__c
      FROM Author__c
      WHERE Normalized_Name__c IN :keys
      WITH USER_MODE
      LIMIT :MAX_OPTIONS
    ]) {
      byName.put(author.Normalized_Name__c, author.Id);
    }

    Set<String> unmatched = keys.clone();
    unmatched.removeAll(byName.keySet());
    Map<String, List<Id>> byAlias = new Map<String, List<Id>>();
    if (!unmatched.isEmpty()) {
      for (Author__c author : [
        SELECT Normalized_Alias__c
        FROM Author__c
        WHERE Normalized_Alias__c IN :unmatched
        WITH USER_MODE
        LIMIT :MAX_OPTIONS
      ]) {
        if (!byAlias.containsKey(author.Normalized_Alias__c)) {
          byAlias.put(author.Normalized_Alias__c, new List<Id>());
        }
        byAlias.get(author.Normalized_Alias__c).add(author.Id);
      }
    }

    for (AuthorProposal proposal : proposals) {
      String key = TextNormalizer.normalize(proposal.googleName);
      if (byName.containsKey(key)) {
        proposal.authorId = byName.get(key);
      } else if (byAlias.containsKey(key) && byAlias.get(key).size() == 1) {
        proposal.authorId = byAlias.get(key)[0];
      }
    }
    return proposals;
  }

  // The whole list of the level of `objectApiName`, as getFormData builds it; for room,
  // bookcase and shelf only the children of `parentId`.
  private static List<Option> levelOptions(String objectApiName, Id parentId) {
    switch on objectApiName {
      when 'Author__c' {
        return authorOptions();
      }
      when 'Saga__c' {
        return sagaOptions();
      }
      when 'Universe__c' {
        return universeOptions();
      }
      when 'Collection__c' {
        return collectionOptions();
      }
      when 'House__c' {
        return houseOptions();
      }
      when 'Room__c' {
        return roomOptions(parentId);
      }
      when 'Bookcase__c' {
        return bookcaseOptions(parentId);
      }
      when else {
        return shelfOptions(parentId);
      }
    }
  }

  private static List<Option> activeOptions(
    List<Schema.PicklistEntry> entries
  ) {
    List<Option> options = new List<Option>();
    for (Schema.PicklistEntry entry : entries) {
      if (entry.isActive()) {
        options.add(option(entry.getLabel(), entry.getValue()));
      }
    }
    return options;
  }

  private static List<Option> authorOptions() {
    List<Option> options = new List<Option>();
    for (Author__c author : [
      SELECT Name
      FROM Author__c
      WHERE Code__c = :DEFAULT_AUTHOR_CODE
      WITH USER_MODE
      LIMIT 1
    ]) {
      options.add(option(author.Name, author.Id));
    }
    for (Author__c author : [
      SELECT Name
      FROM Author__c
      WHERE Code__c != :DEFAULT_AUTHOR_CODE
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      options.add(option(author.Name, author.Id));
    }
    return options;
  }

  private static List<Option> sagaOptions() {
    List<Option> options = new List<Option>();
    for (Saga__c saga : [
      SELECT Name, Universe__r.Name
      FROM Saga__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      Option sagaOption = option(saga.Name, saga.Id);
      sagaOption.universeName = saga.Universe__r?.Name;
      options.add(sagaOption);
    }
    return options;
  }

  private static List<Option> universeOptions() {
    List<Option> options = new List<Option>();
    for (Universe__c universe : [
      SELECT Name
      FROM Universe__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      options.add(option(universe.Name, universe.Id));
    }
    return options;
  }

  private static List<Option> collectionOptions() {
    List<Option> options = new List<Option>();
    for (Collection__c collection : [
      SELECT Name
      FROM Collection__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      options.add(option(collection.Name, collection.Id));
    }
    return options;
  }

  private static List<Option> houseOptions() {
    List<Option> options = new List<Option>();
    for (House__c house : [
      SELECT Name
      FROM House__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      options.add(option(house.Name, house.Id));
    }
    return options;
  }

  private static List<Option> roomOptions() {
    return roomOptions(
      [
        SELECT Name, House__c
        FROM Room__c
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> roomOptions(Id houseId) {
    return roomOptions(
      [
        SELECT Name, House__c
        FROM Room__c
        WHERE House__c = :houseId
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> roomOptions(List<Room__c> rooms) {
    List<Option> options = new List<Option>();
    for (Room__c room : rooms) {
      Option roomOption = option(room.Name, room.Id);
      roomOption.parentId = room.House__c;
      options.add(roomOption);
    }
    return options;
  }

  private static List<Option> bookcaseOptions() {
    return bookcaseOptions(
      [
        SELECT Name, Room__c
        FROM Bookcase__c
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> bookcaseOptions(Id roomId) {
    return bookcaseOptions(
      [
        SELECT Name, Room__c
        FROM Bookcase__c
        WHERE Room__c = :roomId
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> bookcaseOptions(List<Bookcase__c> bookcases) {
    List<Option> options = new List<Option>();
    for (Bookcase__c bookcase : bookcases) {
      Option bookcaseOption = option(bookcase.Name, bookcase.Id);
      bookcaseOption.parentId = bookcase.Room__c;
      options.add(bookcaseOption);
    }
    return options;
  }

  private static List<Option> shelfOptions() {
    return shelfOptions(
      [
        SELECT Name, Bookcase__c
        FROM Shelf__c
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> shelfOptions(Id bookcaseId) {
    return shelfOptions(
      [
        SELECT Name, Bookcase__c
        FROM Shelf__c
        WHERE Bookcase__c = :bookcaseId
        WITH USER_MODE
        ORDER BY Normalized_Name__c ASC, Name ASC
        LIMIT :MAX_OPTIONS
      ]
    );
  }

  private static List<Option> shelfOptions(List<Shelf__c> shelves) {
    List<Option> options = new List<Option>();
    for (Shelf__c shelf : shelves) {
      Option shelfOption = option(shelf.Name, shelf.Id);
      shelfOption.parentId = shelf.Bookcase__c;
      options.add(shelfOption);
    }
    return options;
  }

  private static Option option(String label, String value) {
    Option result = new Option();
    result.label = label;
    result.value = value;
    return result;
  }
}
