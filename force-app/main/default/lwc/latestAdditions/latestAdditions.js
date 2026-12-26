import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getLatestBooks from "@salesforce/apex/LatestAdditionsController.getLatestBooks";
import getLatestEditions from "@salesforce/apex/LatestAdditionsController.getLatestEditions";
import getLatestCopies from "@salesforce/apex/LatestAdditionsController.getLatestCopies";

// Tabs in display order, each with the Apex method that feeds it.
const TABS = [
  {
    value: "books",
    label: "Libros",
    objectApiName: "Book__c",
    emptyText: "Todavía no hay libros.",
    load: getLatestBooks
  },
  {
    value: "editions",
    label: "Ediciones",
    objectApiName: "Edition__c",
    emptyText: "Todavía no hay ediciones.",
    load: getLatestEditions
  },
  {
    value: "copies",
    label: "Copias",
    objectApiName: "Copy__c",
    emptyText: "Todavía no hay copias.",
    load: getLatestCopies
  }
];

function emptyStates() {
  return { books: null, editions: null, copies: null };
}

export default class LatestAdditions extends NavigationMixin(LightningElement) {
  // Per tab: null (not answered), { error: true } or { cards: [...] }.
  states = emptyStates();

  connectedCallback() {
    // Fresh state every time the component is mounted: nothing is kept between visits.
    this.states = emptyStates();
    for (const tab of TABS) {
      this.loadTab(tab);
    }
  }

  loadTab(tab) {
    tab
      .load()
      .then((cards) => {
        this.setState(tab.value, { cards });
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        this.setState(tab.value, { error: true });
      });
  }

  setState(value, state) {
    this.states = { ...this.states, [value]: state };
  }

  get tabs() {
    return TABS.map((tab) => {
      const state = this.states[tab.value];
      const cards = state && state.cards ? state.cards : [];
      return {
        value: tab.value,
        label: tab.label,
        objectApiName: tab.objectApiName,
        emptyText: tab.emptyText,
        hasError: !!(state && state.error),
        isEmpty: !!(state && state.cards && state.cards.length === 0),
        hasCards: cards.length > 0,
        cards: cards.map((card) => ({
          id: card.id,
          name: card.name,
          coverUrl: card.coverUrl,
          href: `/lightning/r/${tab.objectApiName}/${card.id}/view`
        }))
      };
    });
  }

  handleOpenRecord(event) {
    event.preventDefault();
    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId: event.currentTarget.dataset.id,
        objectApiName: event.currentTarget.dataset.object,
        actionName: "view"
      }
    });
  }
}
