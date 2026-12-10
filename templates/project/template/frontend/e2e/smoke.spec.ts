import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

// The smoke test. Add one test per critical journey (login, the core workflow); keep it to 3-5.
test("the app loads and the backend reports healthy", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { name: "It works." })).toBeVisible();
  await expect(page.getByText("Backend status:")).toContainText("ok");
});

// Accessibility (playbook stages 01 and 05): WCAG 2.2 level AA, checked by axe. Repeat the
// check for every screen you add, after the page has loaded. axe finds only part of the
// problems, so also walk each new screen with the keyboard alone.
test("the home page has no detectable accessibility violations", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByText("Backend status:")).toContainText("ok");
  const results = await new AxeBuilder({ page })
    .withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"])
    .analyze();
  expect(results.violations).toEqual([]);
});
