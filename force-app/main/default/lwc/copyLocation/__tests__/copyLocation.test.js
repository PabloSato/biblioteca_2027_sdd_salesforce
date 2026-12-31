import { createElement } from "lwc";
import CopyLocation from "c/copyLocation";
import createOption from "@salesforce/apex/NewBookController.createOption";

jest.mock(
  "@salesforce/apex/NewBookController.createOption",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const NEW_ID = "a0Z000000000001AAA";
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
const MISSING = "Falta la ubicación de la copia.";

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

const EMPTY = { houseId: "", roomId: "", bookcaseId: "", shelfId: "" };
const FULL = {
  houseId: HOUSE_1,
  roomId: ROOM_1,
  bookcaseId: BOOKCASE_1,
  shelfId: SHELF_1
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
  const element = createElement("c-copy-location", { is: CopyLocation });
  Object.assign(
    element,
    {
      houses: HOUSES,
      rooms: ROOMS,
      bookcases: BOOKCASES,
      shelves: SHELVES,
      value: EMPTY,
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

// Each helper asserts that the native element exists, so a missing one fails on an assertion.
function labelControl(element, text) {
  const label = Array.from(element.shadowRoot.querySelectorAll("label")).find(
    (l) => normalize(l.textContent) === text
  );
  expect(label).toBeDefined();
  expect(label.control).not.toBeNull();
  return label.control;
}

function newButton(element, ariaLabel) {
  const button = element.shadowRoot.querySelector(
    `button[aria-label='${ariaLabel}']`
  );
  expect(button).not.toBeNull();
  return button;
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

function errorCount(element) {
  return normalize(element.shadowRoot.textContent).split(MISSING).length - 1;
}

// The dialog is a child component: its elements live in its own shadow root.
function dialogOf(element) {
  const dialog = element.shadowRoot.querySelector("c-create-dialog");
  return dialog ? dialog.shadowRoot.querySelector("[role='dialog']") : null;
}

function dialogText(element) {
  return normalize(dialogOf(element).textContent);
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

async function setValue(element, value) {
  element.value = value;
  await flushPromises();
}

async function openDialog(element, ariaLabel) {
  await click(newButton(element, ariaLabel));
  expect(dialogOf(element)).not.toBeNull();
}

async function create(element, name) {
  await type(dialogControl(element, "Nombre *"), name);
  await click(dialogButton(element, "Crear"));
}

describe("c-copy-location", () => {
  beforeEach(() => {
    createOption.mockReset();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // L1
  it("shows the houses and leaves the lower levels disabled while nothing is chosen", async () => {
    const { element } = await mount();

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
    expect(newButton(element, "Nueva casa").disabled).toBe(false);
    expect(newButton(element, "Nueva habitación").disabled).toBe(true);
    expect(newButton(element, "Nueva estantería").disabled).toBe(true);
    expect(newButton(element, "Nueva balda").disabled).toBe(true);
  });

  // L1
  it("tells which level was chosen, with the lower ones empty, and enables the next one only with its children", async () => {
    const { element, changed } = await mount();

    await choose(labelControl(element, "Casa *"), HOUSE_1);

    expect(changed).toHaveBeenCalledTimes(1);
    expect(changed.mock.calls[0][0].bubbles).toBe(false);
    expect(changed.mock.calls[0][0].detail.value).toEqual({
      ...EMPTY,
      houseId: HOUSE_1
    });

    await setValue(element, { ...EMPTY, houseId: HOUSE_1 });
    const room = labelControl(element, "Habitación *");
    expect(room.disabled).toBe(false);
    expect(optionTexts(room)).toEqual([
      "Elige una habitación",
      "Salón",
      "Despacho"
    ]);
    expect(selectedText(room)).toBe("Elige una habitación");
    expect(newButton(element, "Nueva habitación").disabled).toBe(false);
    expect(labelControl(element, "Estantería *").disabled).toBe(true);

    // One single option is not chosen automatically either.
    await setValue(element, { ...EMPTY, houseId: HOUSE_2 });
    expect(optionTexts(labelControl(element, "Habitación *"))).toEqual([
      "Elige una habitación",
      "Estudio"
    ]);
    expect(selectedText(labelControl(element, "Habitación *"))).toBe(
      "Elige una habitación"
    );

    await setValue(element, { ...EMPTY, houseId: HOUSE_1, roomId: ROOM_1 });
    const bookcase = labelControl(element, "Estantería *");
    expect(optionTexts(bookcase)).toEqual([
      "Elige una estantería",
      "Estantería roja",
      "Estantería azul"
    ]);
    expect(newButton(element, "Nueva estantería").disabled).toBe(false);
    expect(labelControl(element, "Balda *").disabled).toBe(true);

    await setValue(element, {
      houseId: HOUSE_1,
      roomId: ROOM_1,
      bookcaseId: BOOKCASE_1,
      shelfId: ""
    });
    const shelf = labelControl(element, "Balda *");
    expect(optionTexts(shelf)).toEqual([
      "Elige una balda",
      "Balda alta",
      "Balda baja"
    ]);
    expect(selectedText(shelf)).toBe("Elige una balda");
    expect(newButton(element, "Nueva balda").disabled).toBe(false);
  });

  // L1
  it("empties the levels below when a level changes or goes back to «Elige…»", async () => {
    const { element, changed } = await mount({ value: FULL });

    await choose(labelControl(element, "Casa *"), HOUSE_2);
    expect(changed.mock.calls[0][0].detail.value).toEqual({
      ...EMPTY,
      houseId: HOUSE_2
    });

    await choose(labelControl(element, "Habitación *"), "");
    expect(changed.mock.calls[1][0].detail.value).toEqual({
      ...EMPTY,
      houseId: HOUSE_1
    });

    await choose(labelControl(element, "Estantería *"), BOOKCASE_2);
    expect(changed.mock.calls[2][0].detail.value).toEqual({
      houseId: HOUSE_1,
      roomId: ROOM_1,
      bookcaseId: BOOKCASE_2,
      shelfId: ""
    });

    await choose(labelControl(element, "Balda *"), SHELF_2);
    expect(changed.mock.calls[3][0].detail.value).toEqual({
      ...FULL,
      shelfId: SHELF_2
    });

    await choose(labelControl(element, "Casa *"), "");
    expect(changed.mock.calls[4][0].detail.value).toEqual(EMPTY);
    await setValue(element, EMPTY);
    expect(selectedText(labelControl(element, "Casa *"))).toBe(
      "Elige una casa"
    );
    const room = labelControl(element, "Habitación *");
    expect(room.disabled).toBe(true);
    expect(selectedText(room)).toBe("Elige antes la casa");
    expect(labelControl(element, "Estantería *").disabled).toBe(true);
    expect(labelControl(element, "Balda *").disabled).toBe(true);
  });

  // L2
  it("marks only the first unchosen level when validating without a shelf, and returns true with one", async () => {
    const { element } = await mount();

    expect(element.validate()).toBe(false);
    await flushPromises();
    expect(isMarked(element, "Casa *")).toBe(true);
    expect(isMarked(element, "Habitación *")).toBe(false);
    expect(isMarked(element, "Estantería *")).toBe(false);
    expect(isMarked(element, "Balda *")).toBe(false);
    expect(errorCount(element)).toBe(1);

    await setValue(element, { ...EMPTY, houseId: HOUSE_1, roomId: ROOM_1 });
    expect(element.validate()).toBe(false);
    await flushPromises();
    expect(isMarked(element, "Casa *")).toBe(false);
    expect(isMarked(element, "Estantería *")).toBe(true);
    expect(isMarked(element, "Balda *")).toBe(false);
    expect(errorCount(element)).toBe(1);

    await setValue(element, FULL);
    expect(element.validate()).toBe(true);
    await flushPromises();
    ["Casa *", "Habitación *", "Estantería *", "Balda *"].forEach((label) =>
      expect(isMarked(element, label)).toBe(false)
    );
    expect(errorCount(element)).toBe(0);
  });

  // L2
  it("removes the mark when a level changes", async () => {
    const { element } = await mount();
    element.validate();
    await flushPromises();
    expect(isMarked(element, "Casa *")).toBe(true);

    await choose(labelControl(element, "Casa *"), HOUSE_1);

    expect(isMarked(element, "Casa *")).toBe(false);
    expect(errorCount(element)).toBe(0);
  });

  // L2
  it("removes the mark when the missing level is created", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Casa Oeste",
      error: null,
      options: [...HOUSES, { label: "Casa Oeste", value: NEW_ID }]
    });
    const { element } = await mount();
    element.validate();
    await flushPromises();
    expect(isMarked(element, "Casa *")).toBe(true);

    await openDialog(element, "Nueva casa");
    await create(element, "casa oeste");

    expect(isMarked(element, "Casa *")).toBe(false);
    expect(errorCount(element)).toBe(0);
  });

  // C2
  it("removes the mark and closes the dialog with reset(), without changing the value or telling anyone", async () => {
    const value = { ...EMPTY, houseId: HOUSE_1 };
    const { element, changed, optionsChanged } = await mount({ value });
    element.validate();
    await flushPromises();
    await openDialog(element, "Nueva habitación");
    expect(isMarked(element, "Habitación *")).toBe(true);

    expect(typeof element.reset).toBe("function");
    element.reset();
    await flushPromises();

    expect(isMarked(element, "Habitación *")).toBe(false);
    expect(errorCount(element)).toBe(0);
    expect(dialogOf(element)).toBeNull();
    expect(element.value).toEqual(value);
    expect(changed).not.toHaveBeenCalled();
    expect(optionsChanged).not.toHaveBeenCalled();
  });

  // A2
  it.each([
    ["Nueva casa", "houses", { label: "Nueva", value: NEW_ID }, HOUSES.length],
    [
      "Nueva habitación",
      "rooms",
      { label: "Nueva", value: NEW_ID, parentId: HOUSE_1 },
      ROOMS.length
    ],
    [
      "Nueva estantería",
      "bookcases",
      { label: "Nueva", value: NEW_ID, parentId: ROOM_1 },
      BOOKCASES.length
    ],
    [
      "Nueva balda",
      "shelves",
      { label: "Nueva", value: NEW_ID, parentId: BOOKCASE_1 },
      SHELVES.length
    ]
  ])(
    "tells the list and chooses nothing when «%s» ends after reset() closed its window",
    async (label, list, record, previousLength) => {
      let resolve;
      createOption.mockReturnValue(
        new Promise((done) => {
          resolve = done;
        })
      );
      const { element, changed, optionsChanged } = await mount({ value: FULL });
      await openDialog(element, label);
      await create(element, "nueva");
      element.reset();
      await flushPromises();

      // The org returns the records under the same parent; a house list is the whole one.
      const siblings = {
        houses: HOUSES,
        rooms: ROOMS,
        bookcases: BOOKCASES,
        shelves: SHELVES
      }[list].filter(
        (o) => list === "houses" || o.parentId === record.parentId
      );
      resolve({
        id: NEW_ID,
        name: "Nueva",
        error: null,
        options: [...siblings, record]
      });
      await flushPromises();

      expect(optionsChanged).toHaveBeenCalledTimes(1);
      const detail = optionsChanged.mock.calls[0][0].detail;
      expect(detail.name).toBe(list);
      expect(detail.options).toHaveLength(previousLength + 1);
      expect(detail.options).toContainEqual(record);
      expect(changed).not.toHaveBeenCalled();
    }
  );

  // A5
  it("closes the window and chooses the house created while the screen was disconnected", async () => {
    let resolve;
    createOption.mockReturnValue(
      new Promise((done) => {
        resolve = done;
      })
    );
    const { element, changed } = await mount();
    await openDialog(element, "Nueva casa");
    await create(element, "nueva");
    element.remove();

    resolve({
      id: NEW_ID,
      name: "Nueva",
      error: null,
      options: [...HOUSES, { label: "Nueva", value: NEW_ID }]
    });
    await flushPromises();
    document.body.appendChild(element);
    await flushPromises();

    expect(dialogOf(element)).toBeNull();
    expect(changed).toHaveBeenCalledTimes(1);
    expect(changed.mock.calls[0][0].detail.value.houseId).toBe(NEW_ID);
  });

  // L3
  it("opens the dialog of room, bookcase and shelf with the path of what is chosen above, the note and the level above as parent", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Balda nueva",
      error: null,
      options: [{ label: "Balda nueva", value: NEW_ID, parentId: BOOKCASE_1 }]
    });
    const { element } = await mount({ value: FULL });

    await openDialog(element, "Nueva habitación");
    expect(normalize(dialogOf(element).querySelector("h2").textContent)).toBe(
      "Nueva habitación"
    );
    expect(dialogText(element)).toContain("En: Casa Norte");
    expect(dialogText(element)).not.toContain("Salón");
    expect(dialogText(element)).toContain(NOTE);
    await click(dialogButton(element, "Cancelar"));
    expect(dialogOf(element)).toBeNull();

    await openDialog(element, "Nueva estantería");
    expect(normalize(dialogOf(element).querySelector("h2").textContent)).toBe(
      "Nueva estantería"
    );
    expect(dialogText(element)).toContain("En: Casa Norte › Salón");
    expect(dialogText(element)).not.toContain("Estantería roja");
    await click(dialogButton(element, "Cancelar"));

    await openDialog(element, "Nueva balda");
    expect(normalize(dialogOf(element).querySelector("h2").textContent)).toBe(
      "Nueva balda"
    );
    expect(dialogText(element)).toContain(
      "En: Casa Norte › Salón › Estantería roja"
    );
    expect(dialogText(element)).toContain(NOTE);
    await create(element, "balda nueva");
    expect(createOption).toHaveBeenCalledTimes(1);
    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Shelf__c",
      name: "balda nueva",
      parentId: BOOKCASE_1
    });
  });

  // L3
  it("opens the dialog of the house without a path", async () => {
    const { element } = await mount({ value: FULL });

    await openDialog(element, "Nueva casa");

    expect(normalize(dialogOf(element).querySelector("h2").textContent)).toBe(
      "Nueva casa"
    );
    expect(dialogText(element)).not.toContain("En: ");
    expect(dialogText(element)).toContain(NOTE);
  });

  // L4
  it("closes the dialog and tells the new list and the new house, with the lower levels empty", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Casa Oeste",
      error: null,
      options: [...HOUSES, { label: "Casa Oeste", value: NEW_ID }]
    });
    const { element, changed, optionsChanged } = await mount({ value: FULL });

    await openDialog(element, "Nueva casa");
    await create(element, "casa oeste");

    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "House__c",
      name: "casa oeste",
      parentId: null
    });
    expect(dialogOf(element)).toBeNull();
    expect(optionsChanged).toHaveBeenCalledTimes(1);
    expect(optionsChanged.mock.calls[0][0].bubbles).toBe(false);
    expect(optionsChanged.mock.calls[0][0].detail).toEqual({
      name: "houses",
      options: [...HOUSES, { label: "Casa Oeste", value: NEW_ID }]
    });
    expect(changed).toHaveBeenCalledTimes(1);
    expect(changed.mock.calls[0][0].detail.value).toEqual({
      ...EMPTY,
      houseId: NEW_ID
    });
    expect(optionsChanged.mock.invocationCallOrder[0]).toBeLessThan(
      changed.mock.invocationCallOrder[0]
    );
  });

  // L4
  it("replaces only the rooms of that house in the list it tells and chooses the new one", async () => {
    createOption.mockResolvedValue({
      id: NEW_ID,
      name: "Terraza",
      error: null,
      options: [
        { label: "Salón", value: ROOM_1, parentId: HOUSE_1 },
        { label: "Terraza", value: NEW_ID, parentId: HOUSE_1 }
      ]
    });
    const { element, changed, optionsChanged } = await mount({
      value: { ...EMPTY, houseId: HOUSE_1 }
    });

    await openDialog(element, "Nueva habitación");
    await create(element, "terraza");

    expect(createOption).toHaveBeenCalledWith({
      objectApiName: "Room__c",
      name: "terraza",
      parentId: HOUSE_1
    });
    expect(dialogOf(element)).toBeNull();
    expect(optionsChanged).toHaveBeenCalledTimes(1);
    const detail = optionsChanged.mock.calls[0][0].detail;
    expect(detail.name).toBe("rooms");
    const byValue = (a, b) => a.value.localeCompare(b.value);
    expect([...detail.options].sort(byValue)).toEqual(
      [
        { label: "Estudio", value: ROOM_3, parentId: HOUSE_2 },
        { label: "Salón", value: ROOM_1, parentId: HOUSE_1 },
        { label: "Terraza", value: NEW_ID, parentId: HOUSE_1 }
      ].sort(byValue)
    );
    expect(changed).toHaveBeenCalledTimes(1);
    expect(changed.mock.calls[0][0].detail.value).toEqual({
      ...EMPTY,
      houseId: HOUSE_1,
      roomId: NEW_ID
    });
    expect(optionsChanged.mock.invocationCallOrder[0]).toBeLessThan(
      changed.mock.invocationCallOrder[0]
    );
  });

  // L4
  it("tells the bookcases and the shelves lists with the name of the level and chooses the new record", async () => {
    createOption.mockResolvedValueOnce({
      id: NEW_ID,
      name: "Estantería nueva",
      error: null,
      options: [{ label: "Estantería nueva", value: NEW_ID, parentId: ROOM_2 }]
    });
    const { element, changed, optionsChanged } = await mount({
      value: { ...EMPTY, houseId: HOUSE_1, roomId: ROOM_2 }
    });

    await openDialog(element, "Nueva estantería");
    await create(element, "estantería nueva");

    expect(optionsChanged.mock.calls[0][0].detail.name).toBe("bookcases");
    expect(optionsChanged.mock.calls[0][0].detail.options).toHaveLength(4);
    expect(changed.mock.calls[0][0].detail.value).toEqual({
      houseId: HOUSE_1,
      roomId: ROOM_2,
      bookcaseId: NEW_ID,
      shelfId: ""
    });

    createOption.mockResolvedValueOnce({
      id: NEW_ID,
      name: "Balda nueva",
      error: null,
      options: [{ label: "Balda nueva", value: NEW_ID, parentId: BOOKCASE_2 }]
    });
    await setValue(element, { ...FULL, bookcaseId: BOOKCASE_2, shelfId: "" });
    await openDialog(element, "Nueva balda");
    await create(element, "balda nueva");

    expect(optionsChanged.mock.calls[1][0].detail.name).toBe("shelves");
    expect(optionsChanged.mock.calls[1][0].detail.options).toHaveLength(4);
    expect(changed.mock.calls[1][0].detail.value).toEqual({
      houseId: HOUSE_1,
      roomId: ROOM_1,
      bookcaseId: BOOKCASE_2,
      shelfId: NEW_ID
    });
  });

  // L4
  it("disables the four «Nueva» buttons with `disabled`", async () => {
    const { element } = await mount({ value: FULL });
    const names = [
      "Nueva casa",
      "Nueva habitación",
      "Nueva estantería",
      "Nueva balda"
    ];
    names.forEach((name) =>
      expect(newButton(element, name).disabled).toBe(false)
    );

    element.disabled = true;
    await flushPromises();

    names.forEach((name) =>
      expect(newButton(element, name).disabled).toBe(true)
    );
  });

  // L5
  it("shows what it receives in the four dropdowns, enabled, and any new value from outside", async () => {
    const { element } = await mount({ value: FULL });

    const levels = ["Casa *", "Habitación *", "Estantería *", "Balda *"];
    levels.forEach((label) =>
      expect(labelControl(element, label).disabled).toBe(false)
    );
    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Norte");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Salón");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería roja"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda alta");

    await setValue(element, {
      houseId: HOUSE_2,
      roomId: ROOM_3,
      bookcaseId: BOOKCASE_3,
      shelfId: SHELF_3
    });

    expect(selectedText(labelControl(element, "Casa *"))).toBe("Casa Sur");
    expect(selectedText(labelControl(element, "Habitación *"))).toBe("Estudio");
    expect(selectedText(labelControl(element, "Estantería *"))).toBe(
      "Estantería verde"
    );
    expect(selectedText(labelControl(element, "Balda *"))).toBe("Balda única");
  });
});
