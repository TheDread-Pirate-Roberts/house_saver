import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  afterSubmit(event) {
    if (event.detail.success) {
      this.element.reset()
      const modal = this.element.closest("[data-controller~='modal']")
      if (modal) {
        const container = modal.querySelector("[data-modal-target='container']")
        if (container) {
          container.classList.add("hidden")
          container.classList.remove("flex")
        }
      }
      document.body.classList.remove("overflow-hidden")
    }
  }
}

