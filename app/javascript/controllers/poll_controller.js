import { Controller } from "@hotwired/stimulus"

// Polls a turbo-frame by reloading it at a set interval (e.g. for import status).
// Place on the turbo-frame with data-poll-url-value (frame URL) and optionally
// data-poll-interval-value (milliseconds). When the frame is replaced with
// content that omits this controller, polling stops.
export default class extends Controller {
  static values = { interval: { type: Number, default: 3000 }, url: String }

  connect() {
    if (this.hasUrlValue) this.element.src = this.urlValue
    this.startPolling()
  }

  disconnect() {
    this.stopPolling()
  }

  startPolling() {
    this.stopPolling()
    this.intervalId = setInterval(() => {
      if (this.element.reload) {
        this.element.reload()
      }
    }, this.intervalValue)
  }

  stopPolling() {
    if (this.intervalId) {
      clearInterval(this.intervalId)
      this.intervalId = null
    }
  }
}
