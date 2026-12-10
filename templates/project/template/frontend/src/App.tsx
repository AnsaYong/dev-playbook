import { useEffect, useState } from "react";

// The shape of GET /health/ready. It is not part of the OpenAPI schema (the schema holds /api/v1
// only), so it is written by hand here. Types for /api/v1 come from src/api/schema.d.ts.
type Health = { status: string };

export default function App() {
  const [health, setHealth] = useState("checking…");

  useEffect(() => {
    fetch("/health/ready")
      .then((r) => r.json() as Promise<Health>)
      .then((data) => setHealth(data.status))
      .catch(() => setHealth("unreachable"));
  }, []);

  return (
    <main style={{ fontFamily: "system-ui, sans-serif", padding: "2rem" }}>
      <h1>It works.</h1>
      <p>
        Backend status: <strong>{health}</strong>
      </p>
    </main>
  );
}
