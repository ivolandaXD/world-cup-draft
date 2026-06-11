import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { host: Boolean }
  static targets = [ "hostActions", "guestMessage" ]

  connect() {
    this.onStreamRender = this.sync.bind(this)
    document.addEventListener("turbo:before-stream-render", this.onStreamRender)
    this.sync()
  }

  disconnect() {
    document.removeEventListener("turbo:before-stream-render", this.onStreamRender)
  }

  sync() {
    requestAnimationFrame(() => {
      const ready = document.querySelector("[data-formation-ready-state='true']") !== null

      if (this.hasHostActionsTarget) {
        this.hostActionsTarget.hidden = !(ready && this.hostValue)
      }

      if (this.hasGuestMessageTarget) {
        this.guestMessageTarget.hidden = !(ready && !this.hostValue)
      }
    })
  }
}
