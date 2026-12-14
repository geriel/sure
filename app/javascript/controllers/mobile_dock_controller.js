import { Controller } from "@hotwired/stimulus";

const STORAGE_KEY = "sure.dockAutohide";
// Scroll (px) in one direction before the bar reacts, so a resting finger or
// the rubber band at either end of the page doesn't make it flicker.
const THRESHOLD = 12;

// The phone's bottom bar: it leaves while the page is scrolled down, comes back
// on the way up, and opens the "More" sheet. Whether it leaves at all is a
// choice kept on the device.
//
// Connects to data-controller="mobile-dock"
export default class extends Controller {
  static targets = ["dock", "sheet", "autohide"];

  connect() {
    this.scroller = document.getElementById("main");
    this.lastTop = this.scroller?.scrollTop ?? 0;
    this.onScroll = this.#onScroll.bind(this);
    this.scroller?.addEventListener("scroll", this.onScroll, { passive: true });
    if (this.hasAutohideTarget) this.autohideTarget.checked = this.#autohide();
  }

  disconnect() {
    this.scroller?.removeEventListener("scroll", this.onScroll);
    if (this.hasSheetTarget && this.sheetTarget.open) this.sheetTarget.close();
  }

  openSheet() {
    this.sheetTarget.showModal();
  }

  // The page the link leads to replaces this one; closed first, so Turbo's
  // cached copy of this page doesn't come back with the sheet open.
  closeSheet() {
    this.sheetTarget.close();
  }

  saveAutohide() {
    try {
      localStorage.setItem(STORAGE_KEY, String(this.autohideTarget.checked));
    } catch (_e) {
      // Storage blocked: the choice lasts until the next page.
    }
    if (!this.autohideTarget.checked) this.#show();
  }

  #onScroll() {
    const top = this.scroller.scrollTop;
    const end = this.scroller.scrollHeight - this.scroller.clientHeight;
    const moved = top - this.lastTop;
    if (Math.abs(moved) < THRESHOLD) return;
    this.lastTop = top;

    // At the end of the page the bar is back, or the last controls would be
    // the only way out.
    if (moved < 0 || top <= 0 || top >= end - 1 || !this.#autohide()) {
      this.#show();
    } else {
      this.dockTarget.dataset.away = "";
    }
  }

  #show() {
    delete this.dockTarget.dataset.away;
  }

  #autohide() {
    try {
      return localStorage.getItem(STORAGE_KEY) !== "false";
    } catch (_e) {
      return true;
    }
  }
}
