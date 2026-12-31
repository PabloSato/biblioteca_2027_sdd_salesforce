import { LightningElement, api } from "lwc";

const NONE = "";
const PAGES_FORMAT = "Las páginas deben ser un número entero mayor que 0.";
const COLLECTION_NUMBER_FORMAT =
  "El nº en la colección debe ser un número entero mayor que 0.";
const PAGES_MISSING = "Faltan las páginas.";

function isPositiveInteger(text) {
  const number = Number(text);
  return Number.isInteger(number) && number > 0;
}

// Fills in what a value does not say, so the rest of the component can trust it.
function normalizeValue(given) {
  const value = given || {};
  const location = value.location || {};
  return {
    name: value.name || "",
    coverUrl: value.coverUrl || "",
    isbn: value.isbn || "",
    pages: value.pages || "",
    editionType: value.editionType || NONE,
    languages: [...(value.languages || [])],
    collectionId: value.collectionId || NONE,
    collectionNumber: value.collectionNumber || "",
    location: {
      houseId: location.houseId || NONE,
      roomId: location.roomId || NONE,
      bookcaseId: location.bookcaseId || NONE,
      shelfId: location.shelfId || NONE
    }
  };
}

// The fields of «Edición y copia»: cover, name, ISBN, pages, type, languages, collection
// and location of the copy. It keeps no data: its owner gives it the lists and the value
// and hears about every change. The error marks are its own and are lost when it is
// unmounted.
export default class EditionFields extends LightningElement {
  @api editionTypes = [];
  @api languages = [];
  @api collections = [];
  @api houses = [];
  @api rooms = [];
  @api bookcases = [];
  @api shelves = [];
  @api disabled = false;
  @api dialogNote = "";

  _value = normalizeValue(null);

  coverFailed = false;
  nameInvalid = false;
  pagesError = "";
  typeInvalid = false;
  collectionNumberError = "";

  // Dialog to create a collection (the location creates its own)
  collectionDialog = null; // number of the open window
  dialogCount = 0;

  @api
  get value() {
    return this._value;
  }
  set value(newValue) {
    this.setValue(normalizeValue(newValue));
  }

  // `true` when the checks pass; otherwise marks the fields and tells what is missing and
  // which formats are wrong.
  @api
  validate() {
    const value = this._value;
    const nameMissing = value.name.trim() === "";
    const pagesMissing = value.pages === "";
    const pagesBad = !pagesMissing && !isPositiveInteger(value.pages);
    const typeMissing = value.editionType === NONE;
    const collectionBad =
      value.collectionId !== NONE &&
      value.collectionNumber !== "" &&
      !isPositiveInteger(value.collectionNumber);
    // The location component marks its own first unchosen level.
    const locationMissing = !this.template
      .querySelector("c-copy-location")
      .validate();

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

    this.nameInvalid = nameMissing;
    if (pagesMissing) {
      this.pagesError = PAGES_MISSING;
    } else {
      this.pagesError = pagesBad ? PAGES_FORMAT : "";
    }
    this.typeInvalid = typeMissing;
    this.collectionNumberError = collectionBad ? COLLECTION_NUMBER_FORMAT : "";
    return { missing, formats };
  }

  // What the screen sends: the edition and the shelf of the copy (null without one).
  @api
  getEdition() {
    const value = this._value;
    const languages = this.languages
      .map((o) => o.value)
      .filter((v) => value.languages.includes(v));
    const noCollection = value.collectionId === NONE;
    return {
      edition: {
        Name: value.name,
        Cover_URL__c: value.coverUrl === "" ? null : value.coverUrl,
        ISBN__c: value.isbn.replace(/[-\s]/g, "") || null,
        Pages__c: Number(value.pages),
        Edition_Type__c: value.editionType,
        Languages__c: languages.length > 0 ? languages.join(";") : null,
        Collection__c: noCollection ? null : value.collectionId,
        Collection_Number__c:
          noCollection || value.collectionNumber === ""
            ? null
            : Number(value.collectionNumber)
      },
      shelfId: value.location.shelfId === NONE ? null : value.location.shelfId
    };
  }

  // Removes every mark, those of the location too, and closes the dialogs. The value is
  // emptied by its owner, and a value that does not change would keep the marks.
  @api
  reset() {
    this.nameInvalid = false;
    this.pagesError = "";
    this.typeInvalid = false;
    this.collectionNumberError = "";
    this.collectionDialog = null;
    this.template.querySelector("c-copy-location").reset();
  }

  renderedCallback() {
    // When the value is set from outside the `selected` of the options alone can fail:
    // the value of each select is set again from `value`.
    [
      ["edition-type", this._value.editionType],
      ["edition-collection", this._value.collectionId]
    ].forEach(([id, chosen]) => {
      const select = this.template.querySelector(`[data-id='${id}']`);
      if (select && select.value !== chosen) {
        select.value = chosen;
      }
    });
  }

