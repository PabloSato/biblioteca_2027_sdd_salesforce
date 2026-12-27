import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
import NewEdition from "c/newEdition";
import searchBooks from "@salesforce/apex/NewEditionController.searchBooks";

jest.mock(
  "@salesforce/apex/NewEditionController.searchBooks",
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

function answer(books, extra = {}) {
  return { searched: true, books, hasMore: false, ...extra };
}

async function flush() {
  // Let the promise callbacks and the re-render run.
  await Promise.resolve();
  await Promise.resolve();
  await Promise.resolve();
}

function mount() {
  const element = createElement("c-new-edition", { is: NewEdition });
  document.body.appendChild(element);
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
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
    jest.useRealTimers();
  });

  // N1
  it("starts with the title, the empty search, the hint and «Cancelar»", () => {
    const element = mount();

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
    const element = mount();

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
    const element = mount();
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
    const element = mount();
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
    const element = mount();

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
    const element = mount();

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
    const element = mount();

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
    const element = mount();

    await typeAndWait(element, "isla");

    expect(fullText(element)).toContain(MORE);
  });

  // N3
  it("says no book matches when the search finds none", async () => {
    searchBooks.mockResolvedValue(answer([]));
    const element = mount();

    await typeAndWait(element, "zzz");

    expect(fullText(element)).toContain(NONE_FOUND);
    expect(element.shadowRoot.querySelector("a")).toBeNull();
  });

  // N3
  it("shows the error message when the search is rejected", async () => {
    searchBooks.mockRejectedValue(new Error("boom"));
    const element = mount();

    await typeAndWait(element, "isla");

    expect(fullText(element)).toContain(SEARCH_ERROR);
    expect(resultButtons(element)).toHaveLength(0);
  });

  // N4
  it("adds the book at the end of the chosen, clears the field and the list", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = mount();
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
    const element = mount();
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
    const element = mount();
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
    const first = mount();
    await typeAndWait(first, "isla");
    resultButtons(first)[0].click();
    await flush();
    type(first, "otra");
    document.body.removeChild(first);

    const second = mount();

    expect(chosenRows(second)).toHaveLength(0);
    expect(searchInput(second).value).toBe("");
    expect(fullText(second)).toContain(EMPTY_MESSAGE);
  });

  // N6
  it("goes back to the home without asking, even with chosen books", async () => {
    searchBooks.mockResolvedValueOnce(answer([ISLA]));
    const element = mount();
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
});
