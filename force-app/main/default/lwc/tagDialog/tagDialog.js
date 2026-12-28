import { LightningElement, api } from "lwc";

// Lower case without diacritics, so that «ñ» also reads as «n».
function fold(text) {
  return text
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase();
}

function header(title, count, marked) {
  const base = `${title} (${count})`;
  if (marked === 0) {
    return base;
  }
  return `${base} · ${marked} ${marked === 1 ? "marcada" : "marcadas"}`;
}

// Modal to choose tags. Its owner mounts it only while it is open.
export default class TagDialog extends LightningElement {
  // All the tags, [{ label, value }]: their order is the one shown.
  @api options = [];
  // The values already chosen. The dialog works on its own copy.
  @api value = [];

  selected = [];
  marked = [];
  searchText = "";
  focused = false;

  connectedCallback() {
    this.selected = [...(this.value || [])];
    // On window: Escape must work even when no control of the dialog has focus.
    window.addEventListener("keydown", this.handleKeydown);
  }

  disconnectedCallback() {
    window.removeEventListener("keydown", this.handleKeydown);
  }

  renderedCallback() {
    if (!this.focused) {
      const field = this.template.querySelector("input");
      if (field) {
        field.focus();
        this.focused = true;
      }
    }
  }

  get availableOptions() {
    return this.options.filter((o) => !this.selected.includes(o.value));
  }

  get chosenOptions() {
    return this.options.filter((o) => this.selected.includes(o.value));
  }

  get matchingOptions() {
    const text = fold(this.searchText.trim());
    return this.availableOptions.filter((o) => fold(o.label).includes(text));
  }

  get availableItems() {
    return this.items(this.matchingOptions);
  }

  get chosenItems() {
    return this.items(this.chosenOptions);
  }

  get noMatches() {
    return !!this.searchText.trim() && this.matchingOptions.length === 0;
  }

  get availableHeader() {
    // Marks count even when the search hides them.
    return header(
      "Disponibles",
      this.matchingOptions.length,
      this.markedCount(this.availableOptions)
    );
  }

  get chosenHeader() {
    return header(
      "Seleccionadas",
      this.chosenOptions.length,
      this.markedCount(this.chosenOptions)
    );
  }

  markedCount(options) {
    return options.filter((o) => this.marked.includes(o.value)).length;
  }

  items(options) {
    return options.map((o) => {
      const isMarked = this.marked.includes(o.value);
      return {
        value: o.value,
        label: o.label,
        pressed: isMarked ? "true" : "false",
        className: isMarked ? "item item_marked" : "item"
      };
    });
  }

  handleSearch(event) {
    this.searchText = event.target.value;
  }

  handleToggle(event) {
    const value = event.currentTarget.dataset.value;
    this.marked = this.marked.includes(value)
      ? this.marked.filter((v) => v !== value)
      : [...this.marked, value];
  }

  handleAdd() {
    const moving = this.availableOptions
      .map((o) => o.value)
      .filter((v) => this.marked.includes(v));
    this.selected = [...this.selected, ...moving];
    this.unmark(moving);
  }

  handleRemove() {
    const moving = this.selected.filter((v) => this.marked.includes(v));
    this.selected = this.selected.filter((v) => !moving.includes(v));
    this.unmark(moving);
  }

  unmark(values) {
    this.marked = this.marked.filter((v) => !values.includes(v));
  }

  handleAccept() {
    this.dispatchEvent(
      new CustomEvent("accept", {
        detail: { value: this.chosenOptions.map((o) => o.value) }
      })
    );
  }

  handleCancel() {
    this.dispatchEvent(new CustomEvent("close"));
  }

  handleKeydown = (event) => {
    if (event.key === "Escape") {
      this.handleCancel();
    }
  };
}
