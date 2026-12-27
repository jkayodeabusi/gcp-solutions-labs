# T1·04 Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager

**The story:** Every app a front door: zero trust for 340 AI-built apps.

Track 1 · Networking & Security · Episode 4 of 10 · SecureTechWithJKA

## 1. Watch first

▶ **Video:** [VIDEO LINK]

A construction and engineering group's staff built 340 apps with AI in six months. One invoice-approval app went live
with public access, in a project outside the governed folder. An attacker's AI agent found its link in a
subcontractor's stolen mailbox, and 37 fake invoices were approved: £214,000. The episode doesn't ban the apps. It
gives every one the same front door. (The company is a composite. Every control in it is real.)

## 2. The solution at a glance

![The decision path from the episode: six forks, six right turns](img/solution-board.png)

**Architecture:** [interactive solution report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/04-every-app-a-front-door/architecture/solution-report.html) (play the request, step through the acts, break it, click any service) · [text diagram](architecture/diagram.md) · [written report](architecture/solution-report.md) · [design decision](architecture/adr-001-iap-on-every-app.md) · [threat notes](architecture/threat-notes.md)

Every request to every app takes the same path, the **decision path**:
- **Act 1:** Identity-Aware Proxy sits in front of the app and asks *who is this, and are they allowed in?* on every
  request (the reception desk). Cloud Identity with 2-Step Verification and Titan Security Keys proves the person is
  who they say (the key you hold). Chrome Enterprise Premium and Access Context Manager check the laptop and the place
  (the hard-hat check).
- **Act 2:** Workforce Identity Federation lets subcontractors in with their own firm's sign-in (the visitor's own
  badge). Managed Microsoft AD and OS Login cover the Windows estate and the Linux servers. Privileged Access Manager
  hands out admin rights for one job, then takes them back (the crane key signed out for one lift).
- **Act 3** deploys a copy of the app with public access and no IAP, then replays the agent: it walks straight in.

The lab builds the same front door in one project. It uses one Terraform folder, applied twice: `act = 1` for Part A,
then `act = 2` for Part B. Google's sample container on Cloud Run stands in for the invoice app. A small VM with no
external IP stands in for the Linux site-ops servers.

## 3. What each service does in this solution

| # | Service | Job in this solution | What it stops | Hands to the next service | The one setting |
|---|---|---|---|---|---|
| 1 | Identity-Aware Proxy | The front door: checks who you are, and your context, on every request before the app loads | Anyone with the link getting in | A verified identity: the app | IAP turned on directly on the Cloud Run service (GA March 2026), and only the IAP-secured Web App User role gets in |
| 2 | Cloud Identity (2SV) | Proves the person is who they say | A stolen password on its own | The signed-in user: IAP | 2-Step Verification enforced per org unit or group, allowed methods "Only security key". Hand out keys before enforcing |
| 3 | Titan Security Keys | A phishing-resistant key you hold | Fake sign-in pages and pushed codes | The key's proof: Cloud Identity | Two keys per person: one on the keyring, one in the drawer. Passkeys count too |
| 4 | Workforce Identity Federation | Subcontractors sign in with their own firm's identity provider | Shared accounts and copied user lists that never get cleaned up | A federated identity: IAP | An attribute condition: only the firm's site-crew group may use the pool. Nothing is synced |
| 5 | Chrome Enterprise Premium + Endpoint Verification | Reports the laptop's state: encryption, screen lock, company approval | A right person on an unsafe, unmanaged laptop | Device attributes: Access Context Manager | Endpoint Verification on every laptop that opens company apps (licence, 60-day trial) |
| 6 | Access Context Manager | Turns device and place into access levels | Access from the wrong country or the wrong device | An access level: IAP's condition | The access level is a condition on the IAP binding, not a separate gate |
| 7 | Managed Microsoft AD | Google-run domain controllers for the Windows estate | Self-run, unpatched domain controllers on site | Domain identities: the site PCs and file shares | A forest trust with the on-premises domain, so people keep one account |
| 8 | OS Login | SSH access to Linux servers decided by IAM roles | Keys copied into metadata that outlive the person | The login decision: the VM | `enable-oslogin = TRUE` for the project, and the `compute.requireOsLogin` org policy so nobody can switch it off |
| 9 | Privileged Access Manager | Admin rights on request, approved, time-boxed and logged | Standing admin rights that an attacker inherits | A temporary role binding: IAM | A short maximum duration and an approver who isn't the requester |

