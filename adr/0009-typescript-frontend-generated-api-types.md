# ADR-0009: TypeScript for the frontend, with API types generated from the backend schema

- **Date:** 2026-12-08
- **Status:** Accepted
- **Applies to:** every project with a frontend. A throwaway prototype under two weeks may stay plain JavaScript.

## Context

[ADR-0001](0001-django-drf-react-monolith.md) chose React 18 + Vite and said nothing about the
language, so the template shipped plain JavaScript by default, not by decision. Four things make
that default worth replacing:

1. **The API contract stopped at the backend.** Stage 04 now requires typed responses and
   `make api-diff` catches breaking changes. But a frontend written in JavaScript never reads that
   contract: rename a field and the first to find out is a user, at runtime. The contract needs a
   consumer that fails in CI.
2. **There is no second reader.** Working alone, the compiler is the one reviewer that never
   tires and costs nothing per review. This matters more with an AI agent editing the code: a type
   check is a deterministic test of its output, which is stage 13's rule that enforcement beats
   advice.
3. **Consistency.** My larger projects already use TypeScript. Two frontend languages across
   ventures is a second thing to know, patch and remember (principle 2).
4. **Refactoring.** Renaming a prop or changing a response shape lists every place that must change.
   That is the "change propagation" idea in `CLAUDE.md`, done by the compiler.

What TypeScript does **not** do: types are erased before the code runs. They check what the
frontend *assumes* the server sends; they cannot catch a server that sends something else.

## Decision

1. **TypeScript, strict.** Source files are `.ts` and `.tsx`; `tsconfig.json` has `strict` on.
2. **The type check is part of lint.** `npm run lint` is ESLint (with typescript-eslint) followed by
   `tsc --noEmit`, and `npm run build` type-checks too. Pre-commit, `make lint` and CI all call
   those, so a type error blocks a commit, a merge and an image build.
3. **API types are generated, never written.** `scripts/api-types.sh` (`make api-types`) turns the
   backend's OpenAPI schema into `frontend/src/api/schema.d.ts` with openapi-typescript. The file is
   committed, so a pull request shows how the API's types changed. CI fails if the committed file
   is out of date. `scripts/openapi.sh` produces the schema for both this and `api-diff`, so they
   cannot disagree.
4. **Types only, no generated client.** Calls stay plain `fetch`. The generated types describe the
   shapes; `src/api/types.ts` names the ones the frontend uses and holds a compile-time check that
   the fields it relies on still exist.
5. **No escape hatches by habit.** `any` and `@ts-ignore` are errors under the lint rules. The
   project's `CLAUDE.md` says the same, and says to fix the type or change the backend.

### How it differs by backend

Both backends already export OpenAPI, so the generator and the frontend are identical. What differs
is where the types come from. Django: drf-spectacular reads serializers, so an endpoint needs a
typed serializer (`@extend_schema(responses=...)`), or it is missing from the schema and from the
types. FastAPI: Pydantic return annotations feed the schema directly, so an unannotated route is
the equivalent gap. The committed `schema.d.ts` therefore differs per framework; the template
ships one for each.

## Alternatives considered

| Option | Why not (or when) |
|---|---|
| Plain JavaScript (the old default) | Nothing catches a renamed field until a user does; the contract from stage 04 ends at the server |
| JavaScript with JSDoc types and `// @ts-check` | The same checker with no renamed files and no build step, so it is the cheap way to start on an existing JavaScript project. Types live in comments, which is awkward for generics and generated types, and less familiar to people and to AI tools. Reasonable for a tiny project; moving to TypeScript later is mechanical |
| Hand-written API types | They drift from the server, which is the failure being prevented |
| A generated client (openapi-fetch, orval, hey-api) | Adds runtime code and the generator's opinions. Types-only keeps `fetch` and one dev dependency. Revisit when hand-written `fetch` wrappers become repetitive; openapi-fetch is the lightest and reuses the same generated types |
| Runtime validation of responses (zod, valibot) | The only thing that catches a server that lies at runtime. It duplicates the schema unless generated from it. Add per project at risky boundaries (third-party APIs, uploads), not by default |
| Contract tests (Schemathesis, Pact) | They test the server against its own schema. Complementary, not a substitute: they do not fail the frontend build |
| tRPC or GraphQL code generation | Need the backend built around them; this stack is REST on Django or FastAPI |

## Consequences

- **Good:** a backend change that affects the frontend fails CI at the exact lines to fix; the
  frontend has a typed contract it did not have; AI-written frontend code gets a deterministic check;
  one language across projects.
- **Bad / costs:** more tooling to keep current (TypeScript, typescript-eslint and their
  compatibility; Dependabot batches them); a longer build and lint; learning; generated types add
  a file to every API change (`make api-types`); `/health/ready` is not in the schema and is typed by
  hand.
- **Revisit when:** TypeScript or typescript-eslint majors repeatedly break the template; the
  number of endpoints justifies a generated client; or a project's API is untyped enough that the
  generated file is mostly empty (then fix the backend types, not this decision).

---
Rules: ADRs are never edited after acceptance except to change Status. To change a decision,
write a new ADR that supersedes this one.
