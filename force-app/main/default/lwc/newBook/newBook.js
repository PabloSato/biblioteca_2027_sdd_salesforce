import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import saveBook from "@salesforce/apex/NewBookController.saveBook";

const INITIAL_STATUS = "Pending";
const INITIAL_ROLE = "Author";
const DEFAULT_AUTHOR_LABEL = "VV.AA.";
const NO_AUTHOR = "";
const NONE = "";
const NEGATIVE_NUMBER = "El número en la saga no puede ser negativo.";
const MISSING_NUMBER_FIELD = "Falta el nº en la saga.";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";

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

  // Checks, bar and saving
  titleInvalid = false;
  duplicateAuthorIds = [];
  barText = "";
  barIsError = false;
  saving = false;
  result = null;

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

  disconnectedCallback() {
    this.loadId++;
  }

  newRow() {
    return {
      key: `row-${this.nextRowNumber++}`,
      authorId: NO_AUTHOR,
      role: INITIAL_ROLE
    };
  }

  // ---- What the template shows ----

  get showLoadError() {
    return this.loadError;
  }

  get showForm() {
    return this.loaded && !this.result;
  }

  get showResult() {
    return this.result !== null;
  }

  get heading() {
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
    return this.tagOptions
      .filter((o) => !this.selectedTags.includes(o.value))
      .map((o) => this.tagItem(o));
  }

  get chosenTags() {
    return this.tagOptions
      .filter((o) => this.selectedTags.includes(o.value))
      .map((o) => this.tagItem(o));
  }

  tagItem(option) {
    const marked = this.markedTags.includes(option.value);
    return {
      value: option.value,
      label: option.label,
      pressed: marked ? "true" : "false",
      className: marked ? "item item_marked" : "item"
    };
  }

  get authorRows() {
    return this.rows.map((row) => {
      const invalid = this.duplicateAuthorIds.includes(row.authorId);
      return {
        key: row.key,
        invalid: invalid ? "true" : "false",
        hasError: invalid,
        errorText: invalid ? this.duplicateMessage(row.authorId) : "",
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
    this.sagaId = event.target.value;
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

  // ---- Dual list of tags ----

  handleTagToggle(event) {
    const value = event.currentTarget.dataset.value;
    this.markedTags = this.markedTags.includes(value)
      ? this.markedTags.filter((v) => v !== value)
      : [...this.markedTags, value];
  }

  // ▶ passes to «Seleccionadas» every marked value of «Disponibles».
  handleTagsAdd() {
    const moving = this.tagOptions
      .map((o) => o.value)
      .filter(
        (v) => !this.selectedTags.includes(v) && this.markedTags.includes(v)
      );
    if (moving.length === 0) {
      return;
    }
    this.selectedTags = [...this.selectedTags, ...moving];
    this.markedTags = [];
  }

  // ◀ gives back to «Disponibles» every marked value of «Seleccionadas».
  handleTagsRemove() {
    const staying = this.selectedTags.filter(
      (v) => !this.markedTags.includes(v)
    );
    if (staying.length === this.selectedTags.length) {
      return;
    }
    this.selectedTags = staying;
    this.markedTags = [];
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
    const key = event.target.dataset.key;
    const row = this.rows.find((r) => r.key === key);
    const previous = row.authorId;
    this.rows = this.rows.map((r) => {
      return r.key === key ? { ...r, authorId: event.target.value } : r;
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

  // ---- Save ----

  handleSave() {
    if (this.saving) {
      return;
    }
    const titleMissing = this.bookTitle.trim() === "";
    // What the browser cannot read as a number counts as empty.
    const number = this.sagaNumber === "" ? NaN : Number(this.sagaNumber);
    const numberMissing = !this.noSaga && Number.isNaN(number);
    const numberNegative = !this.noSaga && number < 0;
    const repeated = this.repeatedAuthorIds();
    const missing = [];
    if (titleMissing) {
      missing.push("título");
    }
    if (numberMissing) {
      missing.push("nº en la saga");
    }
    const messages = [];
    if (missing.length > 0) {
      messages.push(`Falta: ${missing.join(", ")}.`);
    }
    if (numberNegative) {
      messages.push(NEGATIVE_NUMBER);
    }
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
      edition: null,
      shelfId: null
    }).then(
      (saved) => this.handleSaved(saved, sentRows),
      () => {
        // The error detail is never shown nor logged.
        this.saving = false;
        this.showBar(SAVE_ERROR, true);
      }
    );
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
    if (failures.size === 0) {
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
        }))
    };
  }

  showBar(text, isError) {
    this.barText = text;
    this.barIsError = isError;
  }

  // ---- Leaving ----

  handleCancel() {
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
