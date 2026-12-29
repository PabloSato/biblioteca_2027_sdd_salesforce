/**
 * @description Asks Open Library for the cover of an ISBN through the OpenLibrary Named
 * Credential. Reads and writes no records.
 */
public with sharing class OpenLibraryService {
  private static final String ENDPOINT = 'callout:OpenLibrary/api/books?bibkeys=ISBN:';
  private static final String PARAMETERS = '&format=json&jscmd=data';
  private static final Integer TIMEOUT_MS = 5000;

  /** answered is false when Open Library did not answer; coverUrl is null without a cover. */
  public class Result {
    public String coverUrl;
    public Boolean answered;
  }

  /** Looks up the cover of one ISBN. Never throws. */
  public static Result findCover(String isbn) {
    Result result = new Result();
    result.answered = false;

    HttpRequest request = new HttpRequest();
    request.setMethod('GET');
    request.setEndpoint(
      ENDPOINT + EncodingUtil.urlEncode(isbn ?? '', 'UTF-8') + PARAMETERS
    );
    request.setTimeout(TIMEOUT_MS);

    HttpResponse response;
    try {
      response = new Http().send(request);
    } catch (CalloutException e) {
      return result;
    }
    if (response.getStatusCode() != 200) {
      return result;
    }

    Map<String, Object> books = jsonObjectOf(response.getBody());
    if (books == null) {
      return result;
    }
    result.answered = true;
    result.coverUrl = largeCoverOf(books.get('ISBN:' + isbn));
    return result;
  }

  // The body as a JSON object, or null if it is anything else.
  private static Map<String, Object> jsonObjectOf(String body) {
    if (String.isBlank(body)) {
      return null;
    }
    try {
      Object parsed = JSON.deserializeUntyped(body);
      return parsed instanceof Map<String, Object>
        ? (Map<String, Object>) parsed
        : null;
    } catch (JSONException e) {
      return null;
    }
  }

  // cover.large of the book, or null if it has none.
  private static String largeCoverOf(Object book) {
    if (!(book instanceof Map<String, Object>)) {
      return null;
    }
    Object cover = ((Map<String, Object>) book).get('cover');
    if (!(cover instanceof Map<String, Object>)) {
      return null;
    }
    Object large = ((Map<String, Object>) cover).get('large');
    return large instanceof String ? (String) large : null;
  }
}
