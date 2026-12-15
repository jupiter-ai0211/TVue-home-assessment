import { Controller } from "@hotwired/stimulus"

// Schedule job block:
// - click body → preview modal
// - drag invisible top/bottom edge → resize duration (no card-body move)
export default class extends Controller {
  static outlets = [ "job-preview" ]
  static targets = [ "time" ]
  static values = {
    updateUrl: String,
    startsAt: String,
    durationMinutes: Number,
    pixelsPerMinute: { type: Number, default: 1.2 },
    dayStart: String,
    dayEnd: String,
    resizable: { type: Boolean, default: true },
    summary: String,
    status: String,
    statusLabel: String,
    timeLabel: String,
    customer: String,
    phone: String,
    address: String,
    technician: String,
    late: Boolean,
    url: String,
    editUrl: String,
    minDuration: { type: Number, default: 30 },
    snapMinutes: { type: Number, default: 15 }
  }

  connect() {
    this.mode = null
    this.edge = null
    this.suppressClick = false
    this.original = null
    this.draft = null
    this.pointerId = null

    this.onPointerMove = (event) => this.handlePointerMove(event)
    this.onPointerUp = (event) => this.handlePointerUp(event)
    this.onClickCapture = (event) => this.blockGhostClick(event)
  }

  disconnect() {
    this.teardownDrag()
  }

  openPreview(event) {
    if (this.suppressClick || this.mode) {
      this.suppressClick = false
      return
    }
    if (event.target?.closest?.("[data-resize-handle]")) return
    if (event.target?.closest?.("a")) return
    if (!this.hasJobPreviewOutlet) return

    this.jobPreviewOutlet.open({
      params: {
        summary: this.summaryValue,
        status: this.statusValue,
        statusLabel: this.statusLabelValue,
        time: this.timeLabelValue,
        customer: this.customerValue,
        phone: this.phoneValue,
        address: this.addressValue,
        technician: this.technicianValue,
        late: this.lateValue,
        url: this.urlValue,
        editUrl: this.editUrlValue
      }
    })
  }

  onPointerDown(event) {
    if (!this.resizableValue) return
    if (event.button != null && event.button !== 0) return

    const handle = event.target.closest("[data-resize-handle]")
    if (!handle) return

    event.preventDefault()
    event.stopPropagation()

    this.mode = "resize"
    this.edge = handle.dataset.edge
    this.suppressClick = true
    this.draft = null
    this.pointerId = event.pointerId
    this.startY = event.clientY
    this.original = {
      startsAt: new Date(this.startsAtValue),
      durationMinutes: this.durationMinutesValue
    }

    this.element.classList.add("schedule-card-resizing")
    document.body.classList.add("schedule-resizing")

    try {
      if (event.pointerId != null) this.element.setPointerCapture(event.pointerId)
    } catch (_) { /* window listeners still work */ }

    window.addEventListener("pointermove", this.onPointerMove)
    window.addEventListener("pointerup", this.onPointerUp)
    window.addEventListener("pointercancel", this.onPointerUp)
    document.addEventListener("click", this.onClickCapture, true)
  }

  handlePointerMove(event) {
    if (this.mode !== "resize") return
    event.preventDefault()
    this.resizeTo(event.clientY)
  }

  handlePointerUp() {
    if (this.mode !== "resize") return
    this.finishDrag()
  }

  blockGhostClick(event) {
    event.preventDefault()
    event.stopPropagation()
  }

  async finishDrag() {
    const draft = this.draft
    const original = this.original
    this.teardownDrag()

    if (!draft) {
      setTimeout(() => { this.suppressClick = false }, 0)
      return
    }

    const changed =
      draft.startsAt.getTime() !== original.startsAt.getTime() ||
      draft.durationMinutes !== original.durationMinutes

    if (!changed) {
      setTimeout(() => { this.suppressClick = false }, 0)
      return
    }

    const ok = await this.save(draft)
    if (!ok) this.paint(original.startsAt, original.durationMinutes)
    setTimeout(() => { this.suppressClick = false }, 0)
  }

