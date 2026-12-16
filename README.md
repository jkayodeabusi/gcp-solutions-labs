# GCP Solutions Labs

Hands-on labs for the **SecureTechWithJKA** Google Cloud solutions series. Each episode teaches Google Cloud services
as one real solution: an incident, the architecture that stops it, and one control removed to watch it break. Each
lab rebuilds that solution in your own project with Terraform run by **Infrastructure Manager**, and adds a
console click-through for every step.

> ⚠️ **These labs create billable resources.** Read each lab's "Licences and costs" section, set a budget alert
> ([prerequisites](docs/prerequisites.md)), and delete the deployment when you're done. Paid, quota and contract items
> are behind `enable_*` flags that default to off. [Licensing](docs/licensing.md) lists every one.

## Track 1 · Networking & Security (10 episodes)

| # | Episode | Services (home) | Lab | Status |
|---|---|---|---|---|
| T1·01 | [Leave the data centre](track1-networking-security/01-leave-the-data-centre/) | Resource Manager, Organization Policy Service, VPC & Shared VPC, Cloud NGFW Essentials, Cloud Router, Cloud NAT, Private Google Access, Serverless VPC access, Cloud Interconnect, Cloud VPN (HA VPN), Network Connectivity Center | Part A + Part B | Built, not yet test-deployed |
| T1·02 | [Go global and deliver at the edge](track1-networking-security/02-go-global-edge/) | Cloud Domains, Cloud DNS, Cloud Load Balancing, NEGs, Network Service Tiers, Cloud CDN, Media CDN, Service Extensions, CDN Interconnect (explain only) | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·03 | [Defend the storefront and its APIs](track1-networking-security/03-defend-the-storefront/) | Certificate Manager, Cloud Armor (WAF, rate limiting, bot management, Adaptive Protection), Google Cloud Fraud Defense (reCAPTCHA), Identity Platform, Apigee Advanced API Security, Web Risk | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·04 | [Every app a front door](track1-networking-security/04-every-app-a-front-door/) | Identity-Aware Proxy, Cloud Identity (2SV), Titan Security Keys, Workforce Identity Federation, Chrome Enterprise Premium + Endpoint Verification, Access Context Manager, Managed Microsoft AD, OS Login, Privileged Access Manager | One deployment, `act = 1` then `act = 2` | Built, not yet test-deployed |
| T1·05 | [Who can unlock 2 million cars?](track1-networking-security/05-who-can-unlock/) | Gateway API on GKE, Cloud Service Mesh (mTLS, authorization, timeouts, retries, outlier detection), Certificate Authority Service, GKE Dataplane V2, Workload Identity Federation for GKE, Private Service Connect, Service Directory | Terraform (`act = 1`, `act = 2`) + `k8s/` YAML per hop | Built, not yet test-deployed |
| T1·06 | Coming next | | | |

## Track 2 · DevOps / DevSecOps (7 episodes)

Coming after Track 1.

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
