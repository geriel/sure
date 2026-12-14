import { Controller } from "@hotwired/stimulus";
import { markLayoutAnimating } from "utils/layout_animating";

// The page shell: the main menu, the accounts column ("left sidebar" in the
// code, shown on the right of the page), the assistant panel and the home's net
// worth card. Each choice is applied here at once and saved on the user, so the
// next page arrives already laid out that way.
//
// Connects to data-controller="app-layout"
export default class extends Controller {
  static targets = [
    "nav",
    "navShow",
    "navHide",
    "leftSidebar",
    "rightSidebar",
    "rightToggle",
    "mobileSidebar",
    "netWorthCard",
    "netWorthSwitch",
  ];
  static values = { userId: String };
  static classes = ["expandedSidebar", "collapsedSidebar"];

  openMobileSidebar() {
    this.mobileSidebarTarget.classList.remove("hidden");
  }

  closeMobileSidebar() {
    this.mobileSidebarTarget.classList.add("hidden");
  }

  toggleNav() {
    const hidden = !this.navTarget.hidden;
    this.navTarget.hidden = hidden;
    if (this.hasNavShowTarget) this.navShowTarget.hidden = !hidden;
    this.#updateUserPreference("nav_hidden", hidden);
    // The button just pressed went away with the menu, or came back with it:
    // focus moves to the one that undoes it.
    const next = hidden
      ? this.hasNavShowTarget && this.navShowTarget.querySelector("button")
      : this.hasNavHideTarget && this.navHideTarget;
    if (next) next.focus({ preventScroll: true });
  }

  toggleLeftSidebar() {
    const sidebar = this.leftSidebarTarget;
    const isOpen = sidebar.classList.contains("w-full");
    this.#updateUserPreference("show_sidebar", !isOpen);

    markLayoutAnimating(sidebar);
    sidebar.classList.remove(
      ...(isOpen ? this.expandedSidebarClasses : this.collapsedSidebarClasses),
    );
    sidebar.classList.add(
      ...(isOpen ? this.collapsedSidebarClasses : this.expandedSidebarClasses),
    );
  }

  toggleRightSidebar() {
    if (this.#assistantOpen()) this.closeRightSidebar();
    else this.openRightSidebar();
  }

  // For actions that send content into the chat panel (quick prompts, AI
  // review): make sure it is visible, and never close it.
  openRightSidebar() {
    if (this.#assistantOpen()) return;
    this.#setAssistantOpen(true);
  }

  closeRightSidebar() {
    if (!this.#assistantOpen()) return;
    const hadFocus = this.rightSidebarTarget.contains(document.activeElement);
    this.#setAssistantOpen(false);
    if (hadFocus && this.hasRightToggleTarget) this.rightToggleTarget.focus();
  }

  toggleNetWorthCard() {
    this.#setNetWorthCardHidden(
      !this.netWorthCardTarget.hasAttribute("data-collapsed"),
    );
  }

  switchNetWorthCard(event) {
    this.#setNetWorthCardHidden(!event.currentTarget.checked);
  }

  #setNetWorthCardHidden(hidden) {
    for (const card of this.netWorthCardTargets) {
      card.toggleAttribute("data-collapsed", hidden);
      card
        .querySelector("[aria-expanded]")
        ?.setAttribute("aria-expanded", String(!hidden));
    }
    for (const control of this.netWorthSwitchTargets) control.checked = !hidden;
    this.#updateUserPreference("net_worth_card_hidden", hidden);
  }

  #assistantOpen() {
    return (
      this.hasRightSidebarTarget &&
      !this.rightSidebarTarget.classList.contains("assistant-panel--closed")
    );
  }

  #setAssistantOpen(open) {
    if (!this.hasRightSidebarTarget) return;
    this.rightSidebarTarget.classList.toggle("assistant-panel--closed", !open);
    if (this.hasRightToggleTarget)
      this.rightToggleTarget.setAttribute("aria-expanded", String(open));
    this.#updateUserPreference("assistant_panel_open", open);
  }

  #updateUserPreference(field, value) {
    fetch(`/users/${this.userIdValue}`, {
      method: "PATCH",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        "X-CSRF-Token": document.querySelector('[name="csrf-token"]')?.content,
        Accept: "application/json",
      },
      body: new URLSearchParams({
        [`user[${field}]`]: value,
      }).toString(),
    });
  }
}
