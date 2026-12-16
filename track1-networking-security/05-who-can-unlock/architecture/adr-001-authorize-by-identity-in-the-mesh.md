# ADR-001 · Authorize service-to-service calls by workload identity in the mesh, not by network location

**Status:** accepted (as taught in T1·05)

## Context

About 60 services share one cluster. Any of them can be compromised through its inputs (telemetry reads messages from 2 million cars). Encryption alone proves who is calling, not whether they may.

## Decision

Cloud Service Mesh in STRICT mTLS, with an ALLOW authorization policy on every sensitive service naming the caller's service account, method and path. Dataplane V2 network policies stay underneath as a coarse wall, with deny logging.

## Alternatives considered

- Network policy only: can't tell a compromised platform-tier service from a healthy one
- mTLS only (the incident): every caller is encrypted and authenticated, and all are allowed
- Application-level API keys between services: keys leak and nobody rotates them

## Consequences

- Every new caller needs a policy change: treat policies as code, reviewed with the service
- Mesh is billed per client
- The load balancer isn't a mesh member, so the published service keeps a narrow PERMISSIVE port, fenced by network policy
