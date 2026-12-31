import { LightningElement, wire } from "lwc";
import { CurrentPageReference, NavigationMixin } from "lightning/navigation";
import searchBooks from "@salesforce/apex/NewEditionController.searchBooks";
import saveEdition from "@salesforce/apex/NewEditionController.saveEdition";
import getFormData from "@salesforce/apex/NewBookController.getFormData";

const DEBOUNCE_MS = 300;
const NONE = "";
const DEFAULT_LANGUAGE = "Spanish";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";
const DIALOG_NOTE = "Se crea ahora y se queda aunque canceles la edición.";
const GOOGLE_FOUND =
  "Datos rellenados. Revísalos y elige el libro: no se guarda nada hasta que pulses «Guardar».";
const GOOGLE_NOT_FOUND =
  "Ni Google Books ni Open Library conocen este ISBN. Rellena la edición a mano.";
const GOOGLE_ERROR =
  "No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar la edición a mano.";

// The value «Edición y copia» starts with. The screen keeps it, so it survives when the
// edition fields are unmounted.
function initialEdition() {
  return {
    name: "",
    coverUrl: "",
    isbn: "",
    pages: "",
    editionType: NONE,
    languages: [DEFAULT_LANGUAGE],
    collectionId: NONE,
    collectionNumber: "",
    location: { houseId: NONE, roomId: NONE, bookcaseId: NONE, shelfId: NONE }
  };
}

export default class NewEdition extends NavigationMixin(LightningElement) {
  // Loading
  loaded = false;
  loadError = false;
  loadId = 0;
  loading = false;
  // Cleared after creating or cancelling: it loads again when the user comes back.
  stale = false;

  // Options received from the org
  editionTypeOptions = [];
  languageOptions = [];
  collectionOptions = [];
  houseOptions = [];
  roomOptions = [];
  bookcaseOptions = [];
  shelfOptions = [];

  // Edition and copy
  editionValue = initialEdition();

  // Checks, bar and saving
  booksInvalid = false;
  barText = "";
  barIsError = false;
  saving = false;
  // What the org refused, one message per line: { key, text }.
  saveErrors = [];

  searchText = "";
  // The last answer of searchBooks that still applies, or null.
  result = null;
  searchError = false;
  // The books chosen, in the order they were chosen: { id, title, authors }.
  chosen = [];
  requestId = 0;
  timer = null;
  // The text has a search that has not answered yet.
  searchDue = false;

  // Lightning may keep the page alive: what was written stays unless it was cleared.
  // A failed load left nothing to keep, so it is tried again.
  connectedCallback() {
    if (this.stale || !(this.loaded || this.loading)) {
      this.reset();
    } else if (this.searchDue) {
      this.runSearch();
    }
  }

  // Coming back to a page that stayed alive may not reconnect the component.
  @wire(CurrentPageReference)
  handlePageReference(reference) {
    if (
      (this.stale || this.loadError) &&
      reference?.attributes?.componentName === "c__newEdition"
    ) {
      this.reset();
    }
  }

  // The initial values and fresh lists. Hiding the form also resets its children.
  reset() {
    this.stale = false;
    this.loading = true;
    this.loaded = false;
    this.loadError = false;
    this.editionTypeOptions = [];
    this.languageOptions = [];
    this.collectionOptions = [];
    this.houseOptions = [];
    this.roomOptions = [];
    this.bookcaseOptions = [];
    this.shelfOptions = [];
    this.clearForm();
    this.saving = false;

    const id = ++this.loadId;
    getFormData().then(
      (data) => {
        if (id !== this.loadId) {
          return;
        }
        this.loading = false;
        this.editionTypeOptions = data.editionTypes || [];
        this.languageOptions = data.languages || [];
        this.collectionOptions = data.collections || [];
        this.houseOptions = data.houses || [];
        this.roomOptions = data.rooms || [];
        this.bookcaseOptions = data.bookcases || [];
        this.shelfOptions = data.shelves || [];
        this.loaded = true;
      },
      () => {
        // The error detail is never shown nor logged.
        if (id === this.loadId) {
          this.loading = false;
          this.loadError = true;
        }
      }
    );
  }

  // What the user fills in, the chosen books, the error marks and the book search go back
  // to the initial state. The lists stay.
  clearForm() {
    this.cancelPending();
    // A book search that is still in flight is discarded.
    this.requestId++;
    this.searchText = "";
    this.resetResults();
    this.chosen = [];
    this.editionValue = initialEdition();
    this.booksInvalid = false;
    this.barText = "";
    this.barIsError = false;
    this.saveErrors = [];
  }

  disconnectedCallback() {
    this.cancelPending();
    // An answer that arrives after the screen is gone is discarded.
    this.requestId++;
    this.loadId++;
    this.loading = false;
  }

  get showLoadError() {
    return this.loadError;
  }

  get showForm() {
    return this.loaded;
  }

