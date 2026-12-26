import { createElement } from "lwc";
import { navigate } from "lightning/navigation";
import LatestAdditions from "c/latestAdditions";
import getLatestBooks from "@salesforce/apex/LatestAdditionsController.getLatestBooks";
import getLatestEditions from "@salesforce/apex/LatestAdditionsController.getLatestEditions";
import getLatestCopies from "@salesforce/apex/LatestAdditionsController.getLatestCopies";

jest.mock(
  "@salesforce/apex/LatestAdditionsController.getLatestBooks",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/LatestAdditionsController.getLatestEditions",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/LatestAdditionsController.getLatestCopies",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// The stub of lightning/navigation that ships with sfdx-lwc-jest does not record the
// calls to Navigate, so the module is replaced by the same contract plus a `navigate`
// mock that records them (same approach as bookSearch.test.js).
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

const ERROR_TEXT =
  "No se han podido cargar los últimos añadidos. Inténtalo de nuevo.";

// Expected values come from the task spec, not from the component.
const TABS = [
  {
    label: "Libros",
    objectApiName: "Book__c",
    emptyText: "Todavía no hay libros.",
    mock: getLatestBooks
  },
  {
    label: "Ediciones",
    objectApiName: "Edition__c",
    emptyText: "Todavía no hay ediciones.",
    mock: getLatestEditions
  },
  {
    label: "Copias",
    objectApiName: "Copy__c",
    emptyText: "Todavía no hay copias.",
    mock: getLatestCopies
  }
];

function makeCards(prefix, count) {
  return Array.from({ length: count }, (_, i) => ({
    id: `a0100000000${prefix}${i + 1}AAA`,
    name: `${prefix} ${i + 1}`,
    coverUrl: `https://example.test/${prefix}-${i + 1}.jpg`
  }));
}

function answerAll() {
  getLatestBooks.mockResolvedValue(makeCards("B", 3));
  getLatestEditions.mockResolvedValue(makeCards("E", 2));
  getLatestCopies.mockResolvedValue(makeCards("C", 4));
}

// Lets every pending promise callback run.
async function flushPromises() {
  await Array.from({ length: 10 }).reduce(
    (chain) => chain.then(() => {}),
    Promise.resolve()
  );
}

function mount() {
  const element = createElement("c-latest-additions", { is: LatestAdditions });
  document.body.appendChild(element);
  return element;
}

function tabElement(element, label) {
  return Array.from(element.shadowRoot.querySelectorAll("lightning-tab")).find(
    (tab) => tab.label === label
  );
}

describe("c-latest-additions", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
    getLatestBooks.mockReset();
    getLatestEditions.mockReset();
    getLatestCopies.mockReset();
  });

  // J1
  test("shows the title, the three tabs in order, no forced active tab and calls each method once", async () => {
    answerAll();
    const element = mount();
    await flushPromises();

    expect(element.shadowRoot.querySelector("lightning-card").title).toBe(
      "Últimos añadidos"
    );
    const tabset = element.shadowRoot.querySelector("lightning-tabset");
    expect(tabset.activeTabValue).toBeFalsy();
    const tabs = Array.from(
      element.shadowRoot.querySelectorAll("lightning-tab")
    );
    expect(tabs.map((tab) => tab.label)).toEqual([
      "Libros",
      "Ediciones",
      "Copias"
    ]);
    expect(getLatestBooks).toHaveBeenCalledTimes(1);
    expect(getLatestEditions).toHaveBeenCalledTimes(1);
    expect(getLatestCopies).toHaveBeenCalledTimes(1);
  });

  // J2
  test.each(TABS)(
    "$label: shows one card per element, in order, with cover, text and link",
    async ({ label, objectApiName, mock }) => {
      answerAll();
      const cards = await mock();
      const element = mount();
      await flushPromises();

      const links = Array.from(
        tabElement(element, label).querySelectorAll("a")
      );
      expect(links).toHaveLength(cards.length);
      links.forEach((link, i) => {
        const img = link.querySelector("img");
        expect(img.src).toBe(cards[i].coverUrl);
        expect(img.alt).toBe(cards[i].name);
        expect(link.querySelector("p").textContent).toBe(cards[i].name);
        expect(link.getAttribute("href")).toBe(
          `/lightning/r/${objectApiName}/${cards[i].id}/view`
        );
      });
    }
  );

  // J3
  test.each(TABS)(
    "$label: clicking a card navigates to its record page",
    async ({ label, objectApiName, mock }) => {
      answerAll();
      const cards = await mock();
      const element = mount();
      await flushPromises();

      const links = tabElement(element, label).querySelectorAll("a");
      const click = new CustomEvent("click", {
        bubbles: true,
        cancelable: true
      });
      links[1].dispatchEvent(click);

      expect(click.defaultPrevented).toBe(true);
      expect(navigate).toHaveBeenCalledTimes(1);
      expect(navigate).toHaveBeenCalledWith({
        type: "standard__recordPage",
        attributes: {
          recordId: cards[1].id,
          objectApiName,
          actionName: "view"
        }
      });
    }
  );

  // J4
  test.each(TABS)(
    "$label: an empty list shows its text and no cards",
    async ({ label, emptyText, mock }) => {
      answerAll();
      mock.mockResolvedValue([]);
      const element = mount();
      await flushPromises();

      const tab = tabElement(element, label);
      expect(tab.querySelectorAll("a")).toHaveLength(0);
      expect(tab.querySelector("[role='alert']")).toBeNull();
      const texts = Array.from(tab.querySelectorAll("p")).map((p) =>
        p.textContent.trim()
      );
      expect(texts).toEqual([emptyText]);
    }
  );

  // J5
  test.each(TABS)(
    "$label: a failed call shows only the error alert; the other tabs keep their cards",
    async ({ label, mock }) => {
      answerAll();
      mock.mockRejectedValue(new Error("boom"));
      const element = mount();
      await flushPromises();

      const tab = tabElement(element, label);
      const alert = tab.querySelector("[role='alert']");
      expect(alert.classList.contains("slds-alert_error")).toBe(true);
      expect(alert.textContent.replace(/\s+/g, " ").trim()).toBe(ERROR_TEXT);
      expect(tab.querySelectorAll("a")).toHaveLength(0);
      expect(tab.querySelectorAll("p")).toHaveLength(0);

      TABS.filter((other) => other.label !== label).forEach((other) => {
        const otherTab = tabElement(element, other.label);
        expect(otherTab.querySelector("[role='alert']")).toBeNull();
        expect(otherTab.querySelectorAll("a").length).toBeGreaterThan(0);
      });
    }
  );

  // J6
  test("before the calls answer, no tab shows cards, empty text or alert", async () => {
    getLatestBooks.mockReturnValue(new Promise(() => {}));
    getLatestEditions.mockReturnValue(new Promise(() => {}));
    getLatestCopies.mockReturnValue(new Promise(() => {}));
    const element = mount();
    await flushPromises();

    TABS.forEach(({ label }) => {
      const tab = tabElement(element, label);
      expect(tab.querySelectorAll("a")).toHaveLength(0);
      expect(tab.querySelectorAll("p")).toHaveLength(0);
      expect(tab.querySelector("[role='alert']")).toBeNull();
    });
  });
});
