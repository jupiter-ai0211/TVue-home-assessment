import { defineConfig } from "vitest/config"
import path from "node:path"
import { fileURLToPath } from "node:url"

const root = path.dirname(fileURLToPath(import.meta.url))

export default defineConfig({
  test: {
    environment: "jsdom",
    include: ["test/javascript/**/*.{test,spec}.js"],
    clearMocks: true
  },
  resolve: {
    alias: {
      "@hotwired/stimulus": path.resolve(root, "node_modules/@hotwired/stimulus/dist/stimulus.js")
    }
  }
})
