import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
import BookSearch from "c/bookSearch";
import getFilterOptions from "@salesforce/apex/BookSearchController.getFilterOptions";
import search from "@salesforce/apex/BookSearchController.search";

jest.mock(
  "@salesforce/apex/BookSearchController.getFilterOptions",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/BookSearchController.search",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// The stub of lightning/navigation that ships with sfdx-lwc-jest does not record the
// calls to Navigate and its prototype cannot be spied on, so the module is replaced by
// the same contract plus a `navigate` mock that records them.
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

const FILTER_OPTIONS = {
  tags: [{ label: "Fantasía", value: "Fantasia" }],
  languages: [{ label: "Inglés", value: "en" }]
};
const EMPTY_RESULT = { total: 0, books: [] };
const SEARCH_ERROR = "No se ha podido hacer la búsqueda. Inténtalo de nuevo.";
const LOAD_ERROR = "No se han podido cargar las etiquetas y los idiomas.";

function makeBook(n) {
  return {
    id: `a0100000000000${n}AAA`,
    name: `Libro ${n}`,
    coverUrl: `https://example.test/portada-${n}.jpg`
  };
}

function makeBooks(count) {
  return Array.from({ length: count }, (_, i) => makeBook(i + 1));
}

// Lets every pending promise callback run (the timers stay faked).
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
  const element = createElement("c-book-search", { is: BookSearch });
  document.body.appendChild(element);
  await flushPromises();
  return element;
}

function textBox(element) {
  return element.shadowRoot.querySelector("lightning-input");
}

function combobox(element, label) {
  return Array.from(
    element.shadowRoot.querySelectorAll("lightning-combobox")
  ).find((c) => c.label === label);
}

function clearButton(element) {
  return Array.from(
    element.shadowRoot.querySelectorAll("lightning-button")
  ).find((b) => b.label === "Borrar búsqueda");
}

function type(element, value) {
  textBox(element).dispatchEvent(
    new CustomEvent("change", { detail: { value } })
  );
}

function choose(element, label, value) {
  combobox(element, label).dispatchEvent(
    new CustomEvent("change", { detail: { value } })
  );
}

async function typeAndWait(element, value) {
  type(element, value);
  jest.advanceTimersByTime(300);
  await flushPromises();
}

function counter(element) {
  return element.shadowRoot.querySelector("p.slds-text-heading_small");
}

function bookLinks(element) {
  return Array.from(element.shadowRoot.querySelectorAll("a[data-id]"));
}

function paragraphsStartingWith(element, start) {
  return Array.from(element.shadowRoot.querySelectorAll("p")).filter((p) =>
    normalize(p.textContent).startsWith(start)
  );
}

function alertTexts(element) {
  return Array.from(element.shadowRoot.querySelectorAll('[role="alert"]')).map(
    (a) => normalize(a.textContent)
  );
}

