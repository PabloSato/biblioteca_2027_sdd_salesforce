/**
 * Creates a book (with its authors and optionally one edition with one copy) or an
 * edition over existing books. It never throws: every failure comes back in the result.
 * Its own Book__c / Edition__c inserts bypass the insert guards through
 * BookHandler / EditionHandler.serviceInsertInProgress, never through the skip flags.
 */
public with sharing class BookService {
  private static final String DEFAULT_AUTHOR_MISSING_MESSAGE = 'No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.';
  private static final String NO_BOOKS_MESSAGE = 'Indica al menos un libro para la edición.';
  private static final String NO_SHELF_MESSAGE = 'Indica la balda donde está la copia.';
  private static final String DEFAULT_ROLE = 'Author';

  private static final List<SObjectField> BOOK_FIELDS = new List<SObjectField>{
    Book__c.Name,
    Book__c.Subtitle__c,
    Book__c.Synopsis__c,
    Book__c.Tags__c,
    Book__c.Is_Comic__c,
    Book__c.Reading_Status__c,
    Book__c.Saga__c,
    Book__c.Saga_Number__c,
    Book__c.Saga_Number_End__c,
    Book__c.Universe__c
  };

  private static final List<SObjectField> EDITION_FIELDS = new List<SObjectField>{
    Edition__c.Name,
    Edition__c.ISBN__c,
    Edition__c.Pages__c,
    Edition__c.Edition_Type__c,
    Edition__c.Languages__c,
    Edition__c.Collection__c,
    Edition__c.Collection_Number__c,
    Edition__c.Cover_URL__c
  };

  public class BookResult {
    public Id bookId;
    public List<String> errors = new List<String>();
    public List<AuthorFailure> authorFailures = new List<AuthorFailure>();
    public Boolean defaultAuthorLinked = false;
    public EditionResult edition;
  }

  public class EditionResult {
    public Id editionId;
    public Id copyId;
    public List<String> errors = new List<String>();
  }

  public class AuthorFailure {
    public Id authorId;
    public String role;
    public String message;
  }

  /**
   * @description Creates one book, its author links and, if an edition is passed, the
   * edition block (edition, Book_Edition__c and one copy) for that book. If any author
   * link fails because that author already has another book with the same title,
   * subtitle and comic checkbox (BookAuthorHandler.combinationKey), the whole creation
   * is undone: no book, links or edition, an empty bookId, and the duplicate message of
   * each clashing author in errors and authorFailures. Other link failures keep the book
   * and the remaining links.
   * @param book Book fields (only the contract fields are copied).
   * @param authors Author links to create; may be null or empty.
   * @param edition Optional edition fields for the block.
   * @param shelfId Shelf of the copy of the block.
   * @return What was created and, for what was not, why. Never throws.
   */
  public static BookResult createBook(
    Book__c book,
    List<Book_Author__c> authors,
    Edition__c edition,
    Id shelfId
  ) {
    Savepoint savepoint = Database.setSavepoint();
    try {
      return buildBook(book, authors, edition, shelfId, savepoint);
    } catch (Exception e) {
      Database.rollback(savepoint);
      BookResult failed = new BookResult();
      failed.errors.add(e.getMessage());
      return failed;
    }
  }

  /**
   * @description Creates one edition with one Book_Edition__c per book and one copy, all
   * or nothing.
   * @param edition Edition fields (only the contract fields are copied).
   * @param bookIds Existing books of the edition.
   * @param shelfId Shelf of the copy.
   * @return The edition and copy Ids, or the error messages. Never throws.
   */
  public static EditionResult createEdition(
    Edition__c edition,
    List<Id> bookIds,
    Id shelfId
  ) {
    return createBlock(edition, bookIds, shelfId);
  }

  private static BookResult buildBook(
    Book__c book,
    List<Book_Author__c> authors,
    Edition__c edition,
    Id shelfId,
    Savepoint savepoint
  ) {
    BookResult result = new BookResult();
    Book__c newBook = (Book__c) copyFields(book, new Book__c(), BOOK_FIELDS);
    Database.SaveResult bookSave;
    BookHandler.serviceInsertInProgress = true;
    try {
      bookSave = Database.insert(newBook, false, AccessLevel.USER_MODE);
    } finally {
      BookHandler.serviceInsertInProgress = false;
    }
    if (!bookSave.isSuccess()) {
      result.errors = messages(bookSave.getErrors());
      return result;
    }

    BookAuthorHandler.duplicateTitleRejections.clear();
    List<AuthorFailure> duplicateFailures = new List<AuthorFailure>();
    Integer saved = insertAuthorLinks(
      newBook.Id,
      authors,
      result,
      duplicateFailures
    );
    if (!duplicateFailures.isEmpty()) {
      Database.rollback(savepoint);
      result.authorFailures = duplicateFailures;
      for (AuthorFailure failure : duplicateFailures) {
        result.errors.add(failure.message);
      }
      return result;
    }
    if (saved == 0 && !linkDefaultAuthor(newBook.Id)) {
      Database.rollback(savepoint);
      result.errors.add(DEFAULT_AUTHOR_MISSING_MESSAGE);
      return result;
    }
    result.defaultAuthorLinked = saved == 0;
    result.bookId = newBook.Id;
    if (edition != null) {
      result.edition = createBlock(
        edition,
        new List<Id>{ newBook.Id },
        shelfId
      );
    }
    return result;
  }

  /**
   * Inserts the author links in one partial DML, records each failure and returns how
   * many links were saved. A failure caused by the duplicate-book rule (found through
   * BookAuthorHandler.duplicateTitleRejections) goes to duplicateFailures instead, once
   * per author.
   */
  private static Integer insertAuthorLinks(
    Id bookId,
    List<Book_Author__c> authors,
    BookResult result,
    List<AuthorFailure> duplicateFailures
  ) {
    List<Book_Author__c> links = new List<Book_Author__c>();
    for (
      Book_Author__c author : authors == null
        ? new List<Book_Author__c>()
        : authors
    ) {
      if (author != null) {
        links.add(
          new Book_Author__c(
            Book__c = bookId,
            Author__c = author.Author__c,
            Role__c = String.isBlank(author.Role__c)
              ? DEFAULT_ROLE
              : author.Role__c
          )
        );
      }
    }
    List<Database.SaveResult> saves = Database.insert(
      links,
      false,
      AccessLevel.USER_MODE
    );
    Integer saved = 0;
    Set<String> duplicateKeys = new Set<String>();
    for (Integer i = 0; i < saves.size(); i++) {
      if (saves[i].isSuccess()) {
        saved++;
        continue;
      }
      AuthorFailure failure = new AuthorFailure();
      failure.authorId = links[i].Author__c;
      failure.role = links[i].Role__c;
      failure.message = String.join(messages(saves[i].getErrors()), ' ');
      String key =
        String.valueOf(bookId) +
        '|' +
        String.valueOf(links[i].Author__c);
      if (
        BookAuthorHandler.duplicateTitleRejections.containsKey(key) &&
        duplicateKeys.add(key)
      ) {
        failure.message = BookAuthorHandler.duplicateTitleRejections.get(key);
        duplicateFailures.add(failure);
      } else {
        result.authorFailures.add(failure);
      }
    }
    return saved;
  }

  /** @return True when VV.AA. exists and its link to the book was saved. */
  private static Boolean linkDefaultAuthor(Id bookId) {
    Id defaultAuthorId = BookAuthorHandler.findDefaultAuthorId();
    if (defaultAuthorId == null) {
      return false;
    }
    Database.SaveResult save = Database.insert(
      new Book_Author__c(
        Book__c = bookId,
        Author__c = defaultAuthorId,
        Role__c = DEFAULT_ROLE
      ),
      false,
      AccessLevel.USER_MODE
    );
    return save.isSuccess();
  }

  /**
   * The edition block shared by createBook and createEdition: edition, one
   * Book_Edition__c per book and one copy, all or nothing.
   */
  private static EditionResult createBlock(
    Edition__c edition,
    List<Id> bookIds,
    Id shelfId
  ) {
    EditionResult result = new EditionResult();
    if (bookIds == null || bookIds.isEmpty()) {
      result.errors.add(NO_BOOKS_MESSAGE);
    }
    if (shelfId == null) {
      result.errors.add(NO_SHELF_MESSAGE);
    }
    if (!result.errors.isEmpty()) {
      return result;
    }
    Savepoint savepoint = Database.setSavepoint();
    try {
      insertBlock(edition, bookIds, shelfId, result);
    } catch (Exception e) {
      result = new EditionResult();
      result.errors.add(e.getMessage());
    }
    if (!result.errors.isEmpty()) {
      Database.rollback(savepoint);
      result.editionId = null;
      result.copyId = null;
    }
    return result;
  }

  /** Runs the three inserts of the block; stops at the first step that fails. */
  private static void insertBlock(
    Edition__c edition,
    List<Id> bookIds,
    Id shelfId,
    EditionResult result
  ) {
    Edition__c newEdition = (Edition__c) copyFields(
      edition,
      new Edition__c(),
      EDITION_FIELDS
    );
    Database.SaveResult editionSave;
    EditionHandler.serviceInsertInProgress = true;
    try {
      editionSave = Database.insert(newEdition, false, AccessLevel.USER_MODE);
    } finally {
      EditionHandler.serviceInsertInProgress = false;
    }
    if (!editionSave.isSuccess()) {
      result.errors = messages(editionSave.getErrors());
      return;
    }

    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Id bookId : bookIds) {
      links.add(
        new Book_Edition__c(Book__c = bookId, Edition__c = newEdition.Id)
      );
    }
    result.errors = failedMessages(
      Database.insert(links, false, AccessLevel.USER_MODE)
    );
    if (!result.errors.isEmpty()) {
      return;
    }

    Copy__c copy = new Copy__c(Edition__c = newEdition.Id, Shelf__c = shelfId);
    Database.SaveResult copySave = Database.insert(
      copy,
      false,
      AccessLevel.USER_MODE
    );
    if (!copySave.isSuccess()) {
      result.errors = messages(copySave.getErrors());
      return;
    }
    result.editionId = newEdition.Id;
    result.copyId = copy.Id;
  }

  /** Copies the listed fields that are not null from source (may be null) to target. */
  private static SObject copyFields(
    SObject source,
    SObject target,
    List<SObjectField> fields
  ) {
    if (source != null) {
      for (SObjectField field : fields) {
        Object value = source.get(field);
        if (value != null) {
          target.put(field, value);
        }
      }
    }
    return target;
  }

  private static List<String> failedMessages(List<Database.SaveResult> saves) {
    List<String> result = new List<String>();
    for (Database.SaveResult save : saves) {
      if (!save.isSuccess()) {
        result.addAll(messages(save.getErrors()));
      }
    }
    return result;
  }

  private static List<String> messages(List<Database.Error> errors) {
    List<String> result = new List<String>();
    for (Database.Error error : errors) {
      result.add(error.getMessage());
    }
    return result;
  }
}
