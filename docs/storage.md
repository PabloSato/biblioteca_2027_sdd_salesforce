# Storage

The `biblioteca` org is a Developer Edition: **5 MB of data storage** and **20 MB of file storage**.
The full catalogue (~3,000 books) does not fit. The org holds a sample.

## How Salesforce counts data storage

- Most records count as **2 KB**, whatever their fields hold. Every custom object in this app counts 2 KB per record.
- 5 MB = 5,120 KB → **about 2,560 records** in total.
- Field count, `Unique_Key__c`, formulas and validation rules do not change the size of a record. Only the number of records matters.
- File storage (20 MB) is not used for covers: `Edition__c` stores a cover URL. `Default_Cover` is a static resource and does not count against either limit.

## Records per physical book

| Case                                                                                                                  | Records                                             |
| --------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| Book with one author, one edition, one copy (`Book__c`, `Book_Author__c`, `Book_Edition__c`, `Edition__c`, `Copy__c`) | 5                                                   |
| Each extra author on a book                                                                                           | +1 (`Book_Author__c`)                               |
| Each extra copy of an edition                                                                                         | +1 (`Copy__c`)                                      |
| Each extra book in an anthology (same edition and copy)                                                               | +3 (`Book__c`, `Book_Author__c`, `Book_Edition__c`) |
| Book with no edition (wish list or reading list only)                                                                 | 2 (`Book__c`, `Book_Author__c`)                     |

Shared records (paid once, not per book):

| Records                                          | Grows with                                                                                                |
| ------------------------------------------------ | --------------------------------------------------------------------------------------------------------- |
| `Author__c`                                      | Each new author (VV.AA. is one seed record)                                                               |
| `Saga__c`, `Universe__c`, `Collection__c`        | Each new saga, universe or collection                                                                     |
| `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c` | The physical layout, loaded once                                                                          |
| `Book_List__c` and its children                  | 1 per list, +1 per item, +1 per phase, lane or thread, +1 per item in a thread, +1 per "Dialoga con" link |

## Ceiling

books ≈ (2,560 − shared records) / (5 + new authors, sagas and collections per book)

With 5 records per book plus about 1 new shared record per book (mostly authors), the ceiling is ~420 books.
With the layout and a few lists on top, the working estimate is **350–400 books**.

## Where to check real usage

In the container, after every data load:

    sf org list limits --target-org biblioteca

Read the `DataStorageMB` and `FileStorageMB` rows. Remaining = what is left.
Values are whole MB (one step ≈ 500 records), and the Limits API can lag a few minutes behind changes.
For a per-object breakdown: Setup → Storage Usage.

| Date       | DataStorageMB remaining | FileStorageMB remaining | Note                            |
| ---------- | ----------------------- | ----------------------- | ------------------------------- |
| 2026-12-14 | 5 of 5                  | 20 of 20                | Model built, no data loaded yet |
