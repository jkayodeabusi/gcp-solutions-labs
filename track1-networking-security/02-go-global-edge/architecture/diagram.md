# Architecture · T1·02

The interactive diagram (play the request, step through the build, break it, click any service) is [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/02-go-global-edge/architecture/solution-report.html). The text view:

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
