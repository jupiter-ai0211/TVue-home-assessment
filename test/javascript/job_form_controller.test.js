import { describe, it, expect, afterEach } from "vitest"
import JobFormController from "../../app/javascript/controllers/job_form_controller"
import { startStimulus, stopStimulus } from "./helpers"

const formHtml = `
  <form data-controller="job-form"
        data-job-form-availability-url-value="/availability"
        data-job-form-job-id-value="42">
    <select data-job-form-target="customer" data-action="job-form#customerChanged">
      <option value="">Choose…</option>
      <option value="1" data-address="12 Maple Ave">Alice</option>
      <option value="2" data-address="99 Oak St">Bob</option>
    </select>
    <input data-job-form-target="address" value="" />
    <input data-job-form-target="startsAt" value="2027-01-05T09:00" />
    <select data-job-form-target="duration">
      <option value="60" selected>1h</option>
      <option value="90">1h 30m</option>
    </select>
    <select data-job-form-target="technician">
      <option value="">Unassigned</option>
      <option value="7">Carlos</option>
      <option value="8">Jamie</option>
    </select>
    <turbo-frame data-job-form-target="availability" src="/availability"></turbo-frame>
  </form>
`

describe("job form controller", () => {
  let application

  afterEach(async () => {
    if (application) await stopStimulus(application)
  })

  it("fills a blank address from the selected customer", async () => {
    const result = await startStimulus("job-form", JobFormController, formHtml)
    application = result.application

    result.controller.customerTarget.value = "1"
    result.controller.customerChanged()

    expect(result.controller.addressTarget.value).toBe("12 Maple Ave")
  })

  it("does not overwrite an address the office already typed", async () => {
    const result = await startStimulus("job-form", JobFormController, formHtml)
    application = result.application

    result.controller.addressTarget.value = "Custom site address"
    result.controller.customerTarget.value = "2"
    result.controller.customerChanged()

    expect(result.controller.addressTarget.value).toBe("Custom site address")
  })

  it("refreshes availability with the proposed booking params", async () => {
    const result = await startStimulus("job-form", JobFormController, formHtml)
    application = result.application

    result.controller.technicianTarget.value = "7"
    result.controller.durationTarget.value = "90"
    result.controller.refreshAvailability()

    const src = new URL(result.controller.availabilityTarget.src, "http://localhost")
    expect(src.pathname).toBe("/availability")
    expect(src.searchParams.get("starts_at")).toBe("2027-01-05T09:00")
    expect(src.searchParams.get("duration_minutes")).toBe("90")
    expect(src.searchParams.get("technician_id")).toBe("7")
    expect(src.searchParams.get("job_id")).toBe("42")
  })

  it("picks a technician and refreshes availability", async () => {
    const result = await startStimulus("job-form", JobFormController, formHtml)
    application = result.application

    result.controller.pickTechnician({ params: { id: "8" } })

    expect(result.controller.technicianTarget.value).toBe("8")
    const src = new URL(result.controller.availabilityTarget.src, "http://localhost")
    expect(src.searchParams.get("technician_id")).toBe("8")
  })
})
