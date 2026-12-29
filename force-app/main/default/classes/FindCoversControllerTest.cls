@IsTest
private class FindCoversControllerTest {
  private static final String ISBN_A = '9788401462238';
  private static final String ISBN_B = '9788437604947';
  private static final String GOOGLE_COVER_HTTP = 'http://books.google.com/t.jpg';
  private static final String GOOGLE_COVER_HTTPS = 'https://books.google.com/t.jpg';
  private static final String OL_COVER_A = 'https://covers.openlibrary.org/b/id/1046541-L.jpg';
  private static final String OL_COVER_B = 'https://covers.openlibrary.org/b/id/2000002-L.jpg';
  private static final String OLD_COVER = 'https://example.com/old.jpg';
  private static final String GOOGLE_UNKNOWN = '{"totalItems":0}';
  private static final String GOOGLE_WITHOUT_COVER = '{"totalItems":1,"items":[{"volumeInfo":{"title":"T"}}]}';

  // Answers by service and ISBN. By default neither service knows the ISBN.
  private class CoverMock implements HttpCalloutMock {
    public List<HttpRequest> requests = new List<HttpRequest>();
    private Map<String, Integer> googleCodes = new Map<String, Integer>();
    private Map<String, String> googleBodies = new Map<String, String>();
    private Map<String, String> openLibraryBodies = new Map<String, String>();
    private Map<String, Integer> openLibraryCodes = new Map<String, Integer>();

    public void openLibraryStatus(String isbn, Integer code) {
      openLibraryCodes.put(isbn, code);
    }

    public void google(String isbn, Integer code, String body) {
      googleCodes.put(isbn, code);
      googleBodies.put(isbn, body);
    }

    public void openLibrary(String isbn, String coverUrl) {
      openLibraryBodies.put(
        isbn,
        '{"ISBN:' + isbn + '":{"cover":{"large":"' + coverUrl + '"}}}'
      );
    }

    public HttpResponse respond(HttpRequest req) {
      requests.add(req);
      String endpoint = req.getEndpoint();
      Boolean isOpenLibrary = endpoint.startsWith('callout:OpenLibrary');
      Integer code = 200;
      String body = isOpenLibrary ? '{}' : GOOGLE_UNKNOWN;
      for (String isbn : new List<String>{ ISBN_A, ISBN_B }) {
        if (!endpoint.contains(isbn)) {
          continue;
        }
        if (isOpenLibrary && openLibraryCodes.containsKey(isbn)) {
          code = openLibraryCodes.get(isbn);
        }
        if (isOpenLibrary && openLibraryBodies.containsKey(isbn)) {
          body = openLibraryBodies.get(isbn);
        } else if (!isOpenLibrary && googleCodes.containsKey(isbn)) {
          code = googleCodes.get(isbn);
          body = googleBodies.get(isbn);
        }
      }
      HttpResponse res = new HttpResponse();
      res.setStatusCode(code);
      res.setBody(body);
      return res;
    }

    public Integer openLibraryRequests() {
      Integer total = 0;
      for (HttpRequest req : requests) {
        if (req.getEndpoint().startsWith('callout:OpenLibrary')) {
          total++;
        }
      }
      return total;
    }
  }

  private static Edition__c newEdition(
    String name,
    String isbn,
    String coverUrl
  ) {
    return new Edition__c(
      Name = name,
      Pages__c = 300,
      Edition_Type__c = 'Pocket',
      ISBN__c = isbn,
      Cover_URL__c = coverUrl,
      Skip_Copy_Guard__c = true
    );
  }

  private static Book__c newBook(String name) {
    return new Book__c(Name = name, Skip_Author_Guard__c = true);
  }

  private static Id insertBookWith(List<Edition__c> editions) {
    TestDataFactory.insertDefaultAuthor();
    Book__c book = newBook('Book With Editions');
    insert book;
    insert editions;
    List<Book_Edition__c> links = new List<Book_Edition__c>();
    for (Edition__c edition : editions) {
      links.add(
        new Book_Edition__c(Book__c = book.Id, Edition__c = edition.Id)
      );
    }
    insert links;
    return book.Id;
  }

  private static FindCoversController.Result find(Id bookId, CoverMock mock) {
    Test.setMock(HttpCalloutMock.class, mock);
    Test.startTest();
    FindCoversController.Result result = FindCoversController.findCovers(
      bookId
    );
    Test.stopTest();
    Assert.isNotNull(result, 'A result is always returned');
    return result;
  }

