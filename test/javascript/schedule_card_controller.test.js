import { describe, it, expect, afterEach, vi, beforeAll } from "vitest"
import ScheduleCardController from "../../app/javascript/controllers/schedule_card_controller"
import JobPreviewController from "../../app/javascript/controllers/job_preview_controller"
import { Application } from "@hotwired/stimulus"

beforeAll(() => {
  if (!HTMLDialogElement.prototype.showModal) {
    HTMLDialogElement.prototype.showModal = function showModal() {
      this.setAttribute("open", "")
      Object.defineProperty(this, "open", { configurable: true, get: () => this.hasAttribute("open") })
    }
    HTMLDialogElement.prototype.close = function close() {
      this.removeAttribute("open")
    }
  }

  if (!Element.prototype.setPointerCapture) {
    Element.prototype.setPointerCapture = function setPointerCapture() {}
    Element.prototype.releasePointerCapture = function releasePointerCapture() {}
  }
})

function pointerEvent(target, { clientX = 0, clientY = 0, button = 0, pointerId = 1 } = {}) {
  return {
    target,
    clientX,
    clientY,
    button,
    pointerId,
    pointerType: "mouse",
    preventDefault() {},
    stopPropagation() {}
  }
}

async function startSchedule() {
  document.body.innerHTML = `
    <div id="schedule-preview" data-controller="job-preview">
      <dialog data-job-preview-target="dialog">
        <h2 data-job-preview-target="summary"></h2>
        <span data-job-preview-target="status"></span>
        <span data-job-preview-target="time"></span>
        <span data-job-preview-target="customer"></span>
        <a data-job-preview-target="phone"></a>
        <span data-job-preview-target="address"></span>
        <span data-job-preview-target="technician"></span>
        <span data-job-preview-target="late" class="hidden"></span>
        <a data-job-preview-target="detailsLink"></a>
        <a data-job-preview-target="editLink"></a>
      </dialog>
      <article
        id="card"
        class="schedule-card"
        data-controller="schedule-card"
        data-action="pointerdown->schedule-card#onPointerDown click->schedule-card#openPreview"
        data-schedule-card-job-preview-outlet="#schedule-preview"
        data-schedule-card-update-url-value="/jobs/1"
        data-schedule-card-starts-at-value="2027-01-05T14:00:00.000Z"
        data-schedule-card-duration-minutes-value="60"
        data-schedule-card-pixels-per-minute-value="1.2"
        data-schedule-card-day-start-value="2027-01-05T12:00:00.000Z"
        data-schedule-card-day-end-value="2027-01-06T00:00:00.000Z"
        data-schedule-card-resizable-value="true"
        data-schedule-card-summary-value="Leaking faucet"
        data-schedule-card-status-value="scheduled"
        data-schedule-card-status-label-value="Scheduled"
        data-schedule-card-time-label-value="9:00 – 10:00 AM"
        data-schedule-card-customer-value="Alice"
        data-schedule-card-phone-value="(555) 200-1111"
        data-schedule-card-address-value="12 Maple"
        data-schedule-card-technician-value="Carlos"
        data-schedule-card-late-value="false"
        data-schedule-card-url-value="/jobs/1"
        data-schedule-card-edit-url-value="/jobs/1/edit"
        style="position: absolute; top: 120px; height: 72px; width: 100px;">
        <div class="schedule-card-edge schedule-card-edge-bottom" data-resize-handle data-edge="bottom"></div>
        <span data-schedule-card-target="time">9:00 – 10:00 AM</span>
      </article>
    </div>
  `

  const application = Application.start()
  application.register("job-preview", JobPreviewController)
  application.register("schedule-card", ScheduleCardController)
  await Promise.resolve()
  await Promise.resolve()

  const card = document.getElementById("card")
  const controller = application.getControllerForElementAndIdentifier(card, "schedule-card")
  return { application, card, controller }
}

describe("schedule card + job preview", () => {
  let application

  afterEach(() => {
    application?.stop()
    document.body.innerHTML = ""
    vi.restoreAllMocks()
  })

  it("opens the preview dialog with job details on click", async () => {
    const result = await startSchedule()
    application = result.application
    result.controller.openPreview({ target: result.card })
    expect(document.querySelector("dialog").open).toBe(true)
    expect(document.querySelector("[data-job-preview-target='summary']").textContent).toBe("Leaking faucet")
  })

  it("PATCHes duration when the bottom edge is dragged by 15 minutes", async () => {
    const result = await startSchedule()
    application = result.application
    const handle = result.card.querySelector("[data-resize-handle]")

    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: async () => ({
        starts_at: "2027-01-05T14:00:00.000Z",
        duration_minutes: 75,
        time_label: "9:00 – 10:15 AM"
      })
    })
    vi.stubGlobal("fetch", fetchMock)

    result.controller.onPointerDown(pointerEvent(handle, { clientX: 50, clientY: 100 }))
    result.controller.handlePointerMove({ clientX: 50, clientY: 118, preventDefault() {} })
    await result.controller.finishDrag()
    await vi.waitFor(() => expect(fetchMock).toHaveBeenCalled())

    const body = decodeURIComponent(fetchMock.mock.calls[0][1].body.toString())
    expect(body).toContain("job[duration_minutes]=75")
  })

  it("does not start a drag from the card body", async () => {
    const result = await startSchedule()
    application = result.application

    result.controller.onPointerDown(pointerEvent(result.card, { clientX: 40, clientY: 100 }))
    expect(result.controller.mode).toBeNull()
    expect(document.body.classList.contains("schedule-resizing")).toBe(false)
  })
})
