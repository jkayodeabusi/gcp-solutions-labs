# Architecture · T1·04

The interactive diagram (play the request, step through the build, break it, click any service) is [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/04-every-app-a-front-door/architecture/solution-report.html). The text view:

```text
Every request to every app walks the same decision path:

  site staff ──password + Titan key──► Cloud Identity (2SV: only security key) ─┐
       └──laptop──► Chrome Enterprise Premium (Endpoint Verification)            │ signed-in user
                        └─ device attributes ─► Access Context Manager ──────────┤ access level
  subcontractor crew ──own IdP──► Workforce Identity Federation (site-crew only) ┤ federated identity
                                                                                  ▼
                                                     Identity-Aware Proxy (on the Cloud Run service)
                                                          │ verified identity          │ TCP forwarding :22
                                                          ▼                            ▼
                                                  invoice app (Cloud Run)      site-ops VM ◄── OS Login (IAM decides SSH)
                                                          ▲
  engineer ──request──► Privileged Access Manager ──Cloud Run Admin, 1 h, approved──┘
  Windows estate ──► Managed Microsoft AD (forest trust to on-prem)

Act 3: attacker's AI agent ──link from a stolen mailbox──► invoice app COPY (allUsers, no IAP)  ✗ no identity asked
       Org Policy (T1·01): domain-restricted sharing refuses allUsers in the governed folder
```
