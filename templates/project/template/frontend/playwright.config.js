import { defineConfig } from "@playwright/test";

// `make e2e` runs this against the production-like stack (Nginx, backend, database).
export default defineConfig({
  testDir: "e2e",
  outputDir: "/tmp/playwright-results",
  reporter: "list",
  use: { baseURL: process.env.BASE_URL || "http://localhost:8080" },
});
