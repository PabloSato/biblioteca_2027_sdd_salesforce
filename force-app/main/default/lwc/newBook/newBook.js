import { LightningElement, wire } from "lwc";
import { CurrentPageReference, NavigationMixin } from "lightning/navigation";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import saveBook from "@salesforce/apex/NewBookController.saveBook";
import saveEdition from "@salesforce/apex/NewBookController.saveEdition";

const INITIAL_STATUS = "Pending";
const INITIAL_ROLE = "Author";
const DEFAULT_AUTHOR_LABEL = "VV.AA.";
const NO_AUTHOR = "";
const NONE = "";
// The tags the summary shows; the rest are only counted.
const SUMMARY_TAGS = 6;
// A number (2) or a range (1-3): up to four digits and two decimals each.
const SAGA_NUMBERS =
  /^(\d{1,4}(?:[.,]\d{1,2})?)(?:\s*-\s*(\d{1,4}(?:[.,]\d{1,2})?))?$/;
const NUMBER_FORMAT = "Escribe un número (2) o un rango (1-3).";
const NUMBER_ORDER =
  "El último número del rango debe ser mayor que el primero.";
const MISSING_NUMBER_FIELD = "Falta el nº en la saga.";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";
const EDITION_NOT_CREATED =
  "No se ha creado ni la edición ni la copia. Lo que escribiste se conserva.";
const DEFAULT_LANGUAGE = "Spanish";
const DIALOG_NOTE = "Se crea ahora y se queda aunque canceles el libro.";
const ISBN_FILLED =
  "Datos rellenados. Revísalos: no se guarda nada hasta que pulses «Guardar».";
const ISBN_NOT_FOUND =
  "Ni Google Books ni Open Library conocen este ISBN. Rellena el libro a mano.";
const ISBN_ERROR =
  "No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar el libro a mano.";

// What each «Nuevo» button of this screen creates. The edition fields create their own.
const CREATABLE = {
  author: { object: "Author__c", title: "Nuevo autor" },
  saga: { object: "Saga__c", title: "Nueva saga" },
  universe: { object: "Universe__c", title: "Nuevo universo" }
};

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

// The two numbers of what was written in the saga number, or why they cannot be read.
function readSagaNumbers(text) {
  const written = text.trim();
  const numbers = { first: null, last: null, missing: false, error: "" };
  if (written === "") {
    return { ...numbers, missing: true };
  }
  const match = SAGA_NUMBERS.exec(written);
  if (!match) {
    return { ...numbers, error: NUMBER_FORMAT };
  }
  const [first, last] = match
    .slice(1)
    .map((part) => (part ? Number(part.replace(",", ".")) : null));
  if (last !== null && last <= first) {
    return { ...numbers, error: NUMBER_ORDER };
  }
  return { ...numbers, first, last };
}

export default class NewBook extends NavigationMixin(LightningElement) {
  // Loading
  loaded = false;
  loadError = false;
  loadId = 0;
  loading = false;
  // Cleared after creating or cancelling: it loads again when the user comes back.
  stale = false;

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
  sagaId = NONE;
  sagaNumber = "";
  universeId = NONE;
  sagaNumberError = "";

  // Authors
  rows = [];
  nextRowNumber = 1;

  // Edition and copy
  addEdition = true;
  editionValue = initialEdition();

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
  // Tells each window apart from the ones opened before it.
  dialogCount = 0;
  tagDialogOpen = false;

  // Lightning may keep the page alive: what was written stays unless it was cleared.
  // A failed load left nothing to keep, so it is tried again.
  connectedCallback() {
    if (this.stale || !(this.loaded || this.loading)) {
      this.reset();
    }
  }

  // Coming back to a page that stayed alive may not reconnect the component.
  @wire(CurrentPageReference)
  handlePageReference(reference) {
    if (
      (this.stale || this.loadError) &&
      reference?.attributes?.componentName === "c__newBook"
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
    this.nextRowNumber = 1;
    this.clearForm();
    this.saving = false;
    this.result = null;
    this.correcting = false;

    const id = ++this.loadId;
    getFormData().then(
      (data) => {
        if (id !== this.loadId) {
          return;
        }
        this.loading = false;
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
          this.loading = false;
          this.loadError = true;
        }
      }
    );
  }

