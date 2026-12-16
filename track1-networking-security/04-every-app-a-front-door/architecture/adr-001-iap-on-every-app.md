# ADR-001 · One front door (IAP) on every app, instead of a VPN or per-app sign-in

**Status:** accepted (as taught in T1·04)

## Context

340 AI-built apps, many by people who aren't developers, used by staff and subcontractors on their own laptops. A VPN puts the network in trust; per-app sign-in depends on each builder getting it right.

## Decision

Every app runs behind Identity-Aware Proxy, turned on on the service itself. IAP demands an identity (Cloud Identity with security keys, or a federated subcontractor), an access level (country, and device with Chrome Enterprise Premium) and the IAP-secured Web App User role. Apps never see unauthenticated traffic.

## Alternatives considered

- A VPN for everyone: one stolen credential reaches every app on the network
- Sign-in built into each app: 340 chances to get it wrong
- Ban AI-built apps: the business wouldn't, and shadow apps would appear anyway

## Consequences

- A new app is safe only if IAP is on: back it with org policy and a deploy template
- Device posture needs a Chrome Enterprise Premium licence
- Subcontractor access depends on their identity provider staying healthy
