import { createElement } from "lwc";
import FindCovers from "c/findCovers";
import findCovers from "@salesforce/apex/FindCoversController.findCovers";

jest.mock(
  "@salesforce/apex/FindCoversController.findCovers",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// The Jest stub of ShowToastEvent does not export its event name.
const TOAST_EVENT = "lightning__showtoast";
const BOOK_ID = "a00000000000001AAA";
const NONE_FOUND =
  "No se ha encontrado portada para las ediciones de este libro.";
const NOTHING_TO_SEARCH =
  "Este libro no tiene ediciones con ISBN y sin portada.";
const INCOMPLETE =
  "No se ha podido completar la búsqueda. Puedes intentarlo otra vez.";
const SEARCHING = "Buscando portadas…";

async function flushPromises() {
  await Array.from({ length: 10 }).reduce(
    (chain) => chain.then(() => {}),
    Promise.resolve()
  );
}

function mount() {
  const element = createElement("c-find-covers", { is: FindCovers });
  element.recordId = BOOK_ID;
  const onToast = jest.fn();
  element.addEventListener(TOAST_EVENT, onToast);
  document.body.appendChild(element);
  return { element, onToast };
}

function toasts(onToast) {
  return onToast.mock.calls.map(([event]) => event.detail);
}

function toast(title, variant) {
  return { title, variant, mode: "dismissible" };
}

// The searching notice comes first, then the result.
function expectToast(onToast, title, variant) {
  expect(toasts(onToast)).toEqual([
    toast(SEARCHING, "info"),
    toast(title, variant)
  ]);
}

describe("c-find-covers", () => {
  beforeEach(() => {
    findCovers.mockReset();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  // C8
  it.each([
    [3, 2, true, "Portadas encontradas: 2 de 3.", "success"],
    [2, 0, false, NONE_FOUND, "info"],
    [0, 0, false, NOTHING_TO_SEARCH, "info"],
    [2, 0, true, INCOMPLETE, "warning"]
  ])(
    "with searched %i, found %i and incomplete %s shows «%s»",
    async (searched, found, incomplete, title, variant) => {
      findCovers.mockResolvedValue({ searched, found, incomplete });
      const { element, onToast } = mount();

      element.invoke();
      await flushPromises();

      expect(findCovers).toHaveBeenCalledTimes(1);
      expect(findCovers).toHaveBeenCalledWith({ bookId: BOOK_ID });
      expectToast(onToast, title, variant);
    }
  );

  // C9
  it("shows the incomplete search message when the Apex call fails", async () => {
    findCovers.mockRejectedValue(new Error("fallo"));
    const { element, onToast } = mount();

    element.invoke();
    await flushPromises();

    expectToast(onToast, INCOMPLETE, "warning");
  });

  // C10
  it("ignores a second click while searching and searches again afterwards", async () => {
    let resolve;
    findCovers.mockReturnValueOnce(
      new Promise((res) => {
        resolve = res;
      })
    );
    findCovers.mockResolvedValue({ searched: 0, found: 0, incomplete: false });
    const { element, onToast } = mount();

    element.invoke();
    // AC4: the notice shows before the search ends.
    expect(toasts(onToast)).toEqual([toast(SEARCHING, "info")]);
    element.invoke();
    await flushPromises();
    expect(findCovers).toHaveBeenCalledTimes(1);
    // AC5: the second click shows no other notice.
    expect(onToast).toHaveBeenCalledTimes(1);

    resolve({ searched: 0, found: 0, incomplete: false });
    await flushPromises();
    element.invoke();
    await flushPromises();
    expect(findCovers).toHaveBeenCalledTimes(2);
  });
});
