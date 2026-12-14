import { Controller } from "@hotwired/stimulus";

// A category's goal, edited where it is shown: the pencil swaps the figure for
// a field, Enter or the check saves it, Esc puts the figure back.
//
// Connects to data-controller="plan-goal"
export default class extends Controller {
  static targets = ["display", "form", "input", "editButton", "saveButton"];

  edit() {
    this.#setEditing(true);
    this.inputTarget.focus({ preventScroll: true });
    this.inputTarget.select();
  }

  cancel(event) {
    if (!this.hasFormTarget || this.formTarget.hidden) return;
    event?.stopPropagation();
    this.formTarget.reset();
    this.#setEditing(false);
    this.editButtonTarget.querySelector("button")?.focus();
  }

  // Leaving the field saves what was typed, so moving on to the next category
  // doesn't lose it. Moving to the check button is not leaving: its own click
  // submits.
  leave(event) {
    if (this.formTarget.hidden) return;
    if (this.saveButtonTarget.contains(event.relatedTarget)) return;
    if (this.inputTarget.value === this.inputTarget.defaultValue) {
      this.#setEditing(false);
    } else if (this.formTarget.checkValidity()) {
      this.formTarget.requestSubmit();
    }
  }

  #setEditing(editing) {
    this.element.toggleAttribute("data-editing", editing);
    this.formTarget.hidden = !editing;
    this.displayTarget.hidden = editing;
    this.editButtonTarget.hidden = editing;
    this.saveButtonTarget.hidden = !editing;
  }
}
