# T1·02 Deliver a Global Website on Google Cloud Using Cloud DNS, Load Balancing and Cloud CDN

**The story:** Go global and deliver at the edge: one front door for every continent, and the cache setting that leaked.

Track 1 · Networking & Security · Episode 2 of 10 · SecureTechWithJKA

## 1. Watch first

▶ **Video:** [VIDEO LINK]

At 3:07 a.m. a shopper in Lyon asked a retailer's AI shopping assistant "where's my order?", and it answered with
someone else's order. The model was fine and the database was fine. The leak happened at the edge, in one Cloud CDN
setting on the assistant's backend. (The incident is a composite: every piece of it is a real way this goes wrong.)

## 2. The solution at a glance

![The finished solution board from the episode](img/solution-board.png)

**Architecture:** [interactive solution report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/02-go-global-edge/architecture/solution-report.html) (play the request, step through the acts, break it, click any service) · [text diagram](architecture/diagram.md) · [written report](architecture/solution-report.md) · [design decision](architecture/adr-001-cache-mode-per-backend.md) · [threat notes](architecture/threat-notes.md)

A retailer launches worldwide with an AI shopping assistant on GPUs in several regions.
- **Act 1** gets shoppers to the right place: the name (Cloud Domains), the switchboard (Cloud DNS), one front door on
  every continent (the global load balancer), plug-ins for backends that aren't VMs (NEGs), and the motorway that
  carries them (Premium Tier).
- **Act 2** makes it fast and checks who gets a GPU: the shop window for photos (Cloud CDN), the broadcast for video
  (Media CDN), the bouncer at the door (Service Extensions), and a partner's loading dock (CDN Interconnect).
- **Act 3** turns on Cloud CDN with FORCE_CACHE_ALL on the assistant's backend and replays the leak.

The lab builds the same front door in one project. It uses one Terraform folder, applied twice: `act = 1`
for Part A and then `act = 2` for Part B. Both acts change the same URL map, so they share one deployment. Small
VMs in two regions stand in for the GPUs (the episode uses three). A tiny Cloud Run function stands in for the AI
assistant: it answers one shopper and marks the answer `private, no-store`, just like the real one.

## 3. What each service does in this solution

| # | Service | Job in this solution | What it stops | Hands to the next service | The one setting |
|---|---|---|---|---|---|
| 1 | Cloud Domains | Registers the store's name inside the same project, billing and IAM as everything else | The domain that quietly expires on someone's personal card | Name servers: Cloud DNS answers for the name | Create a DNSSEC-signed zone in Cloud DNS first, so DNSSEC is on at registration |
| 2 | Cloud DNS | Answers "where is the store?" for shoppers, and for backends inside the VPC | The big-bang cut-over: a whole launch on one DNS change you can't take back | One anycast IP: the global load balancer | A weighted routing policy with health checks, and a short TTL during the cut-over |
| 3 | Cloud Load Balancing | One anycast IP that takes every shopper to the nearest healthy region with room | The GPU hot spot: one region melting while another sits idle | The request, with TLS ended at Google's edge: the URL map picks the backend service | An honest capacity on every GPU backend (max rate per endpoint) |
| 4 | Network endpoint groups (fast beat) | Points a backend service at things that aren't VMs | (feature of the load balancer) | (feature of the load balancer) | One NEG type per kind of backend |
| 5 | Network Service Tiers | Decides whose network carries the packets: Google's backbone or the public internet | The slow first word: a request wandering the internet to one distant region | Premium makes the one IP global | Premium for anything global. Standard only for single-region, cost-first work |
| 6 | Cloud CDN | Serves what every shopper asks for from Google's edge | The origin buckling on launch day | Hits stay at the edge, misses reach the origin | The cache mode, per backend: CACHE_ALL_STATIC on images, no CDN on the assistant |
| 7 | Media CDN | Streams the launch event and product videos from Google's media edge | The buffering wheel, right when the audience is biggest | Video segments from a private bucket to shoppers' players | Origin authentication, so the video bucket never goes public |
| 8 | Service Extensions | Runs the retailer's own code inside the load balancer: check the token, pick the model | Unsigned and junk requests reaching a GPU at all | A verified header (model tier): the URL map routes on it | Edge extensions see request headers, never the body: the tier travels in a signed token header |
| 9 | CDN Interconnect (explain only) | Cheaper, direct links from Google's edge to approved third-party CDN providers | (nothing to build) | (nothing to build) | Nothing to build. Check current prices: they changed on 2026-05-01 |

