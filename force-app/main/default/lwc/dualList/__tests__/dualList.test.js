import { createElement } from "lwc";
import DualList from "c/dualList";

const OPTIONS = [
  { label: "Aventuras", value: "Adventure" },
  { label: "Ciencia ficción", value: "SciFi" },
  { label: "Clásico", value: "Classic" },
  { label: "Fantasía", value: "Fantasy" }
];

const AVAILABLE = "Etiquetas: disponibles";
const SELECTED = "Etiquetas: seleccionadas";
const ADD = "Pasar a seleccionadas";
const REMOVE = "Quitar de seleccionadas";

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
  const element = createElement("c-dual-list", { is: DualList });
  element.label = "Etiquetas";
  element.selectedLabel = "Seleccionadas";
  element.addLabel = ADD;
  element.removeLabel = REMOVE;
  element.options = OPTIONS;
  element.value = value;
  const onChange = jest.fn();
  element.addEventListener("change", onChange);
  document.body.appendChild(element);
  await flushPromises();
  return { element, onChange };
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

function arrow(element, label) {
  const button = element.shadowRoot.querySelector(
    `button[aria-label='${label}']`
  );
  expect(button).not.toBeNull();
  return button;
}

function pressedCount(element) {
  return element.shadowRoot.querySelectorAll("[aria-pressed='true']").length;
}

async function click(control) {
  control.click();
  await flushPromises();
}

describe("c-dual-list", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("shows the title, the headers and every option in the order of the metadata", async () => {
    const { element } = await mount(["Fantasy"]);

    expect(normalize(element.shadowRoot.textContent)).toContain("Etiquetas");
    expect(normalize(element.shadowRoot.textContent)).toContain("Disponibles");
    expect(normalize(element.shadowRoot.textContent)).toContain(
      "Seleccionadas"
    );
    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);
  });

  // D1
  it("marks a value when pressed and unmarks it when pressed again, in one or both lists", async () => {
    const { element } = await mount(["Fantasy"]);
    const pressed = (group, text) =>
      groupItem(element, group, text).getAttribute("aria-pressed");

    await click(groupItem(element, AVAILABLE, "Clásico"));
    expect(pressed(AVAILABLE, "Clásico")).toBe("true");
    expect(groupItem(element, AVAILABLE, "Clásico").className).toContain(
      "item_marked"
    );

    await click(groupItem(element, AVAILABLE, "Clásico"));
    expect(pressed(AVAILABLE, "Clásico")).toBe("false");
    expect(groupItem(element, AVAILABLE, "Clásico").className).not.toContain(
      "item_marked"
    );

    await click(groupItem(element, AVAILABLE, "Aventuras"));
    await click(groupItem(element, AVAILABLE, "Clásico"));
    await click(groupItem(element, SELECTED, "Fantasía"));
    expect(pressedCount(element)).toBe(3);
  });

  // D2
  it("moves every marked value with ▶ and ◀ keeping the order of the metadata", async () => {
    const { element, onChange } = await mount();

    // Two marked values go to the right, in the order of the metadata.
    await click(groupItem(element, AVAILABLE, "Fantasía"));
    await click(groupItem(element, AVAILABLE, "Ciencia ficción"));
    await click(arrow(element, ADD));
    expect(groupTexts(element, AVAILABLE)).toEqual(["Aventuras", "Clásico"]);
    expect(groupTexts(element, SELECTED)).toEqual([
      "Ciencia ficción",
      "Fantasía"
    ]);
    expect(pressedCount(element)).toBe(0);
    expect(onChange).toHaveBeenCalledTimes(1);
    expect(onChange.mock.calls[0][0].detail.value).toEqual([
      "SciFi",
      "Fantasy"
    ]);

    // ◀ gives the value back at its original position.
    await click(groupItem(element, SELECTED, "Ciencia ficción"));
    await click(arrow(element, REMOVE));
    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);
    expect(pressedCount(element)).toBe(0);
    expect(onChange).toHaveBeenCalledTimes(2);
    expect(onChange.mock.calls[1][0].detail.value).toEqual(["Fantasy"]);

    // The values sent follow the metadata, not the order they were moved in.
    await click(groupItem(element, AVAILABLE, "Clásico"));
    await click(groupItem(element, AVAILABLE, "Aventuras"));
    await click(arrow(element, ADD));
    expect(onChange.mock.calls[2][0].detail.value).toEqual([
      "Adventure",
      "Classic",
      "Fantasy"
    ]);
  });

  // D3
  it("does nothing and fires no change when the origin list has nothing marked", async () => {
    const { element, onChange } = await mount(["Fantasy"]);

    await click(arrow(element, ADD));
    await click(arrow(element, REMOVE));
    expect(onChange).not.toHaveBeenCalled();

    // ▶ with nothing marked in «Disponibles» does nothing, even if the right list has marks.
    await click(groupItem(element, SELECTED, "Fantasía"));
    await click(arrow(element, ADD));
    expect(onChange).not.toHaveBeenCalled();
    expect(groupTexts(element, AVAILABLE)).toEqual([
      "Aventuras",
      "Ciencia ficción",
      "Clásico"
    ]);
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);
    expect(
      groupItem(element, SELECTED, "Fantasía").getAttribute("aria-pressed")
    ).toBe("true");

    // ◀ with nothing marked in the right list does nothing, even if «Disponibles» has marks.
    await click(groupItem(element, SELECTED, "Fantasía"));
    await click(groupItem(element, AVAILABLE, "Clásico"));
    await click(arrow(element, REMOVE));
    expect(onChange).not.toHaveBeenCalled();
    expect(groupTexts(element, SELECTED)).toEqual(["Fantasía"]);
  });

  it("drops the marks when the value is set from outside", async () => {
    const { element } = await mount();
    await click(groupItem(element, AVAILABLE, "Clásico"));
    expect(pressedCount(element)).toBe(1);

    element.value = ["Adventure"];
    await flushPromises();

    expect(pressedCount(element)).toBe(0);
    expect(groupTexts(element, SELECTED)).toEqual(["Aventuras"]);
  });
});
