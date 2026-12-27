import { createElement } from "lwc";
import CreateDialog from "c/createDialog";
import createOption from "@salesforce/apex/NewBookController.createOption";

jest.mock(
  "@salesforce/apex/NewBookController.createOption",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const NEW_ID = "a0Z000000000001AAA";
const UNIVERSE_VERNE = "a04000000000001AAA";
const UNIVERSE_WELLS = "a04000000000002AAA";
const PARENT_ID = "a06000000000001AAA";
const NOTE = "Se crea ahora y se queda aunque canceles el libro.";
const CREATE_ERROR = "No se ha podido crear. Inténtalo de nuevo.";
const UNIVERSES = [
  { label: "Universo Verne", value: UNIVERSE_VERNE },
  { label: "Universo Wells", value: UNIVERSE_WELLS }
];
const CREATED = {
  id: NEW_ID,
  name: "Balda nueva",
  error: null,
  options: [{ label: "Balda nueva", value: NEW_ID, parentId: PARENT_ID }]
};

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

// Mounts the dialog the way its owner does: with its properties set before it is
// connected, and listening to its two events.
async function mount(props = {}) {
  const element = createElement("c-create-dialog", { is: CreateDialog });
  Object.assign(
    element,
    {
      heading: "Nueva balda",
      objectApiName: "Shelf__c",
      note: NOTE
    },
    props
  );
  const created = jest.fn();
  const closed = jest.fn();
  element.addEventListener("created", created);
  element.addEventListener("close", closed);
  document.body.appendChild(element);
  await flushPromises();
  return { element, created, closed };
}

function dialogOf(element) {
  return element.shadowRoot.querySelector("[role='dialog']");
}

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

function optionTexts(selectElement) {
  return Array.from(selectElement.options).map((o) => normalize(o.textContent));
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

function escape(element) {
  dialogOf(element).dispatchEvent(
    new KeyboardEvent("keydown", { key: "Escape", bubbles: true })
  );
  return flushPromises();
}

describe("c-create-dialog", () => {
  beforeEach(() => {
    createOption.mockReset();
    createOption.mockResolvedValue(CREATED);
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // G1
  it("shows the title, the name with its value and focus, the note and the two buttons", async () => {
    const { element } = await mount({ name: "Propuesto" });

    const dialog = dialogOf(element);
    expect(dialog.getAttribute("aria-modal")).toBe("true");
    expect(normalize(dialog.querySelector("h2").textContent)).toBe(
      "Nueva balda"
    );
    const name = labelControl(element, "Nombre *");
    expect(name.value).toBe("Propuesto");
    expect(element.shadowRoot.activeElement).toBe(name);
    expect(normalize(dialog.textContent)).toContain(NOTE);
    expect(
      Array.from(dialog.querySelectorAll("button")).map((b) =>
        normalize(b.textContent)
      )
    ).toEqual(["Cancelar", "Crear"]);
    expect(createOption).not.toHaveBeenCalled();
  });

  // G1
  it("starts with an empty name when none is given and shows the received note", async () => {
    const { element } = await mount({ note: "Otra nota." });

    expect(labelControl(element, "Nombre *").value).toBe("");
    const text = normalize(dialogOf(element).textContent);
    expect(text).toContain("Otra nota.");
    expect(text).not.toContain(NOTE);
  });

  // G1
  it("shows «En: {path}» only when there is a path", async () => {
    const withPath = await mount({ path: "Casa Norte › Salón" });
    expect(normalize(dialogOf(withPath.element).textContent)).toContain(
      "En: Casa Norte › Salón"
    );
    document.body.removeChild(withPath.element);

    const withoutPath = await mount();
    expect(normalize(dialogOf(withoutPath.element).textContent)).not.toContain(
      "En: "
    );
  });

  // G1
  it("offers «Universo» with «Sin universo» first only when it receives universe options", async () => {
    const without = await mount();
    expect(
      Array.from(without.element.shadowRoot.querySelectorAll("label")).map(
        (l) => normalize(l.textContent)
      )
    ).toEqual(["Nombre *"]);
    document.body.removeChild(without.element);

    const { element } = await mount({ universeOptions: UNIVERSES });
    expect(
      Array.from(element.shadowRoot.querySelectorAll("label")).map((l) =>
        normalize(l.textContent)
      )
    ).toEqual(["Nombre *", "Universo"]);
    const universe = labelControl(element, "Universo");
    expect(optionTexts(universe)).toEqual([
      "Sin universo",
      "Universo Verne",
      "Universo Wells"
    ]);
    expect(universe.value).toBe("");
  });

  // G2
  it("creates with the object, the written name and the parent, and fires «created» with what the org returns", async () => {
    const { element, created, closed } = await mount({
      parentId: PARENT_ID
    });
    await type(labelControl(element, "Nombre *"), "balda nueva");

    await click(buttonByText(element, "Crear"));

    expect(createOption).toHaveBeenCalledTimes(1);
    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Shelf__c",
      name: "balda nueva",
      parentId: PARENT_ID
    });
    expect(created).toHaveBeenCalledTimes(1);
    expect(created.mock.calls[0][0].detail).toEqual({
      id: NEW_ID,
      name: "Balda nueva",
      options: CREATED.options
    });
    expect(closed).not.toHaveBeenCalled();
  });

  // G2
  it("sends the written name as it is when the dialog came with a proposed one", async () => {
    const { element } = await mount({
      heading: "Nuevo autor",
      objectApiName: "Author__c",
      name: "Propuesto"
    });

    await click(buttonByText(element, "Crear"));

    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Author__c",
      name: "Propuesto",
      parentId: null
    });
  });

  // G2
  it("sends the chosen universe as the parent, or null without one", async () => {
    const { element } = await mount({
      heading: "Nueva saga",
      objectApiName: "Saga__c",
      universeOptions: UNIVERSES
    });
    await type(labelControl(element, "Nombre *"), "nueva saga");

    await click(buttonByText(element, "Crear"));

    expect(createOption).toHaveBeenLastCalledWith({
      objectApiName: "Saga__c",
      name: "nueva saga",
      parentId: null
    });

    // After creating, the dialog waits for its owner to close it: a new one is mounted.
    document.body.removeChild(element);
    const other = await mount({
      heading: "Nueva saga",
      objectApiName: "Saga__c",
      universeOptions: UNIVERSES
    });
    await type(labelControl(other.element, "Nombre *"), "otra");
    await choose(labelControl(other.element, "Universo"), UNIVERSE_WELLS);
    await click(buttonByText(other.element, "Crear"));

    expect(createOption).toHaveBeenLastCalledWith({
      objectApiName: "Saga__c",
      name: "otra",
      parentId: UNIVERSE_WELLS
    });
  });

  // G3
  it("stays open and shows the org message under the name, in red, without firing «created»", async () => {
    createOption.mockResolvedValueOnce({
      id: null,
      name: null,
      error: "Ya existe una saga con ese nombre.",
      options: null
    });
    const { element, created, closed } = await mount();
    const name = labelControl(element, "Nombre *");
    await type(name, "nemo");

    await click(buttonByText(element, "Crear"));

    expect(created).not.toHaveBeenCalled();
    expect(closed).not.toHaveBeenCalled();
    expect(dialogOf(element)).not.toBeNull();
    expect(normalize(dialogOf(element).textContent)).toContain(
      "Ya existe una saga con ese nombre."
    );
    expect(name.value).toBe("nemo");
    expect(name.getAttribute("aria-invalid")).toBe("true");
    expect(buttonByText(element, "Crear").disabled).toBe(false);
    expect(buttonByText(element, "Cancelar").disabled).toBe(false);
  });

  // G3
  it("shows the generic message when the org answers with no id and no error, or the call fails", async () => {
    createOption.mockResolvedValueOnce({
      id: null,
      name: null,
      error: null,
      options: null
    });
    const { element, created } = await mount();
    await type(labelControl(element, "Nombre *"), "algo");

    await click(buttonByText(element, "Crear"));

    expect(normalize(dialogOf(element).textContent)).toContain(CREATE_ERROR);
    expect(buttonByText(element, "Crear").disabled).toBe(false);

    createOption.mockRejectedValueOnce(new Error("boom"));
    await click(buttonByText(element, "Crear"));

    const text = normalize(dialogOf(element).textContent);
    expect(text).toContain(CREATE_ERROR);
    expect(text).not.toContain("boom");
    expect(labelControl(element, "Nombre *").getAttribute("aria-invalid")).toBe(
      "true"
    );
    expect(buttonByText(element, "Crear").disabled).toBe(false);
    expect(created).not.toHaveBeenCalled();
  });

  // G3
  it("replaces an org message with the generic one when the next try fails", async () => {
    createOption.mockResolvedValueOnce({
      id: null,
      name: null,
      error: "Ya existe una saga con ese nombre.",
      options: null
    });
    const { element } = await mount();
    await type(labelControl(element, "Nombre *"), "nemo");
    await click(buttonByText(element, "Crear"));

    createOption.mockRejectedValueOnce(new Error("boom"));
    await click(buttonByText(element, "Crear"));

    const text = normalize(dialogOf(element).textContent);
    expect(text).toContain(CREATE_ERROR);
    expect(text).not.toContain("Ya existe una saga");
  });

  // G4
  it("blocks both buttons and Escape while it creates and never creates twice", async () => {
    const pending = deferred();
    createOption.mockReturnValue(pending.promise);
    const { element, created, closed } = await mount();
    await type(labelControl(element, "Nombre *"), "nueva");

    await click(buttonByText(element, "Crear"));

    expect(buttonByText(element, "Crear").disabled).toBe(true);
    expect(buttonByText(element, "Cancelar").disabled).toBe(true);
    await click(buttonByText(element, "Crear"));
    await escape(element);
    expect(createOption).toHaveBeenCalledTimes(1);
    expect(closed).not.toHaveBeenCalled();
    expect(created).not.toHaveBeenCalled();

    pending.resolve(CREATED);
    await flushPromises();

    expect(created).toHaveBeenCalledTimes(1);
  });

  // G4
  it("fires «close» with «Cancelar» or Escape without calling the org", async () => {
    const { element, created, closed } = await mount();
    await type(labelControl(element, "Nombre *"), "algo");

    await click(buttonByText(element, "Cancelar"));

    expect(closed).toHaveBeenCalledTimes(1);

    await escape(element);

    expect(closed).toHaveBeenCalledTimes(2);
    expect(createOption).not.toHaveBeenCalled();
    expect(created).not.toHaveBeenCalled();
  });
});
