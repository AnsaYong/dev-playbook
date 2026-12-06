import { render, screen } from "@testing-library/react";
import { afterEach, expect, test, vi } from "vitest";
import App from "./App.jsx";

afterEach(() => vi.unstubAllGlobals());

test("shows the backend status once the health check answers", async () => {
  vi.stubGlobal("fetch", vi.fn().mockResolvedValue({ json: async () => ({ status: "ok" }) }));
  render(<App />);
  expect(await screen.findByText("ok")).toBeInTheDocument();
});

test("says so when the backend cannot be reached", async () => {
  vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("down")));
  render(<App />);
  expect(await screen.findByText("unreachable")).toBeInTheDocument();
});
