import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import searchBooks from "@salesforce/apex/NewEditionController.searchBooks";

const DEBOUNCE_MS = 300;

export default class NewEdition extends NavigationMixin(LightningElement) {
  searchText = "";
  // The last answer of searchBooks that still applies, or null.
  result = null;
  searchError = false;
  // The books chosen, in the order they were chosen: { id, title, authors }.
  chosen = [];
  requestId = 0;
  timer = null;

  connectedCallback() {
    // Fresh state every time the screen is mounted: nothing is kept between visits.
    this.cancelPending();
    this.requestId++;
    this.searchText = "";
    this.result = null;
    this.searchError = false;
    this.chosen = [];
  }

  disconnectedCallback() {
    this.cancelPending();
    // An answer that arrives after the screen is gone is discarded.
    this.requestId++;
  }

  get noBooksChosen() {
    return this.chosen.length === 0;
  }

  get showList() {
    return !this.searchError && this.result !== null && this.result.searched;
  }

  get hasFound() {
    return this.showList && this.result.books.length > 0;
  }

  get noneFound() {
    return this.showList && this.result.books.length === 0;
  }

  get showMore() {
    return this.showList && this.result.hasMore;
  }

  get found() {
    return this.hasFound ? this.result.books : [];
  }

  handleSearchInput(event) {
    this.searchText = event.target.value;
    this.cancelPending();
    // A search that is still in flight is outdated as soon as the text changes.
    this.requestId++;
    if (this.searchText.trim() === "") {
      this.resetResults();
      return;
    }
    // eslint-disable-next-line @lwc/lwc/no-async-operation
    this.timer = setTimeout(() => {
      this.timer = null;
      this.runSearch();
    }, DEBOUNCE_MS);
  }

  handleChoose(event) {
    const book = this.result.books.find(
      (b) => b.id === event.currentTarget.dataset.id
    );
    this.cancelPending();
    this.requestId++;
    this.chosen = [
      ...this.chosen,
      { id: book.id, title: book.title, authors: book.authors }
    ];
    this.searchText = "";
    this.resetResults();
  }

  handleRemove(event) {
    const id = event.currentTarget.dataset.id;
    this.chosen = this.chosen.filter((b) => b.id !== id);
  }

  handleCancel() {
    this[NavigationMixin.Navigate]({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  }

  runSearch() {
    const id = ++this.requestId;
    searchBooks({
      text: this.searchText,
      excludedIds: this.chosen.map((b) => b.id)
    })
      .then((result) => {
        if (id === this.requestId) {
          this.result = result;
          this.searchError = false;
        }
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        if (id === this.requestId) {
          this.searchError = true;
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
    this.searchError = false;
  }
}