Stage props (used, not taught): Cloud Run, Cloud Run functions, Compute Engine, Cloud Storage. Badges from other
episodes: Cloud Router, Interconnect and Private Google Access (T1·01), Identity-Aware Proxy for SSH (T1·04), Cloud
Armor and bot defence (T1·03, next), Private Service Connect NEGs (T1·05).

## 4. Licences and costs

> **PAID / ANNUAL · Cloud Domains registration** (console only, not in Terraform)
> - **What:** a real domain name for the store, billed yearly.
> - **Why the solution needs it:** shoppers need a name to type.
> - **How to get it:** see step B1 below. The price depends on the domain ending and is shown before you confirm.
> - **Without it:** the lab's public zone uses `store-t102.example.com.`, and you query its name servers directly.
>   Everything else works the same.

> **PAID / QUOTA · Compute Engine GPUs** (`enable_gpu`, default off)
> - **What:** one NVIDIA T4 on each GPU stand-in VM.
> - **Why the solution needs it:** the assistant's larger model runs on GPUs.
> - **How to get it:**
>   1. Go to *IAM & Admin → Quotas & System Limits*.
>   2. Request "GPUs (all regions)" ≥ 2 and the T4 quota ≥ 1 in both regions. New projects start at 0.
>   3. Wait for approval, and check that `zone_a` and `zone_b` offer T4s.
> - **Without it:** e2-small VMs stand in. Capacity and overflow behave exactly the same, which is the lesson.

> **PAID / ENTERPRISE · Media CDN** (`enable_media_cdn`, default off)
> - **What:** Google's media edge for live streams and large downloads.
> - **Why the solution needs it:** the launch event and product videos.
> - **How to get it:**
>   1. Contact Google Cloud sales or your account team.
>   2. Ask for Media CDN access for your lab project.
>   3. When it's enabled, set `enable_media_cdn = true` with `act = 2`.
> - **Without it:** read section 7, steps B5–B6. Cloud CDN on the image bucket teaches the same caching ideas.

> **BUILD FIRST · Service Extensions plugin** (`enable_service_extensions`, default off)
> - **What:** a WebAssembly plugin that runs in the load balancer's data path, as an edge extension.
> - **Why the solution needs it:** to check the shopper's token and set `x-model-tier` before any GPU is used.
> - **How to get it:**
>   1. Start from Google's plugin code samples (link in section 11). Build a plugin that verifies a signed token header
>      and sets `x-model-tier: large` or `fast`.
>   2. Push the image to Artifact Registry.
>   3. Set `wasm_plugin_image` to its URI and `enable_service_extensions = true`, with `act = 2`.
> - **Without it:** you can still send `x-model-tier: large` yourself (verify.md, step 4) and watch the URL map route on
>   it. That's the hand-off the plugin would make.

> **EXPLAIN ONLY · CDN Interconnect**
> It's a program for traffic from your VPC to approved third-party CDN providers. You need a contract with one of
> them, so there's nothing to build in a lab. Check the current egress prices (link in section 11) before you plan on
> it.

**Pay-as-you-go items this lab runs.** None needs a licence, but they bill while they exist, so tear down the same day:
- The global load balancer: forwarding rules plus data processed.
- Two e2-small VMs.
- Cloud DNS: two managed zones plus queries.
- Cloud CDN cache fill and egress (Part B).
- The Cloud Run service and the Cloud Run function, which scale to zero.
- Cloud Build minutes for the function.
- Two small buckets.
- Load balancer request logs (sample rate 1, on purpose, for the break-it).

Pricing pages:
- <https://cloud.google.com/vpc/network-pricing>
- <https://cloud.google.com/cdn/pricing>
- <https://cloud.google.com/dns/pricing>
- <https://cloud.google.com/compute/vm-instance-pricing>

## 5. Prerequisites

- A Google Cloud project used only for this lab, with billing on and a budget alert set. See
  [prerequisites](../../docs/prerequisites.md).
- Owner on that project, or the roles in [deploy.md](deploy.md).
- Cloud Shell (it has `gcloud`, `curl` and `dig`).
- **If your project sits in an organization:**
  - The lab makes the storefront, the assistant and the product photos public (`allUsers`).
  - *Domain restricted sharing* (`iam.allowedPolicyMemberDomains`) or *Enforce public access prevention*
    (`storage.publicAccessPrevention`) refuse that.
  - Use a project where those policies are relaxed, or ask your org admin.
  - The org policy lesson is T1·01's.

