import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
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
  return { NavigationMixin, navigate: navigateMock };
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
    { label: "Español", value: "Spanish" },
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

// Each helper asserts that the native element exists, so a missing one fails on an assertion.
function labelControl(element, text) {
  const label = Array.from(element.shadowRoot.querySelectorAll("label")).find(
    (l) => normalize(l.textContent) === text
  );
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

function groupButtons(element, groupLabel) {
  const group = element.shadowRoot.querySelector(
    `[role='group'][aria-label='${groupLabel}']`
  );
  expect(group).not.toBeNull();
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

function pressedCount(element) {
  return element.shadowRoot.querySelectorAll("[aria-pressed='true']").length;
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

async function moveTags(element, labels, arrowLabel, fromGroup) {
  await labels.reduce(
    (chain, label) =>
      chain.then(() => click(groupItem(element, fromGroup, label))),
    Promise.resolve()
  );
  await click(buttonByAriaLabel(element, arrowLabel));
}

function buttonByAriaLabel(element, label) {
  const button = element.shadowRoot.querySelector(
    `button[aria-label='${label}']`
  );
  expect(button).not.toBeNull();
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

    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico",
      "Fantasía"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual([]);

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

  // J4
  it("moves tags between the two lists in the order of the metadata", async () => {
    const element = await mount();

    // Two marked values go to «Seleccionadas», in the order of the metadata.
    await click(groupItem(element, AVAILABLE, "Fantasía"));
    await click(groupItem(element, AVAILABLE, "Ciencia ficción"));
    expect(pressedCount(element)).toBe(2);
    await click(buttonByAriaLabel(element, "Pasar a seleccionadas"));
    expect(groupTexts(element, AVAILABLE)).toEqual(["Aventuras", "Clásico"]);
    expect(groupTexts(element, SELECTED)).toEqual([
      "Ciencia ficción",
      "Fantasía"
    ]);
    expect(pressedCount(element)).toBe(0);

    // Pressing a value twice unmarks it.
    await click(groupItem(element, AVAILABLE, "Clásico"));
    expect(
      groupItem(element, AVAILABLE, "Clásico").getAttribute("aria-pressed")
    ).toBe("true");
    await click(groupItem(element, AVAILABLE, "Clásico"));
    expect(
      groupItem(element, AVAILABLE, "Clásico").getAttribute("aria-pressed")
    ).toBe("false");

    // ◀ gives the value back at its original position.
    await click(groupItem(element, SELECTED, "Ciencia ficción"));
    await click(buttonByAriaLabel(element, "Quitar de seleccionadas"));
    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);

    // ▶ with nothing marked in «Disponibles» does nothing, even if «Seleccionadas» has marks.
    await click(groupItem(element, SELECTED, "Fantasía"));
    await click(buttonByAriaLabel(element, "Pasar a seleccionadas"));
    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);
    expect(
      groupItem(element, SELECTED, "Fantasía").getAttribute("aria-pressed")
    ).toBe("true");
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
    await moveTags(
      element,
      ["Fantasía", "Aventuras"],
      "Pasar a seleccionadas",
      AVAILABLE
    );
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
  it("does not save a negative number in the saga", async () => {
    const element = await mountBookOnly();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    const number = labelControl(element, "Nº en la saga *");
    await type(number, "-1");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "El número en la saga no puede ser negativo."
    );
    expect(number.getAttribute("aria-invalid")).toBe("true");
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "El número en la saga no puede ser negativo."
    );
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
  it("puts the negative sentence after «Falta» and before the repeated authors", async () => {
    const element = await mountBookOnly();
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "-1");

    await click(buttonByText(element, "Guardar"));

    expect(barText(element)).toBe(
      "Falta: título. El número en la saga no puede ser negativo. Ana está en más de una fila de Autores."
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

  // J14
  it("shows the initial values again when it is mounted again", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await choose(authorSelects(element)[0], AUTHOR_A);
    await click(buttonByText(element, "Añadir autor"));
    await click(groupItem(element, AVAILABLE, "Fantasía"));
    await click(buttonByAriaLabel(element, "Pasar a seleccionadas"));

    document.body.removeChild(element);
    document.body.appendChild(element);
    await flushPromises();

    expect(getFormData).toHaveBeenCalledTimes(2);
    expect(labelControl(element, "Título *").value).toBe("");
    expect(authorSelects(element)).toHaveLength(1);
    expect(selectedText(authorSelects(element)[0])).toBe("Elige un autor");
    expect(groupTexts(element, SELECTED)).toEqual([]);
    expect(labelControl(element, "Estado de lectura").value).toBe("Pending");
  });

  // J20
  it("shows the edition card with its initial values", async () => {
    const element = await mount();

    expect(labelControl(element, EDITION_CHECK).checked).toBe(true);
    expect(labelControl(element, "Nombre de la edición *").value).toBe("");
    expect(labelControl(element, "URL de portada").value).toBe("");
    expect(labelControl(element, "ISBN").value).toBe("");
    expect(labelControl(element, "Páginas *").value).toBe("");

    const editionType = labelControl(element, "Tipo de edición *");
    expect(optionTexts(editionType)).toEqual([
      "Elige un tipo",
      "Bolsillo",
      "Tapa dura"
    ]);
    expect(selectedText(editionType)).toBe("Elige un tipo");

    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual(["Español"]);
    expect(groupTexts(element, "Idiomas: disponibles")).toEqual([
      "Inglés",
      "Francés"
    ]);

    const collection = labelControl(element, "Colección");
    expect(optionTexts(collection)).toEqual([
      "Sin colección",
      "Austral",
      "Biblioteca Básica"
    ]);
    expect(selectedText(collection)).toBe("Sin colección");
    expect(labelControl(element, "Nº en la colección").disabled).toBe(true);

    const house = labelControl(element, "Casa *");
    expect(house.disabled).toBe(false);
    expect(optionTexts(house)).toEqual([
      "Elige una casa",
      "Casa Norte",
      "Casa Sur"
    ]);
    const room = labelControl(element, "Habitación *");
    const bookcase = labelControl(element, "Estantería *");
    const shelf = labelControl(element, "Balda *");
    [room, bookcase, shelf].forEach((select) =>
      expect(select.disabled).toBe(true)
    );
    expect(selectedText(room)).toBe("Elige antes la casa");
    expect(selectedText(bookcase)).toBe("Elige antes la habitación");
    expect(selectedText(shelf)).toBe("Elige antes la estantería");
  });

  // J21
  it("hides the edition fields without emptying them when the checkbox is cleared", async () => {
    const element = await mount();
    await fillEdition(element);
    await type(labelControl(element, "ISBN"), "978-84");
    await click(groupItem(element, "Idiomas: disponibles", "Inglés"));
    await click(buttonByAriaLabel(element, "Pasar idiomas a seleccionados"));

    await click(labelControl(element, EDITION_CHECK));

    const labels = Array.from(element.shadowRoot.querySelectorAll("label")).map(
      (l) => normalize(l.textContent)
    );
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
      "Español",
      "Inglés"
    ]);
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería roja"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
  });

  // J22
  it("previews the cover and falls back to «Sin portada» when there is no image", async () => {
    const element = await mount();

    expect(element.shadowRoot.querySelector("img")).toBeNull();
    expect(normalize(element.shadowRoot.textContent)).toContain("Sin portada");

    await type(labelControl(element, "URL de portada"), "https://x.test/c.jpg");

    const image = element.shadowRoot.querySelector("img");
    expect(image).not.toBeNull();
    expect(image.getAttribute("src")).toBe("https://x.test/c.jpg");
    expect(normalize(element.shadowRoot.textContent)).not.toContain(
      "Sin portada"
    );

    image.dispatchEvent(new CustomEvent("error"));
    await flushPromises();

    expect(element.shadowRoot.querySelector("img")).toBeNull();
    expect(normalize(element.shadowRoot.textContent)).toContain("Sin portada");
  });

  // J23
  it("filters the location by cascade, empties the levels below and never chooses alone", async () => {
    const element = await mount();
    const house = labelControl(element, "Casa *");
    const room = labelControl(element, "Habitación *");
    const bookcase = labelControl(element, "Estantería *");
    const shelf = labelControl(element, "Balda *");

    await choose(house, HOUSE_1);

    expect(room.disabled).toBe(false);
    expect(optionTexts(room)).toEqual([
      "Elige una habitación",
      "Salón",
      "Despacho"
    ]);
    expect(selectedText(room)).toBe("Elige una habitación");
    expect(bookcase.disabled).toBe(true);

    // One single option is not chosen automatically either.
    await choose(house, HOUSE_2);
    expect(optionTexts(room)).toEqual(["Elige una habitación", "Estudio"]);
    expect(selectedText(room)).toBe("Elige una habitación");

    await choose(house, HOUSE_1);
    await choose(room, ROOM_1);
    expect(optionTexts(bookcase)).toEqual([
      "Elige una estantería",
      "Estantería roja",
      "Estantería azul"
    ]);
    await choose(bookcase, BOOKCASE_1);
    expect(optionTexts(shelf)).toEqual([
      "Elige una balda",
      "Balda alta",
      "Balda baja"
    ]);
    await choose(shelf, SHELF_1);

    await choose(house, HOUSE_2);
    expect(selectedText(room)).toBe("Elige una habitación");
    expect(selectedText(bookcase)).toBe("Elige antes la habitación");
    expect(bookcase.disabled).toBe(true);
    expect(selectedText(shelf)).toBe("Elige antes la estantería");
    expect(shelf.disabled).toBe(true);

    await choose(house, HOUSE_1);
    await choose(room, ROOM_1);
    await choose(bookcase, BOOKCASE_1);
    await choose(house, "");
    expect(selectedText(house)).toBe("Elige una casa");
    expect(room.disabled).toBe(true);
    expect(bookcase.disabled).toBe(true);
    expect(shelf.disabled).toBe(true);
    expect(selectedText(room)).toBe("Elige antes la casa");
  });

  // J24
  it("enables the collection number with a collection and empties it without one", async () => {
    const element = await mount();

    await choose(labelControl(element, "Colección"), COLLECTION_A);

    const number = labelControl(element, "Nº en la colección");
    expect(number.disabled).toBe(false);
    const labels = Array.from(element.shadowRoot.querySelectorAll("label")).map(
      (l) => normalize(l.textContent)
    );
    expect(labels).toContain("Nº en la colección");
    expect(labels).not.toContain("Nº en la colección *");

    await type(number, "4");
    await choose(labelControl(element, "Colección"), "");

    expect(number.value).toBe("");
    expect(number.disabled).toBe(true);
  });

  // J25
  it("lists what is missing from the edition, marks each field and the first unchosen location level", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Falta: nombre de la edición, páginas, tipo de edición, ubicación de la copia."
    );
    const text = normalize(element.shadowRoot.textContent);
    expect(text).toContain("Falta el nombre de la edición.");
    expect(text).toContain("Faltan las páginas.");
    expect(text).toContain("Falta el tipo de edición.");
    expect(text).toContain("Falta la ubicación de la copia.");
    const marked = (label) =>
      labelControl(element, label).getAttribute("aria-invalid") === "true";
    expect(marked("Nombre de la edición *")).toBe(true);
    expect(marked("Páginas *")).toBe(true);
    expect(marked("Tipo de edición *")).toBe(true);
    expect(marked("Casa *")).toBe(true);
    expect(marked("Habitación *")).toBe(false);

    await choose(labelControl(element, "Casa *"), HOUSE_1);
    expect(marked("Casa *")).toBe(false);
    await choose(labelControl(element, "Habitación *"), ROOM_1);
    await type(labelControl(element, "Nombre de la edición *"), "   ");
    await click(buttonByText(element, "Guardar"));

    expect(marked("Casa *")).toBe(false);
    expect(marked("Estantería *")).toBe(true);
    expect(marked("Balda *")).toBe(false);
    expect(barText(element)).toBe(
      "Falta: nombre de la edición, páginas, tipo de edición, ubicación de la copia."
    );

    await type(labelControl(element, "Páginas *"), "5");
    expect(marked("Páginas *")).toBe(false);
    await choose(labelControl(element, "Tipo de edición *"), "Pocket");
    expect(marked("Tipo de edición *")).toBe(false);
    expect(saveBook).not.toHaveBeenCalled();
  });

  // J26
  it("rejects pages and collection number that are not a whole number above 0, in the order of the bar", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");
    await fillEdition(element);
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Páginas *"), "0");
    await type(labelControl(element, "Nº en la colección"), "0");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "Las páginas deben ser un número entero mayor que 0. El nº en la colección debe ser un número entero mayor que 0."
    );
    const text = normalize(element.shadowRoot.textContent);
    expect(text).toContain(
      "Las páginas deben ser un número entero mayor que 0."
    );

    await type(labelControl(element, "Páginas *"), "2.5");
    await click(buttonByText(element, "Guardar"));
    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toContain(
      "Las páginas deben ser un número entero mayor que 0."
    );

    // Saga number, pages, collection number and author, in that order.
    await click(buttonByText(element, "Añadir autor"));
    const selects = authorSelects(element);
    await choose(selects[0], AUTHOR_A);
    await choose(selects[1], AUTHOR_A);
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "-1");
    await type(labelControl(element, "Páginas *"), "0");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe(
      "El número en la saga no puede ser negativo. Las páginas deben ser un número entero mayor que 0. El nº en la colección debe ser un número entero mayor que 0. Ana está en más de una fila de Autores."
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
    await click(groupItem(element, "Idiomas: seleccionados", "Español"));
    await click(buttonByAriaLabel(element, "Quitar idiomas de seleccionados"));

    await click(buttonByText(element, "Guardar"));

    expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([]);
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

  function invalid(element, label) {
    return labelControl(element, label).getAttribute("aria-invalid") === "true";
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
      "Español",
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

  const NEW_ID = "a0Z000000000001AAA";
  const CREATE_ERROR = "No se ha podido crear. Inténtalo de nuevo.";
  const NOTE = "Se crea ahora y se queda aunque canceles el libro.";

  function newButtons(element, kind) {
    return Array.from(
      element.shadowRoot.querySelectorAll(`button[data-kind='${kind}']`)
    );
  }

  function dialogOf(element) {
    return element.shadowRoot.querySelector("[role='dialog']");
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
  it("opens a dialog with its title, an empty name, the note and two buttons for each of the eight «Nuevo»", async () => {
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
    expect(newButtons(element, "room")[0].disabled).toBe(true);
    expect(newButtons(element, "bookcase")[0].disabled).toBe(true);
    expect(newButtons(element, "shelf")[0].disabled).toBe(true);
    await chooseLocation(element, ["house"]);
    expect(newButtons(element, "room")[0].disabled).toBe(false);
    expect(newButtons(element, "bookcase")[0].disabled).toBe(true);
    await chooseLocation(element, ["room"]);
    expect(newButtons(element, "bookcase")[0].disabled).toBe(false);
    expect(newButtons(element, "shelf")[0].disabled).toBe(true);
    await chooseLocation(element, ["bookcase"]);
    expect(newButtons(element, "shelf")[0].disabled).toBe(false);

    for (const [kind, title] of expected) {
      // eslint-disable-next-line no-await-in-loop
      await openDialog(element, kind);
      const dialog = dialogOf(element);
      expect(normalize(dialog.querySelector("h2").textContent)).toBe(title);
      expect(dialog.getAttribute("aria-modal")).toBe("true");
      expect(labelControl(element, "Nombre *").value).toBe("");
      expect(normalize(dialog.textContent)).toContain(NOTE);
      expect(
        Array.from(dialog.querySelectorAll("button")).map((b) =>
          normalize(b.textContent)
        )
      ).toEqual(["Cancelar", "Crear"]);
      // eslint-disable-next-line no-await-in-loop
      await click(dialogButton(element, "Cancelar"));
      expect(dialogOf(element)).toBeNull();
    }
    expect(createOption).not.toHaveBeenCalled();
  });

  // J38
  it("shows the path of what is chosen above in the dialogs of room, bookcase and shelf, and creates inside the level above", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Balda nueva",
      error: null,
      options: [{ label: "Balda nueva", value: NEW_ID, parentId: BOOKCASE_1 }]
    });
    const element = await mount();
    await chooseLocation(element, ["house", "room", "bookcase"]);

    await openDialog(element, "room");
    expect(normalize(dialogOf(element).textContent)).toContain(
      "En: Casa Norte"
    );
    expect(normalize(dialogOf(element).textContent)).not.toContain("Salón");
    await click(dialogButton(element, "Cancelar"));
    await openDialog(element, "bookcase");
    expect(normalize(dialogOf(element).textContent)).toContain(
      "En: Casa Norte › Salón"
    );
    await click(dialogButton(element, "Cancelar"));

    await openDialog(element, "shelf");
    expect(normalize(dialogOf(element).textContent)).toContain(
      "En: Casa Norte › Salón › Estantería roja"
    );
    await type(labelControl(element, "Nombre *"), "balda nueva");
    await click(dialogButton(element, "Crear"));
    expect(createOption).toHaveBeenCalledTimes(1);
    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Shelf__c",
      name: "balda nueva",
      parentId: BOOKCASE_1
    });

    for (const kind of ["author", "saga", "universe", "collection", "house"]) {
      // eslint-disable-next-line no-await-in-loop
      await openDialog(element, kind);
      expect(normalize(dialogOf(element).textContent)).not.toContain("En: ");
      // eslint-disable-next-line no-await-in-loop
      await click(dialogButton(element, "Cancelar"));
    }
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
    const universe = labelControl(element, "Universo");
    expect(optionTexts(universe)).toEqual([
      "Sin universo",
      "Universo Verne",
      "Universo Wells"
    ]);
    expect(universe.value).toBe("");
    await type(labelControl(element, "Nombre *"), "nueva saga");
    await click(dialogButton(element, "Crear"));
    expect(createOption).toHaveBeenLastCalledWith({
      objectApiName: "Saga__c",
      name: "nueva saga",
      parentId: null
    });

    await openDialog(element, "saga");
    await type(labelControl(element, "Nombre *"), "otra");
    await choose(labelControl(element, "Universo"), UNIVERSE_WELLS);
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
      await type(labelControl(element, "Nombre *"), "carla");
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
      await type(labelControl(element, "Nombre *"), "nueva saga");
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
      await type(labelControl(element, "Nombre *"), "universo nuevo");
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

    it("chooses the new house, empties the lower levels and enables the next one", async () => {
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Casa Oeste",
        error: null,
        options: [...FORM_DATA.houses, { label: "Casa Oeste", value: NEW_ID }]
      });
      const element = await mount();
      await chooseLocation(element, ["house", "room", "bookcase", "shelf"]);

      await openDialog(element, "house");
      await type(labelControl(element, "Nombre *"), "casa oeste");
      await click(dialogButton(element, "Crear"));

      expect(dialogOf(element)).toBeNull();
      expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Oeste");
      const room = labelControl(element, "Habitación *");
      expect(room.disabled).toBe(false);
      expect(selectedText(room)).toBe("Elige una habitación");
      const bookcase = labelControl(element, "Estantería *");
      expect(bookcase.disabled).toBe(true);
      expect(bookcase.value).toBe("");
      const shelf = labelControl(element, "Balda *");
      expect(shelf.disabled).toBe(true);
      expect(shelf.value).toBe("");
    });

    it("replaces only the rooms of that house and chooses the new one", async () => {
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
      await chooseLocation(element, ["house"]);

      await openDialog(element, "room");
      await type(labelControl(element, "Nombre *"), "terraza");
      await click(dialogButton(element, "Crear"));

      expect(createOption).toHaveBeenCalledWith({
        objectApiName: "Room__c",
        name: "terraza",
        parentId: HOUSE_1
      });
      const room = labelControl(element, "Habitación *");
      expect(optionTexts(room)).toEqual([
        "Elige una habitación",
        "Salón",
        "Despacho",
        "Terraza"
      ]);
      expect(selectedText(room)).toBe("Terraza");
      expect(labelControl(element, "Estantería *").disabled).toBe(false);
      await choose(labelControl(element, "Casa *"), HOUSE_2);
      expect(optionTexts(labelControl(element, "Habitación *"))).toEqual([
        "Elige una habitación",
        "Estudio"
      ]);
    });

    it("clears the error mark of the field when the new value is chosen", async () => {
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Casa Oeste",
        error: null,
        options: [...FORM_DATA.houses, { label: "Casa Oeste", value: NEW_ID }]
      });
      const element = await mount();
      await type(labelControl(element, "Título *"), "la isla");
      await type(labelControl(element, "Nombre de la edición *"), "Bolsillo");
      await type(labelControl(element, "Páginas *"), "320");
      await choose(labelControl(element, "Tipo de edición *"), "Pocket");
      await click(buttonByText(element, "Guardar"));
      expect(invalid(element, "Casa *")).toBe(true);

      await openDialog(element, "house");
      await type(labelControl(element, "Nombre *"), "casa oeste");
      await click(dialogButton(element, "Crear"));

      expect(invalid(element, "Casa *")).toBe(false);
    });
  });

  // J41
  it("keeps the dialog open and shows the org message in the name, or a generic one when the call fails", async () => {
    createOption.mockResolvedValueOnce({
      id: null,
      name: null,
      error: "Ya existe una saga con ese nombre.",
      options: null
    });
    const element = await mount();
    await openDialog(element, "saga");
    await type(labelControl(element, "Nombre *"), "nemo");

    await click(dialogButton(element, "Crear"));

    expect(dialogOf(element)).not.toBeNull();
    expect(normalize(dialogOf(element).textContent)).toContain(
      "Ya existe una saga con ese nombre."
    );
    expect(labelControl(element, "Nombre *").value).toBe("nemo");
    expect(labelControl(element, "Nombre *").getAttribute("aria-invalid")).toBe(
      "true"
    );
    expect(dialogButton(element, "Crear").disabled).toBe(false);
    expect(optionTexts(labelControl(element, "Saga"))).toEqual([
      "Sin saga",
      "Capitán Nemo",
      "Sherlock Holmes"
    ]);

    createOption.mockRejectedValueOnce(new Error("boom"));
    await click(dialogButton(element, "Crear"));

    expect(dialogOf(element)).not.toBeNull();
    const text = normalize(dialogOf(element).textContent);
    expect(text).toContain(CREATE_ERROR);
    expect(text).not.toContain("Ya existe una saga");
    expect(dialogButton(element, "Crear").disabled).toBe(false);
  });

  // J42
  it("closes with «Cancelar» or Escape without calling the org", async () => {
    const element = await mount();

    await openDialog(element, "collection");
    await type(labelControl(element, "Nombre *"), "algo");
    await click(dialogButton(element, "Cancelar"));
    expect(dialogOf(element)).toBeNull();

    await openDialog(element, "collection");
    expect(labelControl(element, "Nombre *").value).toBe("");
    await escape(element);
    expect(dialogOf(element)).toBeNull();
    expect(createOption).not.toHaveBeenCalled();
    expect(selectedText(labelControl(element, "Colección"))).toBe(
      "Sin colección"
    );
  });

  // J43
  it("blocks the dialog while it creates and never creates twice", async () => {
    const pending = deferred();
    createOption.mockReturnValue(pending.promise);
    const element = await mount();
    await openDialog(element, "collection");
    await type(labelControl(element, "Nombre *"), "nueva");

    await click(dialogButton(element, "Crear"));

    expect(dialogButton(element, "Crear").disabled).toBe(true);
    expect(dialogButton(element, "Cancelar").disabled).toBe(true);
    await click(dialogButton(element, "Crear"));
    await escape(element);
    expect(createOption).toHaveBeenCalledTimes(1);
    expect(dialogOf(element)).not.toBeNull();

    pending.resolve({
      id: NEW_ID,
      name: "Nueva",
      error: null,
      options: [...FORM_DATA.collections, { label: "Nueva", value: NEW_ID }]
    });
    await flushPromises();
    expect(dialogOf(element)).toBeNull();
    expect(selectedText(labelControl(element, "Colección"))).toBe("Nueva");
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

    const all = Array.from(
      element.shadowRoot.querySelectorAll("button[data-kind]")
    );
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
    const before = Array.from(
      element.shadowRoot.querySelectorAll("button[data-kind]")
    );
    expect(before.map((b) => b.dataset.kind)).toEqual([
      "collection",
      "house",
      "room",
      "bookcase",
      "shelf"
    ]);
    expect(before.every((b) => !b.disabled)).toBe(true);

    await click(buttonByText(element, "Guardar"));

    const during = Array.from(
      element.shadowRoot.querySelectorAll("button[data-kind]")
    );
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
    await type(labelControl(element, "Nombre *"), "nueva");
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
    await type(labelControl(element, "Nombre *"), "casa oeste");
    await click(dialogButton(element, "Crear"));
    expect(dialogOf(element)).toBeNull();
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Oeste");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe(
      "Elige una habitación"
    );
    expect(labelControl(element, "Balda *").disabled).toBe(true);
  });

  // ---- Fill in with the ISBN (task 06) ----

  const ISBN_LABEL = "Rellenar con el ISBN (Google Books)";
  const ISBN_EMPTY = "Escribe un ISBN para buscar.";
  const ISBN_FILLED =
    "Datos rellenados. Revísalos: no se guarda nada hasta que pulses «Guardar».";
  const ISBN_NOT_FOUND =
    "Google Books no conoce este ISBN. Rellena el libro a mano.";
  const ISBN_ERROR =
    "Google Books no responde. Puedes intentarlo otra vez o rellenar el libro a mano.";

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

  function searchButton(element) {
    return element.shadowRoot.querySelector("button[data-id='isbn-search']");
  }

  function googleBox(element) {
    return element.shadowRoot.querySelector("[data-id='google-message']");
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
    return `Google propone «${name}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige otro.`;
  }

  async function search(element, isbn) {
    await type(labelControl(element, ISBN_LABEL), isbn);
    await click(searchButton(element));
  }

  // J46
  it("shows the card with an empty field and «Buscar», and does not search an empty field", async () => {
    const element = await mount();

    expect(labelControl(element, ISBN_LABEL).value).toBe("");
    expect(normalize(searchButton(element).textContent)).toBe("Buscar");
    expect(googleBox(element)).toBeNull();

    await click(searchButton(element));
    expect(searchIsbn).not.toHaveBeenCalled();
    expect(googleText(element)).toBe(ISBN_EMPTY);
    expect(googleBox(element).classList).toContain("google-message_warning");

    await search(element, "   ");
    expect(searchIsbn).not.toHaveBeenCalled();
    expect(googleText(element)).toBe(ISBN_EMPTY);
  });

  // J47
  it("searches with what was typed from «Buscar» and from Intro, and waits with «Buscando…»", async () => {
    const pending = deferred();
    searchIsbn.mockReturnValue(pending.promise);
    const element = await mount();

    await search(element, "978-84 376");

    expect(searchIsbn).toHaveBeenCalledTimes(1);
    expect(searchIsbn).toHaveBeenCalledWith({ isbn: "978-84 376" });
    expect(normalize(searchButton(element).textContent)).toBe("Buscando…");
    expect(searchButton(element).disabled).toBe(true);
    pending.resolve(isbnResult({ status: "NOT_FOUND" }));
    await flushPromises();
    expect(normalize(searchButton(element).textContent)).toBe("Buscar");
    expect(searchButton(element).disabled).toBe(false);

    searchIsbn.mockResolvedValue(isbnResult({ status: "NOT_FOUND" }));
    labelControl(element, ISBN_LABEL).dispatchEvent(
      new KeyboardEvent("keydown", { key: "Enter", bubbles: true })
    );
    await flushPromises();
    expect(searchIsbn).toHaveBeenCalledTimes(2);
    expect(searchIsbn).toHaveBeenLastCalledWith({ isbn: "978-84 376" });
  });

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

  // J49
  it("leaves as they were the fields Google does not bring and never touches the others", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "mi título");
    await type(labelControl(element, "Subtítulo"), "mi subtítulo");
    await type(labelControl(element, "Sinopsis"), "mi sinopsis");
    await fillEdition(element);
    await type(labelControl(element, "URL de portada"), "https://x.test/c.jpg");
    await type(labelControl(element, "ISBN"), "111");
    await choose(labelControl(element, "Estado de lectura"), "Read");
    await click(labelControl(element, "Es cómic"));
    await click(groupItem(element, AVAILABLE, "Aventuras"));
    await click(buttonByAriaLabel(element, "Pasar a seleccionadas"));
    await choose(labelControl(element, "Saga"), SAGA_NEMO);
    await type(labelControl(element, "Nº en la saga *"), "3");
    await choose(labelControl(element, "Colección"), COLLECTION_A);
    await type(labelControl(element, "Nº en la colección"), "4");

    searchIsbn.mockResolvedValue(
      isbnResult({
        title: null,
        subtitle: null,
        description: null,
        pages: null,
        coverUrl: null,
        isbn: null,
        language: null
      })
    );
    await search(element, "9788437604947");

    const same = () => {
      expect(labelControl(element, "Título *").value).toBe("mi título");
      expect(labelControl(element, "Nombre de la edición *").value).toBe(
        "Bolsillo"
      );
      expect(labelControl(element, "Subtítulo").value).toBe("mi subtítulo");
      expect(labelControl(element, "Sinopsis").value).toBe("mi sinopsis");
      expect(labelControl(element, "Páginas *").value).toBe("320");
      expect(labelControl(element, "URL de portada").value).toBe(
        "https://x.test/c.jpg"
      );
      expect(labelControl(element, "ISBN").value).toBe("111");
      expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
        "Español"
      ]);
    };
    same();
    expect(googleText(element)).toBe(ISBN_FILLED);

    // With data and a language of its own, what is never touched still stays.
    searchIsbn.mockResolvedValue(isbnResult());
    await search(element, "9788437604947");

    expect(labelControl(element, "Título *").value).toBe("La Isla del Tesoro");
    expect(selectedText(labelControl(element, "Estado de lectura"))).toBe(
      "Leído"
    );
    expect(labelControl(element, "Es cómic").checked).toBe(true);
    expect(groupTexts(element, SELECTED)).toEqual(["Aventuras"]);
    expect(selectedText(labelControl(element, "Saga"))).toBe("Capitán Nemo");
    expect(labelControl(element, "Nº en la saga *").value).toBe("3");
    expect(selectedText(labelControl(element, "Tipo de edición *"))).toBe(
      "Bolsillo"
    );
    expect(selectedText(labelControl(element, "Colección"))).toBe("Austral");
    expect(labelControl(element, "Nº en la colección").value).toBe("4");
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería roja"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
  });

  // J50
  it("changes nothing and says why when Google does not know the ISBN or does not answer", async () => {
    const element = await mount();
    await type(labelControl(element, "Título *"), "mi título");

    searchIsbn.mockResolvedValueOnce(isbnResult({ status: "NOT_FOUND" }));
    await search(element, "1");
    expect(googleText(element)).toBe(ISBN_NOT_FOUND);
    expect(googleBox(element).classList).toContain("google-message_warning");
    expect(labelControl(element, "Título *").value).toBe("mi título");

    searchIsbn.mockResolvedValueOnce(isbnResult({ status: "KO" }));
    await click(searchButton(element));
    expect(googleText(element)).toBe(ISBN_ERROR);
    expect(googleBox(element).classList).toContain("google-message_warning");
    expect(labelControl(element, "Título *").value).toBe("mi título");

    searchIsbn.mockResolvedValueOnce(isbnResult());
    await click(searchButton(element));
    expect(googleText(element)).toBe(ISBN_FILLED);

    searchIsbn.mockRejectedValueOnce(new Error("fallo"));
    await click(searchButton(element));
    expect(googleText(element)).toBe(ISBN_ERROR);
    expect(
      element.shadowRoot.querySelectorAll("[data-id='google-message']")
    ).toHaveLength(1);
    expect(labelControl(element, "Título *").value).toBe("La Isla del Tesoro");
    expect(searchButton(element).disabled).toBe(false);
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

    expect(authorSelects(element)).toHaveLength(2);
    expect(selectedText(authorSelects(element)[0])).toBe("Ana");
    expect(proposals(element)).toEqual([proposalOf("N. C. Wyeth")]);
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
    expect(labelControl(element, "Nombre *").value).toBe("");
    await click(dialogButton(element, "Cancelar"));

    await openDialog(element, "author", 1);
    expect(labelControl(element, "Nombre *").value).toBe("N. C. Wyeth");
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
    expect(
      Array.from(corrected.shadowRoot.querySelectorAll("label")).map((l) =>
        normalize(l.textContent)
      )
    ).not.toContain(ISBN_LABEL);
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
});
