# GCP Solutions Labs

Hands-on labs for the **SecureTechWithJKA** Google Cloud solutions series. Each episode teaches Google Cloud services
as one real solution: an incident, the architecture that stops it, and one control removed to watch it break. Each
lab rebuilds that solution in your own project with Terraform run by **Infrastructure Manager**, and adds a
console click-through for every step.

> ⚠️ **These labs create billable resources.** Read each lab's "Licences and costs" section, set a budget alert
> ([prerequisites](docs/prerequisites.md)), and delete the deployment when you're done. Paid, quota and contract items
> are behind `enable_*` flags that default to off. [Licensing](docs/licensing.md) lists every one.

## Track 1 · Networking & Security (10 episodes)

| # | Episode | Architecture (start here) | Services (home) | Lab | Status |
|---|---|---|---|---|---|
| T1·01 | [Build a Secure Google Cloud Network Using Shared VPC, Firewall Policies, Cloud NAT and Hybrid Connectivity](track1-networking-security/01-leave-the-data-centre/)<br>*Story: Leave the data centre* | [▶ Interactive report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/01-leave-the-data-centre/architecture/solution-report.html)<br>[Diagram](track1-networking-security/01-leave-the-data-centre/architecture/diagram.md) · [Written report](track1-networking-security/01-leave-the-data-centre/architecture/solution-report.md) · [Design decision](track1-networking-security/01-leave-the-data-centre/architecture/adr-001-private-google-access-explicit.md) · [Threat notes](track1-networking-security/01-leave-the-data-centre/architecture/threat-notes.md) | Resource Manager, Organization Policy Service, VPC & Shared VPC, Cloud NGFW Essentials, Cloud Router, Cloud NAT, Private Google Access, Serverless VPC access, Cloud Interconnect, Cloud VPN (HA VPN), Network Connectivity Center | Part A + Part B | Built, not yet test-deployed |
| T1·02 | [Deliver a Global Website on Google Cloud Using Cloud DNS, Load Balancing and Cloud CDN](track1-networking-security/02-go-global-edge/)<br>*Story: Go global and deliver at the edge* | [▶ Interactive report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/02-go-global-edge/architecture/solution-report.html)<br>[Diagram](track1-networking-security/02-go-global-edge/architecture/diagram.md) · [Written report](track1-networking-security/02-go-global-edge/architecture/solution-report.md) · [Design decision](track1-networking-security/02-go-global-edge/architecture/adr-001-cache-mode-per-backend.md) · [Threat notes](track1-networking-security/02-go-global-edge/architecture/threat-notes.md) | Cloud Domains, Cloud DNS, Cloud Load Balancing, NEGs, Network Service Tiers, Cloud CDN, Media CDN, Service Extensions, CDN Interconnect (explain only) | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·03 | [Protect Websites and APIs from Attacks and Bots Using Cloud Armor, Fraud Defense and Apigee](track1-networking-security/03-defend-the-storefront/)<br>*Story: Defend the storefront and its APIs* | [▶ Interactive report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/03-defend-the-storefront/architecture/solution-report.html)<br>[Diagram](track1-networking-security/03-defend-the-storefront/architecture/diagram.md) · [Written report](track1-networking-security/03-defend-the-storefront/architecture/solution-report.md) · [Design decision](track1-networking-security/03-defend-the-storefront/architecture/adr-001-rate-limit-on-the-token.md) · [Threat notes](track1-networking-security/03-defend-the-storefront/architecture/threat-notes.md) | Certificate Manager, Cloud Armor (WAF, rate limiting, bot management, Adaptive Protection), Google Cloud Fraud Defense (reCAPTCHA), Identity Platform, Apigee Advanced API Security, Web Risk | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·04 | [Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager](track1-networking-security/04-every-app-a-front-door/)<br>*Story: Every app a front door* | [▶ Interactive report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/04-every-app-a-front-door/architecture/solution-report.html)<br>[Diagram](track1-networking-security/04-every-app-a-front-door/architecture/diagram.md) · [Written report](track1-networking-security/04-every-app-a-front-door/architecture/solution-report.md) · [Design decision](track1-networking-security/04-every-app-a-front-door/architecture/adr-001-iap-on-every-app.md) · [Threat notes](track1-networking-security/04-every-app-a-front-door/architecture/threat-notes.md) | Identity-Aware Proxy, Cloud Identity (2SV), Titan Security Keys, Workforce Identity Federation, Chrome Enterprise Premium + Endpoint Verification, Access Context Manager, Managed Microsoft AD, OS Login, Privileged Access Manager | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·05 | [Secure Service-to-Service Traffic on GKE Using Cloud Service Mesh, mTLS and Authorization Policies](track1-networking-security/05-who-can-unlock/)<br>*Story: Who can unlock 2 million cars?* | [▶ Interactive report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/05-who-can-unlock/architecture/solution-report.html)<br>[Diagram](track1-networking-security/05-who-can-unlock/architecture/diagram.md) · [Written report](track1-networking-security/05-who-can-unlock/architecture/solution-report.md) · [Design decision](track1-networking-security/05-who-can-unlock/architecture/adr-001-authorize-by-identity-in-the-mesh.md) · [Threat notes](track1-networking-security/05-who-can-unlock/architecture/threat-notes.md) | Gateway API on GKE, Cloud Service Mesh (mTLS, authorization, timeouts, retries, outlier detection), Certificate Authority Service, GKE Dataplane V2, Workload Identity Federation for GKE, Private Service Connect, Service Directory | Terraform (`act = 1`, `act = 2`) + `k8s/` YAML per hop | Built, not yet test-deployed |
| T1·06 | Coming next | | | | |

