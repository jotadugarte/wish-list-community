import { Controller } from "@hotwired/stimulus"

// Best-effort store URL preview → confirm into title/links/price fields (O1A–O4A).
// Traceability: [REQ-ITEM-006]
export default class extends Controller {
  static targets = ["url", "title", "store", "links", "price", "currency", "status"]
  static values = {
    endpoint: String,
    blockedMessage: { type: String, default: "" }
  }

  async preview(event) {
    event.preventDefault()
    const url = (this.urlTarget.value || "").trim()
    if (!url) return

    this.#setStatus("…")
    try {
      const token = document.querySelector("meta[name='csrf-token']")?.content
      const body = new URLSearchParams({ url })
      const response = await fetch(this.endpointValue, {
        method: "POST",
        headers: {
          Accept: "application/json",
          "Content-Type": "application/x-www-form-urlencoded",
          "X-CSRF-Token": token || ""
        },
        body,
        credentials: "same-origin"
      })
      if (!response.ok) {
        this.#setStatus(this.blockedMessageValue || "")
        return
      }
      const data = await response.json()
      if (data.error || (!data.title && !data.image_url && data.suggested_price_cents == null)) {
        this.#setStatus(this.blockedMessageValue || data.error || "")
        return
      }
      this.#applyPreview(data)
    } catch (_err) {
      this.#setStatus(this.blockedMessageValue || "")
    }
  }

  #applyPreview(data) {
    if (this.hasTitleTarget && !this.titleTarget.value.trim() && data.title) {
      this.titleTarget.value = data.title
    }
    if (this.hasStoreTarget && data.store_name) {
      this.storeTarget.value = data.store_name
    }
    if (this.hasLinksTarget && data.source_url) {
      const existing = this.linksTarget.value.trim()
      if (!existing.includes(data.source_url)) {
        this.linksTarget.value = existing
          ? `${existing}\n${data.source_url}`
          : data.source_url
      }
    }
    if (this.hasPriceTarget && data.suggested_price_cents != null) {
      this.priceTarget.value = String(data.suggested_price_cents)
    }
    if (this.hasCurrencyTarget && data.suggested_currency) {
      this.currencyTarget.value = String(data.suggested_currency).toUpperCase()
    }
    const bits = [data.title, data.store_name, data.suggested_price_cents, data.suggested_currency]
      .filter((v) => v != null && String(v).length > 0)
    this.#setStatus(bits.join(" · "))
  }

  #setStatus(text) {
    if (this.hasStatusTarget) this.statusTarget.textContent = text
  }
}
