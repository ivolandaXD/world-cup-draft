import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "checkbox", "submit", "option" ]
  static values = { max: Number, remaining: Object }

  connect() {
    this.updateAvailability()
  }

  toggle() {
    this.updateAvailability()
  }

  updateAvailability() {
    const selected = this.checkboxTargets.filter((box) => box.checked)
    const slotsLeft = { ...this.remainingValue }

    selected.forEach((box) => {
      const position = box.dataset.position
      if (position && slotsLeft[position] !== undefined) {
        slotsLeft[position] -= 1
      }
    })

    const atMax = selected.length >= this.maxValue

    this.checkboxTargets.forEach((box) => {
      const position = box.dataset.position
      const row = this.optionRow(box)
      let blocked = false

      if (box.checked) {
        blocked = false
      } else if (atMax) {
        blocked = true
      } else if (position && (slotsLeft[position] ?? 0) <= 0) {
        blocked = true
      }

      box.disabled = blocked
      row?.classList.toggle("draft-player-option--blocked", blocked)
    })

    this.submitTarget.disabled = selected.length !== this.maxValue
  }

  optionRow(checkbox) {
    if (this.hasOptionTarget) {
      return checkbox.closest("[data-draft-pick-target='option']")
    }
    return checkbox.closest(".draft-player-option")
  }
}
