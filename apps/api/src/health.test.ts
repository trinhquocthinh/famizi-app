import { describe, expect, it } from "vitest";
import { HEALTH_PATH } from "@src/health.js";

describe("health", () => {
  it("trả đường dẫn health của API", () => {
    expect(HEALTH_PATH).toBe("/api/health");
  });
});
