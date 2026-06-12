import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    url: String,
    active: Boolean,
    interval: { type: Number, default: 1000 }
  }

  connect() {
    if (this.activeValue) this.start()
  }

  disconnect() {
    this.stop()
  }

  activeValueChanged() {
    this.activeValue ? this.start() : this.stop()
  }

  start() {
    if (this.timer) return

    this.sync()
    this.timer = setInterval(() => this.sync(), this.intervalValue)
  }

  stop() {
    if (!this.timer) return

    clearInterval(this.timer)
    this.timer = null
  }

  sync() {
    fetch(this.urlValue, {
      headers: { Accept: "text/vnd.turbo-stream.html" },
      credentials: "same-origin"
    })
      .then((response) => (response.ok ? response.text() : null))
      .then((html) => {
        if (html) this.renderStreams(html)
      })
      .catch(() => {})
  }

  renderStreams(html) {
    const turbo = window.Turbo
    if (!turbo?.renderStreamMessage) return

    const template = document.createElement("template")
    template.innerHTML = html.trim()

    template.content.querySelectorAll("turbo-stream").forEach((stream) => {
      turbo.renderStreamMessage(stream.outerHTML)
    })
  }
}
