# ADR-001 · Key the checkout rate limit on the Fraud Defense session token, not the client IP

**Status:** accepted (as taught in T1·03)

## Context

Checkout is where bots make money. Bots run from thousands of residential IPs, each sending a few requests a minute, so any per-IP threshold that real shoppers pass, bots pass too.

## Decision

Cloud Armor reads the Fraud Defense session token inline. Requests with a low score or no token are redirected to the challenge page; the checkout rate limit is keyed on the token, so one good token can't be reused at scale. Every new rule ships in preview first.

## Alternatives considered

- Per-IP limits (the break-it): bots spread under them
- Block by country or ASN: hurts real shoppers, bots move
- Challenge everyone at checkout: conversion drops on the busiest day

## Consequences

- The shop page must load the Fraud Defense script so shoppers get a token
- Score thresholds need tuning from AUDIT data
- Agent policies are Preview: label them as such
