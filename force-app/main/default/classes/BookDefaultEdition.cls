public with sharing class BookDefaultEdition {
  /** True while BookDefaultEdition saves its own Book_Edition__c changes: the
   *  Book_Edition__c trigger skips the default-edition maintenance meanwhile. */
  public static Boolean saving = false;

  /** Leaves each given book with exactly one marked link (none if it has no links)
   *  and saves only the links whose Is_Default__c changes. Returns how many it saved. */
  public static Integer apply(Set<Id> bookIds) {
    return apply(bookIds, new Set<Id>());
  }

  /** Same, where markedIds are the links marked by hand in the current operation. */
  public static Integer apply(Set<Id> bookIds, Set<Id> markedIds) {
    if (bookIds == null || bookIds.isEmpty()) {
      return 0;
    }
    Set<Id> marked = markedIds == null ? new Set<Id>() : markedIds;

    Map<Id, List<Book_Edition__c>> linksByBook = new Map<Id, List<Book_Edition__c>>();
    for (Book_Edition__c link : [
      SELECT Id, Book__c, Is_Default__c, CreatedDate
      FROM Book_Edition__c
      WHERE Book__c IN :bookIds
      WITH USER_MODE
    ]) {
      if (!linksByBook.containsKey(link.Book__c)) {
        linksByBook.put(link.Book__c, new List<Book_Edition__c>());
      }
      linksByBook.get(link.Book__c).add(link);
    }

    List<Book_Edition__c> changed = new List<Book_Edition__c>();
    for (List<Book_Edition__c> links : linksByBook.values()) {
      Book_Edition__c winner = oldest(links, marked, false);
      if (winner == null) {
        winner = oldest(links, marked, true);
      }
      if (winner == null) {
        winner = oldest(links, null, false);
      }
      for (Book_Edition__c link : links) {
        Boolean shouldBeDefault = link.Id == winner.Id;
        if (link.Is_Default__c != shouldBeDefault) {
          changed.add(
            new Book_Edition__c(Id = link.Id, Is_Default__c = shouldBeDefault)
          );
        }
      }
    }
    if (changed.isEmpty()) {
      return 0;
    }
    saving = true;
    try {
      Database.update(changed, true, AccessLevel.USER_MODE);
    } finally {
      saving = false;
    }
    return changed.size();
  }

  /** Oldest link (CreatedDate, then lower Id) among those in markedIds, those with
   *  Is_Default__c = true (when onlyDefault) or all of them (when markedIds is null). */
  private static Book_Edition__c oldest(
    List<Book_Edition__c> links,
    Set<Id> markedIds,
    Boolean onlyDefault
  ) {
    Book_Edition__c best = null;
    for (Book_Edition__c link : links) {
      if (markedIds != null && !onlyDefault && !markedIds.contains(link.Id)) {
        continue;
      }
      if (onlyDefault && !link.Is_Default__c) {
        continue;
      }
      if (
        best == null ||
        link.CreatedDate < best.CreatedDate ||
        (link.CreatedDate == best.CreatedDate &&
        String.valueOf(link.Id) < String.valueOf(best.Id))
      ) {
        best = link;
      }
    }
    return best;
  }
}
