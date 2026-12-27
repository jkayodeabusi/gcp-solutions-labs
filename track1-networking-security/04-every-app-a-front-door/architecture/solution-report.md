# T1·04 · Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager

**Solution report** · status: lab built 2026-12-16 · validated offline · not yet test-deployed · interactive version: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/04-every-app-a-front-door/architecture/solution-report.html)

|  |  |
|---|---|
| **Company** | A construction and engineering group (composite): 3,000 staff, sites in three countries, hundreds of subcontractor firms on their own laptops |
| **The problem** | Staff built 340 apps with AI in six months. An invoice-approval app went live with public access outside the governed folder; an AI agent found its link in a stolen subcontractor mailbox and approved 37 fake invoices |
| **What must stay true** | Staff keep building apps; subcontractors keep their own sign-in; nobody reaches an app without proving who they are, what they hold and what they're on; admin rights exist only for the job |
| **Story shape** | You're the architect: six forks on the decision path |
| **Episode** | T1·04 · Story: Every app a front door · Track 1 · Networking & Security |

---

## 1. The business scenario

The construction group didn't ban AI-built apps; the business backed them. But every one of the 340 was its own front door. The invoice-approval app was deployed in a project outside the governed folder, with public access, so it never asked who was there. An attacker broke into one subcontractor's mailbox, and an AI agent read two years of mail, found the app's link and filled in the form 37 times. The fix is one decision path that every request to every app walks, whoever built the app.

## 2. The solution, step by step

1. **The ask.** Ban the apps, or back them? The board backs them, if every app gets the same front door.
2. **Fork 1 · A link or an identity?** Identity-Aware Proxy goes on the Cloud Run service itself: every request is checked before the app loads. Only IAP's service agent may invoke the app.
3. **Fork 2 · Password or something you hold?** Cloud Identity enforces 2-Step Verification with *Only security key* for the finance and site-manager groups: Titan keys or passkeys. A phished password alone gets nowhere.
4. **Fork 3 · Accounts for subcontractors?** No. Workforce Identity Federation trusts each firm's own identity provider, and an attribute condition lets in only its site crew.
5. **Fork 4 · Any device?** Chrome Enterprise Premium with Endpoint Verification reports the laptop's state; Access Context Manager turns it (and the country) into an access level that IAP demands.
6. **Fork 5 · The old estate.** Managed Microsoft AD runs the Windows domain; OS Login makes SSH to Linux servers an IAM decision, reached through IAP's TCP forwarding.
7. **Fork 6 · Admin power?** Privileged Access Manager: Cloud Run Admin on request, approved, for one hour, logged.
8. **Break it.** A copy of the app with `allUsers` and no IAP. The agent needs nothing but the link. Rewind: the org policy refuses `allUsers` in the governed folder.

## 3. Architecture

Play it: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/04-every-app-a-front-door/architecture/solution-report.html). The text view:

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

## 4. Every service and its job

| Service | Job in this solution | What it stops | Hands to | The one setting |
|---|---|---|---|---|
| Identity-Aware Proxy | The front door: checks who you are, and your context, on every request before the app loads | Anyone with the link getting in | A verified identity: the app | IAP on the Cloud Run service itself (GA March 2026); only IAP-secured Web App User gets in |
| Cloud Identity (2SV) | Proves the person is who they say | A stolen password on its own | The signed-in user: IAP | 2SV enforced per org unit or group, methods: Only security key. Hand out keys first |
| Titan Security Keys | A phishing-resistant key you hold | Fake sign-in pages and pushed codes | The key's proof: Cloud Identity | Two keys per person. Passkeys count too |
| Workforce Identity Federation | Subcontractors sign in with their own firm's identity provider | Shared accounts and copied user lists | A federated identity: IAP | An attribute condition: only the site-crew group. Nothing is synced |
| Chrome Enterprise Premium | Reports the laptop's state through Endpoint Verification | The right person on an unsafe, unmanaged laptop | Device attributes: Access Context Manager | Endpoint Verification on every laptop that opens company apps (licence, 60-day trial) |
| Access Context Manager | Turns device and place into access levels | Access from the wrong country or device | An access level: IAP's condition | The access level is a condition on the IAP binding |
| Managed Microsoft AD | Google-run domain controllers for the Windows estate | Self-run, unpatched domain controllers on site | Domain identities: site PCs and file shares | A forest trust with the on-premises domain |
| OS Login | SSH access to Linux servers decided by IAM roles | Metadata keys that outlive the person | The login decision: the VM | enable-oslogin = TRUE, plus the compute.requireOsLogin org policy |
| Privileged Access Manager | Admin rights on request: approved, time-boxed, logged | Standing admin rights an attacker inherits | A temporary role binding: IAM | A short maximum duration and an approver who isn't the requester |

