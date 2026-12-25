import { LightningElement } from "lwc";
import getFilterOptions from "@salesforce/apex/BookSearchController.getFilterOptions";

// Sentinel value of the «Todas» / «Todos» option: no Tag or Language value uses it.
const ALL = "__all__";

export default class BookSearch extends LightningElement {
  searchText = "";
  tag = ALL;
  language = ALL;
  tagOptions = [{ label: "Todas", value: ALL }];
  languageOptions = [{ label: "Todos", value: ALL }];
  hasLoadError = false;

  connectedCallback() {
    // Fresh state every time the component is mounted: nothing is kept between visits.
    this.searchText = "";
    this.tag = ALL;
    this.language = ALL;
    this.hasLoadError = false;
    this.tagOptions = [{ label: "Todas", value: ALL }];
    this.languageOptions = [{ label: "Todos", value: ALL }];

    getFilterOptions()
      .then((result) => {
        this.tagOptions = [
          { label: "Todas", value: ALL },
          ...result.tags.map((o) => ({ label: o.label, value: o.value }))
        ];
        this.languageOptions = [
          { label: "Todos", value: ALL },
          ...result.languages.map((o) => ({ label: o.label, value: o.value }))
        ];
      })
      .catch(() => {
        // The error detail is never shown nor logged.
        this.hasLoadError = true;
      });
  }

  handleTextChange(event) {
    this.searchText = event.detail.value;
  }

  handleTagChange(event) {
    this.tag = event.detail.value;
  }

  handleLanguageChange(event) {
    this.language = event.detail.value;
  }
}
