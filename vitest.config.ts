import tsconfigPaths from "vite-tsconfig-paths";
import { defineConfig } from "vitest/config";

export default defineConfig({
  // Đọc tsconfig từng workspace để alias @src/* trỏ đúng src của workspace chứa file
  plugins: [tsconfigPaths()],
  test: {
    include: ["{apps,modules,packages}/*/src/**/*.test.{ts,tsx}"],
    // Ổ exFAT của macOS sinh file ._* cạnh mỗi file
    exclude: ["**/node_modules/**", "**/._*"],
    coverage: {
      provider: "v8",
      include: ["{apps,modules,packages}/*/src/**/*.{ts,tsx}"],
      exclude: ["**/*.test.{ts,tsx}", "**/._*"],
      thresholds: {
        "**/domain/**": { lines: 80 },
        "**/application/**": { lines: 80 },
      },
    },
  },
});
