import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import saveBook from "@salesforce/apex/NewBookController.saveBook";
import saveEdition from "@salesforce/apex/NewBookController.saveEdition";
import createOption from "@salesforce/apex/NewBookController.createOption";
import searchIsbn from "@salesforce/apex/NewBookController.searchIsbn";

const INITIAL_STATUS = "Pending";
const INITIAL_ROLE = "Author";
const DEFAULT_AUTHOR_LABEL = "VV.AA.";
const NO_AUTHOR = "";
const NONE = "";
const NEGATIVE_NUMBER = "El número en la saga no puede ser negativo.";
const MISSING_NUMBER_FIELD = "Falta el nº en la saga.";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";
const PAGES_FORMAT = "Las páginas deben ser un número entero mayor que 0.";
const COLLECTION_NUMBER_FORMAT =
  "El nº en la colección debe ser un número entero mayor que 0.";
const EDITION_NOT_CREATED =
  "No se ha creado ni la edición ni la copia. Lo que escribiste se conserva.";
const DEFAULT_LANGUAGE = "Spanish";
const CREATE_ERROR = "No se ha podido crear. Inténtalo de nuevo.";
const ISBN_EMPTY = "Escribe un ISBN para buscar.";
const ISBN_FILLED =
  "Datos rellenados. Revísalos: no se guarda nada hasta que pulses «Guardar».";
const ISBN_NOT_FOUND =
  "Google Books no conoce este ISBN. Rellena el libro a mano.";
const ISBN_ERROR =
  "Google Books no responde. Puedes intentarlo otra vez o rellenar el libro a mano.";

// What each «Nuevo» / «Nueva» button creates. `parent` is the location level above.
const CREATABLE = {
  author: { object: "Author__c", title: "Nuevo autor" },
  saga: { object: "Saga__c", title: "Nueva saga" },
  universe: { object: "Universe__c", title: "Nuevo universo" },
  collection: { object: "Collection__c", title: "Nueva colección" },
  house: { object: "House__c", title: "Nueva casa" },
  room: { object: "Room__c", title: "Nueva habitación", parent: "house" },
  bookcase: {
    object: "Bookcase__c",
    title: "Nueva estantería",
    parent: "room"
  },
  shelf: { object: "Shelf__c", title: "Nueva balda", parent: "bookcase" }
};
const LOCATION_LEVELS = ["house", "room", "bookcase", "shelf"];

function isPositiveInteger(text) {
  const number = Number(text);
  return Number.isInteger(number) && number > 0;
}

export default class NewBook extends NavigationMixin(LightningElement) {
  // Loading
  loaded = false;
  loadError = false;
  loadId = 0;

  // Options received from the org
  readingOptions = [];
  tagOptions = [];
  roleOptions = [];
  authorOptions = [];
  sagaOptions = [];
  universeOptions = [];
  editionTypeOptions = [];
  languageOptions = [];
  collectionOptions = [];
  houseOptions = [];
  roomOptions = [];
  bookcaseOptions = [];
  shelfOptions = [];

  // Book
  bookTitle = "";
  subtitle = "";
  synopsis = "";
  readingStatus = INITIAL_STATUS;
  isComic = false;
  selectedTags = [];
  markedTags = [];
  sagaId = NONE;
  sagaNumber = "";
  universeId = NONE;
  sagaNumberError = "";

  // Authors
  rows = [];
  nextRowNumber = 1;

  // Edition and copy
  addEdition = true;
  editionName = "";
  coverUrl = "";
  coverFailed = false;
  isbn = "";
  pages = "";
  editionType = NONE;
  selectedLanguages = [DEFAULT_LANGUAGE];
  markedLanguages = [];
  collectionId = NONE;
  collectionNumber = "";
  houseId = NONE;
  roomId = NONE;
  bookcaseId = NONE;
  shelfId = NONE;
  editionNameInvalid = false;
  pagesError = "";
  editionTypeInvalid = false;
  collectionNumberError = "";
  locationMark = "";

  // Checks, bar and saving
  titleInvalid = false;
  duplicateAuthorIds = [];
  barText = "";
  barIsError = false;
  saving = false;
  result = null;
  correcting = false;

  // Dialog to create a record on the fly (null when closed)
  dialog = null;
  focusDialog = false;

  // Fill in with the ISBN (Google Books)
  isbnQuery = "";
  searching = false;
  searchId = 0;
  googleMessage = "";
  googleIsInfo = false;

