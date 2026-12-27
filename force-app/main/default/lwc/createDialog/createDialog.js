import { LightningElement, api } from "lwc";
import createOption from "@salesforce/apex/NewBookController.createOption";

const NONE = "";
const CREATE_ERROR = "No se ha podido crear. Inténtalo de nuevo.";

// Modal to create a record on the fly. Its owner mounts it only while it is open and
// decides what to do with the record: this component only asks the org to create it.
export default class CreateDialog extends LightningElement {
  @api heading = "";
  @api path = "";
  @api objectApiName = "";
  @api parentId = null;
  @api note = "";
  // Only the saga dialog receives it: with a value, «Universo» is shown and the one
  // chosen is the parent of the new record.
  @api universeOptions;

  // `name` is only the value the field starts with.
  @api name = "";

  typedName = "";
  universeId = NONE;
  error = "";
  creating = false;
  focused = false;

  connectedCallback() {
    this.typedName = this.name || "";
  }

  renderedCallback() {
    if (!this.focused) {
      const field = this.template.querySelector("[data-id='dialog-name']");
      if (field) {
        field.focus();
        this.focused = true;
      }
    }
  }

  get hasPath() {
    return !!this.path;
  }

  get hasUniverse() {
    return Array.isArray(this.universeOptions);
  }

  get nameClass() {
    return this.error ? "control control_error" : "control";
  }

  get nameInvalid() {
    return this.error ? "true" : "false";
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

  handleNameInput(event) {
    this.typedName = event.target.value;
  }

  handleUniverseChange(event) {
    this.universeId = event.target.value;
  }

  handleCancel() {
    if (!this.creating) {
      this.dispatchEvent(new CustomEvent("close"));
    }
  }

  handleKeydown(event) {
    if (event.key === "Escape") {
      this.handleCancel();
    }
  }

  handleCreate() {
    if (this.creating) {
      return;
    }
    this.creating = true;
    this.error = "";
    const parentId = this.hasUniverse ? this.universeId || null : this.parentId;
    createOption({
      objectApiName: this.objectApiName,
      name: this.typedName,
      parentId
    }).then(
      (created) => {
        if (created.error || !created.id) {
          this.failed(created.error || CREATE_ERROR);
          return;
        }
        this.dispatchEvent(
          new CustomEvent("created", {
            detail: {
              id: created.id,
              name: created.name,
              options: created.options
            }
          })
        );
      },
      () => {
        // The error detail is never shown nor logged.
        this.failed(CREATE_ERROR);
      }
    );
  }

  failed(message) {
    this.creating = false;
    this.error = message;
  }
}
