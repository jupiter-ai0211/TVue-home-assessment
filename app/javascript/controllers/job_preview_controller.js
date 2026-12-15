import { Controller } from "@hotwired/stimulus"

// Schedule card click → brief details in a dialog, with a link to the full job page.
export default class extends Controller {
  static targets = [
    "dialog", "summary", "status", "time", "customer", "phone", "address",
    "technician", "late", "detailsLink", "editLink"
  ]

  open({ params }) {
    this.summaryTarget.textContent = params.summary || ""
    this.statusTarget.textContent = params.statusLabel || ""
    this.statusTarget.className = `badge-${params.status || "scheduled"}`
    this.timeTarget.textContent = params.time || ""
    this.customerTarget.textContent = params.customer || ""
    this.phoneTarget.textContent = params.phone || "—"
    this.phoneTarget.href = params.phone ? `tel:${params.phone.replace(/[^\d+]/g, "")}` : "#"
    this.addressTarget.textContent = params.address || "—"
    this.technicianTarget.textContent = params.technician || "Unassigned"
    this.lateTarget.classList.toggle("hidden", !params.late)
    this.detailsLinkTarget.href = params.url || "#"
    this.editLinkTarget.href = params.editUrl || "#"
    this.editLinkTarget.classList.toggle("hidden", !params.editUrl)

    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }

  // Clicking the backdrop (the dialog element itself) dismisses it.
  backdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }
}
