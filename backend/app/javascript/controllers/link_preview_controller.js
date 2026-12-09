import { Controller } from "@hotwired/stimulus"

// Best-effort store URL preview → confirm into title/links/price fields (O1A–O4A).
// Traceability: [REQ-ITEM-006]
export default class extends Controller {
  static targets = ["url", "title", "store", "links", "price", "currency", "status", "imageUrl"]
  static values = {
    endpoint: String,
    blockedMessage: { type: String, default: "" },
    invalidUrlMessage: { type: String, default: "" }
  }

  async preview(event) {
    event.preventDefault()
    const url = (this.urlTarget.value || "").trim()
    if (!url) return

    this.#setStatus("…", { error: false })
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
        this.#clearPreviewImage()
        const invalid = response.status === 422
        const message = invalid
          ? (this.invalidUrlMessageValue || this.blockedMessageValue || "")
          : (this.blockedMessageValue || "")
        this.#setStatus(message, { error: true })
        return
      }
      const data = await response.json()
      const empty =
        !data.title &&
        !data.image_url &&
        !data.store_name &&
        data.suggested_price_cents == null
      if (data.error || empty) {
        this.#clearPreviewImage()
        this.#setStatus(this.blockedMessageValue || data.error || "", { error: true })
        return
      }
      this.#applyPreview(data)
    } catch (_err) {
      this.#clearPreviewImage()
      this.#setStatus(this.blockedMessageValue || "", { error: true })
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
      this.#ensureCurrencyOption(String(data.suggested_currency).toUpperCase())
      this.currencyTarget.value = String(data.suggested_currency).toUpperCase()
    }
    if (this.hasImageUrlTarget) {
      this.imageUrlTarget.value = data.image_url ? String(data.image_url) : ""
    }
    const bits = [data.title, data.store_name, data.suggested_price_cents, data.suggested_currency]
      .filter((v) => v != null && String(v).length > 0)
    this.#setStatus(bits.join(" · "), { error: false })
  }

  #clearPreviewImage() {
    if (this.hasImageUrlTarget) this.imageUrlTarget.value = ""
  }

  #ensureCurrencyOption(code) {
    if (!code || !/^[A-Z]{3}$/.test(code)) return
    const select = this.currencyTarget
    const exists = Array.from(select.options).some((opt) => opt.value === code)
    if (exists) return
    const option = document.createElement("option")
    option.value = code
    option.textContent = code
    select.appendChild(option)
  }

  #setStatus(text, { error = false } = {}) {
    if (!this.hasStatusTarget) return
    this.statusTarget.textContent = text
    this.statusTarget.style.color = error ? "var(--c-primary)" : ""
  }
}
