import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
import AddRecords from "c/addRecords";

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

function mount() {
  const element = createElement("c-add-records", { is: AddRecords });
  document.body.appendChild(element);
  return element;
}

function buttons(element) {
  return Array.from(element.shadowRoot.querySelectorAll("button"));
}

describe("c-add-records", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  // A1
  it("shows the title and the three buttons in order, none with a title", () => {
    const element = mount();

    const heading = element.shadowRoot.querySelector("h2");
    expect(heading.textContent.trim()).toBe("Añadir");

    const list = buttons(element);
    expect(list.map((b) => b.textContent.trim())).toEqual([
      "Nuevo libro",
      "Nueva edición",
      "Nueva copia"
    ]);
    list.forEach((b) => {
      expect(b.hasAttribute("title")).toBe(false);
      expect(b.hasAttribute("aria-label")).toBe(false);
      expect(b.hasAttribute("aria-describedby")).toBe(false);
    });
  });

  // A2
  it("enables «Nueva edición» and opens the «Nueva edición» screen from it", () => {
    const element = mount();
    const [newBook, newEdition] = buttons(element);

    expect(newBook.disabled).toBeFalsy();
    expect(newEdition.disabled).toBeFalsy();

    newEdition.click();

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__component",
      attributes: { componentName: "c__newEdition" }
    });
  });

  // A2
  it("opens the «Nuevo libro» screen from «Nuevo libro»", () => {
    const element = mount();
    const newBook = buttons(element)[0];

    newBook.click();

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__component",
      attributes: { componentName: "c__newBook" }
    });
  });

  // A3
  it("opens the standard new Copy form from «Nueva copia»", () => {
    const element = mount();
    const newCopy = buttons(element)[2];

    expect(newCopy.disabled).toBeFalsy();

    newCopy.click();

    expect(navigate).toHaveBeenCalledTimes(1);
    expect(navigate).toHaveBeenCalledWith({
      type: "standard__objectPage",
      attributes: { objectApiName: "Copy__c", actionName: "new" }
    });
  });
});