describe("c-book-search", () => {
  beforeEach(() => {
    jest.useFakeTimers();
    getFilterOptions.mockReset();
    search.mockReset();
    getFilterOptions.mockResolvedValue(FILTER_OPTIONS);
    search.mockResolvedValue(EMPTY_RESULT);
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
    jest.useRealTimers();
  });

  describe("Buscar", () => {
    it("no busca con palabras de menos de 2 letras", async () => {
      const element = await mount();

      await typeAndWait(element, "a b");

      expect(search).not.toHaveBeenCalled();
      expect(counter(element)).toBeNull();
      expect(bookLinks(element)).toHaveLength(0);
    });

    it("no cuenta el artículo inicial si le sigue otra palabra", async () => {
      const element = await mount();

      await typeAndWait(element, "la i");

      expect(search).not.toHaveBeenCalled();
      expect(counter(element)).toBeNull();
      expect(bookLinks(element)).toHaveLength(0);
    });

    it("busca con un artículo solo", async () => {
      const element = await mount();

      await typeAndWait(element, "la");

      expect(search).toHaveBeenCalledTimes(1);
      expect(search).toHaveBeenCalledWith({
        text: "la",
        tag: null,
        language: null
      });
    });

    it("no cuenta los signos de los extremos de cada palabra", async () => {
      const element = await mount();

      await typeAndWait(element, "¿a?");

      expect(search).not.toHaveBeenCalled();
      expect(counter(element)).toBeNull();
      expect(bookLinks(element)).toHaveLength(0);
    });

    it("quita los resultados al borrar a mano el texto", async () => {
      search.mockResolvedValue({ total: 1, books: makeBooks(1) });
      const element = await mount();
      await typeAndWait(element, "harry");
      expect(bookLinks(element)).toHaveLength(1);

      type(element, "");
      await flushPromises();

      expect(counter(element)).toBeNull();
      expect(bookLinks(element)).toHaveLength(0);
    });

    it("espera 300 ms desde la última tecla y busca una vez con el texto final", async () => {
      const element = await mount();

      type(element, "ha");
      jest.advanceTimersByTime(200);
      type(element, "har");
      jest.advanceTimersByTime(200);
      type(element, "harry");
      jest.advanceTimersByTime(299);

      expect(search).not.toHaveBeenCalled();

      jest.advanceTimersByTime(1);

      expect(search).toHaveBeenCalledTimes(1);
      expect(search).toHaveBeenCalledWith({
        text: "harry",
        tag: null,
        language: null
      });
    });

    it("busca al momento al elegir etiqueta, sin texto", async () => {
      const element = await mount();

      choose(element, "Etiqueta", "Fantasia");

      expect(search).toHaveBeenCalledTimes(1);
      expect(search).toHaveBeenCalledWith({
        text: "",
        tag: "Fantasia",
        language: null
      });
    });

    it("busca al momento al elegir idioma, con texto", async () => {
      const element = await mount();
      await typeAndWait(element, "harry");
      expect(search).toHaveBeenCalledTimes(1);

      choose(element, "Idioma", "en");

      expect(search).toHaveBeenCalledTimes(2);
      expect(search).toHaveBeenNthCalledWith(2, {
        text: "harry",
        tag: null,
        language: "en"
      });
    });

    it("una respuesta antigua no pisa la nueva", async () => {
      const searchA = deferred();
      const searchB = deferred();
      search
        .mockReturnValueOnce(searchA.promise)
        .mockReturnValueOnce(searchB.promise);
      const element = await mount();

      type(element, "harry");
      jest.advanceTimersByTime(300);
      type(element, "potter");
      jest.advanceTimersByTime(300);
      expect(search).toHaveBeenCalledTimes(2);

      searchB.resolve({
        total: 1,
        books: [{ id: "a01000000000002AAA", name: "Potter", coverUrl: "p.jpg" }]
      });
      await flushPromises();
      searchA.resolve({
        total: 1,
        books: [{ id: "a01000000000001AAA", name: "Harry", coverUrl: "h.jpg" }]
      });
      await flushPromises();

      const names = bookLinks(element).map((a) =>
        normalize(a.querySelector("p").textContent)
      );
      expect(names).toEqual(["Potter"]);
    });
  });

  describe("Ver", () => {
    it("pinta cada libro con su portada y su título tal como llegan", async () => {
      const books = [
        {
          id: "a01000000000001AAA",
          name: "Harry Potter y la piedra filosofal",
          coverUrl: "https://example.test/harry.jpg"
        },
        {
          id: "a01000000000002AAA",
          name: "El hobbit",
          coverUrl: "https://example.test/hobbit.jpg"
        }
      ];
      search.mockResolvedValue({ total: 2, books });
      const element = await mount();

      await typeAndWait(element, "harry");

      const links = bookLinks(element);
      expect(links).toHaveLength(2);
      expect(links.map((a) => a.querySelector("img").src)).toEqual([
        "https://example.test/harry.jpg",
        "https://example.test/hobbit.jpg"
      ]);
      expect(
        links.map((a) => normalize(a.querySelector("p").textContent))
      ).toEqual(["Harry Potter y la piedra filosofal", "El hobbit"]);
    });

    it.each([
      [1, "1 libro"],
      [5, "5 libros"],
      [0, "Ningún libro coincide"]
    ])(
      "muestra el número de libros (total %i)",
      async (total, expectedText) => {
        search.mockResolvedValue({ total, books: makeBooks(total) });
        const element = await mount();

        await typeAndWait(element, "harry");

        expect(normalize(counter(element).textContent)).toBe(expectedText);
      }
    );

    it("avisa de los 50 primeros cuando el total pasa de 50", async () => {
      search.mockResolvedValue({ total: 51, books: makeBooks(50) });
      const element = await mount();

      await typeAndWait(element, "harry");

      expect(
        paragraphsStartingWith(element, "Se muestran los 50 primeros")
      ).toHaveLength(1);
    });

    it("no avisa con 50 justos", async () => {
      search.mockResolvedValue({ total: 50, books: makeBooks(50) });
      const element = await mount();

      await typeAndWait(element, "harry");

      expect(normalize(counter(element).textContent)).toBe("50 libros");
      expect(
        paragraphsStartingWith(element, "Se muestran los 50 primeros")
      ).toHaveLength(0);
    });

    it("muestra la carga mientras espera a search", async () => {
      const pending = deferred();
      search.mockReturnValue(pending.promise);
      const element = await mount();

      await typeAndWait(element, "harry");

      expect(
        element.shadowRoot.querySelector("lightning-spinner")
      ).not.toBeNull();

      pending.resolve(EMPTY_RESULT);
      await flushPromises();

      expect(element.shadowRoot.querySelector("lightning-spinner")).toBeNull();
    });

    it("muestra el error de la búsqueda si search falla", async () => {
      search.mockRejectedValue(new Error("fallo"));
      const element = await mount();

      await typeAndWait(element, "harry");

      expect(alertTexts(element)).toEqual([SEARCH_ERROR]);
    });

    it("muestra el error de los desplegables si getFilterOptions falla", async () => {
      getFilterOptions.mockRejectedValue(new Error("fallo"));

      const element = await mount();

      expect(alertTexts(element)).toEqual([LOAD_ERROR]);
    });
  });

  describe("Actuar", () => {
    it("Borrar búsqueda deja todo como al principio", async () => {
      search.mockResolvedValue({ total: 1, books: makeBooks(1) });
      const element = await mount();
      type(element, "harry");
      choose(element, "Etiqueta", "Fantasia");
      choose(element, "Idioma", "en");
      jest.advanceTimersByTime(300);
      await flushPromises();
      expect(bookLinks(element)).toHaveLength(1);

      clearButton(element).click();
      await flushPromises();

      const tagBox = combobox(element, "Etiqueta");
      const languageBox = combobox(element, "Idioma");
      const allTags = tagBox.options.find((o) => o.label === "Todas");
      const allLanguages = languageBox.options.find((o) => o.label === "Todos");
      expect(textBox(element).value).toBe("");
      expect(tagBox.value).toBe(allTags.value);
      expect(languageBox.value).toBe(allLanguages.value);
      expect(counter(element)).toBeNull();
      expect(bookLinks(element)).toHaveLength(0);
    });

    it("pulsar un libro abre su página de registro", async () => {
      search.mockResolvedValue({
        total: 1,
        books: [
          {
            id: "a01000000000001AAA",
            name: "Harry Potter",
            coverUrl: "https://example.test/harry.jpg"
          }
        ]
      });
      const element = await mount();
      await typeAndWait(element, "harry");

      bookLinks(element)[0].click();

      expect(navigate).toHaveBeenCalledTimes(1);
      const pageReference = navigate.mock.calls[0][0];
      expect(pageReference.type).toBe("standard__recordPage");
      expect(pageReference.attributes).toEqual({
        recordId: "a01000000000001AAA",
        objectApiName: "Book__c",
        actionName: "view"
      });
    });
  });
});
