import { LightningElement, api } from "lwc";

export default class DualList extends LightningElement {
  @api label = "";
  @api selectedLabel = "";
  @api addLabel = "";
  @api removeLabel = "";
  @api options = [];

  _value = [];
  marked = [];

  @api
  get value() {
    return this._value;
  }
  set value(newValue) {
    this._value = newValue || [];
    // What the owner of the component sets replaces any mark.
    this.marked = [];
  }

  get availableItems() {
    return this.items(false);
  }

  get chosenItems() {
    return this.items(true);
  }

  get availableGroupLabel() {
    return `${this.label}: disponibles`;
  }

  get chosenGroupLabel() {
    return `${this.label}: ${this.selectedLabel.toLowerCase()}`;
  }

  items(chosen) {
    return this.options
      .filter((o) => this._value.includes(o.value) === chosen)
      .map((o) => {
        const isMarked = this.marked.includes(o.value);
        return {
          value: o.value,
          label: o.label,
          pressed: isMarked ? "true" : "false",
          className: isMarked ? "item item_marked" : "item"
        };
      });
  }

  handleToggle(event) {
    const value = event.currentTarget.dataset.value;
    this.marked = this.marked.includes(value)
      ? this.marked.filter((v) => v !== value)
      : [...this.marked, value];
  }

  // ▶ passes to the right every marked value of «Disponibles».
  handleAdd() {
    const moving = this.options
      .map((o) => o.value)
      .filter((v) => !this._value.includes(v) && this.marked.includes(v));
    if (moving.length === 0) {
      return;
    }
    this.emit([...this._value, ...moving]);
  }

  // ◀ gives back to «Disponibles» every marked value of the right list.
  handleRemove() {
    const staying = this._value.filter((v) => !this.marked.includes(v));
    if (staying.length === this._value.length) {
      return;
    }
    this.emit(staying);
  }

  emit(values) {
    this._value = this.options
      .map((o) => o.value)
      .filter((v) => values.includes(v));
    this.marked = [];
    this.dispatchEvent(
      new CustomEvent("change", { detail: { value: [...this._value] } })
    );
  }
}
