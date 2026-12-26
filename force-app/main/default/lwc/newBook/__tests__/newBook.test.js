import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
import NewBook from "c/newBook";
import getFormData from "@salesforce/apex/NewBookController.getFormData";
import saveBook from "@salesforce/apex/NewBookController.saveBook";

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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
    await type(labelControl(element, "Título *"), "La isla");

    await click(buttonByText(element, "Guardar"));

    expect(saveBook.mock.calls[0][0].book.Tags__c).toBeNull();
  });

  // J9
  it("locks the buttons while saving and unlocks them when the book is not created", async () => {
    const pending = deferred();
    saveBook.mockReturnValue(pending.promise);
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
    await choose(labelControl(element, "Saga"), SAGA_NEMO);

    await click(buttonByText(element, "Guardar"));

    expect(saveBook).not.toHaveBeenCalled();
    expect(barText(element)).toBe("Falta: título, nº en la saga.");
  });

  // J18
  it("puts the negative sentence after «Falta» and before the repeated authors", async () => {
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
    const element = await mount();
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
});
