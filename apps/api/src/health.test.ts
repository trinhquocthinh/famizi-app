import { describe, expect, it } from "vitest";
import { API_HEALTH_PATH } from "@src/index.js";

describe("health", () => {
  it("trả đường dẫn health của API", () => {
    expect(API_HEALTH_PATH).toBe("/api/health");
  });
});
