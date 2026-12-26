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

  private static final String DEFAULT_AUTHOR_CODE = 'VVAA';
  private static final Integer MAX_OPTIONS = 5000;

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
    List<Option> options = new List<Option>();
    for (Room__c room : [
      SELECT Name, House__c
      FROM Room__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      Option roomOption = option(room.Name, room.Id);
      roomOption.parentId = room.House__c;
      options.add(roomOption);
    }
    return options;
  }

  private static List<Option> bookcaseOptions() {
    List<Option> options = new List<Option>();
    for (Bookcase__c bookcase : [
      SELECT Name, Room__c
      FROM Bookcase__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
      Option bookcaseOption = option(bookcase.Name, bookcase.Id);
      bookcaseOption.parentId = bookcase.Room__c;
      options.add(bookcaseOption);
    }
    return options;
  }

  private static List<Option> shelfOptions() {
    List<Option> options = new List<Option>();
    for (Shelf__c shelf : [
      SELECT Name, Bookcase__c
      FROM Shelf__c
      WITH USER_MODE
      ORDER BY Normalized_Name__c ASC, Name ASC
      LIMIT :MAX_OPTIONS
    ]) {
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
