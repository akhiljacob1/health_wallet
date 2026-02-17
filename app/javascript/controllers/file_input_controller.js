import { Controller } from "@hotwired/stimulus"

/**
 * File input controller: shows selected filename and validates size.
 */
export default class extends Controller {
  static values = {
    maxSizeBytes: { type: Number, default: 250 * 1024 }
  }

  static targets = ["input", "label", "hint", "submitButton"]

  static HINT_DEFAULT = "HL7 .txt, max 250KB"

  connect() {
    this.inputTarget.addEventListener("change", (e) => this.handleChange(e))
    this.updateSubmitButtonState()
  }

  handleChange(e) {
    const file = e.target.files?.[0]
    if (!file) {
      this.updateLabel(null)
      this.clearError()
      this.updateSubmitButtonState()
      return
    }

    if (file.size > this.maxSizeBytesValue) {
      this.showError(`File must be under ${Math.round(this.maxSizeBytesValue / 1024)}KB.`)
      e.target.value = ""
      this.updateLabel(null)
      this.updateSubmitButtonState()
      return
    }

    this.clearError()
    this.updateLabel(file.name)
    this.updateSubmitButtonState()
  }

  updateLabel(filename) {
    if (!this.hasLabelTarget) return

    if (filename) {
      this.labelTarget.textContent = filename
    } else {
      this.labelTarget.innerHTML = '<span class="file-input-wrapper__action">Choose a file</span>'
    }
  }

  showError(message) {
    if (this.hasHintTarget) {
      this.hintTarget.textContent = message
      this.hintTarget.classList.add("file-input-wrapper__hint--error")
    }
  }

  clearError() {
    if (this.hasHintTarget) {
      this.hintTarget.textContent = this.constructor.HINT_DEFAULT
      this.hintTarget.classList.remove("file-input-wrapper__hint--error")
    }
  }

  updateSubmitButtonState() {
    if (!this.hasSubmitButtonTarget) return

    const hasFile = this.inputTarget.files?.length > 0
    this.submitButtonTarget.disabled = !hasFile
  }
}
