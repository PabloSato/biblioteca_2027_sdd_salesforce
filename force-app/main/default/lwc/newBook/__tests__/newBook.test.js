import { createElement } from "lwc";
import { navigate, CurrentPageReference } from "lightning/navigation";
import NewBook from "c/newBook";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import saveBook from "@salesforce/apex/NewBookController.saveBook";
import saveEdition from "@salesforce/apex/NewBookController.saveEdition";
import createOption from "@salesforce/apex/NewBookController.createOption";
import searchIsbn from "@salesforce/apex/NewBookController.searchIsbn";

jest.mock(
  "@salesforce/apex/NewBookController.searchIsbn",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewBookController.saveEdition",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewBookController.createOption",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewBookController.getFormData",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/NewBookController.saveBook",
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

const AUTHOR_VVAA = "a02000000000001AAA";
const AUTHOR_A = "a02000000000002AAA";
const AUTHOR_B = "a02000000000003AAA";
const BOOK_ID = "a01000000000001AAA";
const SAGA_NEMO = "a03000000000001AAA";
const SAGA_HOLMES = "a03000000000002AAA";
const UNIVERSE_VERNE = "a04000000000001AAA";
const UNIVERSE_WELLS = "a04000000000002AAA";
const COLLECTION_A = "a05000000000001AAA";
const COLLECTION_B = "a05000000000002AAA";
const HOUSE_1 = "a06000000000001AAA";
const HOUSE_2 = "a06000000000002AAA";
const ROOM_1 = "a07000000000001AAA";
const ROOM_2 = "a07000000000002AAA";
const ROOM_3 = "a07000000000003AAA";
const BOOKCASE_1 = "a08000000000001AAA";
const BOOKCASE_2 = "a08000000000002AAA";
const BOOKCASE_3 = "a08000000000003AAA";
const SHELF_1 = "a09000000000001AAA";
const SHELF_2 = "a09000000000002AAA";
const SHELF_3 = "a09000000000003AAA";
const NEW_ID = "a0Z000000000001AAA";

const FORM_DATA = {
  readingStatuses: [
    { label: "Pendiente", value: "Pending" },
    { label: "A medias", value: "Reading" },
    { label: "Leído", value: "Read" }
  ],
  tags: [
    { label: "Aventuras", value: "Adventure" },
    { label: "Ciencia ficción", value: "SciFi" },
    { label: "Clásico", value: "Classic" },
    { label: "Fantasía", value: "Fantasy" }
  ],
  roles: [
    { label: "Autor", value: "Author" },
    { label: "Ilustrador", value: "Illustrator" },
    { label: "Autor e ilustrador", value: "AuthorIllustrator" }
  ],
  authors: [
    { label: "VV.AA.", value: AUTHOR_VVAA },
    { label: "Ana", value: AUTHOR_A },
    { label: "Beto", value: AUTHOR_B }
  ],
  sagas: [
    {
      label: "Capitán Nemo",
      value: SAGA_NEMO,
      universeName: "Universo Verne"
    },
    { label: "Sherlock Holmes", value: SAGA_HOLMES, universeName: null }
  ],
  universes: [
    { label: "Universo Verne", value: UNIVERSE_VERNE },
    { label: "Universo Wells", value: UNIVERSE_WELLS }
  ],
  editionTypes: [
    { label: "Bolsillo", value: "Pocket" },
    { label: "Tapa dura", value: "Hardcover" }
  ],
  languages: [
    { label: "Castellano", value: "Spanish" },
    { label: "Inglés", value: "English" },
    { label: "Francés", value: "French" }
  ],
  collections: [
    { label: "Austral", value: COLLECTION_A },
    { label: "Biblioteca Básica", value: COLLECTION_B }
  ],
  houses: [
    { label: "Casa Norte", value: HOUSE_1 },
    { label: "Casa Sur", value: HOUSE_2 }
  ],
  rooms: [
    { label: "Salón", value: ROOM_1, parentId: HOUSE_1 },
    { label: "Despacho", value: ROOM_2, parentId: HOUSE_1 },
    { label: "Estudio", value: ROOM_3, parentId: HOUSE_2 }
  ],
  bookcases: [
    { label: "Estantería roja", value: BOOKCASE_1, parentId: ROOM_1 },
    { label: "Estantería azul", value: BOOKCASE_2, parentId: ROOM_1 },
    { label: "Estantería verde", value: BOOKCASE_3, parentId: ROOM_3 }
  ],
  shelves: [
    { label: "Balda alta", value: SHELF_1, parentId: BOOKCASE_1 },
    { label: "Balda baja", value: SHELF_2, parentId: BOOKCASE_1 },
    { label: "Balda única", value: SHELF_3, parentId: BOOKCASE_3 }
  ]
};

const LOAD_ERROR = "No se ha podido cargar la pantalla. Inténtalo de nuevo.";
const SAVE_ERROR = "No se ha podido guardar. Inténtalo de nuevo.";
const NUMBER_FORMAT = "Escribe un número (2) o un rango (1-3).";
const NUMBER_ORDER =
  "El último número del rango debe ser mayor que el primero.";

function savedResult(overrides) {
  return {
    bookId: BOOK_ID,
    bookName: "La Isla",
    errors: [],
    authorFailures: [],
    defaultAuthorLinked: false,
    editionErrors: [],
    ...overrides
  };
}

// Lets every pending promise callback run.
async function flushPromises() {
  await Array.from({ length: 10 }).reduce(
    (chain) => chain.then(() => {}),
    Promise.resolve()
  );
}

function deferred() {
  let resolve;
  let reject;
  const promise = new Promise((res, rej) => {
    resolve = res;
    reject = rej;
  });
  return { promise, resolve, reject };
}

function normalize(text) {
  return text.replace(/\s+/g, " ").trim();
}

async function mount() {
  const element = createElement("c-new-book", { is: NewBook });
  document.body.appendChild(element);
  await flushPromises();
  return element;
}

const EDITION_CHECK = "Añadir una edición con su copia";

// Mounts with the edition checkbox cleared: only the book and its authors are saved.
async function mountBookOnly() {
  const element = await mount();
  await click(labelControl(element, EDITION_CHECK));
  return element;
}

// Fills the edition and the whole location; `skip` leaves out the named fields.
async function fillEdition(element, skip = []) {
  const steps = {
    name: () =>
      type(labelControl(element, "Nombre de la edición *"), "Bolsillo"),
    pages: () => type(labelControl(element, "Páginas *"), "320"),
    type: () => choose(labelControl(element, "Tipo de edición *"), "Pocket"),
    location: async () => {
      await choose(labelControl(element, "Casa *"), HOUSE_1);
      await choose(labelControl(element, "Habitación *"), ROOM_1);
      await choose(labelControl(element, "Estantería *"), BOOKCASE_1);
      await choose(labelControl(element, "Balda *"), SHELF_1);
    }
  };
  for (const key of Object.keys(steps)) {
    if (!skip.includes(key)) {
      // eslint-disable-next-line no-await-in-loop
      await steps[key]();
    }
  }
}

// The ISBN card, the edition fields and the location of the copy (inside the edition
// fields) are child components: their elements are in their own shadow roots.
function shadowRoots(element) {
  const roots = [element.shadowRoot];
  const lookup = element.shadowRoot.querySelector("c-isbn-lookup");
  if (lookup) {
    roots.push(lookup.shadowRoot);
  }
  const fields = element.shadowRoot.querySelector("c-edition-fields");
  if (fields) {
    roots.push(fields.shadowRoot);
    const location = fields.shadowRoot.querySelector("c-copy-location");
    if (location) {
      roots.push(location.shadowRoot);
    }
  }
  return roots;
}

function labelTexts(element) {
  return shadowRoots(element)
    .flatMap((root) => Array.from(root.querySelectorAll("label")))
    .map((l) => normalize(l.textContent));
}

function fullText(element) {
  return shadowRoots(element)
    .map((root) => normalize(root.textContent))
    .join(" ");
}

// Each helper asserts that the native element exists, so a missing one fails on an assertion.
function labelControl(element, text) {
  const label = shadowRoots(element)
    .flatMap((root) => Array.from(root.querySelectorAll("label")))
    .find((l) => normalize(l.textContent) === text);
  expect(label).toBeDefined();
  expect(label.control).not.toBeNull();
  return label.control;
}

function buttonByText(element, text) {
  const button = Array.from(element.shadowRoot.querySelectorAll("button")).find(
    (b) => normalize(b.textContent) === text
  );
  expect(button).toBeDefined();
  return button;
}

function buttonTexts(element) {
  return Array.from(element.shadowRoot.querySelectorAll("button")).map((b) =>
    normalize(b.textContent)
  );
}

function optionTexts(selectElement) {
  return Array.from(selectElement.options).map((o) => normalize(o.textContent));
}

function selectedText(selectElement) {
  return normalize(
    selectElement.options[selectElement.selectedIndex].textContent
  );
}

function authorSelects(element) {
  return Array.from(
    element.shadowRoot.querySelectorAll("select[aria-label='Autor']")
  );
}

function roleSelects(element) {
  return Array.from(
    element.shadowRoot.querySelectorAll("select[aria-label='Participación']")
  );
}

// The dual lists are child components: their elements live in their own shadow roots.
function dualListRoots(element) {
  return shadowRoots(element)
    .flatMap((root) => Array.from(root.querySelectorAll("c-dual-list")))
    .map((list) => list.shadowRoot);
}

function groupButtons(element, groupLabel) {
  const group = dualListRoots(element)
    .map((root) =>
      root.querySelector(`[role='group'][aria-label='${groupLabel}']`)
    )
    .find((found) => found !== null);
  expect(group).toBeDefined();
  return Array.from(group.querySelectorAll("button"));
}

function groupTexts(element, groupLabel) {
  return groupButtons(element, groupLabel).map((b) => normalize(b.textContent));
}

function groupItem(element, groupLabel, text) {
  const item = groupButtons(element, groupLabel).find(
    (b) => normalize(b.textContent) === text
  );
  expect(item).toBeDefined();
  return item;
}

const AVAILABLE = "Etiquetas: disponibles";
const SELECTED = "Etiquetas: seleccionadas";

function invalid(element, label) {
  return labelControl(element, label).getAttribute("aria-invalid") === "true";
}

function barElement(element) {
  return element.shadowRoot.querySelector("[role='status']");
}

function barText(element) {
  const bar = barElement(element);
  return bar ? normalize(bar.textContent) : "";
}

function alertTexts(element) {
  return Array.from(element.shadowRoot.querySelectorAll("[role='alert']")).map(
    (a) => normalize(a.textContent)
  );
}

function sectionByHeading(element, text) {
  const heading = Array.from(element.shadowRoot.querySelectorAll("h2")).find(
    (h) => normalize(h.textContent) === text
  );
  expect(heading).toBeDefined();
  return heading.closest("section");
}

async function click(control) {
  control.click();
  await flushPromises();
}

async function type(control, value) {
  control.value = value;
  control.dispatchEvent(new CustomEvent("input", { bubbles: true }));
  await flushPromises();
}

async function choose(control, value) {
  control.value = value;
  control.dispatchEvent(new CustomEvent("change", { bubbles: true }));
  await flushPromises();
}

const CHOOSE_TAGS = "Elegir etiquetas";

function tagDialog(element) {
  return element.shadowRoot.querySelector("c-tag-dialog");
}

function tagDialogButtons(element, selector) {
  const dialog = tagDialog(element);
  expect(dialog).not.toBeNull();
  return Array.from(dialog.shadowRoot.querySelectorAll(selector));
}

function tagDialogTexts(element, groupLabel) {
  return tagDialogButtons(
    element,
    `[role='group'][aria-label='${groupLabel}'] button`
  ).map((b) => normalize(b.textContent));
}

async function openTags(element) {
  await click(buttonByText(element, CHOOSE_TAGS));
  expect(tagDialog(element)).not.toBeNull();
}

async function closeTags(element, text) {
  const button = tagDialogButtons(element, "button").find(
    (b) => normalize(b.textContent) === text
  );
  expect(button).toBeDefined();
  await click(button);
}

// Marks the tags of a list of the open dialog and moves them with its arrow.
async function moveInDialog(element, labels, arrowLabel, fromGroup) {
  for (const label of labels) {
    const item = tagDialogButtons(
      element,
      `[role='group'][aria-label='${fromGroup}'] button`
    ).find((b) => normalize(b.textContent) === label);
    expect(item).toBeDefined();
    // eslint-disable-next-line no-await-in-loop
    await click(item);
  }
  await click(
    tagDialogButtons(element, `button[aria-label='${arrowLabel}']`)[0]
  );
}

// Opens the dialog, adds the tags and accepts.
async function chooseTags(element, labels) {
  await openTags(element);
  await moveInDialog(element, labels, "Pasar a seleccionadas", AVAILABLE);
  await closeTags(element, "Aceptar");
}

function summaryTitle(element) {
  const title = element.shadowRoot.querySelector("[data-id='tags-title']");
  return title ? normalize(title.textContent) : null;
}

function summaryTags(element) {
  return Array.from(element.shadowRoot.querySelectorAll("[data-id='tag']")).map(
    (t) => normalize(t.textContent)
  );
}

function summaryMore(element) {
  return element.shadowRoot.querySelector("[data-id='tags-more']");
}

function buttonByAriaLabel(element, label) {
  const button = dualListRoots(element)
    .map((root) => root.querySelector(`button[aria-label='${label}']`))
    .find((found) => found !== null);
  expect(button).toBeDefined();
  return button;
}

describe("c-new-book", () => {
  beforeEach(() => {
    getFormData.mockReset();
    saveBook.mockReset();
    saveEdition.mockReset();
    createOption.mockReset();
    searchIsbn.mockReset();
    getFormData.mockResolvedValue(FORM_DATA);
    saveBook.mockResolvedValue(savedResult());
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // J1
  it("loads the form data once and shows the initial values", async () => {
    const element = await mount();

    expect(getFormData).toHaveBeenCalledTimes(1);
    expect(normalize(element.shadowRoot.querySelector("h1").textContent)).toBe(
      "Nuevo libro"
    );
    expect(labelControl(element, "Título *").value).toBe("");
    expect(labelControl(element, "Subtítulo").value).toBe("");
    expect(labelControl(element, "Sinopsis").value).toBe("");

    const status = labelControl(element, "Estado de lectura");
    expect(optionTexts(status)).toEqual(["Pendiente", "A medias", "Leído"]);
    expect(status.value).toBe("Pending");
    expect(selectedText(status)).toBe("Pendiente");

    expect(labelControl(element, "Es cómic").checked).toBe(false);

    await openTags(element);
    expect(tagDialogTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico",
      "Fantasía"
    ]);
    expect(tagDialogTexts(element, SELECTED)).toEqual([]);
    await closeTags(element, "Cancelar");

    const authors = authorSelects(element);
    expect(authors).toHaveLength(1);
    expect(selectedText(authors[0])).toBe("Elige un autor");
    const roles = roleSelects(element);
    expect(roles).toHaveLength(1);
    expect(roles[0].value).toBe("Author");
  });

  // J2
  it("offers «Elige un autor» and the received authors, and the received roles", async () => {
    const element = await mount();

    expect(optionTexts(authorSelects(element)[0])).toEqual([
      "Elige un autor",
      "VV.AA.",
      "Ana",
      "Beto"
    ]);
    expect(optionTexts(roleSelects(element)[0])).toEqual([
      "Autor",
      "Ilustrador",
      "Autor e ilustrador"
    ]);
  });

  // J3
  it("shows only the alert and «Cancelar» when the load fails", async () => {
    getFormData.mockRejectedValue(new Error("fallo"));

    const element = await mount();

    expect(alertTexts(element)).toEqual([LOAD_ERROR]);
    expect(buttonTexts(element)).toEqual(["Cancelar"]);
    expect(
      element.shadowRoot.querySelectorAll("input, textarea, select")
    ).toHaveLength(0);

    await click(buttonByText(element, "Cancelar"));

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  });

  // J5
  it("adds and removes author rows and explains the empty case", async () => {
    const element = await mount();
    await choose(authorSelects(element)[0], AUTHOR_A);

    await click(buttonByText(element, "Añadir autor"));

    expect(authorSelects(element)).toHaveLength(2);
    expect(authorSelects(element)[0].value).toBe(AUTHOR_A);
    expect(selectedText(authorSelects(element)[1])).toBe("Elige un autor");

    await click(buttonByText(element, "Quitar"));

    expect(authorSelects(element)).toHaveLength(1);
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");

    await click(buttonByText(element, "Quitar"));

    expect(authorSelects(element)).toHaveLength(0);
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "Sin autores, el libro se guarda con VV.AA."
    );
  });

  // J6
  it("does not save without a title and marks the field until it changes", async () => {
    const element = await mountBookOnly();
    const title = labelControl(element, "Título *");
    await type(title, "   ");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Falta: título.");
    expect(title.getAttribute("aria-invalid")).toBe("true");
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "Falta el título."
    );

    await type(title, "La isla");

    expect(title.getAttribute("aria-invalid")).not.toBe("true");
    expect(normalize(element.shadowRoot.textContent)).not.toContain(
      "Falta el título."
    );
    expect(barText(element)).toBe("Falta: título.");
  });

  // J7
  it("does not save a repeated author and marks all its rows until one changes", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await click(buttonByText(element, "Añadir autor"));
    await click(buttonByText(element, "Añadir autor"));
    let selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);
    await choose(selects[2], AUTHOR_B);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Ana está en más de una fila de Autores.");
    selects = authorSelects(element);
    expect(
      selects.map((s) => s.getAttribute("aria-invalid") === "true")
    ).toEqual([true, true, false]);

    await choose(selects[0], AUTHOR_B);

    expect(
      authorSelects(element).map(
        (s) => s.getAttribute("aria-invalid") === "true"
      )
    ).toEqual([false, false, false]);
  });

  // J7
  it("reports the missing title before the repeated authors in the bar", async () => {
    const element = await mountBookOnly();
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Falta: título. Ana está en más de una fila de Autores."
    );
  });

  // J8
  it("sends the book and the authors with a filled row only, in order", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "la isla");
    await type(labelControl(element, "Subtítulo"), "Sub");
    await type(labelControl(element, "Sinopsis"), "Syn");
    await choose(labelControl(element, "Estado de lectura"), "Read");
    await click(labelControl(element, "Es cómic"));
    await chooseTags(element, ["Fantasía", "Aventuras"]);
    await click(buttonByText(element, "Añadir autor"));
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(roleSelects(element)[0], "Illustrator");
    await choose(selects[2], AUTHOR_B);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook).toHaveBeenCalledWith({
      book: {
        Name: "la isla",
        Subtitle__c: "Sub",
        Synopsis__c: "Syn",
        Reading_Status__c: "Read",
        Is_Comic__c: true,
        Tags__c: "Adventure;Fantasy",
        Saga__c: null,
        Saga_Number__c: null,
        Saga_Number_End__c: null,
        Universe__c: null
      },
      authors: [
        { Author__c: AUTHOR_A, Role__c: "Illustrator" },
        { Author__c: AUTHOR_B, Role__c: "Author" }
      ],
      edition: null,
      shelfId: null
    });
  });

  // J8
  it("sends no tags as null", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook.mock.calls[0][0].book.Tags__c).toBeNull();
  });

  // J9
  it("locks the buttons while saving and unlocks them when the book is not created", async () => {
    const pending = deferred();
    saveBook.mockReturnValue(pending.promise);
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    const saving = buttonByText(element, "Guardando…");
    expect(saving.disabled).toBe(true);
    expect(buttonByText(element, "Cancelar").disabled).toBe(true);

    saving.click();
    await flushPromises();
    expect(saveBook).toHaveBeenCalledTimes(1);

    pending.resolve(savedResult({ bookId: null, errors: ["Algo falla."] }));
    await flushPromises();

    expect(buttonByText(element, "Guardar").disabled).toBe(false);
    expect(buttonByText(element, "Cancelar").disabled).toBe(false);
  });

  // J10
  it("opens the book when everything was created", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  });

  // J11
  it("keeps what was written and shows the messages of the org when the book is not created", async () => {
    saveBook.mockResolvedValue(
      savedResult({
        bookId: null,
        bookName: null,
        errors: ["Primer mensaje.", "Segundo mensaje."]
      })
    );
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(authorSelects(element)[0], AUTHOR_A);

    await click(buttonByText(element, "Guardar"));

    expect(navigate).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Primer mensaje. Segundo mensaje.");
    expect(barElement(element).classList.contains("bar-message_error")).toBe(
      true
    );
    expect(labelControl(element, "Título *").value).toBe("La isla");
    expect(authorSelects(element)[0].value).toBe(AUTHOR_A);
  });

  // J11
  it("shows a generic message and keeps what was written when saveBook fails", async () => {
    saveBook.mockRejectedValue(new Error("fallo"));
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(navigate).not.toHaveBeenCalled();
    expect(barText(element)).toBe(SAVE_ERROR);
    expect(labelControl(element, "Título *").value).toBe("La isla");
    expect(buttonByText(element, "Guardar").disabled).toBe(false);
  });

  // J12
  it("replaces the form with «Guardado a medias» when an author fails", async () => {
    saveBook.mockResolvedValue(
      savedResult({
        authorFailures: [
          { authorId: AUTHOR_B, message: "Beto ya tiene otro libro." }
        ]
      })
    );
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "la isla");
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_B);

    await click(buttonByText(element, "Guardar"));

    expect(
      element.shadowRoot.querySelectorAll("input, textarea, select")
    ).toHaveLength(0);
    expect(normalize(element.shadowRoot.querySelector("h1").textContent)).toBe(
      "«La Isla» se ha guardado, pero no entero"
    );

    const saved = normalize(sectionByHeading(element, "Guardado").textContent);
    expect(saved).toContain("Libro: La Isla");
    expect(saved).toContain("Autor: Ana");
    expect(saved).not.toContain("Autor: Beto");

    const failed = normalize(
      sectionByHeading(element, "No se ha guardado").textContent
    );
    expect(failed).toContain("Autor: Beto");
    expect(failed).toContain("Beto ya tiene otro libro.");
    expect(failed).toContain("Puedes añadirlo desde la ficha del libro.");
    expect(failed).not.toContain("Autor: Ana");

    expect(buttonTexts(element)).toEqual(["Ir al libro"]);
    await click(buttonByText(element, "Ir al libro"));
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  });

  // J12
  it("shows VV.AA. as the saved author when the system linked it", async () => {
    saveBook.mockResolvedValue(
      savedResult({
        defaultAuthorLinked: true,
        authorFailures: [{ authorId: AUTHOR_A, message: "No se pudo." }]
      })
    );
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "la isla");
    await choose(authorSelects(element)[0], AUTHOR_A);

    await click(buttonByText(element, "Guardar"));

    const saved = normalize(sectionByHeading(element, "Guardado").textContent);
    expect(saved).toContain("Autor: VV.AA.");
    expect(saved).not.toContain("Autor: Ana");
  });

  // J13
  it("goes back to the home from «Cancelar» without saving, even with data", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Cancelar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    });
  });

  // J15
  it("shows «Sin saga», the received sagas and the universes when it opens", async () => {
    const element = await mount();

    const saga = labelControl(element, "Saga");
    expect(optionTexts(saga)).toEqual([
      "Sin saga",
      "Capitán Nemo",
      "Sherlock Holmes"
    ]);
    expect(selectedText(saga)).toBe("Sin saga");

    const number = labelControl(element, "Nº en la saga");
    expect(number.disabled).toBe(true);
    expect(number.value).toBe("");

    const universe = labelControl(element, "Universo propio");
    expect(optionTexts(universe)).toEqual([
      "Sin universo",
      "Universo Verne",
      "Universo Wells"
    ]);
    expect(selectedText(universe)).toBe("Sin universo");
  });

  // J16
  it("enables the number and shows the universe of the chosen saga", async () => {
    const element = await mount();

    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    expect(labelControl(element, "Nº en la saga *").disabled).toBe(false);
    const labels = Array.from(element.shadowRoot.querySelectorAll("label")).map(
      (l) => normalize(l.textContent)
    );
    expect(labels).not.toContain("Universo propio");
    const sagaUniverse = labelControl(element, "Universo (el de la saga)");
    expect(sagaUniverse.value).toBe("Universo Verne");
    expect(sagaUniverse.disabled || sagaUniverse.readOnly).toBe(true);

    await choose(labelControl(element, "Saga"), SAGA_HOLMES);

    expect(labelControl(element, "Universo (el de la saga)").value).toBe(
      "La saga no tiene universo"
    );
  });

  // J17
  it("empties the own universe when a saga is chosen and the number when it is removed", async () => {
    const element = await mount();
    await choose(labelControl(element, "Universo propio"), UNIVERSE_WELLS);

    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "3");
    await choose(labelControl(element, "Saga"), "");

    expect(selectedText(labelControl(element, "Universo propio"))).toBe(
      "Sin universo"
    );
    const number = labelControl(element, "Nº en la saga");
    expect(number.value).toBe("");
    expect(number.disabled).toBe(true);
  });

  // J18
  it("does not save a saga without number and marks the field until it changes", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Falta: nº en la saga.");
    const number = labelControl(element, "Nº en la saga *");
    expect(number.getAttribute("aria-invalid")).toBe("true");
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "Falta el nº en la saga."
    );

    await type(number, "1");

    expect(number.getAttribute("aria-invalid")).not.toBe("true");
    expect(normalize(element.shadowRoot.textContent)).not.toContain(
      "Falta el nº en la saga."
    );
  });

  // J18
  it("does not save a negative number in the saga, as a format error", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    const number = labelControl(element, "Nº en la saga *");
    await type(number, "-1");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(NUMBER_FORMAT);
    expect(number.getAttribute("aria-invalid")).toBe("true");
    expect(normalize(element.shadowRoot.textContent)).toContain(NUMBER_FORMAT);
  });

  // J18
  it("lists the missing title and saga number together, before the other sentences", async () => {
    const element = await mountBookOnly();
    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Falta: título, nº en la saga.");
  });

  // J18
  it("puts the format sentence after «Falta» and before the repeated authors", async () => {
    const element = await mountBookOnly();
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "-1");

    await click(buttonByText(element, "Guardar"));

    expect(barText(element)).toBe(
      "Falta: título. Escribe un número (2) o un rango (1-3). Ana está en más de una fila de Autores."
    );
  });

  // J18
  it("accepts 0 and 2.5 as number in the saga", async () => {
    // The org rejects the book, so the form stays and can be saved again.
    saveBook.mockResolvedValue(savedResult({ bookId: null, errors: ["x"] }));
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    await type(labelControl(element, "Nº en la saga *"), "0");
    await click(buttonByText(element, "Guardar"));
    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook.mock.calls[0][0].book.Saga_Number__c).toBe(0);

    saveBook.mockClear();
    saveBook.mockResolvedValue(savedResult({ bookId: null, errors: ["x"] }));
    await type(labelControl(element, "Nº en la saga *"), "2.5");
    await click(buttonByText(element, "Guardar"));
    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook.mock.calls[0][0].book.Saga_Number__c).toBe(2.5);
  });

  // J19
  it("sends the saga and its number, with no own universe", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Universo propio"), UNIVERSE_WELLS);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "2.5");

    await click(buttonByText(element, "Guardar"));

    const book = saveBook.mock.calls[0][0].book;
    expect(book.Saga__c).toBe(SAGA_NEMO);
    expect(book.Saga_Number__c).toBe(2.5);
    expect(book.Universe__c).toBeNull();
  });

  // J19
  it("sends the own universe and no saga", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Universo propio"), UNIVERSE_WELLS);

    await click(buttonByText(element, "Guardar"));

    const book = saveBook.mock.calls[0][0].book;
    expect(book.Saga__c).toBeNull();
    expect(book.Saga_Number__c).toBeNull();
    expect(book.Universe__c).toBe(UNIVERSE_WELLS);
  });

  // ---- Number or range in the saga (ticket 48) ----

  describe("number or range in the saga", () => {
    const NUMBER = "Nº en la saga *";

    async function saveWithNumber(text) {
      const element = await mountBookOnly();
      await type(labelControl(element, "Título *"), "La isla");
      await choose(labelControl(element, "Saga"), SAGA_NEMO);
      await type(labelControl(element, NUMBER), text);
      await click(buttonByText(element, "Guardar"));
      return element;
    }

    function numberError(element) {
      const error = labelControl(element, NUMBER).parentElement.querySelector(
        ".field-error"
      );
      return error ? normalize(error.textContent) : "";
    }

    function expectRejected(element, message) {
      expect(saveBook).not.toHaveBeenCalled();
      expect(invalid(element, NUMBER)).toBe(true);
      expect(numberError(element)).toBe(message);
      expect(barText(element)).toBe(message);
    }

    it("is a text box that does not ask for the numeric keyboard", async () => {
      const element = await mount();

      const number = labelControl(element, "Nº en la saga");

      expect(number.type).toBe("text");
      expect(["numeric", "decimal", "tel"]).not.toContain(
        number.getAttribute("inputmode")
      );
    });

    // F1, F2, F5
    it.each([
      ["1-3", 1, 3],
      ["2", 2, null],
      ["2,5", 2.5, null],
      ["2.5", 2.5, null],
      ["1-2,5", 1, 2.5],
      ["  1 - 3  ", 1, 3],
      ["0", 0, null],
      ["0-3", 0, 3],
      ["1234,56", 1234.56, null],
      ["2-10", 2, 10]
    ])("sends «%s» as %s and %s", async (text, first, last) => {
      await saveWithNumber(text);

      expect(saveBook).toHaveBeenCalledTimes(1);
      const book = saveBook.mock.calls[0][0].book;
      expect(book.Saga_Number__c).toBe(first);
      expect(book.Saga_Number_End__c).toBe(last);
    });

    // F3
    it.each(["1-", "-1", "1-2-3", "1 a 3", "1–3", "2,555", "12345", "1,"])(
      "does not save «%s», which is not a number nor a range",
      async (text) => {
        const element = await saveWithNumber(text);

        expectRejected(element, NUMBER_FORMAT);
      }
    );

    // F4
    it.each(["3-1", "3-3", "10-9"])(
      "does not save «%s», whose last number is not greater than the first",
      async (text) => {
        const element = await saveWithNumber(text);

        expectRejected(element, NUMBER_ORDER);
      }
    );

    it("counts a box with only spaces as empty", async () => {
      const element = await saveWithNumber("   ");

      expect(saveBook).not.toHaveBeenCalled();
      expect(numberError(element)).toBe("Falta el nº en la saga.");
      expect(barText(element)).toBe("Falta: nº en la saga.");
    });
  });

  // J20
  it("shows the edition card with the initial values the screen keeps", async () => {
    const element = await mount();

    expect(labelControl(element, EDITION_CHECK).checked).toBe(true);
    expect(labelControl(element, "Nombre de la edición *").value).toBe("");
    expect(labelControl(element, "Páginas *").value).toBe("");
    expect(selectedText(labelControl(element, "Tipo de edición *"))).toBe(
      "Elige un tipo"
    );
    expect(optionTexts(labelControl(element, "Tipo de edición *"))).toEqual([
      "Elige un tipo",
      "Bolsillo",
      "Tapa dura"
    ]);
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
      "Castellano"
    ]);
    expect(groupTexts(element, "Idiomas: disponibles")).toEqual([
      "Inglés",
      "Francés"
    ]);
    expect(selectedText(labelControl(element, "Colección"))).toBe(
      "Sin colección"
    );
    expect(optionTexts(labelControl(element, "Colección"))).toEqual([
      "Sin colección",
      "Austral",
      "Biblioteca Básica"
    ]);
    expect(optionTexts(labelControl(element, "Casa *"))).toEqual([
      "Elige una casa",
      "Casa Norte",
      "Casa Sur"
    ]);
  });

  // J21
  it("hides the edition fields without emptying them when the checkbox is cleared", async () => {
    const element = await mount();
    await fillEdition(element);
    await type(labelControl(element, "ISBN"), "978-84");
    await click(groupItem(element, "Idiomas: disponibles", "Inglés"));
    await click(buttonByAriaLabel(element, "Pasar idiomas a seleccionados"));

    await click(labelControl(element, EDITION_CHECK));

    const labels = labelTexts(element);
    expect(labels).not.toContain("Nombre de la edición *");
    expect(labels).not.toContain("Casa *");
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "Se guardará solo el libro, sin ejemplar."
    );

    await click(labelControl(element, EDITION_CHECK));

    expect(normalize(element.shadowRoot.textContent)).not.toContain(
      "Se guardará solo el libro, sin ejemplar."
    );
    expect(labelControl(element, "Nombre de la edición *").value).toBe(
      "Bolsillo"
    );
    expect(labelControl(element, "Páginas *").value).toBe("320");
    expect(labelControl(element, "ISBN").value).toBe("978-84");
    expect(selectedText(labelControl(element, "Tipo de edición *"))).toBe(
      "Bolsillo"
    );
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
      "Castellano",
      "Inglés"
    ]);
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería roja"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
  });

  // B1
  it("keeps the room created in the location when the edition checkbox is cleared and marked again", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Terraza",
      error: null,
      options: [
        { label: "Salón", value: ROOM_1, parentId: HOUSE_1 },
        { label: "Despacho", value: ROOM_2, parentId: HOUSE_1 },
        { label: "Terraza", value: NEW_ID, parentId: HOUSE_1 }
      ]
    });
    const element = await mount();
    await choose(labelControl(element, "Casa *"), HOUSE_1);
    await openDialog(element, "room");
    await type(dialogControl(element, "Nombre *"), "terraza");
    await click(dialogButton(element, "Crear"));

    await click(labelControl(element, EDITION_CHECK));
    await click(labelControl(element, EDITION_CHECK));

    const room = labelControl(element, "Habitación *");
    expect(optionTexts(room)).toEqual([
      "Elige una habitación",
      "Salón",
      "Despacho",
      "Terraza"
    ]);
    expect(selectedText(room)).toBe("Terraza");
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
  });

  // J25
  it("lists the missing title and saga number before what is missing from the edition, and marks the fields", async () => {
    const element = await mount();
    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Falta: título, nº en la saga, nombre de la edición, páginas, tipo de edición, ubicación de la copia."
    );
    const text = fullText(element);
    expect(text).toContain("Falta el nombre de la edición.");
    expect(text).toContain("Faltan las páginas.");
    expect(text).toContain("Falta el tipo de edición.");
    expect(text).toContain("Falta la ubicación de la copia.");
    expect(invalid(element, "Nombre de la edición *")).toBe(true);
    expect(invalid(element, "Casa *")).toBe(true);
    expect(invalid(element, "Habitación *")).toBe(false);

    await type(labelControl(element, "Páginas *"), "5");
    expect(invalid(element, "Páginas *")).toBe(false);
  });

  // J26
  it("puts the formats of pages and collection number in the order of the bar", async () => {
    const element = await mount();
    await fillEdition(element);
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Páginas *"), "0");
    await type(labelControl(element, "Nº en la colección"), "0");
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Las páginas deben ser un número entero mayor que 0. El nº en la colección debe ser un número entero mayor que 0."
    );

    // Saga number, pages, collection number and author, in that order.
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "-1");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Escribe un número (2) o un rango (1-3). Las páginas deben ser un número entero mayor que 0. El nº en la colección debe ser un número entero mayor que 0. Ana está en más de una fila de Autores."
    );
  });

  // J27
  it("does not check the edition fields when the checkbox is cleared", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await type(labelControl(element, "Páginas *"), "0");
    await click(labelControl(element, EDITION_CHECK));

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook.mock.calls[0][0].edition).toBeNull();
    expect(saveBook.mock.calls[0][0].shelfId).toBeNull();
  });

  // J28
  it("sends the edition with the clean ISBN, the languages in order and the shelf", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await fillEdition(element);
    await type(labelControl(element, "URL de portada"), "https://x.test/c.jpg");
    await type(labelControl(element, "ISBN"), " 978-84-376-0494-7 ");
    await click(groupItem(element, "Idiomas: disponibles", "Francés"));
    await click(groupItem(element, "Idiomas: disponibles", "Inglés"));
    await click(buttonByAriaLabel(element, "Pasar idiomas a seleccionados"));
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Nº en la colección"), "3");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook.mock.calls[0][0].edition).toEqual({
      Name: "Bolsillo",
      Cover_URL__c: "https://x.test/c.jpg",
      ISBN__c: "9788437604947",
      Pages__c: 320,
      Edition_Type__c: "Pocket",
      Languages__c: "Spanish;English;French",
      Collection__c: COLLECTION_A,
      Collection_Number__c: 3
    });
    expect(saveBook.mock.calls[0][0].shelfId).toBe(SHELF_1);
  });

  // J28
  it("sends no languages as null", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await fillEdition(element);
    await click(groupItem(element, "Idiomas: seleccionados", "Castellano"));
    await click(buttonByAriaLabel(element, "Quitar idiomas de seleccionados"));
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([]);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook.mock.calls[0][0].edition.Languages__c).toBeNull();
    expect(saveBook.mock.calls[0][0].edition.ISBN__c).toBeNull();
    expect(saveBook.mock.calls[0][0].edition.Collection__c).toBeNull();
    expect(saveBook.mock.calls[0][0].edition.Collection_Number__c).toBeNull();
  });

  // J29
  it("opens the book when the book, the authors, the edition and the copy were created", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await fillEdition(element);

    await click(buttonByText(element, "Guardar"));

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  });

  // J30
  it("shows the edition block in «Guardado a medias» after the author blocks", async () => {
    saveBook.mockResolvedValue(
      savedResult({
        authorFailures: [
          { authorId: AUTHOR_B, message: "Beto ya tiene otro libro." }
        ],
        editionErrors: ["Primer fallo.", "Segundo fallo."]
      })
    );
    const element = await mount();
    await type(labelControl(element, "Título *"), "la isla");
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_B);
    await fillEdition(element);

    await click(buttonByText(element, "Guardar"));

    expect(navigate).not.toHaveBeenCalled();
    const failedSection = sectionByHeading(element, "No se ha guardado");
    const blocks = Array.from(failedSection.querySelectorAll(".failure"));
    expect(blocks).toHaveLength(2);
    expect(normalize(blocks[0].textContent)).toContain("Autor: Beto");
    const edition = blocks[1];
    const lines = Array.from(edition.querySelectorAll("p")).map((p) =>
      normalize(p.textContent)
    );
    expect(lines).toEqual([
      "Edición y copia",
      "Primer fallo.",
      "Segundo fallo.",
      "No se ha creado ni la edición ni la copia. Lo que escribiste se conserva."
    ]);
    expect(edition.querySelector(".line_strong").textContent).toBe(
      "Edición y copia"
    );
  });

  // J30
  it("shows «Guardado a medias» when only the edition fails", async () => {
    saveBook.mockResolvedValue(savedResult({ editionErrors: ["Fallo."] }));
    const element = await mount();
    await type(labelControl(element, "Título *"), "la isla");
    await fillEdition(element);

    await click(buttonByText(element, "Guardar"));

    expect(navigate).not.toHaveBeenCalled();
    const failed = normalize(
      sectionByHeading(element, "No se ha guardado").textContent
    );
    expect(failed).toContain("Edición y copia");
    expect(failed).toContain("Fallo.");
    expect(failed).not.toContain("Autor:");
    expect(buttonTexts(element)).toEqual([
      "Corregir la edición",
      "Ir al libro"
    ]);
  });

  const FIX_EDITION = "Corregir la edición";
  const EDITION_ID = "a0B000000000001AAA";

  // Saves a book whose edition the org rejects and leaves «Guardado a medias» on screen,
  // with every edition value filled in.
  async function mountHalfSaved() {
    saveBook.mockResolvedValue(savedResult({ editionErrors: ["Fallo."] }));
    const element = await mount();
    await type(labelControl(element, "Título *"), "la isla");
    await fillEdition(element);
    await type(labelControl(element, "URL de portada"), "https://x.test/c.jpg");
    await type(labelControl(element, "ISBN"), "978-84-376-0494-7");
    await click(groupItem(element, "Idiomas: disponibles", "Inglés"));
    await click(buttonByAriaLabel(element, "Pasar idiomas a seleccionados"));
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Nº en la colección"), "3");
    await click(buttonByText(element, "Guardar"));
    return element;
  }

  async function mountCorrecting() {
    const element = await mountHalfSaved();
    await click(buttonByText(element, FIX_EDITION));
    return element;
  }

  // J31
  it("offers «Corregir la edición» only when the edition failed", async () => {
    const element = await mountHalfSaved();
    const block = Array.from(
      sectionByHeading(element, "No se ha guardado").querySelectorAll(
        ".failure"
      )
    ).find((b) => normalize(b.textContent).startsWith("Edición y copia"));
    expect(block).toBeDefined();
    const inBlock = Array.from(block.querySelectorAll("button")).map((b) =>
      normalize(b.textContent)
    );
    expect(inBlock).toEqual([FIX_EDITION]);

    document.body.removeChild(element);
    saveBook.mockResolvedValue(
      savedResult({
        authorFailures: [
          { authorId: AUTHOR_A, message: "Ana ya tiene ese libro." }
        ]
      })
    );
    const authorsOnly = await mountBookOnly();
    await type(labelControl(authorsOnly, "Título *"), "la isla");
    await choose(authorSelects(authorsOnly)[0], AUTHOR_A);
    await click(buttonByText(authorsOnly, "Guardar"));
    expect(sectionByHeading(authorsOnly, "No se ha guardado")).not.toBeNull();
    expect(buttonTexts(authorsOnly)).toEqual(["Ir al libro"]);
  });

  // J32
  it("shows only the edition card, with every value as it was, when correcting the edition", async () => {
    const element = await mountCorrecting();

    expect(normalize(element.shadowRoot.querySelector("h1").textContent)).toBe(
      "Edición de «La Isla»"
    );
    const text = normalize(element.shadowRoot.textContent);
    expect(text).toContain("Libro: La Isla (ya guardado)");
    const headings = Array.from(element.shadowRoot.querySelectorAll("h2")).map(
      (h) => normalize(h.textContent)
    );
    expect(headings).toEqual(["Edición y copia"]);
    expect(text).not.toContain(EDITION_CHECK);
    expect(labelControl(element, "Nombre de la edición *").value).toBe(
      "Bolsillo"
    );
    expect(labelControl(element, "URL de portada").value).toBe(
      "https://x.test/c.jpg"
    );
    expect(labelControl(element, "ISBN").value).toBe("978-84-376-0494-7");
    expect(labelControl(element, "Páginas *").value).toBe("320");
    expect(selectedText(labelControl(element, "Tipo de edición *"))).toBe(
      "Bolsillo"
    );
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
      "Castellano",
      "Inglés"
    ]);
    expect(selectedText(labelControl(element, "Colección"))).toBe("Austral");
    expect(labelControl(element, "Nº en la colección").value).toBe("3");
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería roja"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
    expect(buttonTexts(element)).toContain("Guardar");
    expect(buttonTexts(element)).toContain("Cancelar");
  });

  // J33
  it("checks the edition when correcting and does not save with fields missing", async () => {
    const element = await mountCorrecting();
    await type(labelControl(element, "Páginas *"), "");
    await choose(labelControl(element, "Casa *"), "");

    await click(buttonByText(element, "Guardar"));

    expect(saveEdition).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Falta: páginas, ubicación de la copia.");
    expect(invalid(element, "Páginas *")).toBe(true);
    expect(invalid(element, "Casa *")).toBe(true);
    expect(invalid(element, "Nombre de la edición *")).toBe(false);
  });

  // J34
  it("sends the edition, the saved book and the shelf, and opens the book when it is created", async () => {
    saveEdition.mockResolvedValue({ editionId: EDITION_ID, errors: [] });
    const element = await mountCorrecting();

    await click(buttonByText(element, "Guardar"));

    expect(saveEdition).toHaveBeenCalledTimes(1);
    expect(saveEdition).toHaveBeenCalledWith({
      edition: {
        Name: "Bolsillo",
        Cover_URL__c: "https://x.test/c.jpg",
        ISBN__c: "9788437604947",
        Pages__c: 320,
        Edition_Type__c: "Pocket",
        Languages__c: "Spanish;English",
        Collection__c: COLLECTION_A,
        Collection_Number__c: 3
      },
      bookId: BOOK_ID,
      shelfId: SHELF_1
    });
    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  });

  // J35
  it("shows the org messages in red and lets the edition be corrected and retried", async () => {
    saveEdition.mockResolvedValueOnce({
      editionId: null,
      errors: ["Fallo uno.", "Fallo dos."]
    });
    const element = await mountCorrecting();

    await click(buttonByText(element, "Guardar"));

    expect(navigate).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Fallo uno. Fallo dos.");
    expect(barElement(element).classList).toContain("bar-message_error");
    expect(buttonByText(element, "Guardar").disabled).toBe(false);

    saveEdition.mockResolvedValueOnce({ editionId: EDITION_ID, errors: [] });
    await type(labelControl(element, "Páginas *"), "400");
    await click(buttonByText(element, "Guardar"));

    expect(saveEdition).toHaveBeenCalledTimes(2);
    expect(saveEdition.mock.calls[1][0].edition.Pages__c).toBe(400);
    expect(navigate).toHaveBeenCalledTimes(1);
  });

  // J35
  it("says it could not save when the call to the org fails", async () => {
    saveEdition.mockRejectedValue(new Error("boom"));
    const element = await mountCorrecting();

    await click(buttonByText(element, "Guardar"));

    expect(barText(element)).toBe(SAVE_ERROR);
    expect(barElement(element).classList).toContain("bar-message_error");
    expect(navigate).not.toHaveBeenCalled();
    expect(buttonByText(element, "Guardar").disabled).toBe(false);
  });

  // J36
  it("blocks Guardar and Cancelar while the edition is saved and never saves it twice", async () => {
    const pending = deferred();
    saveEdition.mockReturnValue(pending.promise);
    const element = await mountCorrecting();

    await click(buttonByText(element, "Guardar"));

    const saving = buttonByText(element, "Guardando…");
    expect(saving.disabled).toBe(true);
    expect(buttonByText(element, "Cancelar").disabled).toBe(true);
    await click(saving);
    expect(saveEdition).toHaveBeenCalledTimes(1);

    pending.resolve({ editionId: EDITION_ID, errors: [] });
    await flushPromises();
    expect(navigate).toHaveBeenCalledTimes(1);
  });

  // J36
  it("opens the book on Cancelar without creating the edition", async () => {
    const element = await mountCorrecting();

    await click(buttonByText(element, "Cancelar"));

    expect(saveEdition).not.toHaveBeenCalled();
    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    });
  });

  // ---- Create on the fly (task 05) ----

  const NOTE = "Se crea ahora y se queda aunque canceles el libro.";

  function newButtons(element, kind) {
    return shadowRoots(element).flatMap((root) =>
      Array.from(root.querySelectorAll(`button[data-kind='${kind}']`))
    );
  }

  function allNewButtons(element) {
    return shadowRoots(element).flatMap((root) =>
      Array.from(root.querySelectorAll("button[data-kind]"))
    );
  }

  // The dialog is a child component: its elements live in its own shadow root. The
  // dialogs of the location are inside `c-copy-location`.
  function dialogOf(element) {
    const dialog = shadowRoots(element)
      .map((root) => root.querySelector("c-create-dialog"))
      .find((found) => found !== null);
    return dialog ? dialog.shadowRoot.querySelector("[role='dialog']") : null;
  }

  function dialogControl(element, text) {
    const label = Array.from(dialogOf(element).querySelectorAll("label")).find(
      (l) => normalize(l.textContent) === text
    );
    expect(label).toBeDefined();
    expect(label.control).not.toBeNull();
    return label.control;
  }

  function dialogButton(element, text) {
    const button = Array.from(
      dialogOf(element).querySelectorAll("button")
    ).find((b) => normalize(b.textContent) === text);
    expect(button).toBeDefined();
    return button;
  }

  function dialogLabels(element) {
    return Array.from(dialogOf(element).querySelectorAll("label")).map((l) =>
      normalize(l.textContent)
    );
  }

  function escape(element) {
    dialogOf(element).dispatchEvent(
      new KeyboardEvent("keydown", { key: "Escape", bubbles: true })
    );
    return flushPromises();
  }

  async function openDialog(element, kind, index = 0) {
    await click(newButtons(element, kind)[index]);
    expect(dialogOf(element)).not.toBeNull();
  }

  async function chooseLocation(element, levels) {
    const ids = {
      house: ["Casa *", HOUSE_1],
      room: ["Habitación *", ROOM_1],
      bookcase: ["Estantería *", BOOKCASE_1],
      shelf: ["Balda *", SHELF_1]
    };
    for (const level of levels) {
      // eslint-disable-next-line no-await-in-loop
      await choose(labelControl(element, ids[level][0]), ids[level][1]);
    }
  }

  // J37
  it("opens the dialog with its title and the note of the book for each of the eight «Nuevo», and «Cancelar» closes it", async () => {
    const element = await mount();
    const expected = [
      ["author", "Nuevo autor"],
      ["saga", "Nueva saga"],
      ["universe", "Nuevo universo"],
      ["collection", "Nueva colección"],
      ["house", "Nueva casa"],
      ["room", "Nueva habitación"],
      ["bookcase", "Nueva estantería"],
      ["shelf", "Nueva balda"]
    ];
    expect(dialogOf(element)).toBeNull();
    await chooseLocation(element, ["house", "room", "bookcase"]);

    for (const [kind, title] of expected) {
      // eslint-disable-next-line no-await-in-loop
      await openDialog(element, kind);
      const dialog = dialogOf(element);
      expect(normalize(dialog.querySelector("h2").textContent)).toBe(title);
      expect(normalize(dialog.textContent)).toContain(NOTE);
      // eslint-disable-next-line no-await-in-loop
      await click(dialogButton(element, "Cancelar"));
      expect(dialogOf(element)).toBeNull();
    }
    expect(createOption).not.toHaveBeenCalled();
  });

  // J39
  it("offers the universe only in the dialog of the saga and sends it as the parent", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Nueva Saga",
      error: null,
      options: [{ label: "Nueva Saga", value: NEW_ID, universeName: null }]
    });
    const element = await mount();

    await openDialog(element, "saga");
    expect(dialogLabels(element)).toEqual(["Nombre *", "Universo"]);
    expect(optionTexts(dialogControl(element, "Universo")).slice(1)).toEqual([
      "Universo Verne",
      "Universo Wells"
    ]);
    await type(dialogControl(element, "Nombre *"), "nueva saga");
    await click(dialogButton(element, "Crear"));
    expect(createOption).toHaveBeenLastCalledWith({
      objectApiName: "Saga__c",
      name: "nueva saga",
      parentId: null
    });

    await openDialog(element, "saga");
    await type(dialogControl(element, "Nombre *"), "otra");
    await choose(dialogControl(element, "Universo"), UNIVERSE_WELLS);
    await click(dialogButton(element, "Crear"));
    expect(createOption).toHaveBeenLastCalledWith({
      objectApiName: "Saga__c",
      name: "otra",
      parentId: UNIVERSE_WELLS
    });

    // With a saga chosen «Universo propio» is not shown, so its «Nuevo» is not either.
    await choose(labelControl(element, "Saga"), "");
    for (const kind of ["author", "universe", "collection", "house"]) {
      // eslint-disable-next-line no-await-in-loop
      await openDialog(element, kind);
      expect(dialogLabels(element)).toEqual(["Nombre *"]);
      // eslint-disable-next-line no-await-in-loop
      await click(dialogButton(element, "Cancelar"));
    }
  });

  // J40
  describe("when the org creates the record", () => {
    it("chooses the new author in the row it was opened from and not in the others", async () => {
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Carla",
        error: null,
        options: [...FORM_DATA.authors, { label: "Carla", value: NEW_ID }]
      });
      const element = await mount();
      await click(buttonByText(element, "Añadir autor"));
      await choose(authorSelects(element)[0], AUTHOR_A);

      await openDialog(element, "author", 1);
      await type(dialogControl(element, "Nombre *"), "carla");
      await click(dialogButton(element, "Crear"));

      expect(createOption).toHaveBeenCalledWith({
        objectApiName: "Author__c",
        name: "carla",
        parentId: null
      });
      expect(dialogOf(element)).toBeNull();
      const selects = authorSelects(element);
      expect(optionTexts(selects[1])).toEqual([
        "Elige un autor",
        "VV.AA.",
        "Ana",
        "Beto",
        "Carla"
      ]);
      expect(selectedText(selects[1])).toBe("Carla");
      expect(selectedText(selects[0])).toBe("Ana");
    });

    it("chooses the new saga and empties the own universe", async () => {
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Nueva Saga",
        error: null,
        options: [
          ...FORM_DATA.sagas,
          { label: "Nueva Saga", value: NEW_ID, universeName: null }
        ]
      });
      const element = await mount();
      await choose(labelControl(element, "Universo propio"), UNIVERSE_WELLS);

      await openDialog(element, "saga");
      await type(dialogControl(element, "Nombre *"), "nueva saga");
      await click(dialogButton(element, "Crear"));

      expect(dialogOf(element)).toBeNull();
      expect(selectedText(labelControl(element, "Saga"))).toBe("Nueva Saga");
      await choose(labelControl(element, "Saga"), "");
      expect(selectedText(labelControl(element, "Universo propio"))).toBe(
        "Sin universo"
      );
    });

    it("chooses the new universe as the own universe", async () => {
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Universo Nuevo",
        error: null,
        options: [
          ...FORM_DATA.universes,
          { label: "Universo Nuevo", value: NEW_ID }
        ]
      });
      const element = await mount();

      await openDialog(element, "universe");
      await type(dialogControl(element, "Nombre *"), "universo nuevo");
      await click(dialogButton(element, "Crear"));

      expect(dialogOf(element)).toBeNull();
      const select = labelControl(element, "Universo propio");
      expect(optionTexts(select)).toEqual([
        "Sin universo",
        "Universo Verne",
        "Universo Wells",
        "Universo Nuevo"
      ]);
      expect(selectedText(select)).toBe("Universo Nuevo");
    });
  });

  // J42
  it("closes with «Cancelar» or Escape and chooses nothing", async () => {
    const element = await mount();

    await openDialog(element, "collection");
    await type(dialogControl(element, "Nombre *"), "algo");
    await click(dialogButton(element, "Cancelar"));
    expect(dialogOf(element)).toBeNull();

    await openDialog(element, "collection");
    await escape(element);
    expect(dialogOf(element)).toBeNull();
    expect(createOption).not.toHaveBeenCalled();
    expect(selectedText(labelControl(element, "Colección"))).toBe(
      "Sin colección"
    );
  });

  // J44
  it("disables every «Nuevo» while the book is saved", async () => {
    const pending = deferred();
    saveBook.mockReturnValue(pending.promise);
    const element = await mount();
    await type(labelControl(element, "Título *"), "la isla");
    await fillEdition(element);
    expect(
      newButtons(element, "author")[0].disabled ||
        newButtons(element, "shelf")[0].disabled
    ).toBe(false);

    await click(buttonByText(element, "Guardar"));

    const all = allNewButtons(element);
    expect(all.map((b) => b.dataset.kind).sort()).toEqual(
      [
        "author",
        "saga",
        "universe",
        "collection",
        "house",
        "room",
        "bookcase",
        "shelf"
      ].sort()
    );
    expect(all.every((b) => b.disabled)).toBe(true);
    pending.resolve(savedResult());
    await flushPromises();
  });

  // J44
  it("disables every «Nuevo» while the edition is saved when correcting it", async () => {
    const element = await mountCorrecting();
    const pending = deferred();
    saveEdition.mockReturnValue(pending.promise);
    const before = allNewButtons(element);
    expect(before.map((b) => b.dataset.kind)).toEqual([
      "collection",
      "house",
      "room",
      "bookcase",
      "shelf"
    ]);
    expect(before.every((b) => !b.disabled)).toBe(true);

    await click(buttonByText(element, "Guardar"));

    const during = allNewButtons(element);
    expect(during).toHaveLength(5);
    expect(during.every((b) => b.disabled)).toBe(true);
    pending.resolve({ editionId: EDITION_ID, errors: [] });
    await flushPromises();
  });

  // J45
  it("creates the collection and the house when correcting the edition and chooses them", async () => {
    const element = await mountCorrecting();

    createOption.mockResolvedValueOnce({
      id: NEW_ID,
      name: "Nueva",
      error: null,
      options: [...FORM_DATA.collections, { label: "Nueva", value: NEW_ID }]
    });
    await openDialog(element, "collection");
    expect(normalize(dialogOf(element).querySelector("h2").textContent)).toBe(
      "Nueva colección"
    );
    await type(dialogControl(element, "Nombre *"), "nueva");
    await click(dialogButton(element, "Crear"));
    expect(dialogOf(element)).toBeNull();
    expect(selectedText(labelControl(element, "Colección"))).toBe("Nueva");

    createOption.mockResolvedValueOnce({
      id: NEW_ID,
      name: "Casa Oeste",
      error: null,
      options: [...FORM_DATA.houses, { label: "Casa Oeste", value: NEW_ID }]
    });
    await openDialog(element, "house");
    await type(dialogControl(element, "Nombre *"), "casa oeste");
    await click(dialogButton(element, "Crear"));
    expect(dialogOf(element)).toBeNull();
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Oeste");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe(
      "Elige una habitación"
    );
    expect(labelControl(element, "Balda *").disabled).toBe(true);
  });

  // ---- Fill in with the ISBN (task 06) ----

  const ISBN_LABEL = "Rellenar con el ISBN";
  const ISBN_FILLED =
    "Datos rellenados. Revísalos: no se guarda nada hasta que pulses «Guardar».";
  const ISBN_NOT_FOUND =
    "Ni Google Books ni Open Library conocen este ISBN. Rellena el libro a mano.";
  const ISBN_ERROR =
    "No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar el libro a mano.";

  function isbnResult(overrides) {
    return {
      status: "FOUND",
      title: "La Isla del Tesoro",
      subtitle: "Novela de aventuras",
      description: "Jim Hawkins encuentra el mapa de un tesoro.",
      pages: 320,
      coverUrl: "https://books.google.com/portada.jpg",
      isbn: "9788437604947",
      language: "English",
      authors: [],
      ...overrides
    };
  }

  // The ISBN card is a child component: its elements live in its own shadow root.
  function lookupRoot(element) {
    const lookup = element.shadowRoot.querySelector("c-isbn-lookup");
    return lookup ? lookup.shadowRoot : null;
  }

  function searchButton(element) {
    const root = lookupRoot(element);
    return root ? root.querySelector("button[data-id='isbn-search']") : null;
  }

  function googleBox(element) {
    const root = lookupRoot(element);
    return root ? root.querySelector("[data-id='google-message']") : null;
  }

  function googleText(element) {
    const box = googleBox(element);
    return box ? normalize(box.textContent) : "";
  }

  function proposals(element) {
    return Array.from(
      element.shadowRoot.querySelectorAll("[data-id='author-proposal']")
    ).map((p) => normalize(p.textContent));
  }

  function proposalOf(name) {
    return `Autor propuesto: «${name}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige otro.`;
  }

  async function search(element, isbn) {
    await type(labelControl(element, ISBN_LABEL), isbn);
    await click(searchButton(element));
  }

  // J48
  it("fills the screen with what Google brings and ticks the edition checkbox", async () => {
    searchIsbn.mockResolvedValue(isbnResult());
    const element = await mount();
    await type(labelControl(element, "Título *"), "otro título");
    await click(labelControl(element, EDITION_CHECK));
    expect(labelControl(element, EDITION_CHECK).checked).toBe(false);

    await search(element, "9788437604947");

    expect(labelControl(element, "Título *").value).toBe("La Isla del Tesoro");
    expect(labelControl(element, "Nombre de la edición *").value).toBe(
      "La Isla del Tesoro"
    );
    expect(labelControl(element, "Subtítulo").value).toBe(
      "Novela de aventuras"
    );
    expect(labelControl(element, "Sinopsis").value).toBe(
      "Jim Hawkins encuentra el mapa de un tesoro."
    );
    expect(labelControl(element, "Páginas *").value).toBe("320");
    expect(labelControl(element, "URL de portada").value).toBe(
      "https://books.google.com/portada.jpg"
    );
    expect(labelControl(element, "ISBN").value).toBe("9788437604947");
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual(["Inglés"]);
    expect(labelControl(element, EDITION_CHECK).checked).toBe(true);
    expect(googleText(element)).toBe(ISBN_FILLED);
    expect(googleBox(element).classList).toContain("google-message_info");
  });

  // The state a search leaves before its answer arrives.
  function expectInitial(element) {
    expect(labelControl(element, "Título *").value).toBe("");
    expect(labelControl(element, "Subtítulo").value).toBe("");
    expect(labelControl(element, "Sinopsis").value).toBe("");
    expect(selectedText(labelControl(element, "Estado de lectura"))).toBe(
      "Pendiente"
    );
    expect(labelControl(element, "Es cómic").checked).toBe(false);
    expect(summaryTags(element)).toEqual([]);
    expect(selectedText(labelControl(element, "Saga"))).toBe("Sin saga");
    expect(labelControl(element, "Nº en la saga").value).toBe("");
    expect(selectedText(labelControl(element, "Universo propio"))).toBe(
      "Sin universo"
    );
    expect(authorSelects(element)).toHaveLength(1);
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
    expect(roleSelects(element)[0].value).toBe("Author");
    expect(proposals(element)).toEqual([]);
    expect(labelControl(element, EDITION_CHECK).checked).toBe(true);
    expect(labelControl(element, "Nombre de la edición *").value).toBe("");
    expect(labelControl(element, "URL de portada").value).toBe("");
    expect(labelControl(element, "ISBN").value).toBe("");
    expect(labelControl(element, "Páginas *").value).toBe("");
    expect(selectedText(labelControl(element, "Tipo de edición *"))).toBe(
      "Elige un tipo"
    );
    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
      "Castellano"
    ]);
    expect(selectedText(labelControl(element, "Colección"))).toBe(
      "Sin colección"
    );
    expect(labelControl(element, "Nº en la colección").value).toBe("");
    expect(selectedText(labelControl(element, "Casa *"))).toBe(
      "Elige una casa"
    );
    expect(labelControl(element, "Habitación *").disabled).toBe(true);
    expect(barText(element)).toBe("");
    expect(dialogOf(element)).toBeNull();
    expect(tagDialog(element)).toBeNull();
  }

  // Changes by hand everything that can be changed, with two author rows.
  async function writeEverything(element) {
    await type(labelControl(element, "Título *"), "mi título");
    await type(labelControl(element, "Subtítulo"), "mi subtítulo");
    await type(labelControl(element, "Sinopsis"), "mi sinopsis");
    await choose(labelControl(element, "Estado de lectura"), "Read");
    await click(labelControl(element, "Es cómic"));
    await chooseTags(element, ["Aventuras"]);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "3");
    await choose(authorSelects(element)[0], AUTHOR_A);
    await choose(roleSelects(element)[0], "Illustrator");
    await click(buttonByText(element, "Añadir autor"));
    await choose(authorSelects(element)[1], AUTHOR_B);
    await fillEdition(element);
    await type(labelControl(element, "URL de portada"), "https://x.test/c.jpg");
    await type(labelControl(element, "ISBN"), "111");
    await click(groupItem(element, "Idiomas: disponibles", "Francés"));
    await click(buttonByAriaLabel(element, "Pasar idiomas a seleccionados"));
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Nº en la colección"), "4");
  }

  const NOTHING_BROUGHT = {
    title: null,
    subtitle: null,
    description: null,
    pages: null,
    coverUrl: null,
    isbn: null,
    language: null
  };

  // C3
  it("empties the whole form on «Buscar», before the answer arrives", async () => {
    searchIsbn.mockReturnValue(deferred().promise);
    const element = await mount();
    await writeEverything(element);
    await click(labelControl(element, EDITION_CHECK));
    await openTags(element);
    await openDialog(element, "saga");

    await search(element, "9788437604947");

    expectInitial(element);
  });

  // C3
  it("empties the own universe and closes a «Nueva» window of the edition on «Buscar»", async () => {
    searchIsbn.mockReturnValue(deferred().promise);
    const element = await mount();
    await choose(labelControl(element, "Universo propio"), UNIVERSE_WELLS);
    await openDialog(element, "house");

    await search(element, "9788437604947");

    expectInitial(element);
  });

  // J49, C4
  it("leaves only what the search brings, also after an earlier search", async () => {
    searchIsbn.mockResolvedValueOnce(
      isbnResult({
        authors: [{ googleName: "N. C. Wyeth", authorId: null }]
      })
    );
    const element = await mount();
    await search(element, "9788437604947");
    await writeEverything(element);

    searchIsbn.mockResolvedValueOnce(
      isbnResult({ ...NOTHING_BROUGHT, title: "Otro" })
    );
    await click(searchButton(element));

    expect(googleText(element)).toBe(ISBN_FILLED);
    expect(labelControl(element, "Título *").value).toBe("Otro");
    expect(labelControl(element, "Nombre de la edición *").value).toBe("Otro");
    // With the two brought fields emptied, the rest has to be the initial state.
    await type(labelControl(element, "Título *"), "");
    await type(labelControl(element, "Nombre de la edición *"), "");
    expectInitial(element);
  });

  // C4
  it("keeps what is written while the search is on its way, except what the answer brings", async () => {
    const pending = deferred();
    searchIsbn.mockReturnValue(pending.promise);
    const element = await mount();
    await type(labelControl(element, "Sinopsis"), "de antes");
    await search(element, "9788437604947");

    await type(labelControl(element, "Título *"), "mientras");
    await type(labelControl(element, "Subtítulo"), "mientras");
    pending.resolve(isbnResult({ ...NOTHING_BROUGHT, title: "Otro" }));
    await flushPromises();

    expect(labelControl(element, "Título *").value).toBe("Otro");
    expect(labelControl(element, "Subtítulo").value).toBe("mientras");
    expect(labelControl(element, "Sinopsis").value).toBe("");
  });

  // J50, C5
  it.each([
    [
      "Google does not know the ISBN",
      () => searchIsbn.mockResolvedValue(isbnResult({ status: "NOT_FOUND" })),
      ISBN_NOT_FOUND
    ],
    [
      "it answers with another status",
      () => searchIsbn.mockResolvedValue(isbnResult({ status: "KO" })),
      ISBN_ERROR
    ],
    [
      "the call fails",
      () => searchIsbn.mockRejectedValue(new Error("fallo")),
      ISBN_ERROR
    ]
  ])("leaves the form empty when %s", async (_, answer, message) => {
    answer();
    const element = await mount();
    await writeEverything(element);

    await search(element, "1");

    expectInitial(element);
    expect(googleText(element)).toBe(message);
    expect(labelControl(element, ISBN_LABEL).value).toBe("1");
    expect(searchButton(element).disabled).toBe(false);
  });

  // C6
  it("removes every error mark and the message of the bar on «Buscar»", async () => {
    searchIsbn.mockReturnValue(deferred().promise);
    const element = await mount();
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await click(buttonByText(element, "Añadir autor"));
    await choose(authorSelects(element)[0], AUTHOR_A);
    await choose(authorSelects(element)[1], AUTHOR_A);
    await click(buttonByText(element, "Guardar"));
    expect(invalid(element, "Título *")).toBe(true);
    expect(invalid(element, "Casa *")).toBe(true);

    await search(element, "9788437604947");

    [
      "Título *",
      "Nombre de la edición *",
      "Páginas *",
      "Tipo de edición *",
      "Casa *"
    ].forEach((label) => expect(invalid(element, label)).toBe(false));
    expect(
      authorSelects(element).map((s) => s.getAttribute("aria-invalid"))
    ).toEqual(["false"]);
    expect(fullText(element)).not.toContain("Falta");
    expect(fullText(element)).not.toContain("más de una fila");
    expect(barText(element)).toBe("");
  });

  // C7
  it.each(["", "   "])(
    "keeps what was written when «Buscar» has «%s» as ISBN",
    async (isbn) => {
      const element = await mount();
      await type(labelControl(element, "Título *"), "mi título");
      await type(labelControl(element, "Páginas *"), "5");

      await search(element, isbn);

      expect(googleText(element)).toBe("Escribe un ISBN para buscar.");
      expect(labelControl(element, "Título *").value).toBe("mi título");
      expect(labelControl(element, "Páginas *").value).toBe("5");
    }
  );

  // C8
  it("keeps the created author and house in their lists, not chosen, after a search", async () => {
    searchIsbn.mockReturnValue(deferred().promise);
    createOption
      .mockResolvedValueOnce({
        id: NEW_ID,
        name: "Carla",
        error: null,
        options: [...FORM_DATA.authors, { label: "Carla", value: NEW_ID }]
      })
      .mockResolvedValueOnce({
        id: NEW_ID,
        name: "Casa Oeste",
        error: null,
        options: [...FORM_DATA.houses, { label: "Casa Oeste", value: NEW_ID }]
      });
    const element = await mount();
    for (const [kind, name] of [
      ["author", "carla"],
      ["house", "casa oeste"]
    ]) {
      // eslint-disable-next-line no-await-in-loop
      await openDialog(element, kind);
      // eslint-disable-next-line no-await-in-loop
      await type(dialogControl(element, "Nombre *"), name);
      // eslint-disable-next-line no-await-in-loop
      await click(dialogButton(element, "Crear"));
    }

    await search(element, "9788437604947");

    expect(optionTexts(authorSelects(element)[0])).toContain("Carla");
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
    const house = labelControl(element, "Casa *");
    expect(optionTexts(house)).toContain("Casa Oeste");
    expect(selectedText(house)).toBe("Elige una casa");
    expect(getFormData).toHaveBeenCalledTimes(1);
  });

  // A1
  it.each([
    ["author", "Autor", "Elige un autor"],
    ["saga", "Saga", "Sin saga"],
    ["universe", "Universo propio", "Sin universo"]
  ])(
    "lists, without choosing it, the %s whose creation ends after a search closed its window",
    async (kind, label, noChoice) => {
      searchIsbn.mockReturnValue(deferred().promise);
      const creation = deferred();
      createOption.mockReturnValue(creation.promise);
      const element = await mount();
      const control = () => {
        return kind === "author"
          ? authorSelects(element)[0]
          : labelControl(element, label);
      };
      await openDialog(element, kind);
      await type(dialogControl(element, "Nombre *"), "nuevo");
      await click(dialogButton(element, "Crear"));

      await search(element, "9788437604947");
      creation.resolve({
        id: NEW_ID,
        name: "Nuevo",
        error: null,
        options: [{ label: "Nuevo", value: NEW_ID }]
      });
      await flushPromises();

      expect(optionTexts(control())).toContain("Nuevo");
      expect(selectedText(control())).toBe(noChoice);
      expect(dialogOf(element)).toBeNull();
    }
  );

  // A1
  it("keeps the window opened after the search when an earlier creation ends", async () => {
    searchIsbn.mockReturnValue(deferred().promise);
    const creation = deferred();
    createOption.mockReturnValue(creation.promise);
    const element = await mount();
    await openDialog(element, "author");
    await type(dialogControl(element, "Nombre *"), "carla");
    await click(dialogButton(element, "Crear"));
    await search(element, "9788437604947");
    await openDialog(element, "saga");

    creation.resolve({
      id: NEW_ID,
      name: "Carla",
      error: null,
      options: [...FORM_DATA.authors, { label: "Carla", value: NEW_ID }]
    });
    await flushPromises();

    expect(dialogOf(element)).not.toBeNull();
    expect(optionTexts(authorSelects(element)[0])).toContain("Carla");
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
    expect(selectedText(labelControl(element, "Saga"))).toBe("Sin saga");
  });

  // A5
  it("closes the window and chooses the author created while the screen was disconnected", async () => {
    const creation = deferred();
    createOption.mockReturnValue(creation.promise);
    const element = await mount();
    await openDialog(element, "author");
    await type(dialogControl(element, "Nombre *"), "carla");
    await click(dialogButton(element, "Crear"));
    element.remove();

    creation.resolve({
      id: NEW_ID,
      name: "Carla",
      error: null,
      options: [...FORM_DATA.authors, { label: "Carla", value: NEW_ID }]
    });
    await flushPromises();
    document.body.appendChild(element);
    await flushPromises();

    expect(dialogOf(element)).toBeNull();
    expect(selectedText(authorSelects(element)[0])).toBe("Carla");
  });

  // J51
  it("replaces the author rows with one per Google author and proposes the ones not found", async () => {
    const element = await mount();
    await choose(authorSelects(element)[0], AUTHOR_B);
    await choose(roleSelects(element)[0], "Illustrator");
    await click(buttonByText(element, "Añadir autor"));
    expect(authorSelects(element)).toHaveLength(2);

    searchIsbn.mockResolvedValue(
      isbnResult({
        authors: [
          { googleName: "Ana", authorId: AUTHOR_A },
          { googleName: "N. C. Wyeth", authorId: null }
        ]
      })
    );
    await search(element, "9788437604947");

    const selects = authorSelects(element);
    expect(selects).toHaveLength(2);
    expect(selectedText(selects[0])).toBe("Ana");
    expect(selectedText(selects[1])).toBe("Elige un autor");
    expect(roleSelects(element).map((s) => s.value)).toEqual([
      "Author",
      "Author"
    ]);
    expect(proposals(element)).toEqual([proposalOf("N. C. Wyeth")]);

    searchIsbn.mockResolvedValue(isbnResult({ authors: [] }));
    await click(searchButton(element));

    expect(authorSelects(element)).toHaveLength(1);
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
    expect(proposals(element)).toEqual([]);
  });

  // J52
  it("opens «Nuevo» with the proposed name and clears the proposal when an author is created or chosen", async () => {
    searchIsbn.mockResolvedValue(
      isbnResult({
        authors: [
          { googleName: "Ana", authorId: AUTHOR_A },
          { googleName: "N. C. Wyeth", authorId: null }
        ]
      })
    );
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "N. C. Wyeth",
      error: null,
      options: [...FORM_DATA.authors, { label: "N. C. Wyeth", value: NEW_ID }]
    });
    const element = await mount();
    await search(element, "9788437604947");

    await openDialog(element, "author", 0);
    expect(dialogControl(element, "Nombre *").value).toBe("");
    await click(dialogButton(element, "Cancelar"));

    await openDialog(element, "author", 1);
    expect(dialogControl(element, "Nombre *").value).toBe("N. C. Wyeth");
    await click(dialogButton(element, "Crear"));
    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Author__c",
      name: "N. C. Wyeth",
      parentId: null
    });
    expect(selectedText(authorSelects(element)[1])).toBe("N. C. Wyeth");
    expect(proposals(element)).toEqual([]);

    searchIsbn.mockResolvedValue(
      isbnResult({
        authors: [{ googleName: "Otro Autor", authorId: null }]
      })
    );
    await click(searchButton(element));
    expect(proposals(element)).toEqual([proposalOf("Otro Autor")]);
    await choose(authorSelects(element)[0], AUTHOR_B);
    expect(proposals(element)).toEqual([]);
  });

  // J53
  it("does not send to saveBook a row with a proposal and no author", async () => {
    searchIsbn.mockResolvedValue(
      isbnResult({
        authors: [
          { googleName: "Ana", authorId: AUTHOR_A },
          { googleName: "N. C. Wyeth", authorId: null }
        ]
      })
    );
    const element = await mount();
    await search(element, "9788437604947");
    await fillEdition(element, ["name", "pages"]);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).toHaveBeenCalledTimes(1);
    expect(saveBook.mock.calls[0][0].authors).toEqual([
      { Author__c: AUTHOR_A, Role__c: "Author" }
    ]);
  });

  // J54
  it("hides the card when correcting the edition and disables «Buscar» while the book is saved", async () => {
    const corrected = await mountCorrecting();
    expect(searchButton(corrected)).toBeNull();
    expect(labelTexts(corrected)).not.toContain(ISBN_LABEL);
    document.body.removeChild(corrected);

    const pending = deferred();
    saveBook.mockReturnValue(pending.promise);
    const element = await mount();
    await type(labelControl(element, "Título *"), "la isla");
    await fillEdition(element);
    expect(searchButton(element).disabled).toBe(false);

    await click(buttonByText(element, "Guardar"));

    expect(searchButton(element).disabled).toBe(true);
    pending.resolve(savedResult());
    await flushPromises();
  });

  // ---- Clean forms (ticket 37) ----

  describe("clean forms", () => {
    const HOME = {
      type: "standard__navItemPage",
      attributes: { apiName: "Library_Home" }
    };
    const BOOK_PAGE = {
      type: "standard__recordPage",
      attributes: {
        recordId: BOOK_ID,
        objectApiName: "Book__c",
        actionName: "view"
      }
    };

    function page(componentName) {
      return { type: "standard__component", attributes: { componentName } };
    }

    async function emitPage(componentName) {
      CurrentPageReference.emit(page(componentName));
      await flushPromises();
    }

    async function reconnect(element) {
      document.body.removeChild(element);
      document.body.appendChild(element);
      await flushPromises();
    }

    // Writes in every field, those of the child components included.
    async function fillAll(element) {
      searchIsbn.mockResolvedValue({ status: "NOT_FOUND" });
      await search(element, "123");
      await type(labelControl(element, "Título *"), "La isla");
      await type(labelControl(element, "Subtítulo"), "Sub");
      await type(labelControl(element, "Sinopsis"), "Syn");
      await choose(labelControl(element, "Estado de lectura"), "Read");
      await click(labelControl(element, "Es cómic"));
      await chooseTags(element, ["Fantasía"]);
      await choose(labelControl(element, "Saga"), SAGA_NEMO);
      await type(labelControl(element, "Nº en la saga *"), "3");
      await choose(authorSelects(element)[0], AUTHOR_A);
      await click(buttonByText(element, "Añadir autor"));
      await fillEdition(element);
      await type(labelControl(element, "ISBN"), "978-84");
    }

    function expectFilled(element) {
      expect(labelControl(element, "Título *").value).toBe("La isla");
      expect(labelControl(element, ISBN_LABEL).value).toBe("123");
      expect(googleText(element)).toBe(ISBN_NOT_FOUND);
      expect(summaryTags(element)).toEqual(["Fantasía"]);
      expect(authorSelects(element)).toHaveLength(2);
      expect(labelControl(element, "Páginas *").value).toBe("320");
      expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
    }

    function expectClean(element) {
      expect(
        normalize(element.shadowRoot.querySelector("h1").textContent)
      ).toBe("Nuevo libro");
      expect(labelControl(element, ISBN_LABEL).value).toBe("");
      expect(googleBox(element)).toBeNull();
      expect(labelControl(element, "Título *").value).toBe("");
      expect(invalid(element, "Título *")).toBe(false);
      expect(labelControl(element, "Subtítulo").value).toBe("");
      expect(labelControl(element, "Sinopsis").value).toBe("");
      expect(labelControl(element, "Estado de lectura").value).toBe("Pending");
      expect(labelControl(element, "Es cómic").checked).toBe(false);
      expect(summaryTags(element)).toEqual([]);
      expect(selectedText(labelControl(element, "Saga"))).toBe("Sin saga");
      expect(authorSelects(element)).toHaveLength(1);
      expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
      expect(labelControl(element, EDITION_CHECK).checked).toBe(true);
      expect(labelControl(element, "Nombre de la edición *").value).toBe("");
      expect(labelControl(element, "Páginas *").value).toBe("");
      expect(labelControl(element, "ISBN").value).toBe("");
      expect(selectedText(labelControl(element, "Casa *"))).toBe(
        "Elige una casa"
      );
      expect(barText(element)).toBe("");
      expect(buttonByText(element, "Guardar").disabled).toBe(false);
      expect(buttonByText(element, "Cancelar").disabled).toBe(false);
    }

    // C1
    it("opens the book and leaves the form clean when everything was saved", async () => {
      const element = await mount();
      await fillAll(element);

      await click(buttonByText(element, "Guardar"));

      expect(navigate).toHaveBeenCalledWith(BOOK_PAGE);
      expectClean(element);
    });

    // C2
    it("goes home and leaves the form clean on «Cancelar»", async () => {
      const element = await mount();
      await fillAll(element);

      await click(buttonByText(element, "Cancelar"));

      expect(navigate).toHaveBeenCalledWith(HOME);
      expectClean(element);
    });

    // C2
    it("tries to load again on «Cancelar» after the load failed", async () => {
      getFormData.mockRejectedValueOnce(new Error("fallo"));
      const element = await mount();

      await click(buttonByText(element, "Cancelar"));

      expect(navigate).toHaveBeenCalledWith(HOME);
      expect(alertTexts(element)).toEqual([]);
      expectClean(element);
    });

    // C3
    it("leaves a clean form without the warning after «Ir al libro»", async () => {
      const element = await mountHalfSaved();

      await click(buttonByText(element, "Ir al libro"));

      expect(navigate).toHaveBeenCalledWith(BOOK_PAGE);
      expectClean(element);
    });

    // C4
    it("leaves a clean form after the corrected edition is saved", async () => {
      saveEdition.mockResolvedValue({ editionId: EDITION_ID, errors: [] });
      const element = await mountCorrecting();

      await click(buttonByText(element, "Guardar"));

      expect(navigate).toHaveBeenCalledWith(BOOK_PAGE);
      expectClean(element);
    });

    // C4
    it("leaves a clean form after «Cancelar» while correcting the edition", async () => {
      const element = await mountCorrecting();

      await click(buttonByText(element, "Cancelar"));

      expect(navigate).toHaveBeenCalledWith(BOOK_PAGE);
      expectClean(element);
    });

    // C5
    it("keeps everything when it is reconnected without creating or cancelling", async () => {
      const element = await mount();
      await fillAll(element);

      await reconnect(element);

      expectFilled(element);
      expect(getFormData).toHaveBeenCalledTimes(1);
    });

    it.each([
      ["it is reconnected", reconnect],
      ["the page reference arrives", () => emitPage("c__newBook")]
    ])("loads again after a failed load when %s", async (_, comeBack) => {
      getFormData.mockRejectedValueOnce(new Error("fallo"));
      const element = await mount();

      await comeBack(element);

      expect(getFormData).toHaveBeenCalledTimes(2);
      expect(alertTexts(element)).toEqual([]);
      expectClean(element);
    });

    it("does not bring the tag dialog back when the edition is corrected", async () => {
      saveBook.mockResolvedValue(savedResult({ editionErrors: ["Fallo."] }));
      const element = await mount();
      await type(labelControl(element, "Título *"), "La isla");
      await fillEdition(element);
      // The keyboard reaches «Guardar» behind the open dialog.
      await openTags(element);
      await click(buttonByText(element, "Guardar"));

      await click(buttonByText(element, FIX_EDITION));

      expect(tagDialog(element)).toBeNull();
    });

    // C6
    it("loads the lists again on clearing and once per return, by reconnection first", async () => {
      const element = await mount();
      await click(buttonByText(element, "Cancelar"));
      expect(getFormData).toHaveBeenCalledTimes(2);

      getFormData.mockResolvedValue({
        ...FORM_DATA,
        authors: [...FORM_DATA.authors, { label: "Carla", value: NEW_ID }]
      });
      await reconnect(element);
      await emitPage("c__newBook");

      expect(getFormData).toHaveBeenCalledTimes(3);
      expect(optionTexts(authorSelects(element)[0])).toContain("Carla");
    });

    // C6
    it("loads once per return when the page reference arrives, with or without reconnection", async () => {
      const element = await mount();
      await click(buttonByText(element, "Cancelar"));

      await emitPage("c__newEdition");
      expect(getFormData).toHaveBeenCalledTimes(2);

      await emitPage("c__newBook");
      expect(getFormData).toHaveBeenCalledTimes(3);

      await reconnect(element);
      await emitPage("c__newBook");
      expect(getFormData).toHaveBeenCalledTimes(3);

      await click(buttonByText(element, "Cancelar"));
      await emitPage("c__newBook");
      expect(getFormData).toHaveBeenCalledTimes(5);
    });

    // C6
    it("does not load again when returning to a form left half written", async () => {
      const element = await mount();
      await type(labelControl(element, "Título *"), "La isla");

      await emitPage("c__newBook");
      await reconnect(element);

      expect(getFormData).toHaveBeenCalledTimes(1);
      expect(labelControl(element, "Título *").value).toBe("La isla");
    });

    // C7
    it("loads again when it was disconnected before the answer", async () => {
      const pending = deferred();
      getFormData.mockReturnValueOnce(pending.promise);
      const element = await mount();
      document.body.removeChild(element);
      pending.resolve(FORM_DATA);
      await flushPromises();

      document.body.appendChild(element);
      await flushPromises();

      expect(getFormData).toHaveBeenCalledTimes(2);
      expectClean(element);
    });
  });

  // ---- Tags: summary and dialog (tickets 42 and 40) ----

  describe("tags", () => {
    // Eight tags, already in the alphabetical order getFormData returns them in.
    const EIGHT_TAGS = [
      { label: "Aventuras", value: "Adventure" },
      { label: "Ciencia ficción", value: "SciFi" },
      { label: "Clásico", value: "Classic" },
      { label: "Fantasía", value: "Fantasy" },
      { label: "Histórica", value: "Historical" },
      { label: "Novela", value: "Novel" },
      { label: "Terror", value: "Horror" },
      { label: "Western", value: "Western" }
    ];
    const LABELS = EIGHT_TAGS.map((t) => t.label);

    async function mountEightTags() {
      getFormData.mockResolvedValue({ ...FORM_DATA, tags: EIGHT_TAGS });
      return mount();
    }

    // E1
    it("shows an empty summary and its button instead of the dual list", async () => {
      const element = await mount();

      expect(summaryTitle(element)).toBe("Etiquetas (0)");
      expect(summaryTags(element)).toEqual([]);
      expect(summaryMore(element)).toBeNull();
      expect(buttonByText(element, CHOOSE_TAGS).disabled).toBe(false);
      expect(element.shadowRoot.querySelectorAll("c-dual-list")).toHaveLength(
        0
      );
      expect(tagDialog(element)).toBeNull();
    });

    // E2
    it("shows all of six chosen tags", async () => {
      const element = await mountEightTags();

      await chooseTags(element, LABELS.slice(0, 6));

      expect(summaryTitle(element)).toBe("Etiquetas (6)");
      expect(summaryTags(element)).toEqual(LABELS.slice(0, 6));
      expect(summaryMore(element)).toBeNull();
    });

    // E2
    it("shows the first six of eight by alphabetical order and how many are left", async () => {
      const element = await mountEightTags();

      // Chosen in two goes, the last ones first.
      await chooseTags(element, ["Western", "Terror"]);
      await chooseTags(element, LABELS.slice(0, 6));

      expect(summaryTitle(element)).toBe("Etiquetas (8)");
      expect(summaryTags(element)).toEqual(LABELS.slice(0, 6));
      const more = summaryMore(element);
      expect(more).not.toBeNull();
      expect(normalize(more.textContent)).toBe("(2 más)");
      expect(more.closest("button, a")).toBeNull();
      expect(more.querySelector("button, a")).toBeNull();
    });

    // E3
    it("opens the dialog with the chosen tags and shows the new selection after «Aceptar»", async () => {
      const element = await mount();
      await chooseTags(element, ["Fantasía"]);

      await openTags(element);
      expect(tagDialogTexts(element, SELECTED)).toEqual(["Fantasía"]);
      await moveInDialog(
        element,
        ["Clásico"],
        "Pasar a seleccionadas",
        AVAILABLE
      );
      await closeTags(element, "Aceptar");

      expect(tagDialog(element)).toBeNull();
      expect(summaryTags(element)).toEqual(["Clásico", "Fantasía"]);
    });

    // E4
    it("leaves the summary as it was after «Cancelar»", async () => {
      const element = await mount();
      await chooseTags(element, ["Fantasía"]);

      await openTags(element);
      await moveInDialog(
        element,
        ["Fantasía"],
        "Quitar de seleccionadas",
        SELECTED
      );
      await moveInDialog(
        element,
        ["Clásico"],
        "Pasar a seleccionadas",
        AVAILABLE
      );
      await closeTags(element, "Cancelar");

      expect(tagDialog(element)).toBeNull();
      expect(summaryTitle(element)).toBe("Etiquetas (1)");
      expect(summaryTags(element)).toEqual(["Fantasía"]);
    });

    // E5
    it.each(["Aceptar", "Cancelar"])(
      "gives the focus back to «Elegir etiquetas» after «%s»",
      async (text) => {
        const element = await mount();
        await openTags(element);

        await closeTags(element, text);

        expect(element.shadowRoot.activeElement).toBe(
          buttonByText(element, CHOOSE_TAGS)
        );
      }
    );

    // E6
    it("disables «Elegir etiquetas» while the book is saved", async () => {
      const pending = deferred();
      saveBook.mockReturnValue(pending.promise);
      const element = await mountBookOnly();
      await type(labelControl(element, "Título *"), "La isla");

      await click(buttonByText(element, "Guardar"));

      expect(buttonByText(element, CHOOSE_TAGS).disabled).toBe(true);
      pending.resolve(savedResult());
      await flushPromises();
    });

    // E7
    it("saves the tags chosen in the dialog in alphabetical order", async () => {
      const element = await mountEightTags();
      await click(labelControl(element, EDITION_CHECK));
      await type(labelControl(element, "Título *"), "La isla");
      await chooseTags(element, ["Western"]);
      await chooseTags(element, ["Aventuras"]);

      await click(buttonByText(element, "Guardar"));

      expect(saveBook.mock.calls[0][0].book.Tags__c).toBe("Adventure;Western");
    });
  });
});
