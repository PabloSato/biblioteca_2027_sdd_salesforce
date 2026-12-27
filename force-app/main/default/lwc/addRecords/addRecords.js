import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";

export default class AddRecords extends NavigationMixin(LightningElement) {
  handleNewBook() {
    this[NavigationMixin.Navigate]({
      type: "standard__component",
      attributes: { componentName: "c__newBook" }
    });
  }

  handleNewEdition() {
    this[NavigationMixin.Navigate]({
      type: "standard__component",
      attributes: { componentName: "c__newEdition" }
    });
  }

  handleNewCopy() {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "Copy__c",
        actionName: "new"
      }
    });
  }
}
