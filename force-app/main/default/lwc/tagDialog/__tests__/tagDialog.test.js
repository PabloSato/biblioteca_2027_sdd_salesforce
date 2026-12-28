import { createElement } from "lwc";
import TagDialog from "c/tagDialog";

const OPTIONS = [
  { label: "Aventuras", value: "Adventure" },
  { label: "Ciencia Ficción", value: "SciFi" },
  { label: "Guerra Civil Española", value: "SpanishCivilWar" },
  { label: "Novela", value: "Novel" },
  { label: "Western", value: "Western" }
];

const AVAILABLE = "Etiquetas: disponibles";
const SELECTED = "Etiquetas: seleccionadas";
const ADD = "Pasar a seleccionadas";
const REMOVE = "Quitar de seleccionadas";
const EMPTY = "Ninguna etiqueta disponible contiene ese texto";

async function flushPromises() {
  await Array.from({ length: 5 }).reduce(
    (chain) => chain.then(() => {}),
    Promise.resolve()
  );
}

function normalize(text) {
  return text.replace(/\s+/g, " ").trim();
}

async function mount(value = []) {
  const element = createElement("c-tag-dialog", { is: TagDialog });
  element.options = OPTIONS;
  element.value = value;
  const accept = jest.fn();
  const close = jest.fn();
  element.addEventListener("accept", accept);
  element.addEventListener("close", close);
  document.body.appendChild(element);
  await flushPromises();
  return { element, accept, close };
}

function find(element, selector) {
  const node = element.shadowRoot.querySelector(selector);
  expect(node).not.toBeNull();
  return node;
}

function search(element) {
  return find(element, "input[aria-label='Buscar etiqueta']");
}

function group(element, label) {
  return find(element, `[role='group'][aria-label='${label}']`);
}

function texts(element, label) {
  return Array.from(group(element, label).querySelectorAll("button")).map((b) =>
    normalize(b.textContent)
  );
}

function item(element, label, text) {
  const button = Array.from(
    group(element, label).querySelectorAll("button")
  ).find((b) => normalize(b.textContent) === text);
  expect(button).toBeDefined();
  return button;
}

function buttonByText(element, text) {
  const button = Array.from(element.shadowRoot.querySelectorAll("button")).find(
    (b) => normalize(b.textContent) === text
  );
  expect(button).toBeDefined();
  return button;
}

function headers(element) {
  return Array.from(element.shadowRoot.querySelectorAll(".list-header")).map(
    (h) => normalize(h.textContent)
  );
}

function pressed(element, label, text) {
  return item(element, label, text).getAttribute("aria-pressed");
}

async function click(control) {
  control.click();
  await flushPromises();
}

async function mark(element, label, ...names) {
  for (const name of names) {
    item(element, label, name).click();
  }
  await flushPromises();
}

async function arrow(element, label) {
  await click(find(element, `button[aria-label='${label}']`));
}

async function type(element, text) {
  const input = search(element);
  input.value = text;
  input.dispatchEvent(new CustomEvent("input", { bubbles: true }));
  await flushPromises();
}

function escape(target) {
  target.dispatchEvent(
    new KeyboardEvent("keydown", {
      key: "Escape",
      bubbles: true,
      composed: true
    })
  );
  return flushPromises();
}

// The three states: before marking, after one click and after another.
async function toggleTwice(element, label, name) {
  const states = [pressed(element, label, name)];
  await mark(element, label, name);
  states.push(pressed(element, label, name));
  await mark(element, label, name);
  states.push(pressed(element, label, name));
  return states;
}