  // What the user fills in, the error marks and the open dialogs go back to the initial
  // state. The lists stay. The row numbers keep counting, so the new row is a new one.
  clearForm() {
    this.addEdition = true;
    this.editionValue = initialEdition();
    this.bookTitle = "";
    this.subtitle = "";
    this.synopsis = "";
    this.readingStatus = INITIAL_STATUS;
    this.isComic = false;
    this.selectedTags = [];
    this.sagaId = NONE;
    this.sagaNumber = "";
    this.universeId = NONE;
    this.sagaNumberError = "";
    this.rows = [this.newRow()];
    this.titleInvalid = false;
    this.duplicateAuthorIds = [];
    this.barText = "";
    this.barIsError = false;
    this.dialog = null;
    this.tagDialogOpen = false;
  }

  renderedCallback() {
    // The synopsis has no `value` binding (LWC1057): when the code changes it (the
    // search by ISBN), the textarea is set here. What the user types is already equal.
    const synopsis = this.template.querySelector("[data-id='book-synopsis']");
    if (synopsis && synopsis.value !== this.synopsis) {
      synopsis.value = this.synopsis;
    }
  }

  disconnectedCallback() {
    this.loadId++;
    this.loading = false;
  }

  // `proposed` is the name the ISBN search gave when no author of the org matches it.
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

  // ---- Tags ----

  // The chosen tags in the order of the options, which is the alphabetical one.
  get chosenTags() {
    return this.tagOptions.filter((o) => this.selectedTags.includes(o.value));
  }

  get tagsTitle() {
    return `Etiquetas (${this.chosenTags.length})`;
  }

  get summaryTags() {
    return this.chosenTags.slice(0, SUMMARY_TAGS);
  }

  get moreTagsText() {
    const more = this.chosenTags.length - SUMMARY_TAGS;
    return more > 0 ? `(${more} más)` : "";
  }

  // ---- Edition and copy ----

  get noEdition() {
    return !this.addEdition && !this.correcting;
  }

  get columnsClass() {
    return this.correcting ? "columns columns_single" : "columns";
  }

