import { expect, test } from "@playwright/test";

// The smoke test. Add one test per critical journey (login, the core workflow); keep it to 3-5.
test("the app loads and the backend reports healthy", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { name: "It works." })).toBeVisible();
  await expect(page.getByText("Backend status:")).toContainText("ok");
});