  teardownDrag() {
    document.body.classList.remove("schedule-resizing")
    this.element.classList.remove("schedule-card-resizing")

    window.removeEventListener("pointermove", this.onPointerMove)
    window.removeEventListener("pointerup", this.onPointerUp)
    window.removeEventListener("pointercancel", this.onPointerUp)

    const blocker = this.onClickCapture
    setTimeout(() => document.removeEventListener("click", blocker, true), 0)

    try {
      if (this.pointerId != null) this.element.releasePointerCapture(this.pointerId)
    } catch (_) { /* already released */ }

    this.mode = null
    this.edge = null
    this.pointerId = null
  }

  resizeTo(clientY) {
    const deltaMinutes = this.snap((clientY - this.startY) / this.pixelsPerMinuteValue)
    let startsAt = new Date(this.original.startsAt)
    let duration = this.original.durationMinutes
    const dayStart = new Date(this.dayStartValue)
    const dayEnd = new Date(this.dayEndValue)
    const originalEnd = this.original.startsAt.getTime() + this.original.durationMinutes * 60_000

    if (this.edge === "top") {
      duration = Math.max(this.minDurationValue, this.snap(this.original.durationMinutes - deltaMinutes))
      startsAt = new Date(originalEnd - duration * 60_000)
      if (startsAt < dayStart) {
        startsAt = new Date(dayStart)
        duration = Math.max(this.minDurationValue, this.snap(Math.round((originalEnd - startsAt.getTime()) / 60_000)))
      }
    } else {
      duration = Math.max(this.minDurationValue, this.snap(this.original.durationMinutes + deltaMinutes))
      const maxDuration = Math.round((dayEnd.getTime() - startsAt.getTime()) / 60_000)
      duration = Math.min(duration, Math.max(this.minDurationValue, this.snap(maxDuration)))
    }

    this.draft = { startsAt, durationMinutes: duration }
    this.paint(startsAt, duration)
  }

  paint(startsAt, durationMinutes) {
    const dayStart = new Date(this.dayStartValue)
    const top = Math.round(((startsAt - dayStart) / 60_000) * this.pixelsPerMinuteValue)
    const height = Math.max(36, Math.round(durationMinutes * this.pixelsPerMinuteValue))
    this.element.style.top = `${top}px`
    this.element.style.height = `${height}px`

    if (this.hasTimeTarget) {
      this.timeTarget.textContent = this.formatWindow(startsAt, durationMinutes)
    }
  }

  async save({ startsAt, durationMinutes }) {
    const token = document.querySelector("meta[name='csrf-token']")?.content
    const body = new URLSearchParams({
      "job[starts_at]": startsAt.toISOString(),
      "job[duration_minutes]": String(durationMinutes)
    })

    try {
      const response = await fetch(this.updateUrlValue, {
        method: "PATCH",
        headers: {
          Accept: "application/json",
          "Content-Type": "application/x-www-form-urlencoded;charset=UTF-8",
          "X-CSRF-Token": token,
          "X-Requested-With": "XMLHttpRequest"
        },
        body,
        credentials: "same-origin"
      })

      if (response.ok) {
        const data = await response.json()
        this.startsAtValue = data.starts_at
        this.durationMinutesValue = data.duration_minutes
        this.timeLabelValue = data.time_label
        if (this.hasTimeTarget) this.timeTarget.textContent = data.time_label
        return true
      }

      const payload = await response.json().catch(() => ({}))
      window.alert((payload.errors || [ "Couldn't resize that job." ]).join("\n"))
      return false
    } catch {
      window.alert("Couldn't reach the server to save the new time.")
      return false
    }
  }

  snap(minutes) {
    const step = this.snapMinutesValue
    return Math.round(minutes / step) * step
  }

  formatWindow(startsAt, durationMinutes) {
    const endsAt = new Date(startsAt.getTime() + durationMinutes * 60_000)
    const fmt = (date) => {
      let hours = date.getHours()
      const minutes = date.getMinutes()
      const suffix = hours >= 12 ? "PM" : "AM"
      hours = hours % 12 || 12
      return `${hours}:${String(minutes).padStart(2, "0")} ${suffix}`
    }

    const start = fmt(startsAt)
    const end = fmt(endsAt)
    const startMeridiem = start.slice(-2)
    const endMeridiem = end.slice(-2)
    if (startMeridiem === endMeridiem) {
      return `${start.replace(` ${startMeridiem}`, "")} – ${end}`
    }
    return `${start} – ${end}`
  }
}
