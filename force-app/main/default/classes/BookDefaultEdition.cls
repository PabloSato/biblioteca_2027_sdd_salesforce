public with sharing class BookDefaultEdition {
  /** True while BookDefaultEdition saves its own Book_Edition__c changes: the
   *  Book_Edition__c trigger skips the default-edition maintenance meanwhile. */
  public static Boolean saving = false;

  /** Leaves each given book with exactly one marked link (none if it has no links)
   *  and saves only the links whose Is_Default__c changes. Returns how many it saved. */
  public static Integer apply(Set<Id> bookIds) {
    return apply(bookIds, new Set<Id>(), new Set<Id>(), new Set<Id>());
  }

  /** Same, with the context of the current operation: markedIds are the links marked
   *  by hand, unmarkedIds the ones unmarked by hand, arrivedIds the ones that moved
   *  into the book without being marked by hand. */
  public static Integer apply(
    Set<Id> bookIds,
    Set<Id> markedIds,
    Set<Id> unmarkedIds,
    Set<Id> arrivedIds
  ) {
    if (bookIds == null || bookIds.isEmpty()) {
      return 0;
    }
    Set<Id> marked = markedIds == null ? new Set<Id>() : markedIds;
    Set<Id> unmarked = unmarkedIds == null ? new Set<Id>() : unmarkedIds;
    Set<Id> arrived = arrivedIds == null ? new Set<Id>() : arrivedIds;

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
      Book_Edition__c winner = pick(links, marked, null, false);
      if (winner == null) {
        winner = pick(links, null, arrived, true);
      }
      if (winner == null) {
        winner = pick(links, null, unmarked, false);
      }
      if (winner == null) {
        winner = pick(links, null, null, false);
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

  /** Oldest link (CreatedDate, then lower Id) among those that are in onlyIds (when
   *  not null), are not in excludedIds (when not null) and have Is_Default__c = true
   *  (when onlyDefault). Null when none qualifies. */
  private static Book_Edition__c pick(
    List<Book_Edition__c> links,
    Set<Id> onlyIds,
    Set<Id> excludedIds,
    Boolean onlyDefault
  ) {
    Book_Edition__c best = null;
    for (Book_Edition__c link : links) {
      if (onlyIds != null && !onlyIds.contains(link.Id)) {
        continue;
      }
      if (excludedIds != null && excludedIds.contains(link.Id)) {
        continue;
      }
      if (onlyDefault && !link.Is_Default__c) {
        continue;
      }
      if (
        best == null ||
        link.CreatedDate < best.CreatedDate ||
        (link.CreatedDate == best.CreatedDate &&
        String.valueOf(link.Id).compareTo(String.valueOf(best.Id)) < 0)
      ) {
        best = link;
      }
    }
    return best;
  }
}
