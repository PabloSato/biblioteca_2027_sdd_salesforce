@isTest
private class OpenLibraryServiceTest {
  private static final String ISBN = '9788401462238';
  private static final String COVER = 'https://covers.openlibrary.org/b/id/1046541-L.jpg';
  private static final String WITH_COVER = '{"ISBN:9788401462238":{"cover":{"large":"https://covers.openlibrary.org/b/id/1046541-L.jpg"}}}';

  private class OpenLibraryMock implements HttpCalloutMock {
    public List<HttpRequest> requests = new List<HttpRequest>();
    private Integer code;
    private String responseBody;
    private String exceptionMessage;

    public OpenLibraryMock(Integer code, String responseBody) {
      this.code = code;
      this.responseBody = responseBody;
    }

    public OpenLibraryMock(String exceptionMessage) {
      this.exceptionMessage = exceptionMessage;
    }

    public HttpResponse respond(HttpRequest req) {
      requests.add(req);
      if (exceptionMessage != null) {
        throw new CalloutException(exceptionMessage);
      }
      HttpResponse res = new HttpResponse();
      res.setStatusCode(code);
      res.setBody(responseBody);
      return res;
    }
  }

  private static OpenLibraryService.Result find(OpenLibraryMock mock) {
    Test.setMock(HttpCalloutMock.class, mock);
    Test.startTest();
    OpenLibraryService.Result result = OpenLibraryService.findCover(ISBN);
    Test.stopTest();
    Assert.isNotNull(result, 'A result is always returned');
    return result;
  }

  @isTest
  static void c1ReturnsLargeCoverWithOneGetRequest() {
    OpenLibraryMock mock = new OpenLibraryMock(200, WITH_COVER);

    OpenLibraryService.Result result = find(mock);

    Assert.areEqual(COVER, result.coverUrl, 'coverUrl must be cover.large');
    Assert.areEqual(true, result.answered, 'answered');
    Assert.areEqual(1, mock.requests.size(), 'Exactly one request');
    Assert.areEqual('GET', mock.requests[0].getMethod(), 'method');
    Assert.areEqual(
      'callout:OpenLibrary/api/books?bibkeys=ISBN:9788401462238&format=json&jscmd=data',
      mock.requests[0].getEndpoint(),
      'endpoint'
    );
  }

  @isTest
  static void c2BookWithoutCoverIsAnsweredWithoutUrl() {
    OpenLibraryService.Result result = find(
      new OpenLibraryMock(200, '{"ISBN:9788401462238":{"title":"T"}}')
    );

    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(true, result.answered, 'answered');
  }

  @isTest
  static void c3UnknownBookIsAnsweredWithoutUrl() {
    OpenLibraryService.Result result = find(new OpenLibraryMock(200, '{}'));

    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(true, result.answered, 'answered');
  }

  @isTest
  static void c4Http503IsNotAnswered() {
    OpenLibraryService.Result result = find(
      new OpenLibraryMock(503, WITH_COVER)
    );

    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(false, result.answered, 'answered');
  }

  @isTest
  static void c5CalloutExceptionIsNotAnswered() {
    OpenLibraryService.Result result = find(
      new OpenLibraryMock('Read timed out')
    );

    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(false, result.answered, 'answered');
  }

  @isTest
  static void c6NonJsonBodyIsNotAnswered() {
    OpenLibraryService.Result result = find(
      new OpenLibraryMock(200, '<html>error</html>')
    );

    Assert.isNull(result.coverUrl, 'coverUrl');
    Assert.areEqual(false, result.answered, 'answered');
  }
}
