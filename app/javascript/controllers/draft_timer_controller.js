import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { expiresAt: String }

  connect() {
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    const expiresAt = new Date(this.expiresAtValue)
    const secondsLeft = Math.max(0, Math.floor((expiresAt - Date.now()) / 1000))
    const minutes = String(Math.floor(secondsLeft / 60)).padStart(2, "0")
    const seconds = String(secondsLeft % 60).padStart(2, "0")

    if (secondsLeft === 0) {
      this.element.textContent = "Tempo encerrado. Aguardando auto pick..."
    } else {
      this.element.textContent = `${minutes}:${seconds}`
    }
  }
}
