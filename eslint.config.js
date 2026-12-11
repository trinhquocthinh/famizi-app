import { readdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import js from "@eslint/js";
import importPlugin from "eslint-plugin-import";
import tseslint from "typescript-eslint";

const rootDir = path.dirname(fileURLToPath(import.meta.url));

// Đọc động các thư mục trong modules/ để luật cô lập áp sẵn cho module thêm mới sau này
const moduleNames = readdirSync(path.resolve(rootDir, "modules"), {
  withFileTypes: true,
})
  .filter((entry) => entry.isDirectory())
  .map((entry) => entry.name);

const crossModuleZones = moduleNames.map((mod) => ({
  target: `./modules/${mod}`,
  from: "./modules",
  except: [`./${mod}`],
  message: `Module "${mod}" không được import trực tiếp từ module khác; giao tiếp qua packages/contracts hoặc cổng lắp ráp.`,
}));

const restrictedZones = [
  // Bốn tầng Clean Architecture: presentation -> application -> domain; infrastructure -> application
  {
    target: "./**/src/**/domain/**",
    from: [
      "./**/src/**/application/**",
      "./**/src/**/infrastructure/**",
      "./**/src/**/presentation/**",
    ],
    message:
      "Tầng domain không được import application/, infrastructure/ hoặc presentation/.",
  },
  {
    target: "./**/src/**/application/**",
    from: ["./**/src/**/infrastructure/**", "./**/src/**/presentation/**"],
    message:
      "Tầng application không được import infrastructure/ hoặc presentation/.",
  },
  {
    target: "./**/src/**/infrastructure/**",
    from: "./**/src/**/presentation/**",
    message: "Tầng infrastructure không được import presentation/.",
  },
  // Cô lập module và giới hạn package nội bộ cho modules/
  ...crossModuleZones,
  {
    target: "./modules",
    from: "./packages",
    except: ["./contracts"],
    message:
      "Module chỉ được import packages/contracts trong số các package nội bộ.",
  },
  {
    target: "./modules",
    from: "./apps",
    message: "Module không được import từ apps/**.",
  },
  // Luật riêng frontend apps/app-web
  {
    target: [
      "./apps/app-web/src/shared/constants",
      "./apps/app-web/src/shared/utils",
    ],
    from: "./apps/app-web/src/features",
    message: "shared/constants và shared/utils không được import từ features/.",
  },
  {
    target: "./apps/app-web/src/**/presentation/components/**",
    from: [
      "./apps/app-web/src/**/presentation/pages/**",
      "./apps/app-web/src/shared/pages/**",
    ],
    message: "Component trong presentation/components/ không được import page.",
  },
];

const domainForbiddenImportPaths = [
  { name: "hono", message: "Tầng domain không được phụ thuộc hono." },
  {
    name: "drizzle-orm",
    message: "Tầng domain không được phụ thuộc drizzle-orm.",
  },
  { name: "react", message: "Tầng domain không được phụ thuộc react." },
  { name: "react-dom", message: "Tầng domain không được phụ thuộc react-dom." },
];

const domainForbiddenImportPatterns = [
  {
    group: ["hono/*", "drizzle-orm/*", "react/*", "react-dom/*"],
    message:
      "Tầng domain phải thuần nghiệp vụ, không import framework hoặc ORM.",
  },
];

const moduleInternalPackagePatterns = [
  {
    group: ["@famizi/*", "!@famizi/contracts", "!@famizi/contracts/*"],
    message:
      "Module chỉ được import @famizi/contracts trong số các package nội bộ.",
  },
];

const codeFiles = ["**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}"];

export default tseslint.config(
  {
    ignores: ["**/dist/**", "**/node_modules/**", ".yarn/**", "**/._*"],
  },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    files: codeFiles,
    plugins: {
      import: importPlugin,
    },
    settings: {
      "import/resolver": {
        typescript: {
          alwaysTryTypes: true,
          noWarnOnMultipleProjects: true,
          project: [
            "apps/*/tsconfig.json",
            "modules/*/tsconfig.json",
            "packages/*/tsconfig.json",
          ],
        },
      },
    },
    rules: {
      "import/no-restricted-paths": [
        "error",
        {
          basePath: rootDir,
          zones: restrictedZones,
        },
      ],
      "max-lines": [
        "error",
        { max: 250, skipBlankLines: true, skipComments: true },
      ],
      "max-lines-per-function": [
        "error",
        { max: 60, skipBlankLines: true, skipComments: true },
      ],
    },
  },
  {
    files: ["modules/**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          patterns: moduleInternalPackagePatterns,
        },
      ],
    },
  },
  {
    files: ["**/src/**/domain/**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          paths: domainForbiddenImportPaths,
          patterns: domainForbiddenImportPatterns,
        },
      ],
      "no-restricted-properties": [
        "error",
        {
          object: "process",
          property: "env",
          message:
            "Tầng domain không được đọc process.env; hãy truyền cấu hình qua tham số.",
        },
      ],
    },
  },
  // Kết hợp cả hai luật no-restricted-imports cho domain/ bên trong modules/
  {
    files: ["modules/**/src/**/domain/**/*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          paths: domainForbiddenImportPaths,
          patterns: [
            ...domainForbiddenImportPatterns,
            ...moduleInternalPackagePatterns,
          ],
        },
      ],
    },
  },
);
