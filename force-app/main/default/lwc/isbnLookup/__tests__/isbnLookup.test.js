import { createElement } from "lwc";
import IsbnLookup from "c/isbnLookup";
import searchIsbn from "@salesforce/apex/NewBookController.searchIsbn";

jest.mock(
  "@salesforce/apex/NewBookController.searchIsbn",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const LABEL = "Rellenar con el ISBN";
const EMPTY = "Escribe un ISBN para buscar.";
const FOUND = "Encontrado.";
const NOT_FOUND = "No lo conoce.";
const ERROR = "No responde.";

function isbnResult(overrides) {
  return {
    status: "FOUND",
    title: "La Isla del Tesoro",
    isbn: "9788437604947",
    authors: [],
    ...overrides
  };
}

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

async function mount(props = {}) {
  const element = createElement("c-isbn-lookup", { is: IsbnLookup });
  Object.assign(element, {
    foundMessage: FOUND,
    notFoundMessage: NOT_FOUND,
    errorMessage: ERROR,
    ...props
  });
  document.body.appendChild(element);
  await flushPromises();
  return element;
}

function field(element) {
  const label = Array.from(element.shadowRoot.querySelectorAll("label")).find(
    (l) => normalize(l.textContent) === LABEL
  );
  expect(label).toBeDefined();
  expect(label.control).not.toBeNull();
  return label.control;
}

function searchButton(element) {
  return element.shadowRoot.querySelector("button[data-id='isbn-search']");
}

function box(element) {
  return element.shadowRoot.querySelector("[data-id='google-message']");
}

function boxText(element) {
  const found = box(element);
  return found ? normalize(found.textContent) : "";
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

async function search(element, isbn) {
  await type(field(element), isbn);
  await click(searchButton(element));
}

describe("c-isbn-lookup", () => {
  beforeEach(() => {
    searchIsbn.mockReset();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // I1
  it("shows the card with an empty field and «Buscar», and does not search an empty field", async () => {
    const element = await mount();

    expect(field(element).value).toBe("");
    expect(normalize(searchButton(element).textContent)).toBe("Buscar");
    expect(searchButton(element).disabled).toBe(false);
    expect(box(element)).toBeNull();

    await click(searchButton(element));
    expect(searchIsbn).not.toHaveBeenCalled();
    expect(boxText(element)).toBe(EMPTY);
    expect(box(element).classList).toContain("google-message_warning");

    await search(element, "   ");
    expect(searchIsbn).not.toHaveBeenCalled();
    expect(boxText(element)).toBe(EMPTY);
  });

  // A4
  it.each(["-", " - - "])(
    "treats «%s» as an empty field: it neither tells `search` nor searches",
    async (isbn) => {
      const element = await mount();
      const onSearch = jest.fn();
      element.addEventListener("search", onSearch);

      await search(element, isbn);

      expect(boxText(element)).toBe(EMPTY);
      expect(onSearch).not.toHaveBeenCalled();
      expect(searchIsbn).not.toHaveBeenCalled();
    }
  );

  // I2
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
    field(element).dispatchEvent(
      new KeyboardEvent("keydown", { key: "Enter", bubbles: true })
    );
    await flushPromises();
    expect(searchIsbn).toHaveBeenCalledTimes(2);
    expect(searchIsbn).toHaveBeenLastCalledWith({ isbn: "978-84 376" });
  });

  // I2
  it("disables «Buscar» and does not search with Intro when it is disabled", async () => {
    const element = await mount({ disabled: true });
    await type(field(element), "9788437604947");

    expect(searchButton(element).disabled).toBe(true);
    field(element).dispatchEvent(
      new KeyboardEvent("keydown", { key: "Enter", bubbles: true })
    );
    await flushPromises();
    expect(searchIsbn).not.toHaveBeenCalled();

    element.disabled = false;
    await flushPromises();
    expect(searchButton(element).disabled).toBe(false);
  });

  // C1
  it("tells `search` once per real search, from «Buscar» or Intro, before the answer", async () => {
    const pending = deferred();
    searchIsbn.mockReturnValue(pending.promise);
    const element = await mount();
    const onSearch = jest.fn();
    element.addEventListener("search", onSearch);
    const intro = async () => {
      field(element).dispatchEvent(
        new KeyboardEvent("keydown", { key: "Enter", bubbles: true })
      );
      await flushPromises();
    };

    await click(searchButton(element));
    await search(element, "   ");
    expect(onSearch).not.toHaveBeenCalled();

    await search(element, "9788437604947");
    expect(onSearch).toHaveBeenCalledTimes(1);
    expect(onSearch.mock.calls[0][0].detail).toBeNull();

    await intro();
    expect(onSearch).toHaveBeenCalledTimes(1);

    pending.resolve(isbnResult({ status: "NOT_FOUND" }));
    await flushPromises();
    await intro();
    expect(onSearch).toHaveBeenCalledTimes(2);

    pending.resolve(isbnResult());
    await flushPromises();
    element.disabled = true;
    await flushPromises();
    await intro();
    expect(onSearch).toHaveBeenCalledTimes(2);
  });

  // I3
  it("tells what it found and shows its message in blue only when Google knows the ISBN", async () => {
    const result = isbnResult();
    searchIsbn.mockResolvedValue(result);
    const element = await mount();
    const onFound = jest.fn();
    element.addEventListener("found", onFound);

    await search(element, "9788437604947");

    expect(onFound).toHaveBeenCalledTimes(1);
    expect(onFound.mock.calls[0][0].detail).toEqual(result);
    expect(boxText(element)).toBe(FOUND);
    expect(box(element).classList).toContain("google-message_info");
    expect(box(element).getAttribute("aria-live")).toBe("polite");
    expect(box(element).getAttribute("role")).toBeNull();
  });

  // I3
  it("says why in orange and tells nothing when Google does not know the ISBN or does not answer", async () => {
    const element = await mount();
    const onFound = jest.fn();
    element.addEventListener("found", onFound);

    searchIsbn.mockResolvedValueOnce(isbnResult({ status: "NOT_FOUND" }));
    await search(element, "1");
    expect(boxText(element)).toBe(NOT_FOUND);
    expect(box(element).classList).toContain("google-message_warning");

    searchIsbn.mockResolvedValueOnce(isbnResult({ status: "KO" }));
    await click(searchButton(element));
    expect(boxText(element)).toBe(ERROR);
    expect(box(element).classList).toContain("google-message_warning");

    searchIsbn.mockResolvedValueOnce(isbnResult());
    await click(searchButton(element));
    expect(boxText(element)).toBe(FOUND);
    expect(onFound).toHaveBeenCalledTimes(1);

    searchIsbn.mockRejectedValueOnce(new Error("fallo"));
    await click(searchButton(element));
    expect(boxText(element)).toBe(ERROR);
    expect(
      element.shadowRoot.querySelectorAll("[data-id='google-message']")
    ).toHaveLength(1);
    expect(searchButton(element).disabled).toBe(false);
    expect(onFound).toHaveBeenCalledTimes(1);
  });

  // I3
  it("clears the message when a search starts and discards an answer that arrives after it was unmounted", async () => {
    const element = await mount();
    searchIsbn.mockResolvedValueOnce(isbnResult({ status: "NOT_FOUND" }));
    await search(element, "1");
    expect(boxText(element)).toBe(NOT_FOUND);

    const pending = deferred();
    searchIsbn.mockReturnValueOnce(pending.promise);
    await click(searchButton(element));
    expect(box(element)).toBeNull();

    const onFound = jest.fn();
    element.addEventListener("found", onFound);
    document.body.removeChild(element);
    pending.resolve(isbnResult());
    await flushPromises();
    expect(onFound).not.toHaveBeenCalled();
  });

  // C8
  it("keeps the ISBN and offers «Buscar» again when it is reconnected during a search", async () => {
    const pending = deferred();
    searchIsbn.mockReturnValue(pending.promise);
    const element = await mount();
    await search(element, "9788437604947");
    const onFound = jest.fn();
    element.addEventListener("found", onFound);

    document.body.removeChild(element);
    document.body.appendChild(element);
    await flushPromises();

    expect(field(element).value).toBe("9788437604947");
    expect(normalize(searchButton(element).textContent)).toBe("Buscar");
    expect(searchButton(element).disabled).toBe(false);

    pending.resolve(isbnResult());
    await flushPromises();
    expect(onFound).not.toHaveBeenCalled();
    expect(box(element)).toBeNull();
  });
});