Stage props (used, not taught): Cloud Run, Compute Engine. Badge from another episode: Organization Policy Service
(T1·01): domain-restricted sharing blocks `allUsers` in the governed folder.

## 4. Licences and costs

> **PAID / ENTERPRISE · Chrome Enterprise Premium** (`enable_device_posture`, default off)
> - **What:** the paid Chrome tier that adds device posture (Endpoint Verification signals) to Google's access
>   decisions.
> - **Why the solution needs it:** the hard-hat check. Without it, the right person on an unmanaged laptop gets in.
> - **How to get it:**
>   1. *Admin console → Billing → Get more services*, find Chrome Enterprise Premium and start the 60-day trial.
>   2. *Admin console → Devices*: deploy the Endpoint Verification extension to your test users.
>   3. Sign in to Chrome on a test laptop and check it appears under *Devices → Endpoints*.
>   4. Set `enable_device_posture = true` (needs `enable_org_resources = true`) and re-apply.
> - **Cost:** per-user subscription after the trial.
> - **Without it:** the access level checks the country only. Read section 7, A4, with the episode scene.

> **PAID · Managed Service for Microsoft Active Directory** (`enable_managed_ad`, default off)
> - **What:** a Microsoft AD domain whose domain controllers Google runs, patches and backs up.
> - **Why the solution needs it:** the site PCs and file shares still need a Windows domain.
> - **How to get it:** no sign-up. Billing starts when the domain is created (about 60 minutes). Set
>   `enable_managed_ad = true` with `act = 2`, and **delete it the same day**.
> - **Cost:** per domain per hour: <https://cloud.google.com/managed-microsoft-ad/pricing>
> - **Without it:** follow section 7, B4, as a read-through. The rest of the lab is unaffected.

> **HARDWARE · Titan Security Keys:** bought from the Google Store, or use any FIDO2 key or a passkey you already
> have. The lab sets the 2SV policy; the key itself isn't Terraform.

Everything else is pay-as-you-go and small: a Cloud Run service that scales to zero, one e2-micro VM, and IAP, PAM,
OS Login, Cloud Identity Free and Workforce Identity Federation at no extra charge.

## 5. Prerequisites

- A project used only for this lab, with billing, and a **budget alert** ([prerequisites](../../docs/prerequisites.md)).
- Owner on that project (or the narrow roles in `deploy.md`).
- **For the org parts** (access levels, workforce pool, requireOsLogin, 2SV): a Google Cloud organization with Cloud
  Identity or Google Workspace, and an admin who can grant the org roles in `deploy.md`. Without one, keep
  `enable_org_resources = false`: IAP, OS Login and PAM still work.
- For Part B's federation: a test OIDC identity provider you control, with a `groups` claim.
- Two Google accounts for testing (one allowed, one not), and a second person (or account) to approve PAM requests.

## 6. Option A: deploy as code

Follow [deploy.md](deploy.md). In short: create the Infrastructure Manager service account, copy
`terraform.tfvars.example` to `t104.tfvars`, apply with `act = 1`, then again with `act = 2`.

The outputs:
- `invoice_app_url`: the invoice app, behind IAP.
- `iap_service_agent`: the only identity allowed to invoke it.
- `access_levels`: the levels IAP demands (org resources only).
- `siteops_ssh`: the SSH command, through IAP with OS Login.
- `pam_entitlement`, `workforce_pool`, `managed_ad_domain`: Part B.
- `shadow_app_url`: only during the Act 3 break-it.

## 7. Option B: console click-through

Console paths move. If one has moved, search the console for the service name. Screenshots go in `img/`.

