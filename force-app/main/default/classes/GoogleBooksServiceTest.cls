@isTest
private class GoogleBooksServiceTest {
  private class GoogleMock implements HttpCalloutMock {
    public List<HttpRequest> requests = new List<HttpRequest>();
    private Integer code;
    private String responseBody;
    private String exceptionMessage;

    public GoogleMock(Integer code, String responseBody) {
      this.code = code;
      this.responseBody = responseBody;
    }

    public GoogleMock(String exceptionMessage) {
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

  private static void assertResult(
    GoogleBooksService.Result result,
    String status,
    String body,
    Integer httpStatusCode,
    String errorMessage
  ) {
    Assert.isNotNull(result, 'A result is always returned');
    Assert.areEqual(status, result.status, 'status');
    Assert.areEqual(body, result.body, 'body');
    Assert.areEqual(httpStatusCode, result.httpStatusCode, 'httpStatusCode');
    Assert.areEqual(errorMessage, result.errorMessage, 'errorMessage');
  }

  @isTest
  static void g1FoundReturnsGoogleResponseUntouched() {
    String json = '{"kind":"books#volumes","totalItems":1,"items":[{"volumeInfo":{"title":"Don Quijote"}}]}';
    GoogleMock mock = new GoogleMock(200, json);
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'FOUND', json, 200, null);
  }

  @isTest
  static void g2NotFoundWhenTotalItemsIsZero() {
    String json = '{"kind":"books#volumes","totalItems":0}';
    Test.setMock(HttpCalloutMock.class, new GoogleMock(200, json));

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'NOT_FOUND', json, 200, null);
  }

  @isTest
  static void g3KoWhenHttpIsNot200() {
    String json = '{"error":"unavailable"}';
    Test.setMock(HttpCalloutMock.class, new GoogleMock(503, json));

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'KO', json, 503, 'HTTP 503');
  }

  @isTest
  static void g4KoWhen200BodyIsNotJson() {
    String html = '<html>error</html>';
    Test.setMock(HttpCalloutMock.class, new GoogleMock(200, html));

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'KO', html, 200, 'Respuesta de Google no válida');
  }

  @isTest
  static void g5KoWhen200BodyHasNoTotalItems() {
    String json = '{"kind":"books#volumes"}';
    Test.setMock(HttpCalloutMock.class, new GoogleMock(200, json));

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'KO', json, 200, 'Respuesta de Google no válida');
  }

  @isTest
  static void g6KoWhenCalloutThrows() {
    Test.setMock(HttpCalloutMock.class, new GoogleMock('Read timed out'));

    Test.startTest();
    GoogleBooksService.Result result = GoogleBooksService.searchByIsbn(
      '9788437604947'
    );
    Test.stopTest();

    assertResult(result, 'KO', null, null, 'Read timed out');
  }

  @isTest
  static void g7KoWithoutIsbnAndNoCallout() {
    GoogleMock mock = new GoogleMock(200, '{"totalItems":1}');
    Test.setMock(HttpCalloutMock.class, mock);
    List<String> inputs = new List<String>{ null, '', '   ', ' - ' };
    List<GoogleBooksService.Result> results = new List<GoogleBooksService.Result>();

    Test.startTest();
    for (String input : inputs) {
      results.add(GoogleBooksService.searchByIsbn(input));
    }
    Test.stopTest();

    for (Integer i = 0; i < inputs.size(); i++) {
      assertResult(results[i], 'KO', null, null, 'ISBN vacío');
    }
    Assert.areEqual(
      0,
      mock.requests.size(),
      'Google must not be called without an ISBN'
    );
  }

  @isTest
  static void g8CleansIsbnAndBuildsEndpoint() {
    GoogleMock mock = new GoogleMock(200, '{"totalItems":0}');
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    GoogleBooksService.searchByIsbn(' 978-84-376 0494-7 ');
    Test.stopTest();

    Assert.areEqual(1, mock.requests.size(), 'Exactly one request');
    HttpRequest req = mock.requests[0];
    Assert.areEqual('GET', req.getMethod(), 'method');
    Assert.areEqual(
      'callout:GoogleBooks/volumes?q=isbn:9788437604947',
      req.getEndpoint(),
      'endpoint'
    );
    Assert.isFalse(
      req.getEndpoint().toLowerCase().contains('key'),
      'No key in the URL'
    );
    Assert.isNull(
      req.getHeader('x-goog-api-key'),
      'Apex must not set the API key header'
    );
  }

  @isTest
  static void g9EncodesIsbnInEndpoint() {
    GoogleMock mock = new GoogleMock(200, '{"totalItems":0}');
    Test.setMock(HttpCalloutMock.class, mock);

    Test.startTest();
    GoogleBooksService.searchByIsbn('abc&q=intitle:x');
    Test.stopTest();

    Assert.areEqual(1, mock.requests.size(), 'Exactly one request');
    Assert.areEqual(
      'callout:GoogleBooks/volumes?q=isbn:abc%26q%3Dintitle%3Ax',
      mock.requests[0].getEndpoint(),
      'endpoint'
    );
  }
}
