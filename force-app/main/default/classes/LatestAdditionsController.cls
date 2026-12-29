/**
 * @description Read-only controller of the latestAdditions LWC (Library_Home page): the
 * 12 newest books, editions and copies. Runs with the user's sharing and in user mode: it
 * never writes anything.
 */
public with sharing class LatestAdditionsController {
  private static final String DEFAULT_COVER = '/resource/Default_Cover';
  private static final Integer MAX_CARDS = 12;

  /** One card of a gallery: the record, its text and its cover. */
  public class Card {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String coverUrl;
  }

  /** @description The 12 newest books, newest first, with the cover of their default edition. */
  @AuraEnabled
  public static List<Card> getLatestBooks() {
    List<Card> cards = new List<Card>();
    for (Book__c book : [
      SELECT
        Id,
        Name,
        (
          SELECT Edition__r.Cover_URL__c
          FROM Book_Editions__r
          WHERE Is_Default__c = TRUE
          LIMIT 1
        )
      FROM Book__c
      WITH USER_MODE
      ORDER BY CreatedDate DESC, Id DESC
      LIMIT :MAX_CARDS
    ]) {
      // A book without a marked link has no cover of its own: default image.
      String url = book.Book_Editions__r.isEmpty()
        ? null
        : book.Book_Editions__r[0].Edition__r.Cover_URL__c;
      cards.add(newCard(book.Id, book.Name, url));
    }
    return cards;
  }

  /** @description The 12 newest editions, newest first, with their cover. */
  @AuraEnabled
  public static List<Card> getLatestEditions() {
    List<Card> cards = new List<Card>();
    for (Edition__c edition : [
      SELECT Id, Name, Cover_URL__c
      FROM Edition__c
      WITH USER_MODE
      ORDER BY CreatedDate DESC, Id DESC
      LIMIT :MAX_CARDS
    ]) {
      cards.add(newCard(edition.Id, edition.Name, edition.Cover_URL__c));
    }
    return cards;
  }

  /** @description The 12 newest copies, newest first, with the cover of their edition. */
  @AuraEnabled
  public static List<Card> getLatestCopies() {
    List<Copy__c> copies = [
      SELECT Id, Edition__c, Edition__r.Name, Edition__r.Cover_URL__c
      FROM Copy__c
      WITH USER_MODE
      ORDER BY CreatedDate DESC, Id DESC
      LIMIT :MAX_CARDS
    ];
    Set<Id> editionIds = new Set<Id>();
    for (Copy__c copy : copies) {
      editionIds.add(copy.Edition__c);
    }

    // The book's title is shown only when the edition has exactly one book.
    Map<Id, List<String>> bookTitlesByEdition = new Map<Id, List<String>>();
    for (Book_Edition__c link : [
      SELECT Edition__c, Book__r.Name
      FROM Book_Edition__c
      WHERE Edition__c IN :editionIds
      WITH USER_MODE
    ]) {
      if (!bookTitlesByEdition.containsKey(link.Edition__c)) {
        bookTitlesByEdition.put(link.Edition__c, new List<String>());
      }
      bookTitlesByEdition.get(link.Edition__c).add(link.Book__r.Name);
    }

    List<Card> cards = new List<Card>();
    for (Copy__c copy : copies) {
      List<String> titles = bookTitlesByEdition.get(copy.Edition__c);
      String text = titles != null &&
        titles.size() == 1
        ? titles[0]
        : copy.Edition__r.Name;
      cards.add(newCard(copy.Id, text, copy.Edition__r.Cover_URL__c));
    }
    return cards;
  }

  private static Card newCard(Id recordId, String text, String coverUrl) {
    Card card = new Card();
    card.id = recordId;
    card.name = text;
    // Same rule as the formula field Edition__c.Cover__c and BookSearchController.
    card.coverUrl = String.isBlank(coverUrl) ? DEFAULT_COVER : coverUrl;
    return card;
  }
}
