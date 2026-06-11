import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    expiresAt: String,
    expireUrl: String,
    turn: Number
  }

  connect() {
    this.expirePollTimer = null
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
    this.stopExpirePolling()
  }

  tick() {
    const expiresAt = new Date(this.expiresAtValue)
    const secondsLeft = Math.max(0, Math.floor((expiresAt - Date.now()) / 1000))
    const minutes = String(Math.floor(secondsLeft / 60)).padStart(2, "0")
    const seconds = String(secondsLeft % 60).padStart(2, "0")

    if (secondsLeft === 0) {
      this.element.textContent = "Tempo encerrado. Aguardando auto pick..."
      this.startExpirePolling()
    } else {
      this.element.textContent = `${minutes}:${seconds}`
      this.stopExpirePolling()
    }
  }

  startExpirePolling() {
    if (this.expirePollTimer || !this.hasExpireUrlValue) return

    this.requestExpireTurn()
    this.expirePollTimer = setInterval(() => this.requestExpireTurn(), 2000)
  }

  stopExpirePolling() {
    if (!this.expirePollTimer) return

    clearInterval(this.expirePollTimer)
    this.expirePollTimer = null
  }

  requestExpireTurn() {
    const body = new URLSearchParams({ turn_number: this.turnValue })
    const token = document.querySelector('meta[name="csrf-token"]')?.content

    fetch(this.expireUrlValue, {
      method: "POST",
      headers: {
        "X-CSRF-Token": token,
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "text/vnd.turbo-stream.html, text/html, application/json"
      },
      body: body.toString(),
      credentials: "same-origin"
    }).then((response) => {
      if (response.ok) this.stopExpirePolling()
    }).catch(() => {})
  }
}