### Part A (Act 1)

**A1 · The invoice app on Cloud Run**
1. *Cloud Run → Deploy container → Service*. Container image URL: `us-docker.pkg.dev/cloudrun/container/hello`.
   Name `site-invoices`, region `europe-west2`.
2. Under *Authentication*, pick **Require authentication**. Do not pick "Allow public access".
3. *Create*. You should see the service with a `run.app` URL.

**A2 · Identity-Aware Proxy on the service** ([docs](https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run))
1. Open the service, then the *Security* tab.
2. Tick **Identity-Aware Proxy (IAP)** and save. The console offers to grant IAP's service agent Cloud Run Invoker:
   accept.
3. *Security → Identity-Aware Proxy*. Find `site-invoices` in the list, tick it, *Add principal*: your account, role
   **IAP-secured Web App User**.
4. Open the `run.app` URL. You should get Google sign-in, then the sample page. Another account gets *"You don't have
   access"*.

**A3 · Cloud Identity 2SV with security keys** (Admin console, `admin.google.com`)
1. *Directory → Organizational units*: create `lab-2sv-test`, and move one test user into it.
2. Give that user a security key (or a passkey) and have them enrol it: *myaccount.google.com → Security → 2-Step
   Verification*.
3. *Security → Authentication → 2-step verification*. Select `lab-2sv-test`. Tick *Allow users to turn on 2-Step
   Verification*, set *Enforcement* to **On**, and *Methods* to **Only security key**. Save.
4. Sign in as the test user with a password and a code: refused. With the key: in. Never enforce on your own admin
   account's org unit until you hold two keys.

**A4 · Access Context Manager (and Chrome Enterprise Premium)** (organization)
1. Switch the console to the organization. *Security → Access Context Manager → Create access level*.
2. Title `site_countries`, *Basic mode*, condition **Geographic locations**: United Kingdom, Ireland, Germany.
3. With Chrome Enterprise Premium: create `site_trusted_device` with **Device policy**: require screen lock, storage
   encryption *Encrypted*, *Require admin approval*.
4. Back in *Security → Identity-Aware Proxy*: edit your principal's role on `site-invoices` and add the access level(s)
   under *Access levels* (they become an IAM condition).
5. Try from an allowed country, then from elsewhere: allowed, then denied.

**A5 · OS Login on the site-ops VM**
1. *Compute Engine → Metadata → Edit*: add `enable-oslogin` = `TRUE`. Save.
2. *Compute Engine → Create instance*: `site-siteops`, e2-micro, Debian 12, and under *Networking* set *External IPv4
   address* to **None**.
