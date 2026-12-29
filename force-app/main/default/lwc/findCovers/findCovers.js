import { LightningElement, api } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import findCovers from "@salesforce/apex/FindCoversController.findCovers";

const NONE_FOUND =
  "No se ha encontrado portada para las ediciones de este libro.";
const NOTHING_TO_SEARCH =
  "Este libro no tiene ediciones con ISBN y sin portada.";
const INCOMPLETE =
  "No se ha podido completar la búsqueda. Puedes intentarlo otra vez.";

// Headless record action «Buscar portadas».
export default class FindCovers extends LightningElement {
  @api recordId;

  searching = false;

  @api
  async invoke() {
    if (this.searching) {
      return;
    }
    this.searching = true;
    this.showToast("Buscando portadas…", "info");
    try {
      this.showResult(await findCovers({ bookId: this.recordId }));
    } catch {
      // The error detail is never shown nor logged.
      this.showToast(INCOMPLETE, "warning");
    } finally {
      this.searching = false;
    }
  }

  showResult({ searched, found, incomplete }) {
    if (found > 0) {
      this.showToast(
        `Portadas encontradas: ${found} de ${searched}.`,
        "success"
      );
    } else if (incomplete) {
      this.showToast(INCOMPLETE, "warning");
    } else if (searched === 0) {
      this.showToast(NOTHING_TO_SEARCH, "info");
    } else {
      this.showToast(NONE_FOUND, "info");
    }
  }

  showToast(title, variant) {
    this.dispatchEvent(
      new ShowToastEvent({ title, variant, mode: "dismissible" })
    );
  }
}