### Reserved for later

Bonus episodes held for after the main series. They aren't built or scheduled yet, and titles may change.

| # | Episode | The problem it solves | Status |
|---|---|---|---|
| T1·R1 | Stop Crypto-Mining Attacks on Google Cloud Using Org Policy, Quotas and Threat Detection | A startup's leaked service account key runs up a huge bill over a weekend | Reserved |
| T1·R2 | Keep Customers' Data Separate in a SaaS App Using Tenant Isolation on GKE and BigQuery | One customer opens a report and sees a competitor's numbers | Reserved |
| T1·R3 | Protect AI Models and Training Data from Tampering Using Vertex AI and Signed Artifacts | A downloaded model carries hidden code, and poisoned data changes its answers | Reserved |

## Track 2 · DevOps / DevSecOps (7 episodes)

Coming after Track 1.

### Reserved for later

| # | Episode | The problem it solves | Status |
|---|---|---|---|
| T2·R1 | Change a Live Database Without Downtime Using Cloud SQL and Cloud Deploy | A renamed column takes bookings offline, and rolling back the code doesn't fix it | Reserved |
| T2·R2 | Survive a Google Cloud Region Outage Using Multi-Region Cloud Run and Database Replicas | The failover plan exists, but nobody has ever tested it | Reserved |
| T2·R3 | Deploy from GitHub to Google Cloud Without Keys Using Workload Identity Federation | A former contractor's copy of a deploy key still works | Reserved |

## How every lab is laid out

```
<episode>/
  README.md        the student guide: services table, costs, deploy, console click-through, prove, break, clean up
  deploy.md        Infrastructure Manager commands
  verify.md        how to prove it works, and the episode's break-it, reproduced safely
  terraform/       one deployment per lab (T1·01 has part-a/ and part-b/); T1·05 adds k8s/ for the cluster side
  img/             the solution board from the video, plus console screenshots
  architecture/    interactive solution report, text diagram, written report, design decision, threat notes
```

Every lab's `architecture/` folder is generated from one data file per lab by `python docs/report/build_reports.py` (the services table comes straight from the lab's README). The interactive reports use the shared engine in `docs/report/`.

Start with [prerequisites](docs/prerequisites.md).

## Licence

[MIT](LICENSE). Use, copy and adapt the labs freely. You run them in your own project, at your own cost.
