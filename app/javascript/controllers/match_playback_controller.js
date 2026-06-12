import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "clock",
    "score",
    "events",
    "progressBar",
    "liveBadge",
    "replayButton",
    "emptyState",
    "details"
  ]

  static values = {
    events: Array,
    homeTeamId: Number,
    finalHome: Number,
    finalAway: Number,
    autoplay: Boolean,
    homeName: String,
    awayName: String,
    detailsId: String,
    duration: { type: Number, default: 16000 }
  }

  connect() {
    this.frameId = null
    if (this.autoplayValue) {
      this.startPlayback({ scroll: true })
    } else {
      this.showFinalState()
    }
  }

  disconnect() {
    this.stopPlayback()
  }

  replay(event) {
    event?.preventDefault()
    this.startPlayback({ scroll: false })
  }

  startPlayback({ scroll }) {
    this.stopPlayback()
    this.expandDetails()
    this.resetBoard()
    this.element.classList.add("campaign-match--live")
    this.element.classList.remove("campaign-match--finished")
    if (this.hasLiveBadgeTarget) this.liveBadgeTarget.hidden = false
    if (this.hasReplayButtonTarget) this.replayButtonTarget.hidden = true
    if (this.hasEmptyStateTarget) this.emptyStateTarget.hidden = true
    if (this.hasEventsTarget) this.eventsTarget.innerHTML = ""

    this.homeGoals = 0
    this.awayGoals = 0
    this.eventIndex = 0
    this.startTime = performance.now()
    this.tick = this.tick.bind(this)
    this.frameId = requestAnimationFrame(this.tick)

    if (scroll) {
      this.element.scrollIntoView({ behavior: "smooth", block: "nearest" })
    }
  }

  stopPlayback() {
    if (this.frameId) {
      cancelAnimationFrame(this.frameId)
      this.frameId = null
    }
  }

  resetBoard() {
    if (this.hasScoreTarget) this.scoreTarget.textContent = "0 - 0"
    if (this.hasClockTarget) this.clockTarget.textContent = "0'"
    if (this.hasProgressBarTarget) this.progressBarTarget.style.width = "0%"
  }

  tick() {
    const elapsed = performance.now() - this.startTime
    const progress = Math.min(elapsed / this.durationValue, 1)
    const minute = Math.max(0, Math.floor(progress * 90))

    if (this.hasClockTarget) {
      this.clockTarget.textContent = progress >= 1 ? "FT" : `${minute}'`
    }

    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${Math.round(progress * 100)}%`
    }

    while (this.eventIndex < this.eventsValue.length &&
           this.eventsValue[this.eventIndex].minute <= minute) {
      this.revealEvent(this.eventsValue[this.eventIndex])
      this.eventIndex += 1
    }

    if (progress < 1) {
      this.frameId = requestAnimationFrame(this.tick)
    } else {
      this.finish()
    }
  }

  revealEvent(event) {
    if (event.side === "home") {
      this.homeGoals += 1
    } else {
      this.awayGoals += 1
    }

    this.updateScore()
    this.appendEventRow(event, { animate: true })
  }

  appendEventRow(event, { animate }) {
    if (!this.hasEventsTarget) return

    const teamName = event.side === "home" ? this.homeNameValue : this.awayNameValue
    const item = document.createElement("li")
    item.className = `campaign-match__event campaign-match__event--${event.side}`
    if (animate) item.classList.add("campaign-match__event--new")
    item.innerHTML = `
      <span class="campaign-match__minute">${event.minute}'</span>
      <span class="campaign-match__ball" aria-hidden="true">⚽</span>
      <span class="campaign-match__scorer">${this.escapeHtml(event.scorer)}</span>
      <span class="campaign-match__event-team">${this.escapeHtml(teamName)}</span>
    `
    this.eventsTarget.appendChild(item)
  }

  updateScore() {
    if (!this.hasScoreTarget) return
    this.scoreTarget.textContent = `${this.homeGoals} - ${this.awayGoals}`
  }

  finish() {
    this.stopPlayback()
    this.element.classList.remove("campaign-match--live")
    this.element.classList.add("campaign-match--finished")

    this.homeGoals = this.finalHomeValue
    this.awayGoals = this.finalAwayValue
    this.updateScore()

    if (this.hasClockTarget) this.clockTarget.textContent = "FT"
    if (this.hasProgressBarTarget) this.progressBarTarget.style.width = "100%"
    if (this.hasLiveBadgeTarget) this.liveBadgeTarget.hidden = true
    if (this.hasReplayButtonTarget) this.replayButtonTarget.hidden = false

    if (this.eventsValue.length === 0 && this.hasEmptyStateTarget) {
      this.emptyStateTarget.hidden = false
    }
  }

  showFinalState() {
    this.stopPlayback()
    this.element.classList.add("campaign-match--finished")
    this.element.classList.remove("campaign-match--live")

    this.homeGoals = this.finalHomeValue
    this.awayGoals = this.finalAwayValue
    this.updateScore()

    if (this.hasClockTarget) this.clockTarget.textContent = "FT"
    if (this.hasProgressBarTarget) this.progressBarTarget.style.width = "100%"
    if (this.hasLiveBadgeTarget) this.liveBadgeTarget.hidden = true
    if (this.hasReplayButtonTarget) this.replayButtonTarget.hidden = false

    if (this.hasEventsTarget) {
      this.eventsTarget.innerHTML = ""
      this.eventsValue.forEach((event) => this.appendEventRow(event, { animate: false }))
    }

    if (this.eventsValue.length === 0 && this.hasEmptyStateTarget) {
      this.emptyStateTarget.hidden = false
    }
  }

  escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
  }

  expandDetails() {
    const collapseEl = this.hasDetailsTarget
      ? this.detailsTarget
      : document.getElementById(this.detailsIdValue)

    if (!collapseEl || collapseEl.classList.contains("show")) return

    if (window.bootstrap?.Collapse) {
      window.bootstrap.Collapse.getOrCreateInstance(collapseEl, { toggle: false }).show()
    } else {
      collapseEl.classList.add("show")
    }
  }
}