  connectedCallback() {
    // Fresh state every time the component is mounted: nothing is kept between visits.
    this.loaded = false;
    this.loadError = false;
    this.readingOptions = [];
    this.tagOptions = [];
    this.roleOptions = [];
    this.authorOptions = [];
    this.sagaOptions = [];
    this.universeOptions = [];
    this.editionTypeOptions = [];
    this.languageOptions = [];
    this.collectionOptions = [];
    this.houseOptions = [];
    this.roomOptions = [];
    this.bookcaseOptions = [];
    this.shelfOptions = [];
    this.addEdition = true;
    this.editionName = "";
    this.coverUrl = "";
    this.coverFailed = false;
    this.isbn = "";
    this.pages = "";
    this.editionType = NONE;
    this.selectedLanguages = [DEFAULT_LANGUAGE];
    this.markedLanguages = [];
    this.collectionId = NONE;
    this.collectionNumber = "";
    this.houseId = NONE;
    this.roomId = NONE;
    this.bookcaseId = NONE;
    this.shelfId = NONE;
    this.editionNameInvalid = false;
    this.pagesError = "";
    this.editionTypeInvalid = false;
    this.collectionNumberError = "";
    this.locationMark = "";
    this.bookTitle = "";
    this.subtitle = "";
    this.synopsis = "";
    this.readingStatus = INITIAL_STATUS;
    this.isComic = false;
    this.selectedTags = [];
    this.markedTags = [];
    this.sagaId = NONE;
    this.sagaNumber = "";
    this.universeId = NONE;
    this.sagaNumberError = "";
    this.nextRowNumber = 1;
    this.rows = [this.newRow()];
    this.titleInvalid = false;
    this.duplicateAuthorIds = [];
    this.barText = "";
    this.barIsError = false;
    this.saving = false;
    this.result = null;
    this.correcting = false;
    this.dialog = null;
    this.focusDialog = false;
    this.isbnQuery = "";
    this.searching = false;
    this.searchId++;
    this.googleMessage = "";
    this.googleIsInfo = false;

    const id = ++this.loadId;
    getFormData().then(
      (data) => {
        if (id !== this.loadId) {
          return;
        }
        this.readingOptions = data.readingStatuses;
        this.tagOptions = data.tags;
        this.roleOptions = data.roles;
        this.authorOptions = data.authors;
        this.sagaOptions = data.sagas || [];
        this.universeOptions = data.universes || [];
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
          this.loadError = true;
        }
      }
    );
  }

  renderedCallback() {
    // When a level of the location is emptied by the level above, the options that
    // change and the old `selected` can both stay marked: the browser keeps the last
    // one. The value of each select is set again from the state.
    this.template.querySelectorAll("select[data-level]").forEach((select) => {
      const value = this[`${select.dataset.level}Id`];
      if (select.value !== value) {
        select.value = value;
      }
    });
    if (this.focusDialog) {
      const name = this.template.querySelector("[data-id='dialog-name']");
      if (name) {
        name.focus();
        this.focusDialog = false;
      }
    }
    // The synopsis has no `value` binding (LWC1057): when the code changes it (the
    // search by ISBN), the textarea is set here. What the user types is already equal.
    const synopsis = this.template.querySelector("[data-id='book-synopsis']");
    if (synopsis && synopsis.value !== this.synopsis) {
      synopsis.value = this.synopsis;
    }
  }

  disconnectedCallback() {
    this.loadId++;
    this.searchId++;
  }

  // `proposed` is the name Google gave when no author of the org matches it.
  newRow() {
    return {
      key: `row-${this.nextRowNumber++}`,
      authorId: NO_AUTHOR,
      role: INITIAL_ROLE,
      proposed: ""
    };
  }

  // ---- What the template shows ----

  get showLoadError() {
    return this.loadError;
  }

  get showForm() {
    return this.loaded && (!this.result || this.correcting);
  }

  get showResult() {
    return this.result !== null && !this.correcting;
  }

  // Everything but the edition card is hidden while the edition is being corrected.
  get showBookCards() {
    return !this.correcting;
  }

  get heading() {
    if (this.correcting) {
      return `Edición de «${this.result.title}»`;
    }
    return this.result
      ? `«${this.result.title}» se ha guardado, pero no entero`
      : "Nuevo libro";
  }

  get readingItems() {
    return this.readingOptions.map((o) => ({
      value: o.value,
      label: o.label,
      selected: o.value === this.readingStatus
    }));
  }

  get availableTags() {
    return this.dualItems("tags", false);
  }

  get chosenTags() {
    return this.dualItems("tags", true);
  }

  get availableLanguages() {
    return this.dualItems("languages", false);
  }

  get chosenLanguages() {
    return this.dualItems("languages", true);
  }

  // The two dual lists (tags and languages) share the same code: this says which
  // properties each one uses.
  listKeys(list) {
    return list === "languages"
      ? {
          options: this.languageOptions,
          selected: "selectedLanguages",
          marked: "markedLanguages"
        }
      : {
          options: this.tagOptions,
          selected: "selectedTags",
          marked: "markedTags"
        };
  }

  dualItems(list, chosen) {
    const keys = this.listKeys(list);
    const selected = this[keys.selected];
    const marked = this[keys.marked];
    return keys.options
      .filter((o) => selected.includes(o.value) === chosen)
      .map((o) => {
        const isMarked = marked.includes(o.value);
        return {
          value: o.value,
          label: o.label,
          pressed: isMarked ? "true" : "false",
          className: isMarked ? "item item_marked" : "item"
        };
      });
  }

  // ---- Edition and copy ----

  get noEdition() {
    return !this.addEdition && !this.correcting;
  }

  get columnsClass() {
    return this.correcting ? "columns columns_single" : "columns";
  }

  get showCover() {
    return this.coverUrl.trim() !== "" && !this.coverFailed;
  }

  get editionNameClass() {
    return this.editionNameInvalid ? "control control_error" : "control";
  }

  get editionNameInvalidAttribute() {
    return this.editionNameInvalid ? "true" : "false";
  }

  get pagesClass() {
    return this.pagesError ? "control control_error" : "control";
  }

  get pagesInvalidAttribute() {
    return this.pagesError ? "true" : "false";
  }

  get editionTypeClass() {
    return this.editionTypeInvalid ? "control control_error" : "control";
  }

  get editionTypeInvalidAttribute() {
    return this.editionTypeInvalid ? "true" : "false";
  }

  get editionTypeItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Elige un tipo",
        selected: this.editionType === NONE
      },
      ...this.editionTypeOptions.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this.editionType
      }))
    ];
  }

  get noCollection() {
    return this.collectionId === NONE;
  }

  get collectionItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Sin colección",
        selected: this.noCollection
      },
      ...this.collectionOptions.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this.collectionId
      }))
    ];
  }

  get collectionNumberClass() {
    return this.collectionNumberError ? "control control_error" : "control";
  }

  get collectionNumberInvalidAttribute() {
    return this.collectionNumberError ? "true" : "false";
  }

  // One level of the location: its options are the children of the level above.
  locationField(level, options, parentId, selectedId, noParentHint, hint) {
    const disabled = level !== "house" && parentId === NONE;
    const marked = this.locationMark === level;
    const children =
      level === "house"
        ? options
        : options.filter((o) => o.parentId === parentId);
    return {
      disabled,
      newDisabled: disabled || this.saving,
      hasError: marked,
      invalid: marked ? "true" : "false",
      className: marked ? "control control_error" : "control",
      items: [
        {
          key: "none",
          value: NONE,
          label: disabled ? noParentHint : hint,
          selected: selectedId === NONE
        },
        ...children.map((o) => ({
          key: o.value,
          value: o.value,
          label: o.label,
          selected: o.value === selectedId
        }))
      ]
    };
  }

  get houseField() {
    return this.locationField(
      "house",
      this.houseOptions,
      NONE,
      this.houseId,
      "",
      "Elige una casa"
    );
  }

  get roomField() {
    return this.locationField(
      "room",
      this.roomOptions,
      this.houseId,
      this.roomId,
      "Elige antes la casa",
      "Elige una habitación"
    );
  }

  get bookcaseField() {
    return this.locationField(
      "bookcase",
      this.bookcaseOptions,
      this.roomId,
      this.bookcaseId,
      "Elige antes la habitación",
      "Elige una estantería"
    );
  }

  get shelfField() {
    return this.locationField(
      "shelf",
      this.shelfOptions,
      this.bookcaseId,
      this.shelfId,
      "Elige antes la estantería",
      "Elige una balda"
    );
  }

  // The first level of the location without a choice.
  firstUnchosenLevel() {
    if (this.houseId === NONE) {
      return "house";
    }
    if (this.roomId === NONE) {
      return "room";
    }
    if (this.bookcaseId === NONE) {
      return "bookcase";
    }
    return "shelf";
  }

  get authorRows() {
    return this.rows.map((row) => {
      const invalid = this.duplicateAuthorIds.includes(row.authorId);
      return {
        key: row.key,
        invalid: invalid ? "true" : "false",
        hasError: invalid,
        errorText: invalid ? this.duplicateMessage(row.authorId) : "",
        hasProposal: row.proposed !== "",
        proposalText: `Google propone «${row.proposed}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige otro.`,
        authorClass: invalid ? "control control_error" : "control",
        authorItems: [
          {
            key: "none",
            value: NO_AUTHOR,
            label: "Elige un autor",
            selected: row.authorId === NO_AUTHOR
          },
          ...this.authorOptions.map((o) => ({
            key: o.value,
            value: o.value,
            label: o.label,
            selected: o.value === row.authorId
          }))
        ],
        roleItems: this.roleOptions.map((o) => ({
          value: o.value,
          label: o.label,
          selected: o.value === row.role
        }))
      };
    });
  }

  get hasNoAuthors() {
    return this.rows.length === 0;
  }

  get noSaga() {
    return this.sagaId === NONE;
  }

  get sagaItems() {
    return [
      { key: "none", value: NONE, label: "Sin saga", selected: this.noSaga },
      ...this.sagaOptions.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this.sagaId
      }))
    ];
  }

  get universeItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Sin universo",
        selected: this.universeId === NONE
      },
      ...this.universeOptions.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this.universeId
      }))
    ];
  }

  get sagaNumberLabel() {
    return this.noSaga ? "Nº en la saga" : "Nº en la saga *";
  }

  get sagaUniverseName() {
    const saga = this.sagaOptions.find((o) => o.value === this.sagaId);
    return saga && saga.universeName
      ? saga.universeName
      : "La saga no tiene universo";
  }

  get sagaNumberClass() {
    return this.sagaNumberError ? "control control_error" : "control";
  }

  get sagaNumberInvalidAttribute() {
    return this.sagaNumberError ? "true" : "false";
  }

  get titleClass() {
    return this.titleInvalid ? "control control_error" : "control";
  }

  get titleInvalidAttribute() {
    return this.titleInvalid ? "true" : "false";
  }

  get barClass() {
    return this.barIsError ? "bar-message bar-message_error" : "bar-message";
  }

  get saveLabel() {
    return this.saving ? "Guardando…" : "Guardar";
  }

  get searchLabel() {
    return this.searching ? "Buscando…" : "Buscar";
  }

  get searchDisabled() {
    return this.searching || this.saving;
  }

  get googleClass() {
    return this.googleIsInfo
      ? "google-message google-message_info"
      : "google-message google-message_warning";
  }

  // ---- Book fields ----

  handleTitleInput(event) {
    this.bookTitle = event.target.value;
    this.titleInvalid = false;
  }

  handleSubtitleInput(event) {
    this.subtitle = event.target.value;
  }

  handleSynopsisInput(event) {
    this.synopsis = event.target.value;
  }

  handleStatusChange(event) {
    this.readingStatus = event.target.value;
  }

  handleComicChange(event) {
    this.isComic = event.target.checked;
  }

  handleSagaChange(event) {
    this.applySaga(event.target.value);
  }

  applySaga(sagaId) {
    this.sagaId = sagaId;
    // Choosing a saga drops the own universe; going back drops the number and the
    // own universe does not come back.
    this.universeId = NONE;
    if (this.sagaId === NONE) {
      this.sagaNumber = "";
    }
    this.sagaNumberError = "";
  }

  handleSagaNumberInput(event) {
    this.sagaNumber = event.target.value;
    this.sagaNumberError = "";
  }

  handleUniverseChange(event) {
    this.universeId = event.target.value;
  }

  // ---- Dual lists (tags and languages, chosen with data-list) ----

  handleListToggle(event) {
    const keys = this.listKeys(event.currentTarget.dataset.list);
    const value = event.currentTarget.dataset.value;
    this[keys.marked] = this[keys.marked].includes(value)
      ? this[keys.marked].filter((v) => v !== value)
      : [...this[keys.marked], value];
  }

  // ▶ passes to «Seleccionadas» every marked value of «Disponibles».
  handleListAdd(event) {
    const keys = this.listKeys(event.currentTarget.dataset.list);
    const moving = keys.options
      .map((o) => o.value)
      .filter(
        (v) => !this[keys.selected].includes(v) && this[keys.marked].includes(v)
      );
    if (moving.length === 0) {
      return;
    }
    this[keys.selected] = [...this[keys.selected], ...moving];
    this[keys.marked] = [];
  }

  // ◀ gives back to «Disponibles» every marked value of «Seleccionadas».
  handleListRemove(event) {
    const keys = this.listKeys(event.currentTarget.dataset.list);
    const staying = this[keys.selected].filter(
      (v) => !this[keys.marked].includes(v)
    );
    if (staying.length === this[keys.selected].length) {
      return;
    }
    this[keys.selected] = staying;
    this[keys.marked] = [];
  }

  // ---- Edition and copy ----

  handleAddEditionChange(event) {
    this.addEdition = event.target.checked;
  }

  handleEditionNameInput(event) {
    this.editionName = event.target.value;
    this.editionNameInvalid = false;
  }

  handleCoverInput(event) {
    this.coverUrl = event.target.value;
    this.coverFailed = false;
  }

  handleCoverError() {
    this.coverFailed = true;
  }

  handleIsbnInput(event) {
    this.isbn = event.target.value;
  }

  handlePagesInput(event) {
    this.pages = event.target.value;
    this.pagesError = "";
  }

  handleEditionTypeChange(event) {
    this.editionType = event.target.value;
    this.editionTypeInvalid = false;
  }

  handleCollectionChange(event) {
    this.applyCollection(event.target.value);
  }

  applyCollection(collectionId) {
    this.collectionId = collectionId;
    if (this.collectionId === NONE) {
      this.collectionNumber = "";
    }
    this.collectionNumberError = "";
  }

  handleCollectionNumberInput(event) {
    this.collectionNumber = event.target.value;
    this.collectionNumberError = "";
  }

  // Changing a level empties the ones below it.
  handleLocationChange(event) {
    this.applyLocation(event.target.dataset.level, event.target.value);
  }

  applyLocation(level, value) {
    switch (level) {
      case "house":
        this.houseId = value;
        this.roomId = NONE;
        this.bookcaseId = NONE;
        this.shelfId = NONE;
        break;
      case "room":
        this.roomId = value;
        this.bookcaseId = NONE;
        this.shelfId = NONE;
        break;
      case "bookcase":
        this.bookcaseId = value;
        this.shelfId = NONE;
        break;
      default:
        this.shelfId = value;
    }
    this.locationMark = "";
  }

  // ---- Authors ----

  handleAddAuthor() {
    this.rows = [...this.rows, this.newRow()];
  }

  handleRemoveAuthor(event) {
    const key = event.currentTarget.dataset.key;
    const removed = this.rows.find((r) => r.key === key);
    this.rows = this.rows.filter((r) => r.key !== key);
    if (removed) {
      this.clearDuplicateMark(removed.authorId);
    }
  }

  handleAuthorChange(event) {
    this.applyAuthor(event.target.dataset.key, event.target.value);
  }

  applyAuthor(key, authorId) {
    const row = this.rows.find((r) => r.key === key);
    const previous = row.authorId;
    // Choosing an author (or creating one) in a row settles Google's proposal there.
    this.rows = this.rows.map((r) => {
      if (r.key !== key) {
        return r;
      }
      return {
        ...r,
        authorId,
        proposed: authorId === NO_AUTHOR ? r.proposed : ""
      };
    });
    this.clearDuplicateMark(previous);
  }

  handleRoleChange(event) {
    const key = event.target.dataset.key;
    this.rows = this.rows.map((r) => {
      return r.key === key ? { ...r, role: event.target.value } : r;
    });
  }

  clearDuplicateMark(authorId) {
    this.duplicateAuthorIds = this.duplicateAuthorIds.filter(
      (id) => id !== authorId
    );
  }

  authorLabel(authorId) {
    const option = this.authorOptions.find((o) => o.value === authorId);
    return option ? option.label : "";
  }

  duplicateMessage(authorId) {
    return `${this.authorLabel(authorId)} está en más de una fila de Autores.`;
  }

  // The authors chosen in more than one row, in the order of their first row.
  repeatedAuthorIds() {
    const counts = new Map();
    this.rows
      .filter((r) => r.authorId !== NO_AUTHOR)
      .forEach((r) =>
        counts.set(r.authorId, (counts.get(r.authorId) || 0) + 1)
      );
    return [...counts.keys()].filter((id) => counts.get(id) > 1);
  }

  // ---- Fill in with the ISBN (Google Books) ----

  handleIsbnQueryInput(event) {
    this.isbnQuery = event.target.value;
  }

  handleIsbnQueryKeydown(event) {
    if (event.key === "Enter") {
      event.preventDefault();
      this.handleSearch();
    }
  }

  handleSearch() {
    if (this.searchDisabled) {
      return;
    }
    if (this.isbnQuery.trim() === "") {
      this.showGoogle(ISBN_EMPTY, false);
      return;
    }
    this.searching = true;
    this.showGoogle("", false);
    const id = ++this.searchId;
    searchIsbn({ isbn: this.isbnQuery }).then(
      (found) => {
        if (id !== this.searchId) {
          return;
        }
        this.searching = false;
        this.applyIsbnResult(found);
      },
      () => {
        // The error detail is never shown nor logged.
        if (id !== this.searchId) {
          return;
        }
        this.searching = false;
        this.showGoogle(ISBN_ERROR, false);
      }
    );
  }

  showGoogle(text, isInfo) {
    this.googleMessage = text;
    this.googleIsInfo = isInfo;
  }

  // What Google brings replaces the field; what it does not bring leaves it as it was.
  applyIsbnResult(found) {
    if (found.status === "NOT_FOUND") {
      this.showGoogle(ISBN_NOT_FOUND, false);
      return;
    }
    if (found.status !== "FOUND") {
      this.showGoogle(ISBN_ERROR, false);
      return;
    }
    if (found.title) {
      this.bookTitle = found.title;
      this.titleInvalid = false;
      this.editionName = found.title;
      this.editionNameInvalid = false;
    }
    if (found.subtitle) {
      this.subtitle = found.subtitle;
    }
    if (found.description) {
      this.synopsis = found.description;
    }
    if (found.pages !== null && found.pages !== undefined) {
      this.pages = String(found.pages);
      this.pagesError = "";
    }
    if (found.coverUrl) {
      this.coverUrl = found.coverUrl;
      this.coverFailed = false;
    }
    if (found.isbn) {
      this.isbn = found.isbn;
    }
    if (
      found.language &&
      this.languageOptions.some((o) => o.value === found.language)
    ) {
      this.selectedLanguages = [found.language];
      this.markedLanguages = [];
    }
    this.addEdition = true;
    const authors = found.authors || [];
    if (authors.length > 0) {
      this.rows = authors.map((a) => ({
        ...this.newRow(),
        authorId: a.authorId || NO_AUTHOR,
        proposed: a.authorId ? "" : a.googleName
      }));
      this.duplicateAuthorIds = [];
    }
    this.showGoogle(ISBN_FILLED, true);
  }

  // ---- Create on the fly ----

  get dialogNameClass() {
    return this.dialog.error ? "control control_error" : "control";
  }

  get dialogNameInvalid() {
    return this.dialog.error ? "true" : "false";
  }

  get dialogUniverseItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Sin universo",
        selected: this.dialog.universeId === NONE
      },
      ...this.universeOptions.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this.dialog.universeId
      }))
    ];
  }

  // The label chosen in a location level.
  locationLabel(level) {
    const options = this[`${level}Options`];
    const option = options.find((o) => o.value === this[`${level}Id`]);
    return option ? option.label : "";
  }

  handleNew(event) {
    const kind = event.currentTarget.dataset.kind;
    const creatable = CREATABLE[kind];
    let parentId = null;
    let where = "";
    if (creatable.parent) {
      parentId = this[`${creatable.parent}Id`];
      where = LOCATION_LEVELS.slice(
        0,
        LOCATION_LEVELS.indexOf(creatable.parent) + 1
      )
        .map((level) => this.locationLabel(level))
        .join(" › ");
    }
    const rowKey = event.currentTarget.dataset.key;
    // «Nuevo» in a row with Google's proposal opens with that name already written.
    const row =
      kind === "author" ? this.rows.find((r) => r.key === rowKey) : null;
    this.dialog = {
      kind,
      title: creatable.title,
      where,
      parentId,
      rowKey,
      isSaga: kind === "saga",
      name: row ? row.proposed : "",
      universeId: NONE,
      error: "",
      creating: false
    };
    this.focusDialog = true;
  }

  handleDialogNameInput(event) {
    this.dialog = { ...this.dialog, name: event.target.value };
  }

  handleDialogUniverseChange(event) {
    this.dialog = { ...this.dialog, universeId: event.target.value };
  }

  handleDialogCancel() {
    if (!this.dialog.creating) {
      this.dialog = null;
    }
  }

  handleDialogKeydown(event) {
    if (event.key === "Escape") {
      this.handleDialogCancel();
    }
  }

  handleDialogCreate() {
    const dialog = this.dialog;
    if (dialog.creating) {
      return;
    }
    this.dialog = { ...dialog, creating: true, error: "" };
    const parentId = dialog.isSaga
      ? dialog.universeId || null
      : dialog.parentId;
    createOption({
      objectApiName: CREATABLE[dialog.kind].object,
      name: dialog.name,
      parentId
    }).then(
      (created) => {
        if (created.error || !created.id) {
          this.dialogFailed(created.error || CREATE_ERROR);
          return;
        }
        this.applyCreated(dialog, created);
        this.dialog = null;
      },
      () => {
        // The error detail is never shown nor logged.
        this.dialogFailed(CREATE_ERROR);
      }
    );
  }

  dialogFailed(message) {
    this.dialog = { ...this.dialog, creating: false, error: message };
  }

  // The level takes the list the org returned and the new record is chosen as if it
  // had been picked from the dropdown.
  applyCreated(dialog, created) {
    const children = (current) => [
      ...current.filter((o) => o.parentId !== dialog.parentId),
      ...created.options
    ];
    switch (dialog.kind) {
      case "author":
        this.authorOptions = created.options;
        this.applyAuthor(dialog.rowKey, created.id);
        break;
      case "saga":
        this.sagaOptions = created.options;
        this.applySaga(created.id);
        break;
      case "universe":
        this.universeOptions = created.options;
        this.universeId = created.id;
        break;
      case "collection":
        this.collectionOptions = created.options;
        this.applyCollection(created.id);
        break;
      case "house":
        this.houseOptions = created.options;
        this.applyLocation("house", created.id);
        break;
      case "room":
        this.roomOptions = children(this.roomOptions);
        this.applyLocation("room", created.id);
        break;
      case "bookcase":
        this.bookcaseOptions = children(this.bookcaseOptions);
        this.applyLocation("bookcase", created.id);
        break;
      default:
        this.shelfOptions = children(this.shelfOptions);
        this.applyLocation("shelf", created.id);
    }
  }

  // ---- Save ----

  handleSave() {
    if (this.saving) {
      return;
    }
    if (this.correcting) {
      this.saveEditionOnly();
      return;
    }
    const titleMissing = this.bookTitle.trim() === "";
    // What the browser cannot read as a number counts as empty.
    const number = this.sagaNumber === "" ? NaN : Number(this.sagaNumber);
    const numberMissing = !this.noSaga && Number.isNaN(number);
    const numberNegative = !this.noSaga && number < 0;
    const repeated = this.repeatedAuthorIds();
    // The edition fields are only checked with the checkbox marked.
    const edition = this.addEdition;
    const editionCheck = this.checkEdition(edition);
    const missing = [];
    if (titleMissing) {
      missing.push("título");
    }
    if (numberMissing) {
      missing.push("nº en la saga");
    }
    missing.push(...editionCheck.missing);
    const messages = [];
    if (missing.length > 0) {
      messages.push(`Falta: ${missing.join(", ")}.`);
    }
    if (numberNegative) {
      messages.push(NEGATIVE_NUMBER);
    }
    messages.push(...editionCheck.formats);
    repeated.forEach((id) => messages.push(this.duplicateMessage(id)));
    this.titleInvalid = titleMissing;
    if (numberMissing) {
      this.sagaNumberError = MISSING_NUMBER_FIELD;
    } else if (numberNegative) {
      this.sagaNumberError = NEGATIVE_NUMBER;
    } else {
      this.sagaNumberError = "";
    }
    this.duplicateAuthorIds = repeated;
    if (messages.length > 0) {
      this.showBar(messages.join(" "), true);
      return;
    }

    this.showBar("", false);
    this.saving = true;
    const sentRows = this.rows.filter((r) => r.authorId !== NO_AUTHOR);
    const tags = this.tagOptions
      .map((o) => o.value)
      .filter((v) => this.selectedTags.includes(v));
    saveBook({
      book: {
        Name: this.bookTitle,
        Subtitle__c: this.subtitle,
        Synopsis__c: this.synopsis,
        Reading_Status__c: this.readingStatus,
        Is_Comic__c: this.isComic,
        Tags__c: tags.length > 0 ? tags.join(";") : null,
        Saga__c: this.noSaga ? null : this.sagaId,
        Saga_Number__c: this.noSaga ? null : number,
        Universe__c:
          !this.noSaga || this.universeId === NONE ? null : this.universeId
      },
      authors: sentRows.map((r) => ({
        Author__c: r.authorId,
        Role__c: r.role
      })),
      edition: edition ? this.editionToSend() : null,
      shelfId: edition ? this.shelfId : null
    }).then(
      (saved) => this.handleSaved(saved, sentRows),
      () => {
        // The error detail is never shown nor logged.
        this.saving = false;
        this.showBar(SAVE_ERROR, true);
      }
    );
  }

  // Checks the edition fields (when `active`), marks the wrong ones and says what is
  // missing and which formats are wrong. Shared by the new-book save and «Corregir la edición».
  checkEdition(active) {
    const nameMissing = active && this.editionName.trim() === "";
    const pagesMissing = active && this.pages === "";
    const pagesBad = active && !pagesMissing && !isPositiveInteger(this.pages);
    const typeMissing = active && this.editionType === NONE;
    const collectionBad =
      active &&
      !this.noCollection &&
      this.collectionNumber !== "" &&
      !isPositiveInteger(this.collectionNumber);
    const locationMissing = active && this.shelfId === NONE;
    const missing = [];
    if (nameMissing) {
      missing.push("nombre de la edición");
    }
    if (pagesMissing) {
      missing.push("páginas");
    }
    if (typeMissing) {
      missing.push("tipo de edición");
    }
    if (locationMissing) {
      missing.push("ubicación de la copia");
    }
    const formats = [];
    if (pagesBad) {
      formats.push(PAGES_FORMAT);
    }
    if (collectionBad) {
      formats.push(COLLECTION_NUMBER_FORMAT);
    }
    this.editionNameInvalid = nameMissing;
    if (pagesMissing) {
      this.pagesError = "Faltan las páginas.";
    } else {
      this.pagesError = pagesBad ? PAGES_FORMAT : "";
    }
    this.editionTypeInvalid = typeMissing;
    this.collectionNumberError = collectionBad ? COLLECTION_NUMBER_FORMAT : "";
    this.locationMark = locationMissing ? this.firstUnchosenLevel() : "";
    return { missing, formats };
  }

  // «Corregir la edición»: the book is already saved, only the edition is created.
  saveEditionOnly() {
    const check = this.checkEdition(true);
    const messages = [];
    if (check.missing.length > 0) {
      messages.push(`Falta: ${check.missing.join(", ")}.`);
    }
    messages.push(...check.formats);
    if (messages.length > 0) {
      this.showBar(messages.join(" "), true);
      return;
    }

    this.showBar("", false);
    this.saving = true;
    saveEdition({
      edition: this.editionToSend(),
      bookId: this.result.bookId,
      shelfId: this.shelfId
    }).then(
      (saved) => {
        if (saved.editionId) {
          this.openBook(this.result.bookId);
          return;
        }
        this.saving = false;
        const errors = saved.errors || [];
        this.showBar(errors.length > 0 ? errors.join(" ") : SAVE_ERROR, true);
      },
      () => {
        // The error detail is never shown nor logged.
        this.saving = false;
        this.showBar(SAVE_ERROR, true);
      }
    );
  }

  handleFixEdition() {
    this.correcting = true;
    this.showBar("", false);
  }

  editionToSend() {
    const languages = this.languageOptions
      .map((o) => o.value)
      .filter((v) => this.selectedLanguages.includes(v));
    return {
      Name: this.editionName,
      Cover_URL__c: this.coverUrl === "" ? null : this.coverUrl,
      ISBN__c: this.isbn.replace(/[-\s]/g, "") || null,
      Pages__c: Number(this.pages),
      Edition_Type__c: this.editionType,
      Languages__c: languages.length > 0 ? languages.join(";") : null,
      Collection__c: this.noCollection ? null : this.collectionId,
      Collection_Number__c:
        this.noCollection || this.collectionNumber === ""
          ? null
          : Number(this.collectionNumber)
    };
  }

  handleSaved(saved, sentRows) {
    if (!saved.bookId) {
      this.saving = false;
      const errors = saved.errors || [];
      this.showBar(errors.length > 0 ? errors.join(" ") : SAVE_ERROR, true);
      return;
    }
    const failures = new Map(
      (saved.authorFailures || []).map((f) => [f.authorId, f.message])
    );
    const editionErrors = saved.editionErrors || [];
    if (failures.size === 0 && editionErrors.length === 0) {
      this.openBook(saved.bookId);
      return;
    }

    let linked = sentRows
      .filter((r) => !failures.has(r.authorId))
      .map((r) => this.authorLabel(r.authorId));
    if (linked.length === 0 && saved.defaultAuthorLinked) {
      linked = [DEFAULT_AUTHOR_LABEL];
    }
    this.saving = false;
    this.result = {
      bookId: saved.bookId,
      title: saved.bookName,
      linked: linked.map((name, index) => ({
        key: `linked-${index}`,
        text: `Autor: ${name}`
      })),
      failed: sentRows
        .filter((r) => failures.has(r.authorId))
        .map((r) => ({
          key: r.key,
          text: `Autor: ${this.authorLabel(r.authorId)}`,
          message: failures.get(r.authorId)
        })),
      hasEditionFailure: editionErrors.length > 0,
      editionMessages: editionErrors.map((text, index) => ({
        key: `edition-error-${index}`,
        text
      })),
      editionNotCreated: EDITION_NOT_CREATED
    };
  }

  showBar(text, isError) {
    this.barText = text;
    this.barIsError = isError;
  }

  // ---- Leaving ----

  handleCancel() {
    if (this.correcting) {
      this.openBook(this.result.bookId);
      return;
    }
    this[NavigationMixin.Navigate]({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  }

  handleOpenBook() {
    this.openBook(this.result.bookId);
  }

  openBook(bookId) {
    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId: bookId,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  }
}