Stage props and badges: Cloud Run and Compute Engine are stage props. Organization Policy Service (T1·01) is a badge: domain-restricted sharing blocks allUsers in the governed folder.

## 5. Design rules (what people get wrong)

- IAP goes on the service, not on a list of apps someone remembers: a new app without it is the incident.
- Grant IAP-secured Web App User to groups, and put the access level on that binding as a condition, not in a separate gate.
- Hand out two security keys before enforcing *Only security key*, and never enforce on your own admin org unit first.
- Federate subcontractors; don't create accounts for them. The attribute condition is what keeps the rest of their directory out.
- OS Login without the requireOsLogin policy is a switch anyone with metadata rights can turn off.
- No standing admin on production apps: PAM with an approver, an hour at most.

## 6. The AI in the mix

- **AI workload:** 340 apps built by staff with AI. The solution doesn't ban them; it gives each one the same front door, automatically.
- **AI attack:** an AI agent read a stolen mailbox, found the app's link and filled in the form 37 times. It had no identity to show, so the front door alone stops it.

## 7. Break it

Set `break_it = true`: a copy of the invoice app with `allUsers` as invoker and IAP off. `curl` it with no sign-in and the page comes back, which is all the agent needed. Rewind with `break_it = false`; in a real organization the T1·01 org policy (domain-restricted sharing) refuses `allUsers` in the governed folder. Mini break-it: `break_it_ssh = true` turns OS Login off and adds a project-wide SSH key that works on every VM, whoever holds it.

## 8. Build, act by act

| Act | What gets built | In the lab |
|---|---|---|
| 1 · The front door | IAP on the invoice app; Cloud Identity 2SV with security keys; Chrome Enterprise Premium and Access Context Manager; OS Login on the site-ops servers | <code>act = 1</code>: Cloud Run + IAP, the IAP service agent as the only invoker, access levels (org), OS Login VM. 2SV is an Admin console step |
| 2 · Everyone else | Workforce Identity Federation for subcontractors; Managed Microsoft AD; Privileged Access Manager | <code>act = 2</code>: workforce pool (org), PAM entitlement, gated Managed AD |
| 3 · Break it | An app copy with public access and no IAP; the agent walks in | <code>break_it = true</code>, then back to false; mini: <code>break_it_ssh = true</code> |

## 9. Prove it works

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | Open the app as an allowed user | Google sign-in, then the page | not yet test-deployed |
| 2 | Open it as anyone else, or curl with no session | Denied before the app loads (302 / 401) | not yet test-deployed |
| 3 | Allowed user from a country outside the access level (org) | Denied by the access level | not yet test-deployed |
| 4 | 2SV test user signs in without a key | Refused | not yet test-deployed |
| 5 | SSH as an ssh_users member | In, through IAP, as the OS Login user | not yet test-deployed |
| 6 | PAM request, approved | Cloud Run Admin for the grant's length, then gone | not yet test-deployed |
| 7 | break_it = true: curl the copy | 200: anyone with the link gets in | not yet test-deployed |
| 8 | break_it_ssh = true: SSH with the contractor key | In; after restore: Permission denied (publickey) | not yet test-deployed |

## 10. What the lab contains

- `terraform/`: Infrastructure Manager deployment, `act = 1` then `act = 2`; `break_it` and `break_it_ssh` replay the episode's mistakes
- Gated (default off): `enable_org_resources` (access levels, workforce pool, requireOsLogin), `enable_device_posture` (Chrome Enterprise Premium), `enable_managed_ad`
- `README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`

## 11. Still to check

- Test-deploy into a lab project and record results in the tests table
- Confirm the `gcloud pam grants create` flags against the current release
- Confirm the Managed Microsoft AD wording on zones (domain controllers in at least two zones per region)

## Sources

- <https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run>
- <https://docs.cloud.google.com/iap/docs/enabling-cloud-run>
- <https://knowledge.workspace.google.com/admin/security/deploy-2-step-verification>
- <https://docs.cloud.google.com/iam/docs/workforce-identity-federation>
- <https://docs.cloud.google.com/chrome-enterprise-premium/docs/access-protection>
- <https://docs.cloud.google.com/endpoint-verification/docs/device-information>
- <https://docs.cloud.google.com/managed-microsoft-ad/docs/overview>
- <https://docs.cloud.google.com/compute/docs/oslogin>
- <https://docs.cloud.google.com/iam/docs/pam-overview>
- <https://docs.cloud.google.com/resource-manager/docs/organization-policy/restricting-domains>