  private static String coverOf(Edition__c edition) {
    return [SELECT Cover_URL__c FROM Edition__c WHERE Id = :edition.Id]
    .Cover_URL__c;
  }

  @IsTest
  static void c1SavesGoogleCoverOverHttpsWithoutAskingOpenLibrary() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    CoverMock mock = new CoverMock();
    mock.google(
      ISBN_A,
      200,
      '{"totalItems":1,"items":[{"volumeInfo":{"title":"T","imageLinks":{"thumbnail":"' +
        GOOGLE_COVER_HTTP +
        '"}}}]}'
    );
    mock.openLibrary(ISBN_A, OL_COVER_A);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(1, result.found, 'found');
    Assert.areEqual(false, result.incomplete, 'incomplete');
    Assert.areEqual(GOOGLE_COVER_HTTPS, coverOf(edition), 'Cover_URL__c');
    Assert.areEqual(0, mock.openLibraryRequests(), 'Open Library requests');
  }

  @IsTest
  static void c2SavesOpenLibraryCoverWhenGoogleHasNone() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    CoverMock mock = new CoverMock();
    mock.google(ISBN_A, 200, GOOGLE_WITHOUT_COVER);
    mock.openLibrary(ISBN_A, OL_COVER_A);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(1, result.found, 'found');
    Assert.areEqual(OL_COVER_A, coverOf(edition), 'Cover_URL__c');
  }

  @IsTest
  static void c3AsksOpenLibraryWhenGoogleDoesNotKnowOrDoesNotAnswer() {
    Edition__c unknown = newEdition('Edition A', ISBN_A, null);
    Edition__c failed = newEdition('Edition B', ISBN_B, null);
    Id bookId = insertBookWith(new List<Edition__c>{ unknown, failed });
    CoverMock mock = new CoverMock();
    mock.google(ISBN_A, 200, GOOGLE_UNKNOWN);
    mock.google(ISBN_B, 503, '');
    mock.openLibrary(ISBN_A, OL_COVER_A);
    mock.openLibrary(ISBN_B, OL_COVER_B);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(2, result.searched, 'searched');
    Assert.areEqual(2, result.found, 'found');
    Assert.areEqual(OL_COVER_A, coverOf(unknown), 'Cover of the unknown ISBN');
    Assert.areEqual(OL_COVER_B, coverOf(failed), 'Cover after HTTP 503');
  }

  @IsTest
  static void c4MakesNoRequestWhenNoEditionOfTheBookNeedsACover() {
    Edition__c covered = newEdition('Edition A', ISBN_A, OLD_COVER);
    Edition__c noIsbn = newEdition('Edition B', null, null);
    Id bookId = insertBookWith(new List<Edition__c>{ covered, noIsbn });
    Book__c otherBook = newBook('Other Book');
    insert otherBook;
    Edition__c other = newEdition('Edition C', ISBN_B, null);
    insert other;
    insert new Book_Edition__c(Book__c = otherBook.Id, Edition__c = other.Id);
    CoverMock mock = new CoverMock();
    mock.openLibrary(ISBN_A, OL_COVER_A);
    mock.openLibrary(ISBN_B, OL_COVER_B);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(0, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(false, result.incomplete, 'incomplete');
    Assert.areEqual(0, mock.requests.size(), 'No request at all');
    Assert.areEqual(OLD_COVER, coverOf(covered), 'Edition with cover');
    Assert.isNull(coverOf(noIsbn), 'Edition without ISBN');
    Assert.isNull(coverOf(other), 'Edition of the other book');
  }

  @IsTest
  static void c5SavesTheOnlyCoverFoundAndStaysComplete() {
    Edition__c withCover = newEdition('Edition A', ISBN_A, null);
    Edition__c without = newEdition('Edition B', ISBN_B, null);
    Id bookId = insertBookWith(new List<Edition__c>{ withCover, without });
    CoverMock mock = new CoverMock();
    mock.openLibrary(ISBN_A, OL_COVER_A);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(2, result.searched, 'searched');
    Assert.areEqual(1, result.found, 'found');
    Assert.areEqual(false, result.incomplete, 'incomplete');
    Assert.areEqual(OL_COVER_A, coverOf(withCover), 'Cover found');
    Assert.isNull(coverOf(without), 'Cover not found stays empty');
  }

  @IsTest
  static void c6IsIncompleteWhenGoogleFailsAndOpenLibraryHasNothing() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    CoverMock mock = new CoverMock();
    mock.google(ISBN_A, 503, '');

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(true, result.incomplete, 'incomplete');
    Assert.isNull(coverOf(edition), 'Cover_URL__c');
  }

  @IsTest
  static void c7SavesTheOtherCoverWhenOneDoesNotFitInTheField() {
    Edition__c fits = newEdition('Edition A', ISBN_A, null);
    Edition__c tooLong = newEdition('Edition B', ISBN_B, null);
    Id bookId = insertBookWith(new List<Edition__c>{ fits, tooLong });
    String prefix = 'https://covers.openlibrary.org/b/id/';
    String longUrl = prefix + 'a'.repeat(300 - prefix.length());
    CoverMock mock = new CoverMock();
    mock.openLibrary(ISBN_A, OL_COVER_A);
    mock.openLibrary(ISBN_B, longUrl);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(2, result.searched, 'searched');
    Assert.areEqual(1, result.found, 'found');
    Assert.areEqual(true, result.incomplete, 'incomplete');
    Assert.areEqual(OL_COVER_A, coverOf(fits), 'The cover that fits is saved');
    Assert.isNull(coverOf(tooLong), 'The long URL is not saved');
  }

  // Saves a cover on the edition while Google is answering, as if typed by hand.
  private class TypedMeanwhileMock implements HttpCalloutMock {
    public Integer requestCount = 0;
    private Id editionId;

    public TypedMeanwhileMock(Id editionId) {
      this.editionId = editionId;
    }

    public HttpResponse respond(HttpRequest req) {
      requestCount++;
      update new Edition__c(Id = editionId, Cover_URL__c = OLD_COVER);
      HttpResponse res = new HttpResponse();
      res.setStatusCode(200);
      res.setBody(
        '{"totalItems":1,"items":[{"volumeInfo":{"title":"T","imageLinks":{"thumbnail":"' +
          GOOGLE_COVER_HTTP +
          '"}}}]}'
      );
      return res;
    }
  }

  @IsTest
  static void keepsTheCoverTypedByHandWhileSearching() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    TypedMeanwhileMock mock = new TypedMeanwhileMock(edition.Id);
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    FindCoversController.Result result = FindCoversController.findCovers(
      bookId
    );
    Test.stopTest();

    Assert.areEqual(OLD_COVER, coverOf(edition), 'The typed cover is kept');
    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(false, result.incomplete, 'incomplete');
    Assert.areEqual(1, mock.requestCount, 'Only one request');
  }

  @IsTest
  static void stopsBeforeTheCalloutLimitAndIsIncomplete() {
    List<Edition__c> editions = new List<Edition__c>();
    for (Integer i = 0; i < 51; i++) {
      editions.add(
        newEdition('Edition ' + i, '9780000000' + String.valueOf(100 + i), null)
      );
    }
    Id bookId = insertBookWith(editions);
    CoverMock mock = new CoverMock();

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(50, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(true, result.incomplete, 'incomplete');
    Assert.areEqual(100, mock.requests.size(), 'Two requests per edition');
  }

  @IsTest
  static void isIncompleteWhenGoogleAnswerIsUnreadableAndOpenLibraryHasNothing() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    CoverMock mock = new CoverMock();
    mock.google(ISBN_A, 200, '{"totalItems":1}');

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(true, result.incomplete, 'incomplete');
    Assert.isNull(coverOf(edition), 'Cover_URL__c');
  }

  @IsTest
  static void isIncompleteWhenOpenLibraryDoesNotAnswer() {
    Edition__c edition = newEdition('Edition A', ISBN_A, null);
    Id bookId = insertBookWith(new List<Edition__c>{ edition });
    CoverMock mock = new CoverMock();
    mock.google(ISBN_A, 200, GOOGLE_UNKNOWN);
    mock.openLibraryStatus(ISBN_A, 503);

    FindCoversController.Result result = find(bookId, mock);

    Assert.areEqual(1, result.searched, 'searched');
    Assert.areEqual(0, result.found, 'found');
    Assert.areEqual(true, result.incomplete, 'incomplete');
    Assert.isNull(coverOf(edition), 'Cover_URL__c');
  }
}
