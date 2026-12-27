# T1·02 · Deliver a Global Website on Google Cloud Using Cloud DNS, Load Balancing and Cloud CDN

**Solution report** · status: lab built · validated offline · not yet test-deployed · interactive version: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/02-go-global-edge/architecture/solution-report.html)

|  |  |
|---|---|
| **Company** | A retailer (composite) launching worldwide, with an AI shopping assistant on GPUs in several regions |
| **The problem** | Cloud CDN with FORCE_CACHE_ALL on the assistant's backend served one shopper's private answer to the next shopper who asked the same URL |
| **What must stay true** | Shoppers everywhere reach the nearest healthy region with GPU room; photos and video come from the edge; only verified requests reach a GPU; private answers are never cached |
| **Story shape** | Build forward: one front door on every continent, then the night it leaked |
| **Episode** | T1·02 · Story: Go global and deliver at the edge · Track 1 · Networking & Security |

---

## 1. The business scenario

The retailer's launch has to work on every continent at once: a name shoppers can find, one front door that sends each of them to the nearest region with GPU room, photos and video served from Google's edge, and a check at the door so junk never reaches a GPU. It worked, until someone turned on Cloud CDN for the AI assistant's backend with FORCE_CACHE_ALL to cut latency. The next shopper to ask the same question got the previous shopper's answer.

## 2. The solution, step by step

1. **The name.** Cloud Domains registers the store's name in the same project, billing and IAM; a DNSSEC-signed Cloud DNS zone is created first.
2. **The switchboard.** Cloud DNS answers with one anycast IP; a weighted routing policy with health checks makes the cut-over gradual.
3. **One front door on every continent.** The global external Application Load Balancer sends each shopper to the nearest healthy region with room, from an honest capacity per GPU backend.
4. **Plug-ins.** Network endpoint groups point backend services at things that aren't VMs: serverless, internet and zonal endpoints.
5. **The motorway.** Premium Tier carries packets on Google's backbone and makes the one IP global.
6. **The shop window.** Cloud CDN caches images at the edge with CACHE_ALL_STATIC; the assistant's backend has no CDN.
7. **The broadcast.** Media CDN streams the launch event from a private bucket with origin authentication.
8. **The bouncer.** Service Extensions runs the retailer's code in the load balancer: check the signed token, set the model-tier header the URL map routes on.
9. **The loading dock.** CDN Interconnect: explain only (cheaper links to approved third-party CDNs).
10. **Break it.** FORCE_CACHE_ALL on the assistant's backend: bob gets alice's order. Rewind: no CDN on the assistant, answers marked private, no-store.

## 3. Architecture

Play it: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/02-go-global-edge/architecture/solution-report.html). The text view:

```text
shopper ──"where is the store?"──► Cloud DNS (DNSSEC, weighted, health-checked) ◄── name servers ── Cloud Domains
   │ one anycast IP, on Google's backbone (Premium Tier)
   ▼
Global external Application Load Balancer ──► Service Extensions (check the signed token → x-model-tier header)
   │ URL map
   ├── /images  ──► Cloud CDN (CACHE_ALL_STATIC) ──misses──► images bucket
   ├── /assistant ─► serverless NEG ──► AI assistant (Cloud Run function, private, no-store)   NO CDN
   └── /ask ──► NEGs / instance groups ──► GPU backends in region A and region B (honest max rate per endpoint)

launch-event viewers ──► Media CDN (origin authentication) ──► private video bucket
CDN Interconnect: explain only

Act 3: Cloud CDN with FORCE_CACHE_ALL on the assistant's backend → bob's request is a cache hit with alice's order
```

## 4. Every service and its job

| Service | Job in this solution | What it stops | Hands to | The one setting |
|---|---|---|---|---|
| Cloud Domains | Registers the store's name inside the same project, billing and IAM as everything else | The domain that quietly expires on someone's personal card | Name servers: Cloud DNS answers for the name | Create a DNSSEC-signed zone in Cloud DNS first, so DNSSEC is on at registration |
| Cloud DNS | Answers "where is the store?" for shoppers, and for backends inside the VPC | The big-bang cut-over: a whole launch on one DNS change you can't take back | One anycast IP: the global load balancer | A weighted routing policy with health checks, and a short TTL during the cut-over |
| Cloud Load Balancing | One anycast IP that takes every shopper to the nearest healthy region with room | The GPU hot spot: one region melting while another sits idle | The request, with TLS ended at Google's edge: the URL map picks the backend service | An honest capacity on every GPU backend (max rate per endpoint) |
| Network endpoint groups (fast beat) | Points a backend service at things that aren't VMs | (feature of the load balancer) | (feature of the load balancer) | One NEG type per kind of backend |
| Network Service Tiers | Decides whose network carries the packets: Google's backbone or the public internet | The slow first word: a request wandering the internet to one distant region | Premium makes the one IP global | Premium for anything global. Standard only for single-region, cost-first work |
| Cloud CDN | Serves what every shopper asks for from Google's edge | The origin buckling on launch day | Hits stay at the edge, misses reach the origin | The cache mode, per backend: CACHE_ALL_STATIC on images, no CDN on the assistant |
| Media CDN | Streams the launch event and product videos from Google's media edge | The buffering wheel, right when the audience is biggest | Video segments from a private bucket to shoppers' players | Origin authentication, so the video bucket never goes public |
| Service Extensions | Runs the retailer's own code inside the load balancer: check the token, pick the model | Unsigned and junk requests reaching a GPU at all | A verified header (model tier): the URL map routes on it | Edge extensions see request headers, never the body: the tier travels in a signed token header |
| CDN Interconnect (explain only) | Cheaper, direct links from Google's edge to approved third-party CDN providers | (nothing to build) | (nothing to build) | Nothing to build. Check current prices: they changed on 2026-05-01 |

