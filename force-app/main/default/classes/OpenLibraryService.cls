/**
 * @description Asks Open Library for the cover or the data of an ISBN through the
 * OpenLibrary Named Credential. Reads and writes no records.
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

  /**
   * found is true when Open Library knows the ISBN. Missing values are null; authorNames,
   * the names as they come, is never null.
   */
  public class Book {
    public Boolean answered;
    public Boolean found;
    public String title;
    public String subtitle;
    public List<Object> authorNames = new List<Object>();
    public Integer pages;
    public String coverUrl;
  }

  // What Open Library said about one ISBN; data is null if it does not know the book.
  private class Answer {
    private Boolean answered = false;
    private Map<String, Object> data;
  }

  /** Looks up the cover of one ISBN. Never throws. */
  public static Result findCover(String isbn) {
    Answer answer = ask(isbn);
    Result result = new Result();
    result.answered = answer.answered;
    result.coverUrl = largeCoverOf(answer.data);
    return result;
  }

  /** Looks up the data of one ISBN, with the same single request as findCover. Never throws. */
  public static Book findBook(String isbn) {
    Answer answer = ask(isbn);
    Book book = new Book();
    book.answered = answer.answered;
    book.found = answer.data != null;
    if (!book.found) {
      return book;
    }
    book.title = textOf(answer.data.get('title'));
    book.subtitle = textOf(answer.data.get('subtitle'));
    book.authorNames = namesOf(answer.data.get('authors'));
    Object pages = answer.data.get('number_of_pages');
    book.pages = pages instanceof Integer ? (Integer) pages : null;
    book.coverUrl = largeCoverOf(answer.data);
    return book;
  }

  private static Answer ask(String isbn) {
    Answer answer = new Answer();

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
      return answer;
    }
    if (response.getStatusCode() != 200) {
      return answer;
    }

    Map<String, Object> books = jsonObjectOf(response.getBody());
    if (books == null) {
      return answer;
    }
    answer.answered = true;
    Object data = books.get('ISBN:' + isbn);
    if (data instanceof Map<String, Object>) {
      answer.data = (Map<String, Object>) data;
    }
    return answer;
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
  private static String largeCoverOf(Map<String, Object> book) {
    Object cover = book?.get('cover');
    if (!(cover instanceof Map<String, Object>)) {
      return null;
    }
    Object large = ((Map<String, Object>) cover).get('large');
    return large instanceof String ? (String) large : null;
  }

  // authors[].name, trimmed and without the blank ones.
  private static List<Object> namesOf(Object authors) {
    List<Object> names = new List<Object>();
    if (!(authors instanceof List<Object>)) {
      return names;
    }
    for (Object author : (List<Object>) authors) {
      if (!(author instanceof Map<String, Object>)) {
        continue;
      }
      String name = textOf(((Map<String, Object>) author).get('name'));
      if (name != null) {
        names.add(name);
      }
    }
    return names;
  }

  // A non-blank String, trimmed; anything else is null.
  private static String textOf(Object value) {
    if (!(value instanceof String)) {
      return null;
    }
    String text = ((String) value).trim();
    return String.isEmpty(text) ? null : text;
  }
}
