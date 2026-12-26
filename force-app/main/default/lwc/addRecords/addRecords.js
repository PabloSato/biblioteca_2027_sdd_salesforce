import { LightningElement } from "lwc";
import { NavigationMixin } from "lightning/navigation";

export default class AddRecords extends NavigationMixin(LightningElement) {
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