Stage props and badges: Cloud Run, Cloud Run functions, Compute Engine and Cloud Storage are stage props. Badges: Cloud Router, Interconnect and Private Google Access (T1·01), Identity-Aware Proxy (T1·04), Cloud Armor (T1·03), PSC NEGs (T1·05).

## 5. Design rules (what people get wrong)

- Create the DNSSEC-signed zone before registering, so DNSSEC is on from the first day.
- Cut over with weighted DNS and a short TTL, never one big change you can't take back.
- Give every GPU backend an honest capacity (max rate per endpoint), or one region melts while another idles.
- Premium Tier for anything global; Standard only for single-region, cost-first work.
- Cache mode per backend: CACHE_ALL_STATIC on images, no CDN on anything personal. FORCE_CACHE_ALL ignores private, no-store.
- Media CDN origins stay private: origin authentication, never a public bucket.
- Edge extensions see headers, not bodies: carry the model tier in a signed token header.

## 6. The AI in the mix

- **AI workload:** an AI shopping assistant on GPUs in several regions. The load balancer finds the region with GPU room; Service Extensions keeps junk off the GPUs; and the assistant's personal answers must never be cached.

## 7. Break it

Set `break_it = true`: the assistant's backend gets Cloud CDN with FORCE_CACHE_ALL. Shopper `alice` asks `/assistant?q=where+is+my+order`; shopper `bob` asks the same URL and gets alice's order number, a cache hit with an `Age` header. Find it in the load balancer logs (`httpRequest.cacheHit=true` on `/assistant`). Rewind with `break_it = false`.

## 8. Build, act by act

| Act | What gets built | In the lab |
|---|---|---|
| 1 · Get shoppers to the right place | Cloud Domains, Cloud DNS, the global load balancer, NEGs, Premium Tier | <code>act = 1</code>: DNS zone, load balancer, two regional backends, the assistant on a serverless NEG |
| 2 · Fast, and checked | Cloud CDN, Media CDN, Service Extensions, CDN Interconnect (explain only) | <code>act = 2</code>: CDN on images; Media CDN and the plugin are gated |
| 3 · Break it | FORCE_CACHE_ALL on the assistant: a private answer leaks | <code>break_it = true</code>, then false |

## 9. Prove it works

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | Cloud DNS: signed zone, weighted cut-over | DNSSEC on; answers follow the weights | not yet test-deployed |
| 2 | Private zone | Answers only inside the VPC | not yet test-deployed |
| 3 | One IP, the right backend | The nearest healthy region answers | not yet test-deployed |
| 4 | URL map routes on the model-tier header | The header picks the backend | not yet test-deployed |
| 5 | Network tier | Premium: the global IP | not yet test-deployed |
| 6 | GPU overflow | Past the honest capacity, the other region takes it | not yet test-deployed |
| 7 | Cloud CDN on images | Cache hits at the edge | not yet test-deployed |
| 8 | Break it: FORCE_CACHE_ALL on the assistant | bob gets alice's order (cacheHit=true); after rewind: never cached | not yet test-deployed |

## 10. What the lab contains

- `terraform/`: one Infrastructure Manager deployment, `act = 1` then `act = 2` (both change the same URL map)
- Small VMs in two regions stand in for the GPUs; a Cloud Run function stands in for the assistant
- Gated (default off): GPUs, Media CDN (sales), Service Extensions plugin (your own Wasm image). Cloud Domains registration is a console step. CDN Interconnect is explain-only
- `README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`

## 11. Still to check

- Test-deploy into a lab project and record results in the tests table

## Sources

- <https://docs.cloud.google.com/domains/docs/overview>
- <https://docs.cloud.google.com/dns/docs/routing-policies-overview>
- <https://docs.cloud.google.com/load-balancing/docs/https>
- <https://docs.cloud.google.com/load-balancing/docs/service-lb-policy>
- <https://docs.cloud.google.com/load-balancing/docs/negs>
- <https://docs.cloud.google.com/network-tiers/docs/overview>
- <https://docs.cloud.google.com/cdn/docs/caching>
- <https://docs.cloud.google.com/media-cdn/docs/overview>
- <https://docs.cloud.google.com/service-extensions/docs/lb-extensions-overview>
- <https://docs.cloud.google.com/network-connectivity/docs/cdn-interconnect>
