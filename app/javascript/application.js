// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Pages refresh themselves when any job changes. Keep whatever someone is
// in the middle of typing or choosing instead of morphing it back to blank.
function isBeingEdited(element) {
  if (element === document.activeElement) return true
  if (element instanceof HTMLInputElement || element instanceof HTMLTextAreaElement) {
    return element.value !== element.defaultValue
  }
  if (element instanceof HTMLSelectElement) {
    return Array.from(element.options).some((option) => option.selected !== option.defaultSelected)
  }
  return false
}

document.addEventListener("turbo:before-morph-element", (event) => {
  if (event.target.matches("input, textarea, select") && isBeingEdited(event.target)) {
    event.preventDefault()
  }
})
