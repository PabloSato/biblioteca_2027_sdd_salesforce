import { createElement } from "lwc";
import { navigate, CurrentPageReference } from "lightning/navigation";
import NewEdition from "c/newEdition";
import searchBooks from "@salesforce/apex/NewEditionController.searchBooks";
import saveEdition from "@salesforce/apex/NewEditionController.saveEdition";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import searchIsbn from "@salesforce/apex/NewBookController.searchIsbn";

jest.mock(
  "@salesforce/apex/NewBookController.searchIsbn",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

jest.mock(
  "@salesforce/apex/NewEditionController.searchBooks",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewEditionController.saveEdition",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewBookController.getFormData",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// The stub of lightning/navigation that ships with sfdx-lwc-jest does not record the
// calls to Navigate, so the module is replaced by the same contract plus a `navigate`
// mock that records them.
jest.mock("lightning/navigation", () => {
  const Navigate = Symbol("Navigate");
  const GenerateUrl = Symbol("GenerateUrl");
  const navigateMock = jest.fn();
  const NavigationMixin = (Base) =>
    class extends Base {
      [Navigate](pageReference) {
        navigateMock(pageReference);
      }
      [GenerateUrl]() {
        return Promise.resolve("https://www.example.com");
      }
    };
  NavigationMixin.Navigate = Navigate;
  NavigationMixin.GenerateUrl = GenerateUrl;
  const {
    createTestWireAdapter
  } = require("@salesforce/wire-service-jest-util");
  return {
    NavigationMixin,
    navigate: navigateMock,
    CurrentPageReference: createTestWireAdapter(jest.fn())
  };
});

const BOOK_1 = "a01000000000001AAA";
const BOOK_2 = "a01000000000002AAA";

const ISLA = {
  id: BOOK_1,
  title: "La Isla del Tesoro",
  authors: "R. L. Stevenson"
};
const ALFA = { id: BOOK_2, title: "El Alfa", authors: "Ana Ruiz, Zoe Pérez" };

const EMPTY_MESSAGE =
  "Busca y elige al menos un libro. Una antología puede llevar varios.";
const NONE_FOUND =
  "Ningún libro coincide. Si no lo tienes dado de alta, créalo desde «Nuevo libro».";
const MORE = "Hay más libros: escribe más para afinar.";
const SEARCH_ERROR = "No se ha podido buscar. Inténtalo otra vez.";
const LOAD_ERROR = "No se ha podido cargar la pantalla. Inténtalo de nuevo.";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";
const DIALOG_NOTE = "Se crea ahora y se queda aunque canceles la edición.";
const NOTHING_SAVED = "No se ha guardado nada";
const NOTHING_CREATED =
  "No se ha creado ni la edición ni la copia. Corrige los datos y vuelve a guardar.";
const COLLECTION_FORMAT =
  "El nº en la colección debe ser un número entero mayor que 0.";
const GOOGLE_FOUND =
  "Datos rellenados. Revísalos y elige el libro: no se guarda nada hasta que pulses «Guardar».";
const GOOGLE_NOT_FOUND =
  "Ni Google Books ni Open Library conocen este ISBN. Rellena la edición a mano.";
const GOOGLE_ERROR =
  "No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar la edición a mano.";
const EDITION_ID = "a0E000000000001AAA";
const SHELF_ID = "a09000000000001AAA";
const COLLECTION_ID = "a05000000000001AAA";

const FORM_DATA = {
  editionTypes: [
    { label: "Bolsillo", value: "Pocket" },
    { label: "Tapa dura", value: "Hardcover" }
  ],
  languages: [
    { label: "Castellano", value: "Spanish" },
    { label: "Inglés", value: "English" }
  ],
  collections: [{ label: "Austral", value: COLLECTION_ID }],
  houses: [{ label: "Casa Norte", value: "a06000000000001AAA" }],
  rooms: [],
  bookcases: [],
  shelves: []
};

const INITIAL_VALUE = {
  name: "",
  coverUrl: "",
  isbn: "",
  pages: "",
  editionType: "",
  languages: ["Spanish"],
  collectionId: "",
  collectionNumber: "",
  location: { houseId: "", roomId: "", bookcaseId: "", shelfId: "" }
};

function editionFields(element) {
  return element.shadowRoot.querySelector("c-edition-fields");
}

function isbnLookup(element) {
  return element.shadowRoot.querySelector("c-isbn-lookup");
}

// What isbnLookup tells when Google knows the ISBN.
function found(element, data) {
  isbnLookup(element).dispatchEvent(
    new CustomEvent("found", { detail: { status: "FOUND", ...data } })
  );
}

// What validate() and getEdition() answer is decided by the test, not by the fields.
function stubFields(element, check = { missing: [], formats: [] }) {
  const fields = editionFields(element);
  fields.validate = jest.fn(() => check);
  fields.getEdition = jest.fn(() => ({
    edition: { Name: "Edición de prueba" },
    shelfId: SHELF_ID
  }));
  return fields;
}

async function chooseBook(element, book) {
  searchBooks.mockResolvedValueOnce(answer([book]));
  await typeAndWait(element, "x");
  resultButtons(element)[0].click();
  await flush();
}

function barMessage(element) {
  return element.shadowRoot
    .querySelector("[role='status']")
    .textContent.replace(/\s+/g, " ")
    .trim();
}

function barClasses(element) {
  return element.shadowRoot.querySelector("[role='status']").classList;
}

function answer(books, extra = {}) {
  return { searched: true, books, hasMore: false, ...extra };
}

async function flush() {
  // Let the promise callbacks and the re-render run.
  await Promise.resolve();
  await Promise.resolve();
  await Promise.resolve();
}

// Mounts the screen and waits for the lists to load.
async function mount() {
  const element = createElement("c-new-edition", { is: NewEdition });
  document.body.appendChild(element);
  await flush();
  return element;
}

function searchInput(element) {
  return element.shadowRoot.querySelector("input[type='search']");
}

function type(element, text) {
  const input = searchInput(element);
  input.value = text;
  input.dispatchEvent(new CustomEvent("input"));
}

async function typeAndWait(element, text) {
  type(element, text);
  jest.advanceTimersByTime(300);
  await flush();
}

function resultButtons(element) {
  return Array.from(element.shadowRoot.querySelectorAll("button.result"));
}

function chosenRows(element) {
  return Array.from(element.shadowRoot.querySelectorAll(".chosen"));
}

function fullText(element) {
  return element.shadowRoot.textContent.replace(/\s+/g, " ");
}

function buttonByText(element, text) {
  return Array.from(element.shadowRoot.querySelectorAll("button")).find(
    (b) => b.textContent.trim() === text
  );
}

describe("c-new-edition", () => {
  beforeEach(() => {
    jest.useFakeTimers();
    getFormData.mockReset();
    getFormData.mockResolvedValue(FORM_DATA);
    saveEdition.mockReset();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
    jest.useRealTimers();
  });

  // N1
  it("starts with the title, the empty search, the hint and «Cancelar»", async () => {
    const element = await mount();

    expect(element.shadowRoot.querySelector("h1").textContent.trim()).toBe(
      "Nueva edición"
    );
    expect(element.shadowRoot.querySelector("h2").textContent.trim()).toBe(
      "Libros que contiene *"
    );
    expect(fullText(element)).toContain("Buscar por título o autor");
    expect(searchInput(element).value).toBe("");
    expect(resultButtons(element)).toHaveLength(0);
    expect(fullText(element)).toContain(EMPTY_MESSAGE);
    expect(buttonByText(element, "Cancelar")).toBeTruthy();
    expect(searchBooks).not.toHaveBeenCalled();
  });

  // N2
  it("searches once, 300 ms after the last key, with the text and the chosen ids", async () => {
    searchBooks.mockResolvedValue(answer([ISLA]));
    const element = await mount();

    type(element, "is");
    jest.advanceTimersByTime(200);
    type(element, "isla");
    jest.advanceTimersByTime(299);
    expect(searchBooks).not.toHaveBeenCalled();

    jest.advanceTimersByTime(1);
    await flush();

    expect(searchBooks).toHaveBeenCalledTimes(1);
    expect(searchBooks).toHaveBeenCalledWith({
      text: "isla",
      excludedIds: []
    });
  });

  // N2
  it("sends the chosen books as excludedIds", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");
    resultButtons(element)[0].click();
    await flush();

    searchBooks.mockResolvedValueOnce(answer([ALFA]));
    await typeAndWait(element, "alfa");

    expect(searchBooks).toHaveBeenLastCalledWith({
      text: "alfa",
      excludedIds: [BOOK_1]
    });
  });

  // N2
  it("does not call the org with an empty or blank field, and shows no list", async () => {
    searchBooks.mockResolvedValue(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");
    expect(resultButtons(element)).toHaveLength(1);
    searchBooks.mockClear();

    await typeAndWait(element, "");
    expect(resultButtons(element)).toHaveLength(0);

    await typeAndWait(element, "   ");
    expect(searchBooks).not.toHaveBeenCalled();
    expect(resultButtons(element)).toHaveLength(0);
    expect(fullText(element)).not.toContain(NONE_FOUND);
  });

  // N2
  it("shows no list when the answer says nothing was searched", async () => {
    searchBooks.mockResolvedValue({
      searched: false,
      books: [],
      hasMore: false
    });
    const element = await mount();

    await typeAndWait(element, "a");

    expect(searchBooks).toHaveBeenCalledTimes(1);
    expect(resultButtons(element)).toHaveLength(0);
    expect(fullText(element)).not.toContain(NONE_FOUND);
  });

  // N2
  it("discards an answer that arrives after a more recent search", async () => {
    let resolveFirst;
    searchBooks.mockReturnValueOnce(
      new Promise((resolve) => {
        resolveFirst = resolve;
      })
    );
    searchBooks.mockResolvedValueOnce(answer([ALFA]));
    const element = await mount();

    await typeAndWait(element, "isla");
    await typeAndWait(element, "alfa");
    resolveFirst(answer([ISLA]));
    await flush();

    const titles = resultButtons(element).map((b) =>
      b.querySelector("strong").textContent.trim()
    );
    expect(titles).toEqual(["El Alfa"]);
  });

  // N3
  it("shows each result with the title in bold and the authors below", async () => {
    searchBooks.mockResolvedValue(answer([ISLA, ALFA]));
    const element = await mount();

    await typeAndWait(element, "isla");

    const rows = resultButtons(element);
    expect(rows).toHaveLength(2);
    expect(rows[0].querySelector("strong").textContent.trim()).toBe(
      "La Isla del Tesoro"
    );
    expect(rows[0].querySelector(".authors").textContent.trim()).toBe(
      "R. L. Stevenson"
    );
    expect(fullText(element)).not.toContain(MORE);
  });

  // N3
  it("warns that there are more books when hasMore is true", async () => {
    searchBooks.mockResolvedValue(answer([ISLA], { hasMore: true }));
    const element = await mount();

    await typeAndWait(element, "isla");

    expect(fullText(element)).toContain(MORE);
  });

  // N3
  it("says no book matches when the search finds none", async () => {
    searchBooks.mockResolvedValue(answer([]));
    const element = await mount();

    await typeAndWait(element, "zzz");

    expect(fullText(element)).toContain(NONE_FOUND);
    expect(element.shadowRoot.querySelector("a")).toBeNull();
  });

  // N3
  it("shows the error message when the search is rejected", async () => {
    searchBooks.mockRejectedValue(new Error("boom"));
    const element = await mount();

    await typeAndWait(element, "isla");

    expect(fullText(element)).toContain(SEARCH_ERROR);
    expect(resultButtons(element)).toHaveLength(0);
  });

  // N4
  it("adds the book at the end of the chosen, clears the field and the list", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");

    resultButtons(element)[0].click();
    await flush();

    expect(chosenRows(element)).toHaveLength(1);
    const row = chosenRows(element)[0];
    expect(row.querySelector("strong").textContent.trim()).toBe(
      "La Isla del Tesoro"
    );
    expect(row.querySelector(".authors").textContent.trim()).toBe(
      "R. L. Stevenson"
    );
    expect(buttonByText(element, "Quitar")).toBeTruthy();
    expect(searchInput(element).value).toBe("");
    expect(resultButtons(element)).toHaveLength(0);
    expect(fullText(element)).not.toContain(EMPTY_MESSAGE);

    searchBooks.mockResolvedValueOnce(answer([ALFA]));
    await typeAndWait(element, "alfa");
    resultButtons(element)[0].click();
    await flush();

    const titles = chosenRows(element).map((r) =>
      r.querySelector("strong").textContent.trim()
    );
    expect(titles).toEqual(["La Isla del Tesoro", "El Alfa"]);
  });

  // N4
  it("removes a chosen book with «Quitar» and brings the hint back with none", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");
    resultButtons(element)[0].click();
    await flush();

    buttonByText(element, "Quitar").click();
    await flush();

    expect(chosenRows(element)).toHaveLength(0);
    expect(fullText(element)).toContain(EMPTY_MESSAGE);
  });

  // N4
  it("ignores a search answer that arrives after choosing a book", async () => {
    let resolveLate;
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");
    searchBooks.mockReturnValueOnce(
      new Promise((resolve) => {
        resolveLate = resolve;
      })
    );
    await typeAndWait(element, "isla t");

    resultButtons(element)[0].click();
    await flush();
    resolveLate(answer([ALFA]));
    await flush();

    expect(resultButtons(element)).toHaveLength(0);
  });

  // N5
  it("starts empty when it is mounted again", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const first = await mount();
    await typeAndWait(first, "isla");
    resultButtons(first)[0].click();
    await flush();
    type(first, "otra");
    document.body.removeChild(first);

    const second = await mount();

    expect(chosenRows(second)).toHaveLength(0);
    expect(searchInput(second).value).toBe("");
    expect(fullText(second)).toContain(EMPTY_MESSAGE);
  });

  // N6
  it("goes back to the home without asking, even with chosen books", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = await mount();
    await typeAndWait(element, "isla");
    resultButtons(element)[0].click();
    await flush();

    buttonByText(element, "Cancelar").click();

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  });
  // N7
  it("loads the lists once and gives them to the edition fields with the initial value", async () => {
    const element = await mount();

    expect(getFormData).toHaveBeenCalledTimes(1);
    const fields = editionFields(element);
    expect(fields.editionTypes).toEqual(FORM_DATA.editionTypes);
    expect(fields.languages).toEqual(FORM_DATA.languages);
    expect(fields.collections).toEqual(FORM_DATA.collections);
    expect(fields.houses).toEqual(FORM_DATA.houses);
    expect(fields.value).toEqual(INITIAL_VALUE);
    expect(fields.dialogNote).toBe(DIALOG_NOTE);
    const titles = Array.from(element.shadowRoot.querySelectorAll("h2")).map(
      (h) => h.textContent.trim()
    );
    expect(titles).toEqual(["Libros que contiene *", "Edición y copia"]);
    expect(fullText(element)).not.toContain("Añadir una edición con su copia");
    expect(fields.shadowRoot.textContent).not.toContain(
      "Añadir una edición con su copia"
    );
    expect(
      fields.shadowRoot.querySelector("input[type='checkbox']")
    ).toBeNull();
    expect(buttonByText(element, "Cancelar")).toBeTruthy();
    expect(buttonByText(element, "Guardar")).toBeTruthy();
  });

  // N7
  it("keeps a collection created in the fields in the list and chosen", async () => {
    const element = await mount();
    const fields = editionFields(element);
    const collections = [
      ...FORM_DATA.collections,
      { label: "Nueva", value: "a05000000000009AAA" }
    ];

    fields.dispatchEvent(
      new CustomEvent("optionschange", {
        detail: { name: "collections", options: collections }
      })
    );
    fields.dispatchEvent(
      new CustomEvent("change", {
        detail: {
          value: { ...INITIAL_VALUE, collectionId: "a05000000000009AAA" }
        }
      })
    );
    await flush();

    expect(editionFields(element).collections).toEqual(collections);
    expect(editionFields(element).value.collectionId).toBe(
      "a05000000000009AAA"
    );
  });

  // N7
  it("shows only the warning and «Cancelar» when the lists cannot be loaded", async () => {
    getFormData.mockRejectedValue(new Error("boom"));

    const element = await mount();

    expect(fullText(element)).toContain(LOAD_ERROR);
    expect(editionFields(element)).toBeNull();
    expect(element.shadowRoot.querySelector("input[type='search']")).toBeNull();
    expect(buttonByText(element, "Guardar")).toBeUndefined();
    buttonByText(element, "Cancelar").click();
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  });

  // N8
  it("tells what is missing and the wrong formats in red and does not save", async () => {
    const element = await mount();
    stubFields(element, { missing: ["páginas"], formats: [COLLECTION_FORMAT] });

    buttonByText(element, "Guardar").click();
    await flush();

    expect(barMessage(element)).toBe(
      `Falta: al menos un libro, páginas. ${COLLECTION_FORMAT}`
    );
    expect(barClasses(element).contains("bar-message_error")).toBe(true);
    expect(saveEdition).not.toHaveBeenCalled();
  });

  // N8
  it("empties the bar when everything is right", async () => {
    saveEdition.mockResolvedValue({ errors: ["Algo falla."] });
    const element = await mount();
    const fields = stubFields(element, { missing: ["páginas"], formats: [] });
    buttonByText(element, "Guardar").click();
    await flush();
    expect(barMessage(element)).not.toBe("");

    await chooseBook(element, ISLA);
    fields.validate.mockReturnValue({ missing: [], formats: [] });
    buttonByText(element, "Guardar").click();
    await flush();

    expect(barMessage(element)).toBe("");
  });

  // N9
  it("marks the search in red without books and clears the mark when one is chosen", async () => {
    const element = await mount();
    stubFields(element);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(searchInput(element).classList.contains("control_error")).toBe(true);
    expect(fullText(element)).toContain("Falta al menos un libro.");

    const barBefore = barMessage(element);
    await chooseBook(element, ISLA);

    expect(searchInput(element).classList.contains("control_error")).toBe(
      false
    );
    expect(fullText(element)).not.toContain("Falta al menos un libro.");
    expect(barMessage(element)).toBe(barBefore);
  });

  // N10
  it("saves the edition, the shelf and the books in the order they were chosen, and opens the edition", async () => {
    saveEdition.mockResolvedValue({ editionId: EDITION_ID, errors: [] });
    const element = await mount();
    const fields = stubFields(element);
    await chooseBook(element, ISLA);
    await chooseBook(element, ALFA);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(saveEdition).toHaveBeenCalledTimes(1);
    expect(saveEdition).toHaveBeenCalledWith({
      edition: fields.getEdition().edition,
      bookIds: [BOOK_1, BOOK_2],
      shelfId: SHELF_ID
    });
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: EDITION_ID,
        objectApiName: "Edition__c",
        actionName: "view"
      }
    });
  });

  // N11
  it("blocks the screen while saving and frees it when the save fails", async () => {
    let resolveSave;
    saveEdition.mockReturnValue(
      new Promise((resolve) => {
        resolveSave = resolve;
      })
    );
    const element = await mount();
    stubFields(element);
    await chooseBook(element, ISLA);

    buttonByText(element, "Guardar").click();
    await flush();

    const saving = buttonByText(element, "Guardando…");
    expect(saving.disabled).toBe(true);
    expect(buttonByText(element, "Cancelar").disabled).toBe(true);
    expect(buttonByText(element, "Quitar").disabled).toBe(true);
    expect(editionFields(element).disabled).toBe(true);
    saving.click();
    await flush();
    expect(saveEdition).toHaveBeenCalledTimes(1);

    resolveSave({ errors: ["Mal."] });
    await flush();

    expect(buttonByText(element, "Guardar").disabled).toBe(false);
    expect(buttonByText(element, "Cancelar").disabled).toBe(false);
    expect(buttonByText(element, "Quitar").disabled).toBe(false);
    expect(editionFields(element).disabled).toBe(false);
  });

  // N12
  it("shows what the org refused, keeps what was typed and hides the card on the next save", async () => {
    saveEdition.mockResolvedValueOnce({
      errors: ["El ISBN no es válido.", "Las páginas fallan."]
    });
    const element = await mount();
    const fields = stubFields(element);
    await chooseBook(element, ISLA);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(fullText(element)).toContain(NOTHING_SAVED);
    const lines = Array.from(
      element.shadowRoot.querySelectorAll(".card_error p")
    ).map((p) => p.textContent.replace(/\s+/g, " ").trim());
    expect(lines).toEqual([
      "El ISBN no es válido.",
      "Las páginas fallan.",
      NOTHING_CREATED
    ]);
    expect(chosenRows(element)).toHaveLength(1);
    expect(editionFields(element)).toBe(fields);

    fields.validate.mockReturnValue({ missing: ["páginas"], formats: [] });
    buttonByText(element, "Guardar").click();
    await flush();
    expect(fullText(element)).not.toContain(NOTHING_SAVED);

    fields.validate.mockReturnValue({ missing: [], formats: [] });
    saveEdition.mockResolvedValueOnce({ errors: ["Otra vez."] });
    buttonByText(element, "Guardar").click();
    await flush();

    expect(saveEdition).toHaveBeenCalledTimes(2);
    expect(fullText(element)).toContain("Otra vez.");
  });

  // N13
  it("shows the generic message when the answer has no edition and no errors", async () => {
    saveEdition.mockResolvedValue({ errors: [] });
    const element = await mount();
    stubFields(element);
    await chooseBook(element, ISLA);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(barMessage(element)).toBe(SAVE_ERROR);
    expect(barClasses(element).contains("bar-message_error")).toBe(true);
    expect(fullText(element)).not.toContain(NOTHING_SAVED);
  });

  // N13
  it("shows the generic message when the call is rejected", async () => {
    saveEdition.mockRejectedValue(new Error("boom"));
    const element = await mount();
    stubFields(element);
    await chooseBook(element, ISLA);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(barMessage(element)).toBe(SAVE_ERROR);
    expect(fullText(element)).not.toContain(NOTHING_SAVED);
    expect(buttonByText(element, "Guardar").disabled).toBe(false);
  });

  // N14
  it("shows the Google Books card above the columns with this screen's texts", async () => {
    const element = await mount();

    const lookup = isbnLookup(element);
    expect(lookup).not.toBeNull();
    expect(lookup.foundMessage).toBe(GOOGLE_FOUND);
    expect(lookup.notFoundMessage).toBe(GOOGLE_NOT_FOUND);
    expect(lookup.errorMessage).toBe(GOOGLE_ERROR);
    expect(lookup.disabled).toBe(false);
    const columns = element.shadowRoot.querySelector(".columns");
    expect(
      // eslint-disable-next-line no-bitwise
      lookup.compareDocumentPosition(columns) & Node.DOCUMENT_POSITION_FOLLOWING
    ).toBeTruthy();
  });

  // N14
  it("disables the Google Books card while saving", async () => {
    saveEdition.mockReturnValue(new Promise(() => {}));
    const element = await mount();
    stubFields(element);
    await chooseBook(element, ISLA);

    buttonByText(element, "Guardar").click();
    await flush();

    expect(isbnLookup(element).disabled).toBe(true);
  });

  // N15
  it("writes what Google brings into the edition value and leaves the rest as it was", async () => {
    const element = await mount();
    const before = editionFields(element).value;

    found(element, {
      title: "La Isla del Tesoro",
      pages: 320,
      coverUrl: "https://example.com/isla.jpg",
      isbn: "9788437604947",
      language: "English"
    });
    await flush();

    expect(editionFields(element).value).toEqual({
      ...before,
      name: "La Isla del Tesoro",
      pages: "320",
      coverUrl: "https://example.com/isla.jpg",
      isbn: "9788437604947"
    });
    expect(editionFields(element).value.languages).toEqual(["Spanish"]);
  });

  // N15
  it("keeps the pages as they were when Google brings none", async () => {
    const element = await mount();
    editionFields(element).dispatchEvent(
      new CustomEvent("change", {
        detail: { value: { ...INITIAL_VALUE, pages: "100" } }
      })
    );
    await flush();

    found(element, { title: "La Isla del Tesoro", pages: null });
    await flush();

    expect(editionFields(element).value.pages).toBe("100");
    expect(editionFields(element).value.name).toBe("La Isla del Tesoro");
  });

  // N16
  it("proposes the title in the search and searches it when no book is chosen", async () => {
    searchBooks.mockResolvedValue(answer([ISLA]));
    const element = await mount();

    found(element, { title: "La Isla del Tesoro" });
    await flush();

    expect(searchInput(element).value).toBe("La Isla del Tesoro");
    expect(searchBooks).toHaveBeenCalledTimes(1);
    expect(searchBooks).toHaveBeenCalledWith({
      text: "La Isla del Tesoro",
      excludedIds: []
    });
    expect(resultButtons(element)).toHaveLength(1);
    expect(chosenRows(element)).toHaveLength(0);
  });

  // N16
  it("leaves the search alone when a book is already chosen", async () => {
    const element = await mount();
    await chooseBook(element, ISLA);
    searchBooks.mockClear();

    found(element, { title: "Otro libro" });
    await flush();

    expect(searchInput(element).value).toBe("");
    expect(searchBooks).not.toHaveBeenCalled();
    expect(chosenRows(element)).toHaveLength(1);
  });

  // N16
  it("leaves the search alone when Google brings no title", async () => {
    const element = await mount();
    type(element, "algo");

    found(element, { title: null, pages: 10 });
    await flush();

    expect(searchInput(element).value).toBe("algo");
    expect(searchBooks).not.toHaveBeenCalled();
  });

  // ---- Clean forms (ticket 37) ----

  describe("clean forms", () => {
    const HOME = {
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    };
    const FILLED_VALUE = {
      ...INITIAL_VALUE,
      name: "Bolsillo",
      isbn: "978-84",
      pages: "320",
      collectionId: COLLECTION_ID
    };

    async function settle() {
      for (let i = 0; i < 4; i++) {
        // eslint-disable-next-line no-await-in-loop
        await flush();
      }
    }

    async function emitPage(componentName) {
      CurrentPageReference.emit({
        type: "standard__component",
        attributes: { componentName }
      });
      await settle();
    }

    async function reconnect(element) {
      document.body.removeChild(element);
      document.body.appendChild(element);
      await settle();
    }

    async function click(element, text) {
      buttonByText(element, text).click();
      await settle();
    }

    const lookupPart = (element, selector) =>
      isbnLookup(element).shadowRoot.querySelector(selector);

    async function searchByIsbn(element) {
      const input = lookupPart(element, "input");
      input.value = "123";
      input.dispatchEvent(new CustomEvent("input"));
      lookupPart(element, "button[data-id='isbn-search']").click();
      await settle();
    }

    // A chosen book, a search text, the edition and the Google Books card.
    async function fillAll(element) {
      searchIsbn.mockResolvedValue({ status: "NOT_FOUND" });
      // The ISBN search empties the form, so it goes before the rest is filled in.
      await searchByIsbn(element);
      await chooseBook(element, ISLA);
      type(element, "otra");
      editionFields(element).dispatchEvent(
        new CustomEvent("change", { detail: { value: FILLED_VALUE } })
      );
      await settle();
    }

    function expectClean(element) {
      expect(chosenRows(element)).toHaveLength(0);
      expect(searchInput(element).value).toBe("");
      expect(searchInput(element).classList).not.toContain("control_error");
      expect(resultButtons(element)).toHaveLength(0);
      expect(editionFields(element).value).toEqual(INITIAL_VALUE);
      expect(lookupPart(element, "input").value).toBe("");
      expect(lookupPart(element, "[data-id='google-message']")).toBeNull();
      expect(barMessage(element)).toBe("");
      expect(fullText(element)).not.toContain(NOTHING_SAVED);
      expect(buttonByText(element, "Guardar").disabled).toBe(false);
      expect(buttonByText(element, "Cancelar").disabled).toBe(false);
    }

    // C1
    it("opens the edition and leaves the form clean when it was saved", async () => {
      saveEdition.mockResolvedValue({ editionId: EDITION_ID, errors: [] });
      const element = await mount();
      await fillAll(element);
      stubFields(element);

      await click(element, "Guardar");

      expect(navigate).toHaveBeenCalledWith({
        type: "standard__recordPage",
        attributes: {
          recordId: EDITION_ID,
          objectApiName: "Edition__c",
          actionName: "view"
        }
      });
      expectClean(element);
    });

    // C2
    it("goes home and leaves the form clean on «Cancelar»", async () => {
      const element = await mount();
      await fillAll(element);

      await click(element, "Cancelar");

      expect(navigate).toHaveBeenCalledWith(HOME);
      expectClean(element);
    });

    // C2
    it("tries to load again on «Cancelar» after the load failed", async () => {
      getFormData.mockRejectedValueOnce(new Error("fallo"));
      const element = await mount();

      await click(element, "Cancelar");

      expect(navigate).toHaveBeenCalledWith(HOME);
      expect(fullText(element)).not.toContain(LOAD_ERROR);
      expectClean(element);
    });

    // C5
    it("keeps everything when it is reconnected without creating or cancelling", async () => {
      const element = await mount();
      await fillAll(element);

      await reconnect(element);

      expect(chosenRows(element)).toHaveLength(1);
      expect(searchInput(element).value).toBe("otra");
      expect(editionFields(element).value).toEqual(FILLED_VALUE);
      expect(lookupPart(element, "input").value).toBe("123");
      expect(getFormData).toHaveBeenCalledTimes(1);
    });

    // C5
    it.each([
      ["pending", 100],
      ["in flight", 300]
    ])(
      "searches again the text written when it was left with a search %s",
      async (_, elapsed) => {
        searchBooks.mockReturnValueOnce(new Promise(() => {}));
        const element = await mount();
        type(element, "isla");
        jest.advanceTimersByTime(elapsed);
        searchBooks.mockReset();
        searchBooks.mockResolvedValue(answer([ISLA]));

        await reconnect(element);

        expect(searchBooks).toHaveBeenCalledWith({
          text: "isla",
          excludedIds: []
        });
        expect(resultButtons(element)).toHaveLength(1);
      }
    );

    it.each([
      ["it is reconnected", reconnect],
      ["the page reference arrives", () => emitPage("c__newEdition")]
    ])("loads again after a failed load when %s", async (_, comeBack) => {
      getFormData.mockRejectedValueOnce(new Error("fallo"));
      const element = await mount();

      await comeBack(element);

      expect(getFormData).toHaveBeenCalledTimes(2);
      expect(fullText(element)).not.toContain(LOAD_ERROR);
      expectClean(element);
    });

    // C6
    it("loads the lists again on clearing and once per return, by reconnection first", async () => {
      const element = await mount();
      await click(element, "Cancelar");
      expect(getFormData).toHaveBeenCalledTimes(2);

      const collections = [{ label: "Nueva", value: "a05000000000009AAA" }];
      getFormData.mockResolvedValue({ ...FORM_DATA, collections });
      await reconnect(element);
      await emitPage("c__newEdition");

      expect(getFormData).toHaveBeenCalledTimes(3);
      expect(editionFields(element).collections).toEqual(collections);
    });

    // C6
    it("loads once per return when the page reference arrives, with or without reconnection", async () => {
      const element = await mount();
      await click(element, "Cancelar");

      await emitPage("c__newBook");
      expect(getFormData).toHaveBeenCalledTimes(2);

      await emitPage("c__newEdition");
      expect(getFormData).toHaveBeenCalledTimes(3);

      await reconnect(element);
      await emitPage("c__newEdition");
      expect(getFormData).toHaveBeenCalledTimes(3);

      await click(element, "Cancelar");
      await emitPage("c__newEdition");
      expect(getFormData).toHaveBeenCalledTimes(5);
    });

    // C6
    it("does not load again when returning to a form left half written", async () => {
      const element = await mount();
      await fillAll(element);

      await emitPage("c__newEdition");
      await reconnect(element);

      expect(getFormData).toHaveBeenCalledTimes(1);
      expect(chosenRows(element)).toHaveLength(1);
    });

    // C7
    it("loads again when it was disconnected before the answer", async () => {
      let resolveLoad;
      getFormData.mockReturnValueOnce(
        new Promise((resolve) => {
          resolveLoad = resolve;
        })
      );
      const element = await mount();
      document.body.removeChild(element);
      resolveLoad(FORM_DATA);
      await settle();

      document.body.appendChild(element);
      await settle();

      expect(getFormData).toHaveBeenCalledTimes(2);
      expectClean(element);
    });

    // ---- The ISBN search starts from an empty form ----

    describe("searching an ISBN", () => {
      const NEW_COLLECTION = "a05000000000009AAA";
      const FULL_VALUE = {
        name: "Bolsillo",
        coverUrl: "https://example.com/vieja.jpg",
        isbn: "978-84",
        pages: "320",
        editionType: "Pocket",
        languages: ["English"],
        collectionId: COLLECTION_ID,
        collectionNumber: "4",
        location: {
          houseId: "a06000000000001AAA",
          roomId: "a07000000000001AAA",
          bookcaseId: "a08000000000001AAA",
          shelfId: SHELF_ID
        }
      };

      beforeEach(() => {
        searchIsbn.mockReset();
        searchIsbn.mockReturnValue(new Promise(() => {}));
      });

      async function changeEdition(element, value) {
        editionFields(element).dispatchEvent(
          new CustomEvent("change", { detail: { value } })
        );
        await settle();
      }

      const marks = (root) => root.querySelectorAll(".control_error").length;

      const locationRoot = (element) =>
        editionFields(element).shadowRoot.querySelector("c-copy-location")
          .shadowRoot;

      function expectEmptied(element) {
        expect(chosenRows(element)).toHaveLength(0);
        expect(searchInput(element).value).toBe("");
        expect(resultButtons(element)).toHaveLength(0);
        expect(fullText(element)).toContain(EMPTY_MESSAGE);
        expect(fullText(element)).not.toContain(NONE_FOUND);
        expect(fullText(element)).not.toContain(SEARCH_ERROR);
        expect(editionFields(element).value).toEqual(INITIAL_VALUE);
      }

      // C1
      it("empties the form before the answer arrives", async () => {
        const element = await mount();
        await chooseBook(element, ISLA);
        searchBooks.mockResolvedValueOnce(answer([ALFA]));
        await typeAndWait(element, "alfa");
        await changeEdition(element, FULL_VALUE);
        const fields = editionFields(element);
        const size = () => fields.shadowRoot.querySelectorAll("*").length;
        const closedSize = size();
        Array.from(fields.shadowRoot.querySelectorAll("button"))
          .find((b) => b.textContent.trim().startsWith("Nueva"))
          .click();
        await settle();
        expect(size()).toBeGreaterThan(closedSize);
        expect(resultButtons(element)).toHaveLength(1);

        await searchByIsbn(element);

        expectEmptied(element);
        expect(size()).toBe(closedSize);
      });

      // C2
      it("does not launch a book search that was still waiting", async () => {
        const element = await mount();
        type(element, "isla");
        jest.advanceTimersByTime(100);
        searchBooks.mockReset();
        searchBooks.mockResolvedValue(answer([ISLA]));

        await searchByIsbn(element);
        jest.advanceTimersByTime(300);
        await settle();

        expect(searchBooks).not.toHaveBeenCalled();
        expectEmptied(element);
      });

      // C2
      it.each([
        ["answers", (ok) => ok(answer([ISLA]))],
        ["fails", (ok, ko) => ko(new Error("boom"))]
      ])(
        "ignores a book search that %s after the form was emptied",
        async (_, finish) => {
          let resolve;
          let reject;
          searchBooks.mockReturnValueOnce(
            new Promise((ok, ko) => {
              resolve = ok;
              reject = ko;
            })
          );
          const element = await mount();
          await typeAndWait(element, "isla");

          await searchByIsbn(element);
          finish(resolve, reject);
          await settle();

          expectEmptied(element);
        }
      );

      // C3
      it("leaves only what was found and searches its title, even with a book chosen before", async () => {
        searchIsbn.mockResolvedValue({
          status: "FOUND",
          title: "Kidnapped",
          pages: 10,
          isbn: "9788437604947",
          coverUrl: "https://example.com/nueva.jpg",
          language: "English"
        });
        const element = await mount();
        await chooseBook(element, ISLA);
        await changeEdition(element, FULL_VALUE);
        searchBooks.mockReset();
        searchBooks.mockResolvedValue(answer([ALFA]));

        await searchByIsbn(element);

        expect(editionFields(element).value).toEqual({
          ...INITIAL_VALUE,
          name: "Kidnapped",
          pages: "10",
          isbn: "9788437604947",
          coverUrl: "https://example.com/nueva.jpg"
        });
        expect(chosenRows(element)).toHaveLength(0);
        expect(searchInput(element).value).toBe("Kidnapped");
        expect(searchBooks).toHaveBeenCalledTimes(1);
        expect(searchBooks).toHaveBeenCalledWith({
          text: "Kidnapped",
          excludedIds: []
        });
        expect(resultButtons(element)).toHaveLength(1);
      });

      // C4
      it.each([
        [
          "does not know the ISBN",
          () => searchIsbn.mockResolvedValue({ status: "NOT_FOUND" }),
          GOOGLE_NOT_FOUND
        ],
        [
          "fails",
          () => searchIsbn.mockRejectedValue(new Error("boom")),
          GOOGLE_ERROR
        ]
      ])(
        "stays empty with the message and the ISBN when the search %s",
        async (_, arrange, message) => {
          arrange();
          const element = await mount();
          await chooseBook(element, ISLA);
          await changeEdition(element, FULL_VALUE);

          await searchByIsbn(element);

          expectEmptied(element);
          expect(
            lookupPart(element, "[data-id='google-message']").textContent.trim()
          ).toBe(message);
          expect(lookupPart(element, "input").value).toBe("123");
        }
      );

      // C5
      it("removes the marks and the bar message of an empty save", async () => {
        const element = await mount();
        await click(element, "Guardar");
        expect(marks(element.shadowRoot)).toBeGreaterThan(0);
        expect(marks(editionFields(element).shadowRoot)).toBeGreaterThan(0);
        expect(marks(locationRoot(element))).toBeGreaterThan(0);
        expect(barMessage(element)).not.toBe("");

        await searchByIsbn(element);

        expect(marks(element.shadowRoot)).toBe(0);
        expect(marks(editionFields(element).shadowRoot)).toBe(0);
        expect(marks(locationRoot(element))).toBe(0);
        expect(fullText(element)).not.toContain("Falta al menos un libro.");
        expect(barMessage(element)).toBe("");
        expect(barClasses(element)).not.toContain("bar-message_error");
      });

      // C5
      it("removes the «No se ha guardado nada» card", async () => {
        saveEdition.mockResolvedValue({ errors: ["Mal."] });
        const element = await mount();
        stubFields(element);
        await chooseBook(element, ISLA);
        await click(element, "Guardar");
        expect(fullText(element)).toContain(NOTHING_SAVED);

        await searchByIsbn(element);

        expect(fullText(element)).not.toContain(NOTHING_SAVED);
        expect(barMessage(element)).toBe("");
      });

      // C6
      it("keeps a created collection in its list, not chosen, without loading again", async () => {
        const element = await mount();
        const collections = [
          ...FORM_DATA.collections,
          { label: "Nueva", value: NEW_COLLECTION }
        ];
        editionFields(element).dispatchEvent(
          new CustomEvent("optionschange", {
            detail: { name: "collections", options: collections }
          })
        );
        await changeEdition(element, {
          ...INITIAL_VALUE,
          collectionId: NEW_COLLECTION
        });

        await searchByIsbn(element);

        expect(editionFields(element).collections).toEqual(collections);
        expect(editionFields(element).value.collectionId).toBe("");
        expect(getFormData).toHaveBeenCalledTimes(1);
      });
    });
  });
});
