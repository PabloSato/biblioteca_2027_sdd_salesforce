/**
 * @description Looks up an ISBN in Google Books through the GoogleBooks Named Credential.
 * Google's answer is returned as it came, never adapted. Reads and writes no records.
 */
public with sharing class GoogleBooksService {
  private static final String STATUS_FOUND = 'FOUND';
  private static final String STATUS_NOT_FOUND = 'NOT_FOUND';
  private static final String STATUS_KO = 'KO';
  private static final String ENDPOINT = 'callout:GoogleBooks/volumes?q=isbn:';

  /** What a lookup returns. Empty values are null. */
  public class Result {
    @AuraEnabled
    public String status;
    @AuraEnabled
    public String body;
    @AuraEnabled
    public Integer httpStatusCode;
    @AuraEnabled
    public String errorMessage;
  }

  /** Looks up one ISBN in Google Books. Never throws. */
  @AuraEnabled
  public static Result searchByIsbn(String isbn) {
    String cleaned = isbn == null ? '' : isbn.replaceAll('[\\s-]', '');
    if (String.isEmpty(cleaned)) {
      return ko(null, null, 'ISBN vacío');
    }

    HttpRequest request = new HttpRequest();
    request.setMethod('GET');
    request.setEndpoint(ENDPOINT + EncodingUtil.urlEncode(cleaned, 'UTF-8'));

    HttpResponse response;
    try {
      response = new Http().send(request);
    } catch (CalloutException e) {
      return ko(null, null, e.getMessage());
    }

    Integer code = response.getStatusCode();
    String body = response.getBody();
    if (code != 200) {
      return ko(body, code, 'HTTP ' + code);
    }

    Integer totalItems = totalItemsOf(body);
    if (totalItems == null) {
      return ko(body, code, 'Respuesta de Google no válida');
    }

    Result result = new Result();
    result.status = totalItems > 0 ? STATUS_FOUND : STATUS_NOT_FOUND;
    result.body = body;
    result.httpStatusCode = code;
    return result;
  }

  /** totalItems of Google's JSON, or null if the body is not a JSON object with an integer totalItems. */
  private static Integer totalItemsOf(String body) {
    if (String.isBlank(body)) {
      return null;
    }
    try {
      Object parsed = JSON.deserializeUntyped(body);
      if (parsed instanceof Map<String, Object>) {
        Object total = ((Map<String, Object>) parsed).get('totalItems');
        if (total instanceof Integer) {
          return (Integer) total;
        }
      }
    } catch (JSONException e) {
      return null;
    }
    return null;
  }

  private static Result ko(String body, Integer code, String message) {
    Result result = new Result();
    result.status = STATUS_KO;
    result.body = body;
    result.httpStatusCode = code;
    result.errorMessage = message;
    return result;
  }
}
