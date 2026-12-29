// Branch 024: fills Edition__c.Cover_URL__c from Open Library for the saved editions that
// have an ISBN and no cover. Run by hand. Safe to run again: it only takes those still
// without a cover.
// Salesforce allows 120 seconds of callout wait per transaction and one request can take 5,
// so it stops asking while there is still room for the last one, and saves what it found.
final Integer LAST_START_MS = 115000;

List<Edition__c> editions = [
  SELECT Id, ISBN__c
  FROM Edition__c
  WHERE Cover_URL__c = NULL AND ISBN__c != NULL
  WITH USER_MODE
  LIMIT 10000
];

List<Edition__c> found = new List<Edition__c>();
Long startedAt = System.currentTimeMillis();
for (Edition__c edition : editions) {
  if (
    Limits.getCallouts() >= Limits.getLimitCallouts() ||
    System.currentTimeMillis() - startedAt > LAST_START_MS
  ) {
    break;
  }
  String coverUrl = OpenLibraryService.findCover(edition.ISBN__c).coverUrl;
  if (coverUrl != null) {
    found.add(new Edition__c(Id = edition.Id, Cover_URL__c = coverUrl));
  }
}

// allOrNone = false: an edition that fails to save does not stop the others.
Database.update(found, false, AccessLevel.USER_MODE);