APIs are turned on by the Terraform itself:
- Compute Engine, Cloud DNS, Cloud Run, Cloud Run functions, Cloud Build, Artifact Registry and Cloud Storage
- Identity-Aware Proxy, Network Services, Certificate Manager and Logging

## 6. Option A: deploy as code

Follow [deploy.md](deploy.md): create the Infrastructure Manager service account, apply with `act = 1` (Part A), then
re-apply with `act = 2` (Part B).

What the outputs mean:

| Output | Meaning |
|---|---|
| `lb_ip` | The one anycast IP for every continent. Premium Tier, because the global load balancer only runs on Premium |
| `store_url` | `http://lb_ip/`: the storefront through the front door |
| `dns_name_servers` | The public zone's name servers. Query them directly, or set them at your registrar or in Cloud Domains |
| `www_record` | The cut-over split right now, for example 95% old storefront and 5% new load balancer |
| `cdn_on_images` | `true` after Part B: the shop window is open |
| `assistant_cache` | `OFF` is the fixed solution. Anything else is the leak |

## 7. Option B: console click-through

Console menus move. Every path below was checked against the docs on 2026-12-13. If a menu has moved, search the
console's top bar for the product name. Leave screenshots in `img/` as you go.

### Part A (Act 1)

**B1. Cloud Domains (optional, paid yearly)**
1. *Navigation menu → Network services → Cloud Domains → Register domain*.
2. Search for a name and pick one. The yearly price is shown.
3. For DNS, choose **Use Cloud DNS** and pick the zone from step B2. Create it first, so DNSSEC is on by default.
4. Fill in the contact details (privacy protection is free and on) and confirm.

   ![Cloud Domains registration](img/console-domains.png)

**B2. Cloud DNS: the public zone, signed**
1. *Network services → Cloud DNS → Create zone*.
2. Zone type **Public**, zone name `shop-public`, DNS name your domain (or `store-t102.example.com`).
3. **DNSSEC: On**. Create.

**B3. The front door: global external Application Load Balancer**

First create the backends:
- **Storefront:** a Cloud Run service from `us-docker.pkg.dev/cloudrun/container/hello`, with ingress *Internal +
  Cloud Load Balancing*.
- **GPU stand-ins:** two e2-small VMs, one per region, with no external IP.

Then:
1. *Network services → Load balancing → Create load balancer → Application Load Balancer (HTTP/S) → Public facing
   (external) → **Global** → Global external Application Load Balancer*.
2. Frontend: HTTP, port 80, a new static IP. Note the **Network Service Tier: Premium**, which you can't change on a
   global load balancer.
3. Backend services:
   - **Storefront:** create a **serverless NEG** pointing at the Cloud Run service.
   - **GPU:** create one **zonal NEG** (`GCE_VM_IP_PORT`) per region, add each VM on port 8080, and attach both to one
     backend service.
4. On the GPU backend service, set **Balancing mode: Rate**, **Maximum RPS per endpoint: 2**, and add an HTTP health
   check on port 8080. This is the one setting.
5. Routing rules: *Advanced host and path rule*. Send `/gpu` to the GPU backend, and everything else to the storefront.

   ![Backend service with max rate per endpoint](img/console-lb-capacity.png)

**B4. Cloud DNS: weighted cut-over**
1. In the public zone, choose *Add standard* to add a record set: `www`, type A, TTL **30**.
2. Routing policy: **Weighted round robin**. Add two items:
   - weight 95 → the old storefront IP
   - weight 5 → the load balancer IP
3. To cut over, edit the weights later: 75/25, then 0/100.
4. Optional health checks: on real public endpoints, turn on **health checking** in the routing policy. An address
   that stops answering then drops out by itself.
5. *Create zone → **Private***, named `internal.<your domain>`, visible to the lab VPC. Add `inventory-api` → the
   inventory API's private IP.

### Part B (Act 2)

**B5. Cloud CDN on the product photos**
1. Create a bucket, upload `images/hero.svg` and give `allUsers` the *Storage Object Viewer* role.
2. In the load balancer, add a **backend bucket** for it, with **Enable Cloud CDN** ticked and **Cache mode: Cache
   static content (recommended)**, which is CACHE_ALL_STATIC.
