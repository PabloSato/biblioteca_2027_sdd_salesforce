import { LightningElement, api } from "lwc";
import searchIsbn from "@salesforce/apex/NewBookController.searchIsbn";

const EMPTY_MESSAGE = "Escribe un ISBN para buscar.";

// The «Rellenar con el ISBN» card: the field, «Buscar» and the messages.
// Its owner hears `search` when a search starts and `found` when it brings a book: what to
// empty and fill in is up to it. The texts that change with the screen come in as
// properties.
export default class IsbnLookup extends LightningElement {
  @api disabled = false;
  @api foundMessage = "";
  @api notFoundMessage = "";
  @api errorMessage = "";

  query = "";
  searching = false;
  searchId = 0;
  message = "";
  isInfo = false;

  disconnectedCallback() {
    // An answer that arrives after this is discarded.
    this.searchId++;
    this.searching = false;
  }

  get searchLabel() {
    return this.searching ? "Buscando…" : "Buscar";
  }

  get searchDisabled() {
    return this.searching || this.disabled;
  }

  get messageClass() {
    return this.isInfo
      ? "google-message google-message_info"
      : "google-message google-message_warning";
  }

  handleQueryInput(event) {
    this.query = event.target.value;
  }

  handleQueryKeydown(event) {
    if (event.key === "Enter") {
      event.preventDefault();
      this.handleSearch();
    }
  }

  handleSearch() {
    if (this.searchDisabled) {
      return;
    }
    // Separators alone are no ISBN: the org would not search with them.
    if (this.query.replace(/[-\s]/g, "") === "") {
      this.showMessage(EMPTY_MESSAGE, false);
      return;
    }
    this.searching = true;
    this.showMessage("", false);
    const id = ++this.searchId;
    this.dispatchEvent(new CustomEvent("search"));
    searchIsbn({ isbn: this.query }).then(
      (found) => {
        if (id !== this.searchId) {
          return;
        }
        this.searching = false;
        this.applyResult(found);
      },
      () => {
        // The error detail is never shown nor logged.
        if (id !== this.searchId) {
          return;
        }
        this.searching = false;
        this.showMessage(this.errorMessage, false);
      }
    );
  }

  applyResult(found) {
    if (found.status === "NOT_FOUND") {
      this.showMessage(this.notFoundMessage, false);
    } else if (found.status !== "FOUND") {
      this.showMessage(this.errorMessage, false);
    } else {
      this.dispatchEvent(new CustomEvent("found", { detail: found }));
      this.showMessage(this.foundMessage, true);
    }
  }

  showMessage(text, isInfo) {
    this.message = text;
    this.isInfo = isInfo;
  }
}