  // ---- State ----

  // The mark of a field goes away when its value changes, whoever changes it. A value
  // equal to the one before leaves every mark as it is.
  setValue(next) {
    const previous = this._value;
    if (previous.name !== next.name) {
      this.nameInvalid = false;
    }
    if (previous.pages !== next.pages) {
      this.pagesError = "";
    }
    if (previous.editionType !== next.editionType) {
      this.typeInvalid = false;
    }
    if (
      previous.collectionId !== next.collectionId ||
      previous.collectionNumber !== next.collectionNumber
    ) {
      this.collectionNumberError = "";
    }
    if (previous.coverUrl !== next.coverUrl) {
      this.coverFailed = false;
    }
    this._value = next;
  }

  // A change of the user (or a creation): it shows at once and the owner is told.
  apply(changes) {
    this.setValue(normalizeValue({ ...this._value, ...changes }));
    this.dispatchEvent(
      new CustomEvent("change", {
        detail: { value: normalizeValue(this._value) }
      })
    );
  }

  // ---- What the template shows ----

  get showCover() {
    return this._value.coverUrl.trim() !== "" && !this.coverFailed;
  }

  get coverUrl() {
    return this._value.coverUrl;
  }

  get name() {
    return this._value.name;
  }

  get isbn() {
    return this._value.isbn;
  }

  get pages() {
    return this._value.pages;
  }

  get collectionNumber() {
    return this._value.collectionNumber;
  }

  get selectedLanguages() {
    return this._value.languages;
  }

  get locationValue() {
    return this._value.location;
  }

  get noCollection() {
    return this._value.collectionId === NONE;
  }

  get nameClass() {
    return this.nameInvalid ? "control control_error" : "control";
  }

  get nameInvalidAttribute() {
    return this.nameInvalid ? "true" : "false";
  }

  get pagesClass() {
    return this.pagesError ? "control control_error" : "control";
  }

  get pagesInvalidAttribute() {
    return this.pagesError ? "true" : "false";
  }

  get typeClass() {
    return this.typeInvalid ? "control control_error" : "control";
  }

  get typeInvalidAttribute() {
    return this.typeInvalid ? "true" : "false";
  }

  get collectionNumberClass() {
    return this.collectionNumberError ? "control control_error" : "control";
  }

  get collectionNumberInvalidAttribute() {
    return this.collectionNumberError ? "true" : "false";
  }

  get typeItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Elige un tipo",
        selected: this._value.editionType === NONE
      },
      ...this.editionTypes.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this._value.editionType
      }))
    ];
  }

  get collectionItems() {
    return [
      {
        key: "none",
        value: NONE,
        label: "Sin colección",
        selected: this.noCollection
      },
      ...this.collections.map((o) => ({
        key: o.value,
        value: o.value,
        label: o.label,
        selected: o.value === this._value.collectionId
      }))
    ];
  }

  // ---- Choosing ----

  handleNameInput(event) {
    this.apply({ name: event.target.value });
  }

  handleCoverInput(event) {
    this.apply({ coverUrl: event.target.value });
  }

  handleCoverError() {
    this.coverFailed = true;
  }

  handleIsbnInput(event) {
    this.apply({ isbn: event.target.value });
  }

  handlePagesInput(event) {
    this.apply({ pages: event.target.value });
  }

  handleTypeChange(event) {
    this.apply({ editionType: event.target.value });
  }

  handleLanguagesChange(event) {
    this.apply({ languages: event.detail.value });
  }

  handleCollectionChange(event) {
    this.applyCollection(event.target.value);
  }

  applyCollection(collectionId) {
    this.apply(
      collectionId === NONE
        ? { collectionId, collectionNumber: "" }
        : { collectionId }
    );
  }

  handleCollectionNumberInput(event) {
    this.apply({ collectionNumber: event.target.value });
  }

  // ---- Location of the copy (`c-copy-location`) ----

  handleLocationChange(event) {
    this.apply({ location: event.detail.value });
  }

  handleLocationOptions(event) {
    this.dispatchEvent(
      new CustomEvent("optionschange", { detail: event.detail })
    );
  }

  // ---- Create a collection on the fly ----

  handleNewCollection() {
    this.dialogCount += 1;
    this.collectionDialog = this.dialogCount;
  }

  handleDialogClose() {
    this.collectionDialog = null;
  }

  // The owner takes the list the org returned and the new collection is chosen as if it
  // had been picked from the dropdown. If `reset()` closed the window while the org was
  // still creating, only the list is told.
  handleDialogCreated(event) {
    const open =
      String(this.collectionDialog) === event.currentTarget.dataset.dialogId;
    const created = event.detail;
    if (open) {
      this.collectionDialog = null;
    }
    this.dispatchEvent(
      new CustomEvent("optionschange", {
        detail: { name: "collections", options: created.options }
      })
    );
    if (open) {
      this.applyCollection(created.id);
    }
  }
}
