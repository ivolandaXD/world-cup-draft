import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "input" ]

  copy() {
    const value = this.inputTarget.value
    if (navigator.clipboard?.writeText) {
      navigator.clipboard.writeText(value)
    } else {
      this.inputTarget.select()
      document.execCommand("copy")
    }
  }
}
