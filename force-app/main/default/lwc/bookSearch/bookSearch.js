import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getFilterOptions from "@salesforce/apex/BookSearchController.getFilterOptions";
import search from "@salesforce/apex/BookSearchController.search";

// Sentinel value of the «Todas» / «Todos» option: no Tag or Language value uses it.
const ALL = "__all__";
const DEBOUNCE_MS = 300;
const MAX_WORDS = 10;
const MIN_WORD_LENGTH = 2;
const PAGE_SIZE = 50;
const ARTICLES = ["el", "la", "los", "las", "lo", "un", "una", "unos", "unas"];
const SIGNS = "\"'()[]«»¿¡,.:;!?…";

// Espejo de TextNormalizer.normalizeSearch / stripSigns y de BookSearchController: si
// cambian, cambia esto. Solo se usa para decidir si hay criterio activo; el plegado de
// tildes no cambia longitudes, así que aquí no hace falta.
function countSearchWords(text) {
  const cleaned = (text || "").replace(/\s+/g, " ").trim().toLowerCase();
  if (!cleaned) {
    return 0;
  }
  let pieces = cleaned.split(" ");
  if (pieces.length >= 2 && ARTICLES.includes(pieces[0])) {
    pieces = pieces.slice(1);
  }
  let count = 0;
  for (const piece of pieces) {
    let start = 0;
    let end = piece.length;
    while (start < end && SIGNS.includes(piece[start])) {
      start++;
    }
    while (end > start && SIGNS.includes(piece[end - 1])) {
      end--;
    }
    if (end - start >= MIN_WORD_LENGTH) {
      count++;
    }
  }
  return Math.min(count, MAX_WORDS);
}

export default class BookSearch extends NavigationMixin(LightningElement) {
  searchText = "";
  tag = ALL;
  language = ALL;
  tagOptions = [{ label: "Todas", value: ALL }];
  languageOptions = [{ label: "Todos", value: ALL }];
  hasLoadError = false;

  result = null;
  hasSearchError = false;
  loading = false;
  requestId = 0;
  timer = null;

  connectedCallback() {
    // Fresh state every time the component is mounted: nothing is kept between visits.
    this.searchText = "";
    this.tag = ALL;
    this.language = ALL;
    this.hasLoadError = false;
    this.tagOptions = [{ label: "Todas", value: ALL }];
    this.languageOptions = [{ label: "Todos", value: ALL }];
    this.resetResults();

    getFilterOptions()
      .then((result) => {
        this.tagOptions = [
          { label: "Todas", value: ALL },
          ...result.tags.map((o) => ({ label: o.label, value: o.value }))
        ];
        this.languageOptions = [
          { label: "Todos", value: ALL },
          ...result.languages.map((o) => ({ label: o.label, value: o.value }))
        ];
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        this.hasLoadError = true;
      });
  }

  disconnectedCallback() {
    this.cancelPending();
  }

  get hasActiveCriteria() {
    return (
      countSearchWords(this.searchText) > 0 ||
      this.tag !== ALL ||
      this.language !== ALL
    );
  }

  get hasResult() {
    return this.result !== null;
  }

  get noSearchError() {
    return !this.hasSearchError;
  }

  get counterText() {
    const total = this.result ? this.result.total : 0;
    if (total === 0) {
      return "Ningún libro coincide";
    }
    return total === 1 ? "1 libro" : `${total} libros`;
  }

  get showMoreThanPageWarning() {
    return this.result !== null && this.result.total > PAGE_SIZE;
  }

  get books() {
    if (!this.result) {
      return [];
    }
    return this.result.books.map((book) => ({
      id: book.id,
      name: book.name,
      coverUrl: book.coverUrl,
      href: `/lightning/r/Book__c/${book.id}/view`
    }));
  }

  get hasText() {
    return this.searchText !== "";
  }

  get inputClass() {
    return this.hasText ? "input input_with-clear" : "input";
  }

  get tagItems() {
    return this.tagOptions.map((o) => ({
      ...o,
      selected: o.value === this.tag
    }));
  }

  get languageItems() {
    return this.languageOptions.map((o) => ({
      ...o,
      selected: o.value === this.language
    }));
  }

  handleTextInput(event) {
    this.applyText(event.target.value);
  }

  // The «x» has the same effect as deleting the text by hand, and leaves the filters alone.
  handleClearText() {
    this.applyText("");
    const input = this.template.querySelector("input");
    if (input) {
      input.focus();
    }
  }

  applyText(value) {
    this.searchText = value;
    this.cancelPending();
    if (!this.hasActiveCriteria) {
      this.requestId++;
      this.resetResults();
      return;
    }
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.timer = setTimeout(() => {
      this.timer = null;
      this.runSearch();
    }, DEBOUNCE_MS);
  }

  handleTagChange(event) {
    this.tag = event.target.value;
    this.searchNow();
  }

  handleLanguageChange(event) {
    this.language = event.target.value;
    this.searchNow();
  }

  // A dropdown change searches at once, without the wait of the text box.
  searchNow() {
    this.cancelPending();
    if (!this.hasActiveCriteria) {
      this.requestId++;
      this.resetResults();
      return;
    }
    this.runSearch();
  }

  handleClear() {
    this.cancelPending();
    this.requestId++;
    this.searchText = "";
    this.tag = ALL;
    this.language = ALL;
    this.resetResults();
  }

  handleOpenBook(event) {
    event.preventDefault();
    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId: event.currentTarget.dataset.id,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  }

  runSearch() {
    const id = ++this.requestId;
    this.loading = true;
    search({
      text: this.searchText,
      tag: this.tag === ALL ? null : this.tag,
      language: this.language === ALL ? null : this.language
    })
      .then((result) => {
        if (id === this.requestId) {
          this.result = result;
          this.hasSearchError = false;
          this.loading = false;
        }
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        if (id === this.requestId) {
          this.hasSearchError = true;
          this.loading = false;
        }
      });
  }

  cancelPending() {
    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
  }

  resetResults() {
    this.result = null;
    this.hasSearchError = false;
    this.loading = false;
  }
}
