/**
 * @description Controller of the findCovers LWC («Buscar portadas» on the book page). Asks
 * Google Books and then Open Library for the missing covers, and saves only the cover.
 */
public with sharing class FindCoversController {
  private static final String STATUS_FOUND = 'FOUND';
  private static final String STATUS_KO = 'KO';
  // Salesforce allows 120 s of callout time per transaction. One edition may take the
  // 10 s default timeout of Google plus the 5 s of Open Library.
  private static final Integer MAX_WAIT_MS = 120000;
  private static final Integer WORST_EDITION_MS = 15000;
  private static final Integer CALLOUTS_PER_EDITION = 2;
  // No more editions than this can be asked about in one transaction.
  private static final Integer MAX_EDITIONS = 100;

  /** Editions asked about, covers saved and whether the search was left incomplete. */
  public class Result {
    @AuraEnabled
    public Integer searched;
    @AuraEnabled
    public Integer found;
    @AuraEnabled
    public Boolean incomplete;
  }

  // What the two services said about one ISBN.
  private class Lookup {
    private String coverUrl;
    private Boolean unanswered = false;
  }

  /** Looks up and saves the missing covers of the editions of one book. */
  @AuraEnabled
  public static Result findCovers(Id bookId) {
    Result result = new Result();
    result.searched = 0;
    result.found = 0;
    result.incomplete = false;

    List<Book_Edition__c> links = [
      SELECT Edition__c, Edition__r.ISBN__c
      FROM Book_Edition__c
      WHERE
        Book__c = :bookId
        AND Edition__r.ISBN__c != NULL
        AND Edition__r.Cover_URL__c = NULL
      WITH USER_MODE
      ORDER BY Edition__c
      LIMIT :MAX_EDITIONS
    ];

    // Every callout goes before the DML: Salesforce rejects a callout after it.
    Map<Id, Edition__c> covered = new Map<Id, Edition__c>();
    Long waited = 0;
    for (Book_Edition__c link : links) {
      if (
        Limits.getCallouts() + CALLOUTS_PER_EDITION >
        Limits.getLimitCallouts() ||
        waited + WORST_EDITION_MS > MAX_WAIT_MS
      ) {
        result.incomplete = true;
        break;
      }
      Long start = System.currentTimeMillis();
      Lookup lookup = lookUp(link.Edition__r.ISBN__c);
      waited += System.currentTimeMillis() - start;

      result.searched++;
      if (lookup.coverUrl != null) {
        covered.put(
          link.Edition__c,
          new Edition__c(Id = link.Edition__c, Cover_URL__c = lookup.coverUrl)
        );
      } else if (lookup.unanswered) {
        result.incomplete = true;
      }
    }

    // The search can take minutes: a cover typed meanwhile is never overwritten.
    List<Edition__c> updates = new List<Edition__c>();
    for (Edition__c edition : [
      SELECT Id
      FROM Edition__c
      WHERE Id IN :covered.keySet() AND Cover_URL__c = NULL
      WITH USER_MODE
    ]) {
      updates.add(covered.get(edition.Id));
    }

    // Partial save: a cover that cannot be saved does not stop the others.
    for (
      Database.SaveResult saved : Database.update(
        updates,
        false,
        AccessLevel.USER_MODE
      )
    ) {
      if (saved.isSuccess()) {
        result.found++;
      } else {
        result.incomplete = true;
      }
    }
    return result;
  }

  // Google first; Open Library if Google has no cover, does not know the ISBN or does not
  // answer.
  private static Lookup lookUp(String isbn) {
    Lookup lookup = new Lookup();
    String cleaned = isbn.replaceAll('[\\s-]', '');

    GoogleBooksService.Result google = GoogleBooksService.searchByIsbn(cleaned);
    if (google.status == STATUS_KO) {
      lookup.unanswered = true;
    } else if (google.status == STATUS_FOUND) {
      Map<String, Object> volume = NewBookController.firstVolumeInfo(
        google.body
      );
      if (volume == null) {
        lookup.unanswered = true;
      } else {
        lookup.coverUrl = NewBookController.coverOf(volume.get('imageLinks'));
      }
    }
    if (lookup.coverUrl != null) {
      return lookup;
    }

    OpenLibraryService.Result openLibrary = OpenLibraryService.findCover(
      cleaned
    );
    lookup.coverUrl = openLibrary.coverUrl;
    if (!openLibrary.answered) {
      lookup.unanswered = true;
    }
    return lookup;
  }
}
