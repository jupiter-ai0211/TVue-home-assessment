import { describe, it, expect, vi, beforeEach, afterEach } from "vitest"
import ClipboardController from "../../app/javascript/controllers/clipboard_controller"
import { startStimulus, stopStimulus } from "./helpers"

describe("clipboard controller", () => {
  let application

  beforeEach(() => {
    vi.useFakeTimers()
  })

  afterEach(async () => {
    vi.useRealTimers()
    if (application) await stopStimulus(application)
  })

  it("copies the source value and briefly changes the button label", async () => {
    const writeText = vi.fn().mockResolvedValue()
    Object.defineProperty(navigator, "clipboard", {
      configurable: true,
      value: { writeText }
    })

    const result = await startStimulus(
      "clipboard",
      ClipboardController,
      `<div data-controller="clipboard">
         <input data-clipboard-target="source" value="https://example.com/a/token" />
         <button type="button" data-clipboard-target="button" data-action="clipboard#copy">Copy link</button>
       </div>`
    )
    application = result.application

    await result.controller.copy()

    expect(writeText).toHaveBeenCalledWith("https://example.com/a/token")
    expect(result.controller.buttonTarget.textContent).toBe("Copied")

    await vi.advanceTimersByTimeAsync(1500)
    expect(result.controller.buttonTarget.textContent).toBe("Copy link")
  })
})