  get dialogNote() {
    return DIALOG_NOTE;
  }

  get googleFoundMessage() {
    return GOOGLE_FOUND;
  }

  get googleNotFoundMessage() {
    return GOOGLE_NOT_FOUND;
  }

  get googleErrorMessage() {
    return GOOGLE_ERROR;
  }

  get hasSaveErrors() {
    return this.saveErrors.length > 0;
  }

  get searchClass() {
    return this.booksInvalid ? "control control_error" : "control";
  }

  get searchInvalidAttribute() {
    return this.booksInvalid ? "true" : "false";
  }

  get barClass() {
    return this.barIsError ? "bar-message bar-message_error" : "bar-message";
  }

  get saveLabel() {
    return this.saving ? "Guardando…" : "Guardar";
  }

  get editionFields() {
    return this.template.querySelector("c-edition-fields");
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
    this.searchDue = true;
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
    this.booksInvalid = false;
    this.searchText = "";
    this.resetResults();
  }

  handleRemove(event) {
    const id = event.currentTarget.dataset.id;
    this.chosen = this.chosen.filter((b) => b.id !== id);
  }

  // The edition fields tell the whole value and every list a «Nueva» changed.
  handleEditionChange(event) {
    this.editionValue = event.detail.value;
  }

  handleEditionOptions(event) {
    const { name, options } = event.detail;
    switch (name) {
      case "collections":
        this.collectionOptions = options;
        break;
      case "houses":
        this.houseOptions = options;
        break;
      case "rooms":
        this.roomOptions = options;
        break;
      case "bookcases":
        this.bookcaseOptions = options;
        break;
      default:
        this.shelfOptions = options;
    }
  }

  // A search starts from an empty form.
  handleIsbnSearch() {
    this.clearForm();
    this.editionFields.reset();
  }

  // What the search brings is written into the edition value. Languages, type, collection and
  // location are never touched, and no book is ever chosen: at most the title is proposed.
  handleIsbnFound(event) {
    const found = event.detail;
    const edition = { ...this.editionValue };
    if (found.title) {
      edition.name = found.title;
    }
    if (found.pages !== null && found.pages !== undefined) {
      edition.pages = String(found.pages);
    }
    if (found.coverUrl) {
      edition.coverUrl = found.coverUrl;
    }
    if (found.isbn) {
      edition.isbn = found.isbn;
    }
    this.editionValue = edition;

    if (found.title && this.chosen.length === 0) {
      this.cancelPending();
      this.searchText = found.title;
      this.runSearch();
    }
  }

  handleSave() {
    if (this.saving) {
      return;
    }
    this.saveErrors = [];
    const booksMissing = this.chosen.length === 0;
    const check = this.editionFields.validate();
    const missing = [];
    if (booksMissing) {
      missing.push("al menos un libro");
    }
    missing.push(...check.missing);
    const messages = [];
    if (missing.length > 0) {
      messages.push(`Falta: ${missing.join(", ")}.`);
    }
    messages.push(...check.formats);
    this.booksInvalid = booksMissing;
    if (messages.length > 0) {
      this.showBar(messages.join(" "), true);
      return;
    }

    this.showBar("", false);
    this.saving = true;
    const { edition, shelfId } = this.editionFields.getEdition();
    saveEdition({
      edition,
      bookIds: this.chosen.map((b) => b.id),
      shelfId
    }).then(
      (saved) => this.handleSaved(saved),
      () => {
        // The error detail is never shown nor logged.
        this.saving = false;
        this.showBar(SAVE_ERROR, true);
      }
    );
  }

  handleSaved(saved) {
    if (saved.editionId) {
      this[NavigationMixin.Navigate]({
        type: "standard__recordPage",
        attributes: {
          recordId: saved.editionId,
          objectApiName: "Edition__c",
          actionName: "view"
        }
      });
      this.clear();
      return;
    }
    this.saving = false;
    const errors = saved.errors || [];
    if (errors.length === 0) {
      this.showBar(SAVE_ERROR, true);
      return;
    }
    this.saveErrors = errors.map((text, index) => ({
      key: `error-${index}`,
      text
    }));
  }

  showBar(text, isError) {
    this.barText = text;
    this.barIsError = isError;
  }

  handleCancel() {
    this[NavigationMixin.Navigate]({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
    this.clear();
  }

  // The edition was created or cancelled: nothing of it stays on the screen.
  clear() {
    this.reset();
    this.stale = true;
  }

  runSearch() {
    const id = ++this.requestId;
    this.searchDue = true;
    searchBooks({
      text: this.searchText,
      excludedIds: this.chosen.map((b) => b.id)
    })
      .then((result) => {
        if (id === this.requestId) {
          this.searchDue = false;
          this.result = result;
          this.searchError = false;
        }
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        if (id === this.requestId) {
          this.searchDue = false;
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
    this.searchDue = false;
    this.result = null;
    this.searchError = false;
  }
}
