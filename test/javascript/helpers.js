import { Application } from "@hotwired/stimulus"

export async function startStimulus(controllerName, Controller, html) {
  document.body.innerHTML = html
  const application = Application.start()
  application.register(controllerName, Controller)
  await Promise.resolve()
  const element = document.querySelector(`[data-controller~="${controllerName}"]`)
  const controller = application.getControllerForElementAndIdentifier(element, controllerName)
  return { application, element, controller }
}

export async function stopStimulus(application) {
  application.stop()
  document.body.innerHTML = ""
}