3. *VPC network → Firewall → Create rule*: ingress, TCP 22, source `35.235.240.0/20` (IAP's TCP forwarding range).
4. *IAM*: grant yourself **Compute OS Login** and **IAP-secured Tunnel User**.
5. On the VM's row, *SSH*. It connects through IAP, as your OS Login user.
6. With an organization: *IAM & Admin → Organization policies*, find **Require OS Login**
   (`compute.requireOsLogin`), *Manage policy → Override parent's policy → Enforced*.

### Part B (Act 2)

**B1 · Privileged Access Manager** ([docs](https://docs.cloud.google.com/iam/docs/pam-create-entitlements))
1. *IAM & Admin → Privileged Access Manager → Entitlements → Create*.
2. Name `site-fix-invoice-app`, role **Cloud Run Admin**, maximum duration **1 hour**.
3. *Eligible requesters*: you. *Approvers*: another account, with *Require approver justification*.
4. Create. Then *My entitlements → Request grant*, with a reason. Approve it as the other account, and watch it end
   on its own.

**B2 · Workforce Identity Federation** (organization) ([docs](https://docs.cloud.google.com/iam/docs/workforce-identity-federation))
1. Organization view: *IAM & Admin → Workforce Identity Federation → Create pool*: `site-subcontractors`, session
   duration 1 hour.
2. *Add provider → OIDC*: the test provider's issuer URL and client ID. Attribute mapping `google.subject =
   assertion.sub`, `google.groups = assertion.groups`.
3. *Attribute condition*: `'site-crew' in assertion.groups`.
4. In *Security → Identity-Aware Proxy*, add the principal
   `principalSet://iam.googleapis.com/locations/global/workforcePools/site-subcontractors/group/site-crew` with
   **IAP-secured Web App User**. IAP asks for an OAuth client for workforce users the first time: follow its prompt.
5. Sign in through the pool's console sign-in link with a site-crew user: in. Anyone else from the firm: refused.

**B3 · The Chrome Enterprise Premium device check end to end:** with the trial on, open the app from a laptop with
Endpoint Verification and from one without. The second is refused by the access level, even with the right account.

**B4 · Managed Microsoft AD** (paid: delete the same day)
1. *Security → Managed Microsoft AD → Create new AD domain*.
2. Domain name `ad.site-lab.internal`, region `europe-west2`, authorized network `site-net`, reserved range
   `10.40.8.0/24`. *Create*: about 60 minutes.
3. Read, don't do: *Trusts → Create trust* is where a forest trust with an on-premises domain goes (one-way or two-way).

## 8. Prove it works

Follow [verify.md](verify.md) sections 1-7. In short:

| Test | Expected |
|---|---|
| Open the app as an allowed user | Google sign-in, then the page |
| Open it as anyone else, or `curl` it with no session | Denied before the app loads (302 / 401 / "You don't have access") |
| Allowed user, wrong country (org resources) | Denied by the access level |
| 2SV test user without a key | Sign-in refused |
| SSH as an `ssh_users` member | In, through IAP, with no metadata key |
| PAM request | Cloud Run Admin only after approval, gone at the end of the grant |

## 9. Break it (safely)

- **Act 3, the app that skipped the front door** ([verify.md](verify.md) section 8): `break_it = true` adds a copy
  of the app with `allUsers` as invoker and no IAP. `curl` it with no sign-in: the page comes back. That's all the
  agent in the episode needed. Set it back to `false`.
- **Mini break-it, the key that outlived the contract** (section 9): `break_it_ssh = true` turns OS Login off and
  adds a project-wide key. It works on every VM, whoever holds it. Set it back and the key stops working.

## 10. Clean up

```bash
gcloud infra-manager deployments delete "${DEP}/t1-04" --quiet
```

Then by hand:
- **Admin console:** set the `lab-2sv-test` org unit's enforcement back, and move the test user out.
- **Chrome Enterprise Premium trial:** cancel it in *Admin console → Billing* if you won't keep it. It turns into a
  paid subscription at the end of the trial.
- **Managed Microsoft AD:** check it's gone (`gcloud active-directory domains list`). It bills every hour it exists.
- Delete your `contractor-test` key files, and `t104.tfvars` if it holds real IDs.

What keeps billing if left behind: the Managed AD domain (per hour) and the VM (small). Cloud Run scales to zero.

## 11. Learn more

- Identity-Aware Proxy for Cloud Run: <https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run>
- 2-Step Verification: <https://knowledge.workspace.google.com/admin/security/deploy-2-step-verification>
- Workforce Identity Federation: <https://docs.cloud.google.com/iam/docs/workforce-identity-federation>
- Chrome Enterprise Premium access protection: <https://docs.cloud.google.com/chrome-enterprise-premium/docs/access-protection>
- Endpoint Verification device information: <https://docs.cloud.google.com/endpoint-verification/docs/device-information>
- Managed Microsoft AD: <https://docs.cloud.google.com/managed-microsoft-ad/docs/overview>
- OS Login: <https://docs.cloud.google.com/compute/docs/oslogin>
- Privileged Access Manager: <https://docs.cloud.google.com/iam/docs/pam-overview>

**Next:** [T1·05 Secure Service-to-Service Traffic on GKE Using Cloud Service Mesh, mTLS and Authorization Policies](../05-who-can-unlock/): the same idea, one level down. People got a
front door. Now the services inside a GKE platform have to prove who they are to each other.