describe("c-tag-dialog", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  // T1
  it("opens with an empty focused search, nothing marked and the chosen tags on the right", async () => {
    const { element } = await mount(["Novel"]);

    const input = search(element);
    expect(input.value).toBe("");
    expect(input.placeholder).toBe("Buscar etiqueta");
    expect(element.shadowRoot.activeElement).toBe(input);
    expect(
      element.shadowRoot.querySelectorAll("[aria-pressed='true']")
    ).toHaveLength(0);
    expect(texts(element, SELECTED)).toEqual(["Novela"]);
    expect(texts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia Ficción",
      "Guerra Civil Española",
      "Western"
    ]);
  });

  // T2
  it("filters only «Disponibles», ignoring accents, case, ñ and outer spaces", async () => {
    const { element } = await mount(["Novel"]);

    await type(element, " FIC ");
    expect(texts(element, AVAILABLE)).toEqual(["Ciencia Ficción"]);
    expect(texts(element, SELECTED)).toEqual(["Novela"]);

    await type(element, "espanola");
    expect(texts(element, AVAILABLE)).toEqual(["Guerra Civil Española"]);
    expect(texts(element, SELECTED)).toEqual(["Novela"]);
  });

  // T3
  it("shows the empty message only when there is text and nothing matches", async () => {
    const { element } = await mount();

    await type(element, "zzz");
    expect(normalize(group(element, AVAILABLE).textContent)).toBe(EMPTY);

    await type(element, "");
    expect(normalize(element.shadowRoot.textContent)).not.toContain(EMPTY);

    const all = await mount(OPTIONS.map((o) => o.value));
    expect(texts(all.element, AVAILABLE)).toEqual([]);
    expect(normalize(all.element.shadowRoot.textContent)).not.toContain(EMPTY);
  });

  // T4
  it("marks with one click and unmarks with another, in both lists", async () => {
    const { element } = await mount(["Novel"]);

    const available = await toggleTwice(element, AVAILABLE, "Western");
    const chosen = await toggleTwice(element, SELECTED, "Novela");

    expect(available).toEqual(["false", "true", "false"]);
    expect(chosen).toEqual(["false", "true", "false"]);
  });

  // T5
  it("keeps the marks across searches and ▶ moves the hidden ones too, in order", async () => {
    const { element } = await mount(["Novel"]);

    await type(element, "west");
    await mark(element, AVAILABLE, "Western");
    await type(element, "avent");
    await mark(element, AVAILABLE, "Aventuras");
    await type(element, "west");
    expect(pressed(element, AVAILABLE, "Western")).toBe("true");
    await arrow(element, ADD);

    expect(texts(element, SELECTED)).toEqual([
      "Aventuras",
      "Novela",
      "Western"
    ]);
  });

  // T6
  it("gives every marked tag back to its position with ◀", async () => {
    const { element } = await mount(["Adventure", "Novel", "Western"]);

    await mark(element, SELECTED, "Western", "Aventuras");
    await arrow(element, REMOVE);

    expect(texts(element, SELECTED)).toEqual(["Novela"]);
    expect(texts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia Ficción",
      "Guerra Civil Española",
      "Western"
    ]);
  });

  // T7
  it("moves and unmarks only the origin list of each arrow", async () => {
    const { element } = await mount(["Novel"]);

    await mark(element, SELECTED, "Novela");
    await arrow(element, ADD);
    expect(texts(element, SELECTED)).toEqual(["Novela"]);
    expect(pressed(element, SELECTED, "Novela")).toBe("true");

    await mark(element, AVAILABLE, "Western");
    await arrow(element, ADD);
    expect(pressed(element, SELECTED, "Novela")).toBe("true");
    expect(pressed(element, SELECTED, "Western")).toBe("false");

    await mark(element, AVAILABLE, "Aventuras");
    await arrow(element, REMOVE);
    expect(pressed(element, AVAILABLE, "Aventuras")).toBe("true");
    expect(pressed(element, AVAILABLE, "Novela")).toBe("false");
    expect(texts(element, SELECTED)).toEqual(["Western"]);

    await arrow(element, REMOVE);
    expect(texts(element, SELECTED)).toEqual(["Western"]);
    expect(pressed(element, AVAILABLE, "Aventuras")).toBe("true");
  });

  // T8
  it("counts the listed tags and every marked one in the headers", async () => {
    const { element } = await mount(["Novel"]);
    expect(headers(element)).toEqual(["Disponibles (4)", "Seleccionadas (1)"]);

    await mark(element, AVAILABLE, "Western");
    await mark(element, SELECTED, "Novela");
    expect(headers(element)).toEqual([
      "Disponibles (4) · 1 marcada",
      "Seleccionadas (1) · 1 marcada"
    ]);

    await mark(element, AVAILABLE, "Aventuras");
    await type(element, "e");
    expect(headers(element)[0]).toBe("Disponibles (4) · 2 marcadas");

    await type(element, "west");
    expect(headers(element)[0]).toBe("Disponibles (1) · 2 marcadas");
  });

  // T9
  it("fires «accept» with the selected values in the order of the options", async () => {
    const { element, accept, close } = await mount(["Western"]);

    await mark(element, AVAILABLE, "Aventuras");
    await arrow(element, ADD);
    await mark(element, AVAILABLE, "Novela");
    await click(buttonByText(element, "Aceptar"));

    expect(accept).toHaveBeenCalledTimes(1);
    expect(accept.mock.calls[0][0].detail).toEqual({
      value: ["Adventure", "Western"]
    });
    expect(close).not.toHaveBeenCalled();
  });

  // T9
  it("fires «close» with «Cancelar» or Escape, even outside the controls, and nothing on an outside click", async () => {
    const { element, accept, close } = await mount(["Novel"]);

    await click(find(element, ".overlay"));
    await click(document.body);
    expect(close).not.toHaveBeenCalled();

    await click(buttonByText(element, "Cancelar"));
    expect(close).toHaveBeenCalledTimes(1);

    await escape(search(element));
    expect(close).toHaveBeenCalledTimes(2);

    await escape(document.body);
    expect(close).toHaveBeenCalledTimes(3);
    expect(accept).not.toHaveBeenCalled();

    document.body.removeChild(element);
    await escape(document.body);
    expect(close).toHaveBeenCalledTimes(3);
  });
});