3. Add a routing rule: `/images/*` → the backend bucket.

   ![Backend bucket with Cloud CDN](img/console-cdn.png)

**B6. Media CDN (needs access)**
1. *Network services → Media CDN → Origins → Create origin*: `gs://<your private video bucket>`.
2. Grant `service-PROJECT_NUMBER@gcp-sa-mediaedgefill.iam.gserviceaccount.com` the *Storage Object Viewer* role on
   that bucket. That's origin authentication: the bucket never goes public.
3. *Services → Create service*. Add a route `/` to that origin, with cache mode *Cache all static*.

**B7. Service Extensions (needs your plugin image)**
1. *Network services → Service Extensions → Plugins → Create plugin*: the Artifact Registry image you built.
2. *Extensions → Create extension → **Edge extension***, for the global external Application Load Balancer.
3. Choose your forwarding rule, set the match condition to `request.path.startsWith('/assistant')`, and add the plugin.
4. Turn fail open **off**: no valid token, no GPU.

## 8. Prove it works

Step by step in [verify.md](verify.md):
1. The zone is signed, and the weighted record answers mostly with the old IP at 5%.
2. The private zone answers only inside the VPC.
3. One IP: the storefront answers through the front door.
4. The address is Premium. A global address in Standard Tier is refused.
5. Overflow: push more than 2 requests per second at `/gpu` and watch the second region answer.
6. Header routing: `x-model-tier: large` on `/assistant` goes to the GPU backend.
7. Cloud CDN: the second request for `/images/hero.svg` is a cache hit (an `Age` header appears).

## 9. Break it (safely)

![Act 3: the night it leaked](img/break-it.png)

[verify.md](verify.md), section "Break it":
1. Set `break_it = true` and re-apply. The assistant's backend now has Cloud CDN with **FORCE_CACHE_ALL**.
2. Shopper `alice` asks `/assistant?q=where+is+my+order`.
3. Shopper `bob` asks the exact same URL and gets **alice's order number**: a cache hit, with an `Age` header.
4. Find it in the load balancer request logs: `httpRequest.cacheHit=true` on `/assistant`.
5. Rewind: `break_it = false`, re-apply. The answer streams back and is never cached.

## 10. Clean up

```bash
gcloud infra-manager deployments delete "${DEP}/t1-02" --quiet
```

Then check for anything Terraform can't remove:
- **A Cloud Domains registration** keeps billing yearly, and can't be undone by Terraform. Turn off auto-renew in
  Cloud Domains if you don't want to keep it.
- **Cached content** at the edge expires on its own after the TTL. Nothing bills for it once the backend is gone.
- **The Artifact Registry repository** the function build created (`gcf-artifacts` in `region_a`), and any plugin
  repository you created. Delete them in *Artifact Registry*.
- **Log buckets** keep request logs for their retention period, at no extra cost within the free allotment.

## 11. Learn more

- Cloud Domains: <https://docs.cloud.google.com/domains/docs/overview>
- Cloud DNS routing policies: <https://docs.cloud.google.com/dns/docs/routing-policies-overview>
- Load balancing:
  - Global external Application Load Balancer: <https://docs.cloud.google.com/load-balancing/docs/https>
  - Service load balancing policy (waterfall by region): <https://docs.cloud.google.com/load-balancing/docs/service-lb-policy>
- Network endpoint groups: <https://docs.cloud.google.com/load-balancing/docs/negs>
- Network Service Tiers: <https://docs.cloud.google.com/network-tiers/docs/overview>
- Cloud CDN:
  - Caching and cache modes: <https://docs.cloud.google.com/cdn/docs/caching>
  - Logging: <https://docs.cloud.google.com/cdn/docs/logging>
- Media CDN: <https://docs.cloud.google.com/media-cdn/docs/overview>
- Service Extensions:
  - Load balancer extensions: <https://docs.cloud.google.com/service-extensions/docs/lb-extensions-overview>
  - Plugin samples: <https://docs.cloud.google.com/service-extensions/docs/plugins-overview>
- CDN Interconnect: <https://docs.cloud.google.com/network-connectivity/docs/cdn-interconnect>
  - Price update: <https://cloud.google.com/network-connectivity/interconnect-pricing-update-notice>

**Next:** [T1·03 Protect Websites and APIs from Attacks and Bots Using Cloud Armor, Fraud Defense and Apigee](../03-defend-the-storefront/). Bots, a layer-7 flood and scrapers on the product API.
