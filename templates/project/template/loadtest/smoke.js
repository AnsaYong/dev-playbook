// Load test (playbook stage 05): run it with `make loadtest` before go-live and before a big change.
//
// It fails (non-zero exit) when the latency budget or the error budget is missed:
//   - the 95th-percentile response time must stay under P95_MS (default 500 ms)
//   - fewer than 1 % of requests may fail
//
// Set the load from the brief: VUS (virtual users) = expected peak concurrent users x 3.
//   make loadtest VUS=60 DURATION=2m P95_MS=400
//
// This starter only requests the home page and the health check. The limit of 20 requests per
// second per address in nginx/snippets/app.conf applies to /api/, so a test that calls the API from
// one machine needs either a staging copy with that limit raised, or fewer requests. Add the real
// user journeys (log in once in setup(), then repeat the 3-5 calls a user makes) as you build them.
import http from "k6/http";
import { check, sleep } from "k6";

const BASE = __ENV.BASE_URL || "http://nginx";
const P95_MS = Number(__ENV.P95_MS || 500);

export const options = {
  vus: Number(__ENV.VUS || 10),
  duration: __ENV.DURATION || "30s",
  insecureSkipTLSVerify: true, // the temporary certificate is self-signed
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: [`p(95)<${P95_MS}`],
  },
};

export default function () {
  const home = http.get(`${BASE}/`);
  check(home, { "home page answers 200": (r) => r.status === 200 });

  const ready = http.get(`${BASE}/health/ready`);
  check(ready, { "ready answers 200": (r) => r.status === 200 });

  sleep(1); // a user pauses between actions
}
