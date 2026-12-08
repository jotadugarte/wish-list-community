import { Controller } from "@hotwired/stimulus"

// Toggles password input type between password and text for auth forms.
// Traceability: [REQ-AUTH-005]
export default class extends Controller {
  static targets = ["input", "showLabel", "hideLabel", "toggle"]

  toggle(event) {
    event.preventDefault()
    if (!this.hasInputTarget) return

    const showing = this.inputTarget.type === "password"
    this.inputTarget.type = showing ? "text" : "password"
    this.#syncLabels(showing)
  }

  #syncLabels(showingPlainText) {
    if (this.hasShowLabelTarget) {
      this.showLabelTarget.hidden = showingPlainText
    }
    if (this.hasHideLabelTarget) {
      this.hideLabelTarget.hidden = !showingPlainText
    }
    if (this.hasToggleTarget) {
      const label = showingPlainText
        ? this.hideLabelTarget?.textContent
        : this.showLabelTarget?.textContent
      if (label) this.toggleTarget.setAttribute("aria-label", label.trim())
    }
  }
}
