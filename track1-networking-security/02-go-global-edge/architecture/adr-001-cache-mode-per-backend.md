# ADR-001 · Set the Cloud CDN cache mode per backend, with no CDN on personalised AI answers

**Status:** accepted (as taught in T1·02)

## Context

One load balancer serves product images, video and an AI assistant whose answers are personal. Latency pressure invites turning on CDN everywhere.

## Decision

Cloud CDN only on static backends (images) with CACHE_ALL_STATIC; Media CDN for video; no CDN on the assistant's backend, whose responses carry Cache-Control: private, no-store. FORCE_CACHE_ALL is never used on a backend that returns user-specific content.

## Alternatives considered

- CDN everywhere with FORCE_CACHE_ALL (the incident): caches private answers
- USE_ORIGIN_HEADERS on the assistant: safe only if every response is correctly marked, one bug away from a leak
- No CDN at all: the origin buckles on launch day

## Consequences

- Assistant latency comes from regions and GPU capacity, not caching
- Cache configuration is reviewed per backend in code
- A cache-hit alert on /assistant is a useful canary
