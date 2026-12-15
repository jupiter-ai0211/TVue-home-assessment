import { Controller } from "@hotwired/stimulus"

// Booking form: fills the address from the chosen customer and keeps the
// availability panel in sync with the proposed time and technician.
export default class extends Controller {
  static targets = [ "customer", "address", "startsAt", "duration", "technician", "availability" ]
  static values = { availabilityUrl: String, jobId: String }

  customerChanged() {
    const option = this.customerTarget.selectedOptions[0]
    const address = option?.dataset.address
    if (!address) return

    if (this.addressTarget.value === "" || this.addressTarget.value === this.autofilledAddress) {
      this.addressTarget.value = address
      this.autofilledAddress = address
    }
  }

  refreshAvailability() {
    const url = new URL(this.availabilityUrlValue, window.location.origin)
    url.searchParams.set("starts_at", this.startsAtTarget.value)
    url.searchParams.set("duration_minutes", this.durationTarget.value)
    url.searchParams.set("technician_id", this.technicianTarget.value)
    if (this.jobIdValue) url.searchParams.set("job_id", this.jobIdValue)

    this.availabilityTarget.src = url.toString()
  }

  pickTechnician({ params: { id } }) {
    this.technicianTarget.value = id
    this.refreshAvailability()
  }
}
