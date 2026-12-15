import { describe, it, expect, vi, beforeEach, afterEach } from "vitest"
import SearchController from "../../app/javascript/controllers/search_controller"
import { startStimulus, stopStimulus } from "./helpers"

describe("search controller", () => {
  let application

  beforeEach(() => {
    vi.useFakeTimers()
  })

  afterEach(async () => {
    vi.useRealTimers()
    if (application) await stopStimulus(application)
  })

  it("submits the form after the configured delay", async () => {
    const result = await startStimulus(
      "search",
      SearchController,
      `<form data-controller="search" data-search-delay-value="250">
         <input type="search" data-action="input->search#submit" />
       </form>`
    )
    application = result.application
    const submit = vi.spyOn(result.element, "requestSubmit").mockImplementation(() => {})

    result.controller.submit()
    expect(submit).not.toHaveBeenCalled()

    await vi.advanceTimersByTimeAsync(249)
    expect(submit).not.toHaveBeenCalled()

    await vi.advanceTimersByTimeAsync(1)
    expect(submit).toHaveBeenCalledTimes(1)
  })

  it("resets the timer when submit is called again", async () => {
    const result = await startStimulus(
      "search",
      SearchController,
      `<form data-controller="search" data-search-delay-value="200">
         <input type="search" />
       </form>`
    )
    application = result.application
    const submit = vi.spyOn(result.element, "requestSubmit").mockImplementation(() => {})

    result.controller.submit()
    await vi.advanceTimersByTimeAsync(100)
    result.controller.submit()
    await vi.advanceTimersByTimeAsync(100)
    expect(submit).not.toHaveBeenCalled()

    await vi.advanceTimersByTimeAsync(100)
    expect(submit).toHaveBeenCalledTimes(1)
  })
})
