# Frontend

React 18, TypeScript (strict) and Vite. Run everything from the repository root with `make`, which
uses the dev container. The root `README.md` has the quick start.

## Layout

- `src/`: the app. `App.test.tsx` and `setupTests.ts` are the unit tests (Vitest).
- `src/api/schema.d.ts`: types **generated** from the backend's OpenAPI schema. Never edit it by
  hand; run `make api-types` after any backend API change, commit the result, then fix the type
  errors it reveals. `src/api/types.ts` names the types the app uses.
- `e2e/`: the browser tests (Playwright, with an accessibility check). `make e2e` runs them against
  the production-like stack.
- `tsconfig.app.json` covers `src/` (browser code and unit tests, with browser types). `tsconfig.node.json` covers the Vite and
  Playwright configuration and `e2e/` (Node types). `tsconfig.json` just points at both.

## Commands

- `make dev`: Vite with hot reload on :5173, proxying `/api` to the backend.
- `make lint`: ESLint, then `tsc -b`. A type error fails it, and so it fails pre-commit and CI.
- `make test`: backend tests, then these unit tests.
- `make api-types`: regenerate `src/api/schema.d.ts`.

## Rules

- No `any`, no `@ts-ignore`, and no `as` cast without a comment saying why it is safe.
- Add a dependency with `npm install <package>` in this folder, using the Node version in `.nvmrc`.
  Commit `package.json` and `package-lock.json` together; the next `make dev` reinstalls from the
  lockfile.
- Rules for an AI agent in this project are in `CLAUDE.md`.