  get dialogNote() {
    return DIALOG_NOTE;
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
        proposalText: `Autor propuesto: «${row.proposed}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige otro.`,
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

  get isbnFoundMessage() {
    return ISBN_FILLED;
  }

  get isbnNotFoundMessage() {
    return ISBN_NOT_FOUND;
  }

  get isbnErrorMessage() {
    return ISBN_ERROR;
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

  // ---- Tag dialog ----

  handleChooseTags() {
    this.tagDialogOpen = true;
  }

  handleTagsAccept(event) {
    this.selectedTags = event.detail.value;
    this.closeTagDialog();
  }

  // The button is always on screen, so it takes the focus before the dialog goes.
  closeTagDialog() {
    this.tagDialogOpen = false;
    this.template.querySelector("[data-id='tags-button']").focus();
  }

  // ---- Edition and copy ----

  handleAddEditionChange(event) {
    this.addEdition = event.target.checked;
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
    // Choosing an author (or creating one) in a row settles the proposal there.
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

  // ---- Fill in with the ISBN ----

  // A search starts from an empty form. The edition fields are not there with the
  // checkbox cleared: they come back without marks.
  handleIsbnSearch() {
    this.clearForm();
    this.editionFields?.reset();
  }

  // What the search brings replaces the field; what it does not bring leaves it as it is:
  // empty, or what was written while the search was on its way.
  handleIsbnFound(event) {
    const found = event.detail;
    // What the search brings for the edition is written into its value.
    const edition = { ...this.editionValue };
    if (found.title) {
      this.bookTitle = found.title;
      this.titleInvalid = false;
      edition.name = found.title;
    }
    if (found.subtitle) {
      this.subtitle = found.subtitle;
    }
    if (found.description) {
      this.synopsis = found.description;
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
    if (
      found.language &&
      this.languageOptions.some((o) => o.value === found.language)
    ) {
      edition.languages = [found.language];
    }
    this.editionValue = edition;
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
  }

  // ---- Create on the fly ----

  // Only the dialog of the saga offers «Universo».
  get dialogUniverseOptions() {
    return this.dialog.isSaga ? this.universeOptions : undefined;
  }

  handleNew(event) {
    const kind = event.currentTarget.dataset.kind;
    const creatable = CREATABLE[kind];
    const rowKey = event.currentTarget.dataset.key;
    // «Nuevo» in a row with a proposed author opens with that name already written.
    const row =
      kind === "author" ? this.rows.find((r) => r.key === rowKey) : null;
    this.dialogCount += 1;
    this.dialog = {
      id: this.dialogCount,
      kind,
      title: creatable.title,
      rowKey,
      isSaga: kind === "saga",
      objectApiName: creatable.object,
      name: row ? row.proposed : "",
      note: DIALOG_NOTE
    };
  }

  handleDialogClose() {
    this.dialog = null;
  }

  // A search by ISBN closes the window while the org may still be creating: the record
  // then only goes to its list, and whatever window is open now stays.
  handleDialogCreated(event) {
    const { kind, dialogId } = event.currentTarget.dataset;
    if (String(this.dialog?.id) !== dialogId) {
      this.listCreated(kind, event.detail);
      return;
    }
    this.applyCreated(this.dialog, event.detail);
    this.dialog = null;
  }

  // The level takes the list the org returned.
  listCreated(kind, created) {
    this[`${kind}Options`] = created.options;
  }

  // The new record is chosen as if it had been picked from the dropdown.
  applyCreated(dialog, created) {
    this.listCreated(dialog.kind, created);
    switch (dialog.kind) {
      case "author":
        this.applyAuthor(dialog.rowKey, created.id);
        break;
      case "saga":
        this.applySaga(created.id);
        break;
      default:
        this.universeId = created.id;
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
    // Without a saga there is no number to read.
    const numbers = this.noSaga
      ? { first: null, last: null, missing: false, error: "" }
      : readSagaNumbers(this.sagaNumber);
    const repeated = this.repeatedAuthorIds();
    // The edition fields are only checked with the checkbox marked.
    const edition = this.addEdition;
    const editionCheck = edition
      ? this.editionFields.validate()
      : { missing: [], formats: [] };
    const missing = [];
    if (titleMissing) {
      missing.push("título");
    }
    if (numbers.missing) {
      missing.push("nº en la saga");
    }
    missing.push(...editionCheck.missing);
    const messages = [];
    if (missing.length > 0) {
      messages.push(`Falta: ${missing.join(", ")}.`);
    }
    if (numbers.error) {
      messages.push(numbers.error);
    }
    messages.push(...editionCheck.formats);
    repeated.forEach((id) => messages.push(this.duplicateMessage(id)));
    this.titleInvalid = titleMissing;
    this.sagaNumberError = numbers.missing
      ? MISSING_NUMBER_FIELD
      : numbers.error;
    this.duplicateAuthorIds = repeated;
    if (messages.length > 0) {
      this.showBar(messages.join(" "), true);
      return;
    }

    this.showBar("", false);
    this.saving = true;
    const sentEdition = edition ? this.editionFields.getEdition() : null;
    const sentRows = this.rows.filter((r) => r.authorId !== NO_AUTHOR);
    const tags = this.chosenTags.map((o) => o.value);
    saveBook({
      book: {
        Name: this.bookTitle,
        Subtitle__c: this.subtitle,
        Synopsis__c: this.synopsis,
        Reading_Status__c: this.readingStatus,
        Is_Comic__c: this.isComic,
        Tags__c: tags.length > 0 ? tags.join(";") : null,
        Saga__c: this.noSaga ? null : this.sagaId,
        Saga_Number__c: numbers.first,
        Saga_Number_End__c: numbers.last,
        Universe__c:
          !this.noSaga || this.universeId === NONE ? null : this.universeId
      },
      authors: sentRows.map((r) => ({
        Author__c: r.authorId,
        Role__c: r.role
      })),
      edition: sentEdition ? sentEdition.edition : null,
      shelfId: sentEdition ? sentEdition.shelfId : null
    }).then(
      (saved) => this.handleSaved(saved, sentRows),
      () => {
        // The error detail is never shown nor logged.
        this.saving = false;
        this.showBar(SAVE_ERROR, true);
      }
    );
  }

  get editionFields() {
    return this.template.querySelector("c-edition-fields");
  }

  // «Corregir la edición»: the book is already saved, only the edition is created.
  saveEditionOnly() {
    const check = this.editionFields.validate();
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
    const { edition, shelfId } = this.editionFields.getEdition();
    saveEdition({
      edition,
      bookId: this.result.bookId,
      shelfId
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
    // Otherwise it would come back over «Corregir la edición».
    this.tagDialogOpen = false;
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
    this.clear();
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
    this.clear();
  }

  // The book was created or cancelled: nothing of it stays on the screen.
  clear() {
    this.reset();
    this.stale = true;
  }
}
