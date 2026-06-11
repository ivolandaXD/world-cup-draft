import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "checkbox", "submit" ]
  static values = { max: Number }

  toggle() {
    const selected = this.checkboxTargets.filter((box) => box.checked)
    this.submitTarget.disabled = selected.length !== this.maxValue

    if (selected.length >= this.maxValue) {
      this.checkboxTargets.forEach((box) => {
        if (!box.checked) box.disabled = true
      })
    } else {
      this.checkboxTargets.forEach((box) => {
        box.disabled = false
      })
    }
  }
}
