import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container"]

  open() {
    this.containerTarget.classList.remove("hidden")
    this.containerTarget.classList.add("flex")
    document.body.classList.add("overflow-hidden")
  }

  close() {
    this.containerTarget.classList.add("hidden")
    this.containerTarget.classList.remove("flex")
    document.body.classList.remove("overflow-hidden")
  }
}

