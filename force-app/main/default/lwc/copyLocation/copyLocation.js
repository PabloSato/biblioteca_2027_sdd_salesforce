import { LightningElement, api } from "lwc";

const NONE = "";
const LEVELS = ["house", "room", "bookcase", "shelf"];

// What each «Nueva» button creates. `list` is the property that holds the options of the
// level and `parent` is the location level above.
const CREATABLE = {
  house: { object: "House__c", title: "Nueva casa", list: "houses" },
  room: {
    object: "Room__c",
    title: "Nueva habitación",
    list: "rooms",
    parent: "house"
  },
  bookcase: {
    object: "Bookcase__c",
    title: "Nueva estantería",
    list: "bookcases",
    parent: "room"
  },
  shelf: {
    object: "Shelf__c",
    title: "Nueva balda",
    list: "shelves",
    parent: "bookcase"
  }
};

// The location of a copy: house › room › bookcase › shelf. It keeps no data: its owner
// gives it the lists and the chosen value and hears about every change.
export default class CopyLocation extends LightningElement {
  @api houses = [];
  @api rooms = [];
  @api bookcases = [];
  @api shelves = [];
  @api disabled = false;
  @api dialogNote = "";

  _value = {
    houseId: NONE,
    roomId: NONE,
    bookcaseId: NONE,
    shelfId: NONE
  };

  // The level marked as missing by `validate()` (empty when none).
  mark = "";

  // Dialog to create a record on the fly (null when closed)
  dialog = null;
  // Tells each window apart from the ones opened before it.
  dialogCount = 0;

  @api
  get value() {
    return this._value;
  }
  set value(newValue) {
    const given = newValue || {};
    this._value = {
      houseId: given.houseId || NONE,
      roomId: given.roomId || NONE,
      bookcaseId: given.bookcaseId || NONE,
      shelfId: given.shelfId || NONE
    };
  }

  // `true` with a shelf; otherwise marks the first level without a choice.
  @api
  validate() {
    const level = this.firstUnchosenLevel();
    this.mark = level || "";
    return level === null;
  }

  // Removes the mark and closes the dialog. The value is emptied by its owner.
  @api
  reset() {
    this.mark = "";
    this.dialog = null;
  }

  renderedCallback() {
    // When a level is emptied by the level above, the options that change and the old
    // `selected` can both stay marked: the browser keeps the last one. The value of each
    // select is set again from `value`.
    this.template.querySelectorAll("select[data-level]").forEach((select) => {
      const value = this._value[`${select.dataset.level}Id`];
      if (select.value !== value) {
        select.value = value;
      }
    });
  }

  // ---- What the template shows ----

  // One level of the location: its options are the children of the level above.
  locationField(level, options, parentId, selectedId, noParentHint, hint) {
    const disabled = level !== "house" && parentId === NONE;
    const marked = this.mark === level;
    const children =
      level === "house"
        ? options
        : options.filter((o) => o.parentId === parentId);
    return {
      disabled,
      newDisabled: disabled || this.disabled,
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
      this.houses,
      NONE,
      this._value.houseId,
      "",
      "Elige una casa"
    );
  }

  get roomField() {
    return this.locationField(
      "room",
      this.rooms,
      this._value.houseId,
      this._value.roomId,
      "Elige antes la casa",
      "Elige una habitación"
    );
  }

  get bookcaseField() {
    return this.locationField(
      "bookcase",
      this.bookcases,
      this._value.roomId,
      this._value.bookcaseId,
      "Elige antes la habitación",
      "Elige una estantería"
    );
  }

  get shelfField() {
    return this.locationField(
      "shelf",
      this.shelves,
      this._value.bookcaseId,
      this._value.shelfId,
      "Elige antes la estantería",
      "Elige una balda"
    );
  }

  // The first level of the location without a choice (null when there is a shelf).
  firstUnchosenLevel() {
    return LEVELS.find((level) => this._value[`${level}Id`] === NONE) || null;
  }

  // ---- Choosing ----

  handleLocationChange(event) {
    this.mark = "";
    this.emitChange(event.target.dataset.level, event.target.value);
  }

  // Changing a level empties the ones below it.
  emitChange(level, id) {
    const index = LEVELS.indexOf(level);
    const value = {};
    LEVELS.forEach((name, position) => {
      if (position < index) {
        value[`${name}Id`] = this._value[`${name}Id`];
      } else {
        value[`${name}Id`] = position === index ? id : NONE;
      }
    });
    this.dispatchEvent(new CustomEvent("change", { detail: { value } }));
  }

  // ---- Create on the fly ----

  // The label chosen in a location level.
  locationLabel(level) {
    const creatable = CREATABLE[level];
    const option = this[creatable.list].find(
      (o) => o.value === this._value[`${level}Id`]
    );
    return option ? option.label : "";
  }

  handleNew(event) {
    const kind = event.currentTarget.dataset.kind;
    const creatable = CREATABLE[kind];
    let parentId = null;
    let where = "";
    if (creatable.parent) {
      parentId = this._value[`${creatable.parent}Id`];
      where = LEVELS.slice(0, LEVELS.indexOf(creatable.parent) + 1)
        .map((level) => this.locationLabel(level))
        .join(" › ");
    }
    this.dialogCount += 1;
    this.dialog = {
      id: this.dialogCount,
      kind,
      title: creatable.title,
      where,
      parentId,
      objectApiName: creatable.object
    };
  }

  handleDialogClose() {
    this.dialog = null;
  }

  // The level tells the list the org returned and the new record is chosen as if it had
  // been picked from the dropdown. If `reset()` closed the window while the org was still
  // creating, only the list is told.
  handleDialogCreated(event) {
    const { kind, parentId, dialogId } = event.currentTarget.dataset;
    const open = String(this.dialog?.id) === dialogId;
    const created = event.detail;
    const list = CREATABLE[kind].list;
    const options =
      kind === "house"
        ? created.options
        : [
            ...this[list].filter((o) => o.parentId !== parentId),
            ...created.options
          ];
    if (open) {
      this.dialog = null;
      this.mark = "";
    }
    this.dispatchEvent(
      new CustomEvent("optionschange", { detail: { name: list, options } })
    );
    if (open) {
      this.emitChange(kind, created.id);
    }
  }
}
