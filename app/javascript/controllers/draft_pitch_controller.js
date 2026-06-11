import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "slot", "boxRow", "boxName", "boxRating", "playerButton", "pickFields",
    "submit", "form", "hint"
  ]
  static values = { max: Number, formation: String }

  connect() {
    this.assignments = []
    this.selectedPlayer = null
    if (this.hasHintTarget) this.updateUI()
  }

  selectPlayer(event) {
    event.preventDefault()
    event.stopPropagation()

    const button = event.currentTarget
    if (button.disabled) return

    this.selectedPlayer = {
      id: button.dataset.playerId,
      name: button.dataset.playerName,
      position: button.dataset.playerPosition,
      overall: button.dataset.playerOverall
    }

    this.playerButtonTargets.forEach((btn) => {
      btn.classList.toggle("draft-player-option__pick-btn--selected", btn === button)
    })

    if (this.hasHintTarget) {
      this.hintTarget.textContent = `Posicione ${this.selectedPlayer.name} no campo (${this.selectedPlayer.position}).`
    }
    this.highlightCompatibleSlots()
  }

  selectSlot(event) {
    event.preventDefault()
    this.placeOnSlot(event.currentTarget)
  }

  selectSlotFromList(event) {
    event.preventDefault()
    const row = event.currentTarget
    const key = row.dataset.slotKey
    const slot = this.slotTargets.find((s) => s.dataset.slotKey === key)
    if (slot) this.placeOnSlot(slot)
  }

  placeOnSlot(slotEl) {
    if (!this.selectedPlayer) {
      if (this.hasHintTarget) {
        this.hintTarget.textContent = "Selecione um jogador da lista primeiro."
      }
      return
    }

    if (slotEl.dataset.serverFilled === "true") return
    if (this.assignments.some((a) => a.slotKey === slotEl.dataset.slotKey)) return

    const slotKey = slotEl.dataset.slotKey
    const playerExisting = this.assignments.findIndex((a) => a.playerId === this.selectedPlayer.id)
    if (playerExisting >= 0) this.assignments.splice(playerExisting, 1)

    this.assignments.push({
      playerId: this.selectedPlayer.id,
      playerName: this.selectedPlayer.name,
      playerOverall: this.selectedPlayer.overall,
      position: this.selectedPlayer.position,
      slotKey: slotKey,
      slotLabel: slotEl.dataset.slotLabel
    })

    this.selectedPlayer = null
    this.playerButtonTargets.forEach((btn) => btn.classList.remove("draft-player-option__pick-btn--selected"))
    this.updateUI()
  }

  highlightCompatibleSlots() {
    if (!this.selectedPlayer) return

    this.slotTargets.forEach((slot) => {
      const compatible = slot.dataset.slotPosition === this.selectedPlayer.position
      const taken = slot.dataset.serverFilled === "true" ||
        this.assignments.some((a) => a.slotKey === slot.dataset.slotKey)
      slot.classList.toggle("formation-pitch__slot--compatible", compatible && !taken)
    })
  }

  updateUI() {
    const assignedIds = new Set(this.assignments.map((a) => a.playerId))
    const assignedSlots = new Set(this.assignments.map((a) => a.slotKey))

    this.playerButtonTargets.forEach((btn) => {
      btn.disabled = assignedIds.has(btn.dataset.playerId)
    })

    this.slotTargets.forEach((slot) => {
      if (slot.dataset.serverFilled === "true") return

      const assignment = this.assignments.find((a) => a.slotKey === slot.dataset.slotKey)
      slot.classList.remove("formation-pitch__slot--compatible", "formation-pitch__slot--pending", "formation-pitch__slot--filled", "formation-pitch__slot--empty")

      if (assignment) {
        slot.classList.add("formation-pitch__slot--pending", "formation-pitch__slot--filled")
        slot.innerHTML = this.markerHTML(assignment.playerName, this.badgeNumber(assignment.playerId, assignment.playerOverall), true)
        if (slot.tagName === "BUTTON") slot.disabled = true
      } else {
        slot.classList.add("formation-pitch__slot--empty")
        slot.innerHTML = `<span class="formation-pitch__slot-label">${slot.dataset.slotLabel}</span>`
        if (slot.tagName === "BUTTON") slot.disabled = false
      }
    })

    this.boxRowTargets.forEach((row) => {
      const assignment = this.assignments.find((a) => a.slotKey === row.dataset.slotKey)
      const nameEl = row.querySelector("[data-draft-pitch-target='boxName']")
      const ratingEl = row.querySelector("[data-draft-pitch-target='boxRating']")
      if (!nameEl) return

      if (assignment) {
        nameEl.textContent = assignment.playerName
        if (ratingEl) ratingEl.textContent = assignment.playerOverall
        row.classList.add("formation-boxscore__row--pending")
      } else if (!row.classList.contains("formation-boxscore__row--filled")) {
        nameEl.textContent = "—"
        if (ratingEl) ratingEl.textContent = ""
        row.classList.remove("formation-boxscore__row--pending")
      }
    })

    if (this.hasPickFieldsTarget) {
      this.pickFieldsTarget.innerHTML = ""
      this.assignments.forEach((a) => {
        const idField = document.createElement("input")
        idField.type = "hidden"
        idField.name = "picks[][football_player_id]"
        idField.value = a.playerId
        const slotField = document.createElement("input")
        slotField.type = "hidden"
        slotField.name = "picks[][formation_slot]"
        slotField.value = a.slotKey
        this.pickFieldsTarget.appendChild(idField)
        this.pickFieldsTarget.appendChild(slotField)
      })
    }

    if (this.hasSubmitTarget) {
      this.submitTarget.disabled = this.assignments.length !== this.maxValue
    }

    if (!this.hasHintTarget) return

    if (this.assignments.length === this.maxValue) {
      this.hintTarget.textContent = "Pronto! Confirme sua escolha."
    } else if (!this.selectedPlayer) {
      this.hintTarget.textContent = `Escolha ${this.maxValue - this.assignments.length} jogador(es) e posicione no campo.`
    }
  }

  markerHTML(name, badge, pending = false) {
    const pendingClass = pending ? " formation-pitch__marker--pending" : ""
    return `
      <div class="formation-pitch__marker${pendingClass}">
        <span class="formation-pitch__badge">${badge}</span>
        <span class="formation-pitch__name-tag">${this.formatPitchName(name)}</span>
      </div>
    `
  }

  formatPitchName(name) {
    const ascii = name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toUpperCase()
    return ascii.length > 9 ? `${ascii.slice(0, 8)}…` : ascii
  }

  badgeNumber(playerId, overall) {
    const id = parseInt(playerId, 10)
    const ovr = parseInt(overall, 10) || 0
    return ((id * 7 + ovr) % 98) + 1
  }
}
