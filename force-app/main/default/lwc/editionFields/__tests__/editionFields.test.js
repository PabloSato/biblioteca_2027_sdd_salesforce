import { createElement } from "lwc";
import EditionFields from "c/editionFields";
import createOption from "@salesforce/apex/NewBookController.createOption";

jest.mock(
  "@salesforce/apex/NewBookController.createOption",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const NEW_ID = "a0Z000000000001AAA";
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

const NOTE = "Se crea ahora y se queda aunque canceles el libro.";
const PAGES_FORMAT = "Las páginas deben ser un número entero mayor que 0.";
const COLLECTION_FORMAT =
  "El nº en la colección debe ser un número entero mayor que 0.";

const EDITION_TYPES = [
  { label: "Bolsillo", value: "Pocket" },
  { label: "Tapa dura", value: "Hardcover" }
];
const LANGUAGES = [
  { label: "Castellano", value: "Spanish" },
  { label: "Inglés", value: "English" },
  { label: "Francés", value: "French" }
];
const COLLECTIONS = [
  { label: "Austral", value: COLLECTION_A },
  { label: "Biblioteca Básica", value: COLLECTION_B }
];
const HOUSES = [
  { label: "Casa Norte", value: HOUSE_1 },
  { label: "Casa Sur", value: HOUSE_2 }
];
const ROOMS = [
  { label: "Salón", value: ROOM_1, parentId: HOUSE_1 },
  { label: "Despacho", value: ROOM_2, parentId: HOUSE_1 },
  { label: "Estudio", value: ROOM_3, parentId: HOUSE_2 }
];
const BOOKCASES = [
  { label: "Estantería roja", value: BOOKCASE_1, parentId: ROOM_1 },
  { label: "Estantería azul", value: BOOKCASE_2, parentId: ROOM_1 },
  { label: "Estantería verde", value: BOOKCASE_3, parentId: ROOM_3 }
];
const SHELVES = [
  { label: "Balda alta", value: SHELF_1, parentId: BOOKCASE_1 },
  { label: "Balda baja", value: SHELF_2, parentId: BOOKCASE_1 },
  { label: "Balda única", value: SHELF_3, parentId: BOOKCASE_3 }
];

const EMPTY_LOCATION = { houseId: "", roomId: "", bookcaseId: "", shelfId: "" };
const FULL_LOCATION = {
  houseId: HOUSE_1,
  roomId: ROOM_1,
  bookcaseId: BOOKCASE_1,
  shelfId: SHELF_1
};

// The value «Nuevo libro» starts with.
const INITIAL = {
  name: "",
  coverUrl: "",
  isbn: "",
  pages: "",
  editionType: "",
  languages: ["Spanish"],
  collectionId: "",
  collectionNumber: "",
  location: EMPTY_LOCATION
};

const COMPLETE = {
  name: "Bolsillo",
  coverUrl: "https://x.test/c.jpg",
  isbn: "978-84-376-0494-7",
  pages: "320",
  editionType: "Pocket",
  languages: ["Spanish", "English"],
  collectionId: COLLECTION_A,
  collectionNumber: "3",
  location: FULL_LOCATION
};

// Lets every pending promise callback run.
async function flushPromises() {
  await Array.from({ length: 10 }).reduce(
    (chain) => chain.then(() => {}),
    Promise.resolve()
  );
}

function normalize(text) {
  return text.replace(/\s+/g, " ").trim();
}

// Mounts the component the way its owner does: lists, value and note set before it is
// connected, and listening to its two events.
async function mount(props = {}) {
  const element = createElement("c-edition-fields", { is: EditionFields });
  Object.assign(
    element,
    {
      editionTypes: EDITION_TYPES,
      languages: LANGUAGES,
      collections: COLLECTIONS,
      houses: HOUSES,
      rooms: ROOMS,
      bookcases: BOOKCASES,
      shelves: SHELVES,
      value: INITIAL,
      dialogNote: NOTE
    },
    props
  );
  const changed = jest.fn();
  const optionsChanged = jest.fn();
  element.addEventListener("change", changed);
  element.addEventListener("optionschange", optionsChanged);
  document.body.appendChild(element);
  await flushPromises();
  return { element, changed, optionsChanged };
}

// The location and the dual list are child components: their elements live in their own
// shadow roots.
function roots(element) {
  const result = [element.shadowRoot];
  const location = element.shadowRoot.querySelector("c-copy-location");
  if (location) {
    result.push(location.shadowRoot);
  }
  return result;
}

// Each helper asserts that the native element exists, so a missing one fails on an assertion.
function labelControl(element, text) {
  const label = roots(element)
    .flatMap((root) => Array.from(root.querySelectorAll("label")))
    .find((l) => normalize(l.textContent) === text);
  expect(label).toBeDefined();
  expect(label.control).not.toBeNull();
  return label.control;
}

function labelTexts(element) {
  return roots(element)
    .flatMap((root) => Array.from(root.querySelectorAll("label")))
    .map((l) => normalize(l.textContent));
}

function fullText(element) {
  return roots(element)
    .map((root) => normalize(root.textContent))
    .join(" ");
}

function optionTexts(select) {
  return Array.from(select.options).map((o) => normalize(o.textContent));
}

function selectedText(select) {
  return normalize(select.options[select.selectedIndex].textContent);
}

function isMarked(element, label) {
  return labelControl(element, label).getAttribute("aria-invalid") === "true";
}

function groupTexts(element, groupLabel) {
  const list = element.shadowRoot.querySelector("c-dual-list");
  const group = list.shadowRoot.querySelector(
    `[role='group'][aria-label='${groupLabel}']`
  );
  expect(group).not.toBeNull();
  return Array.from(group.querySelectorAll("button")).map((b) =>
    normalize(b.textContent)
  );
}

function newButton(element, ariaLabel) {
  const button = roots(element)
    .map((root) => root.querySelector(`button[aria-label='${ariaLabel}']`))
    .find((found) => found !== null);
  expect(button).toBeDefined();
  return button;
}

// The dialogs are child components: the one of the collection is in this component, the
// ones of the location are inside `c-copy-location`.
function dialogOf(element) {
  const dialog = roots(element)
    .map((root) => root.querySelector("c-create-dialog"))
    .find((found) => found !== null);
  return dialog ? dialog.shadowRoot.querySelector("[role='dialog']") : null;
}

function dialogControl(element, text) {
  const label = Array.from(dialogOf(element).querySelectorAll("label")).find(
    (l) => normalize(l.textContent) === text
  );
  expect(label).toBeDefined();
  return label.control;
}

function dialogButton(element, text) {
  const button = Array.from(dialogOf(element).querySelectorAll("button")).find(
    (b) => normalize(b.textContent) === text
  );
  expect(button).toBeDefined();
  return button;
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

describe("c-edition-fields", () => {
  beforeEach(() => {
    createOption.mockReset();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // E1
  describe("what it shows", () => {
    it("shows the initial value of «Nuevo libro» with the received lists", async () => {
      const { element } = await mount();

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

      expect(groupTexts(element, "Idiomas: seleccionados")).toEqual([
        "Castellano"
      ]);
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
      const number = labelControl(element, "Nº en la colección");
      expect(number.disabled).toBe(true);
      expect(number.value).toBe("");

      expect(element.shadowRoot.querySelector("img")).toBeNull();
      expect(fullText(element)).toContain("Sin portada");
      expect(selectedText(labelControl(element, "Casa *"))).toBe(
        "Elige una casa"
      );
    });

    it("shows every field of a complete value", async () => {
      const { element } = await mount({ value: COMPLETE });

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
      expect(groupTexts(element, "Idiomas: disponibles")).toEqual(["Francés"]);
      expect(selectedText(labelControl(element, "Colección"))).toBe("Austral");
      const number = labelControl(element, "Nº en la colección");
      expect(number.value).toBe("3");
      expect(number.disabled).toBe(false);
      expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
      expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
      expect(selectedText(labelControl(element, "Estantería *"))).toBe(
        "Estantería roja"
      );
      expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");
    });
  });

  // E2
  describe("cover and collection", () => {
    it("previews the cover and falls back to «Sin portada» when the image fails", async () => {
      const { element } = await mount();
      expect(element.shadowRoot.querySelector("img")).toBeNull();
      expect(fullText(element)).toContain("Sin portada");

      await type(
        labelControl(element, "URL de portada"),
        "https://x.test/c.jpg"
      );

      const image = element.shadowRoot.querySelector("img");
      expect(image).not.toBeNull();
      expect(image.getAttribute("src")).toBe("https://x.test/c.jpg");
      expect(fullText(element)).not.toContain("Sin portada");

      image.dispatchEvent(new CustomEvent("error"));
      await flushPromises();

      expect(element.shadowRoot.querySelector("img")).toBeNull();
      expect(fullText(element)).toContain("Sin portada");
    });

    it("enables the collection number with a collection and empties it without one", async () => {
      const { element, changed } = await mount();

      await choose(labelControl(element, "Colección"), COLLECTION_A);

      const number = labelControl(element, "Nº en la colección");
      expect(number.disabled).toBe(false);
      expect(labelTexts(element)).toContain("Nº en la colección");
      expect(labelTexts(element)).not.toContain("Nº en la colección *");

      await type(number, "4");
      changed.mockClear();
      await choose(labelControl(element, "Colección"), "");

      expect(changed).toHaveBeenCalledTimes(1);
      const value = changed.mock.calls[0][0].detail.value;
      expect(value.collectionId).toBe("");
      expect(value.collectionNumber).toBe("");
      expect(labelControl(element, "Nº en la colección").value).toBe("");
      expect(labelControl(element, "Nº en la colección").disabled).toBe(true);
    });
  });

  // E3
  describe("validate()", () => {
    it("lists what is missing, in order, marks each field and shows its message", async () => {
      const { element } = await mount();

      const result = element.validate();
      await flushPromises();

      expect(result).toEqual({
        missing: [
          "nombre de la edición",
          "páginas",
          "tipo de edición",
          "ubicación de la copia"
        ],
        formats: []
      });
      expect(isMarked(element, "Nombre de la edición *")).toBe(true);
      expect(isMarked(element, "Páginas *")).toBe(true);
      expect(isMarked(element, "Tipo de edición *")).toBe(true);
      expect(isMarked(element, "Casa *")).toBe(true);
      expect(isMarked(element, "Habitación *")).toBe(false);
      const text = fullText(element);
      expect(text).toContain("Falta el nombre de la edición.");
      expect(text).toContain("Faltan las páginas.");
      expect(text).toContain("Falta el tipo de edición.");
      expect(text).toContain("Falta la ubicación de la copia.");
    });

    it("counts a name of only spaces as missing", async () => {
      const { element } = await mount({ value: { ...COMPLETE, name: "   " } });

      expect(element.validate().missing).toEqual(["nombre de la edición"]);
    });

    it("rejects pages and collection number that are not a whole number above 0, in order", async () => {
      const { element } = await mount({
        value: { ...COMPLETE, pages: "0", collectionNumber: "2.5" }
      });

      const result = element.validate();
      await flushPromises();

      expect(result).toEqual({
        missing: [],
        formats: [PAGES_FORMAT, COLLECTION_FORMAT]
      });
      expect(isMarked(element, "Páginas *")).toBe(true);
      expect(isMarked(element, "Nº en la colección")).toBe(true);
      const text = fullText(element);
      expect(text).toContain(PAGES_FORMAT);
      expect(text).toContain(COLLECTION_FORMAT);
      expect(text).not.toContain("Faltan las páginas.");
    });

    it("accepts the pages and the collection number when they are whole numbers above 0, and ignores the number without a collection", async () => {
      const { element } = await mount({ value: COMPLETE });
      expect(element.validate()).toEqual({ missing: [], formats: [] });

      const { element: other } = await mount({
        value: { ...COMPLETE, collectionId: "", collectionNumber: "0" }
      });
      expect(other.validate()).toEqual({ missing: [], formats: [] });
    });

    it("removes the mark of a field when the user changes it, and only that one", async () => {
      const { element } = await mount();
      element.validate();
      await flushPromises();

      await type(labelControl(element, "Nombre de la edición *"), "Bolsillo");
      expect(isMarked(element, "Nombre de la edición *")).toBe(false);
      expect(fullText(element)).not.toContain("Falta el nombre de la edición.");
      expect(isMarked(element, "Páginas *")).toBe(true);

      await type(labelControl(element, "Páginas *"), "5");
      expect(isMarked(element, "Páginas *")).toBe(false);
      await choose(labelControl(element, "Tipo de edición *"), "Pocket");
      expect(isMarked(element, "Tipo de edición *")).toBe(false);
      expect(isMarked(element, "Casa *")).toBe(true);
    });
  });

  // C2
  describe("reset()", () => {
    async function reset(element) {
      expect(typeof element.reset).toBe("function");
      element.reset();
      await flushPromises();
    }

    function expectNoMarks(element) {
      [
        "Nombre de la edición *",
        "Páginas *",
        "Tipo de edición *",
        "Nº en la colección",
        "Casa *"
      ].forEach((label) => expect(isMarked(element, label)).toBe(false));
      expect(fullText(element)).not.toContain("Falta");
      expect(fullText(element)).not.toContain("número entero");
    }

    it("removes every mark and error text, also those of the location, with no value changing", async () => {
      const { element, changed } = await mount();
      element.validate();
      await flushPromises();
      expect(isMarked(element, "Casa *")).toBe(true);

      await reset(element);

      expectNoMarks(element);
      expect(element.value).toEqual(INITIAL);
      expect(changed).not.toHaveBeenCalled();
    });

    it("removes the format errors", async () => {
      const value = { ...COMPLETE, pages: "0", collectionNumber: "2.5" };
      const { element } = await mount({ value });
      element.validate();
      await flushPromises();
      expect(isMarked(element, "Nº en la colección")).toBe(true);

      await reset(element);

      expectNoMarks(element);
      expect(element.value).toEqual(value);
    });

    // A3
    it("tells the list and chooses nothing when a collection is created after reset() closed its window", async () => {
      let resolve;
      createOption.mockReturnValue(
        new Promise((done) => {
          resolve = done;
        })
      );
      const { element, changed } = await mount();
      const optionsChanged = jest.fn();
      element.addEventListener("optionschange", optionsChanged);
      await click(newButton(element, "Nueva colección"));
      await type(dialogControl(element, "Nombre *"), "nueva");
      await click(dialogButton(element, "Crear"));
      await reset(element);

      const options = [...COLLECTIONS, { label: "Nueva", value: NEW_ID }];
      resolve({ id: NEW_ID, name: "Nueva", error: null, options });
      await flushPromises();

      expect(optionsChanged).toHaveBeenCalledTimes(1);
      expect(optionsChanged.mock.calls[0][0].detail).toEqual({
        name: "collections",
        options
      });
      expect(changed).not.toHaveBeenCalled();
      expect(element.value).toEqual(INITIAL);
    });

    // A5
    it("closes the window and chooses the collection created while the screen was disconnected", async () => {
      let resolve;
      createOption.mockReturnValue(
        new Promise((done) => {
          resolve = done;
        })
      );
      const { element, changed } = await mount();
      await click(newButton(element, "Nueva colección"));
      await type(dialogControl(element, "Nombre *"), "nueva");
      await click(dialogButton(element, "Crear"));
      element.remove();

      const options = [...COLLECTIONS, { label: "Nueva", value: NEW_ID }];
      resolve({ id: NEW_ID, name: "Nueva", error: null, options });
      await flushPromises();
      document.body.appendChild(element);
      await flushPromises();

      expect(element.shadowRoot.querySelector("c-create-dialog")).toBeNull();
      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value.collectionId).toBe(NEW_ID);
    });

    it.each(["Nueva colección", "Nueva casa"])(
      "closes the window of «%s»",
      async (label) => {
        const { element } = await mount();
        await click(newButton(element, label));
        expect(dialogOf(element)).not.toBeNull();

        await reset(element);

        expect(dialogOf(element)).toBeNull();
      }
    );
  });

  // E4
  describe("getEdition()", () => {
    it("returns the edition to send with the clean ISBN, the languages in order and the shelf", async () => {
      const { element } = await mount({
        value: {
          ...COMPLETE,
          isbn: "978-84-376 0494-7",
          coverUrl: "",
          languages: ["English", "Spanish"],
          collectionId: "",
          collectionNumber: "7"
        }
      });

      expect(element.getEdition()).toEqual({
        edition: {
          Name: "Bolsillo",
          Cover_URL__c: null,
          ISBN__c: "9788437604947",
          Pages__c: 320,
          Edition_Type__c: "Pocket",
          Languages__c: "Spanish;English",
          Collection__c: null,
          Collection_Number__c: null
        },
        shelfId: SHELF_1
      });
    });

    it("returns the cover as it was typed, the collection and its number", async () => {
      const { element } = await mount({ value: COMPLETE });

      const { edition } = element.getEdition();

      expect(edition.Cover_URL__c).toBe("https://x.test/c.jpg");
      expect(edition.Collection__c).toBe(COLLECTION_A);
      expect(edition.Collection_Number__c).toBe(3);
      expect(edition.ISBN__c).toBe("9788437604947");
    });

    it("returns no languages as null and an empty ISBN as null", async () => {
      const { element } = await mount({
        value: { ...COMPLETE, languages: [], isbn: " - " }
      });

      const { edition } = element.getEdition();

      expect(edition.Languages__c).toBeNull();
      expect(edition.ISBN__c).toBeNull();
    });

    it("returns a null shelf when none is chosen and a null collection number when it is empty", async () => {
      const { element } = await mount({
        value: { ...COMPLETE, collectionNumber: "", location: EMPTY_LOCATION }
      });

      const result = element.getEdition();

      expect(result.shelfId).toBeNull();
      expect(result.edition.Collection_Number__c).toBeNull();
    });
  });

  // E5
  describe("a value from outside", () => {
    it("shows it and removes the marks of the fields that changed, not the others", async () => {
      const { element } = await mount();
      element.validate();
      await flushPromises();
      expect(isMarked(element, "Nombre de la edición *")).toBe(true);
      expect(isMarked(element, "Páginas *")).toBe(true);

      element.value = { ...INITIAL, name: "La Isla", pages: "320" };
      await flushPromises();

      expect(labelControl(element, "Nombre de la edición *").value).toBe(
        "La Isla"
      );
      expect(labelControl(element, "Páginas *").value).toBe("320");
      expect(isMarked(element, "Nombre de la edición *")).toBe(false);
      expect(isMarked(element, "Páginas *")).toBe(false);
      expect(isMarked(element, "Tipo de edición *")).toBe(true);
      expect(isMarked(element, "Casa *")).toBe(true);
    });

    it("keeps every mark when the value is the same as before", async () => {
      const { element } = await mount();
      element.validate();
      await flushPromises();

      element.value = {
        ...INITIAL,
        languages: [...INITIAL.languages],
        location: { ...EMPTY_LOCATION }
      };
      await flushPromises();

      expect(isMarked(element, "Nombre de la edición *")).toBe(true);
      expect(isMarked(element, "Páginas *")).toBe(true);
      expect(isMarked(element, "Tipo de edición *")).toBe(true);
      expect(isMarked(element, "Casa *")).toBe(true);
    });
  });

  // E6
  describe("its events", () => {
    it("tells the whole value with only the changed field when the user types", async () => {
      const { element, changed } = await mount({ value: COMPLETE });

      await type(labelControl(element, "Nombre de la edición *"), "Tapa");

      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value).toEqual({
        ...COMPLETE,
        name: "Tapa"
      });
      expect(changed.mock.calls[0][0].bubbles).toBe(false);
    });

    it("tells the new languages when the dual list changes", async () => {
      const { element, changed } = await mount();
      const list = element.shadowRoot.querySelector("c-dual-list");
      const available = list.shadowRoot.querySelector(
        "[role='group'][aria-label='Idiomas: disponibles']"
      );
      await click(available.querySelector("button"));
      await click(
        list.shadowRoot.querySelector(
          "button[aria-label='Pasar idiomas a seleccionados']"
        )
      );

      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value.languages).toEqual([
        "Spanish",
        "English"
      ]);
    });

    it("tells the new list and then the chosen collection when «Nueva colección» creates one", async () => {
      const options = [...COLLECTIONS, { label: "Nueva", value: NEW_ID }];
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Nueva",
        error: null,
        options
      });
      const { element, changed, optionsChanged } = await mount({
        value: { ...INITIAL, name: "x" }
      });

      await click(newButton(element, "Nueva colección"));
      expect(normalize(dialogOf(element).textContent)).toContain(NOTE);
      await type(dialogControl(element, "Nombre *"), "nueva");
      await click(dialogButton(element, "Crear"));

      expect(createOption).toHaveBeenCalledWith({
        objectApiName: "Collection__c",
        name: "nueva",
        parentId: null
      });
      expect(dialogOf(element)).toBeNull();
      expect(optionsChanged).toHaveBeenCalledTimes(1);
      expect(optionsChanged.mock.calls[0][0].detail).toEqual({
        name: "collections",
        options
      });
      expect(optionsChanged.mock.calls[0][0].bubbles).toBe(false);
      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value).toEqual({
        ...INITIAL,
        name: "x",
        collectionId: NEW_ID,
        collectionNumber: ""
      });
      expect(optionsChanged.mock.invocationCallOrder[0]).toBeLessThan(
        changed.mock.invocationCallOrder[0]
      );
    });

    it("lets the events of the location through as they come", async () => {
      const houses = [...HOUSES, { label: "Casa Oeste", value: NEW_ID }];
      createOption.mockResolvedValue({
        id: NEW_ID,
        name: "Casa Oeste",
        error: null,
        options: houses
      });
      const { element, changed, optionsChanged } = await mount();

      await click(newButton(element, "Nueva casa"));
      await type(dialogControl(element, "Nombre *"), "casa oeste");
      await click(dialogButton(element, "Crear"));

      expect(optionsChanged).toHaveBeenCalledTimes(1);
      expect(optionsChanged.mock.calls[0][0].detail).toEqual({
        name: "houses",
        options: houses
      });
      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value.location).toEqual({
        houseId: NEW_ID,
        roomId: "",
        bookcaseId: "",
        shelfId: ""
      });
    });

    it("tells the location chosen by the user inside the whole value", async () => {
      const { element, changed } = await mount();

      await choose(labelControl(element, "Casa *"), HOUSE_1);

      expect(changed).toHaveBeenCalledTimes(1);
      expect(changed.mock.calls[0][0].detail.value).toEqual({
        ...INITIAL,
        location: { ...EMPTY_LOCATION, houseId: HOUSE_1 }
      });
    });

    it("disables every «Nueva» while it is disabled", async () => {
      const { element } = await mount({
        value: COMPLETE,
        disabled: true
      });

      ["Nueva colección", "Nueva casa", "Nueva habitación"].forEach((label) =>
        expect(newButton(element, label).disabled).toBe(true)
      );
    });
  });
});
