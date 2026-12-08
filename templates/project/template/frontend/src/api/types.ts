// Types for the backend API, taken from the generated schema (src/api/schema.d.ts).
// Never edit schema.d.ts by hand: change the backend, then run `make api-types`.
import type { components } from "./schema";

export type Me = components["schemas"]["Me"];

// A compile-time check, not runtime code: if the backend stops returning a field the frontend
// relies on, regenerating the schema makes `tsc` (part of `make lint`) fail right here.
export const meFieldsUsed = ["username"] as const satisfies readonly (keyof Me)[];
