# Verify T1·02, then break it

Run everything in Cloud Shell, after `deploy.md`. Set these first, from the deployment outputs:

```bash
export LB_IP="x.x.x.x"                       # output lb_ip
export ZONE_NAME="store-t102.example.com."   # your dns_name
export NS="ns-cloud-a1.googledomains.com."   # first entry of output dns_name_servers
export PREFIX="shop"
```

## Part A (Act 1)

### 1. Cloud DNS: the signed zone and the weighted cut-over

```bash
gcloud dns managed-zones describe "${PREFIX}-public" --format="value(dnssecConfig.state)"
for i in $(seq 1 20); do dig +short @"${NS}" "www.${ZONE_NAME}" A; done | sort | uniq -c
```

**Expect:**
- `on`
- At `new_weight = 5`, nearly all 20 answers are the old storefront IP (`203.0.113.10`), and about 1 in 20 is
  `LB_IP`.

Set `new_weight = 25`, re-apply, and run the loop again: about a quarter of the answers now point at `LB_IP`. At 100,
they all do.

**Why it matters:** each step is one small change you can roll back, and the short TTL (30 s) means resolvers forget
the old answer quickly.

### 2. Cloud DNS: the private zone answers only inside the VPC

```bash
dig +short "inventory-api.internal.${ZONE_NAME}"        # from Cloud Shell: nothing
gcloud compute ssh "${PREFIX}-gpu-a" --zone=us-central1-b --tunnel-through-iap \
  --command="getent hosts inventory-api.internal.${ZONE_NAME%?}"
```

**Expect:**
- Nothing from Cloud Shell.
- `10.20.0.10` from the VM. The backends find the inventory API by name, not by an IP pasted into a config.

### 3. Cloud Load Balancing: one IP, the right backend

```bash
curl -s "http://${LB_IP}/" | grep -o "<title>.*</title>"
curl -s "http://${LB_IP}/gpu"
curl -s "http://${LB_IP}/assistant?q=where+is+my+order" -H "X-Shopper: alice"
```

**Expect:**
- The Cloud Run hello page title: the storefront.
- `Larger model (GPU stand-in) answered from us-central1-b`. From Cloud Shell, the nearest region with room answers.
- `Hi alice. ... Your order 4xxxx ...`, with `Cache-Control: private, no-store` (add `-i` to see it).

### 4. The URL map routes on a header (the hand-off from Service Extensions)

```bash
curl -s "http://${LB_IP}/assistant?q=hi" -H "x-model-tier: large"
```

**Expect:** the GPU stand-in answers, not the function. In the episode, the edge extension sets that header from the
verified token. Here you set it by hand, to see the URL map's side of the hand-off.

### 5. Network Service Tiers: global means Premium

```bash
gcloud compute addresses describe "${PREFIX}-lb-ip" --global --format="value(networkTier)"
gcloud compute addresses create t102-standard-test --global --network-tier=STANDARD
```

**Expect:**
- `PREMIUM`.
- The second command is **refused**: a global address can't be Standard Tier.

The episode's T-17 mistake hides in the regional shortcut: a regional load balancer on Standard Tier in one region.
A shopper in Singapore then crosses the public internet to that region. Measure it from where your users are, rather
than trusting a number.

### 6. GPU overflow: an honest capacity

`max_rate_per_endpoint = 2`, so the nearest region is "full" at about 2 requests per second. Push more:

```bash
seq 1 300 | xargs -P 20 -I{} curl -s "http://${LB_IP}/gpu" | sort | uniq -c
```

**Expect:** most answers come from your nearest zone, and a clear share from the other region's zone. That's
**overflow** to the next-closest region instead of a queue. Set `max_rate_per_endpoint = 1000` and re-apply. Run it
again: everything stays in one region, and on real GPUs the shoppers would now wait.

## Part B (Act 2)

### 7. Cloud CDN: the shop window

```bash
for i in 1 2 3; do curl -s -o /dev/null -D - "http://${LB_IP}/images/hero.svg" | grep -iE "^(age|cache-control):"; echo ---; done
```

**Expect:**
- The first request shows no `Age` header: a miss, served by the bucket.
- The next ones show `Age: N`: hits, served from Google's edge.

The origin sees one request, not three.

## Break it (Act 3: the night it leaked)

### 8. Turn on Cloud CDN with FORCE_CACHE_ALL on the assistant

Set `break_it = true` in `t102.tfvars` and re-apply. The output `assistant_cache` now says
`FORCE_CACHE_ALL (BROKEN ...)`. Give it a minute, then:

```bash
Q="where+is+my+order+$(date +%s)"   # a fresh question, so the cache starts empty
curl -s -i "http://${LB_IP}/assistant?q=${Q}" -H "X-Shopper: alice" | grep -iE "^age:|order"
curl -s -i "http://${LB_IP}/assistant?q=${Q}" -H "X-Shopper: bob"   | grep -iE "^age:|order|Hi "
```

**Expect:**
- Alice gets her own order number.
- **Bob gets "Hi alice" and alice's order number, with an `Age` header.**

Bob's question never reached the function: same URL, same cache key, cache hit. The origin said `private, no-store`,
and FORCE_CACHE_ALL ignored it.

### 9. Spot it in the logs

```bash
gcloud logging read 'resource.type="http_load_balancer" AND httpRequest.requestUrl:"/assistant" AND httpRequest.cacheHit=true' \
  --limit=5 --format="table(timestamp, httpRequest.requestUrl, httpRequest.cacheHit)" --freshness=15m
```

**Expect:** cache hits on `/assistant`. Any assistant answer marked as a cache hit is a leak.

### 10. Rewind: the fix

Set `break_it = false` and re-apply. Run step 8 again with a new `Q`: Bob gets his own answer, with no `Age` header.

The fixed solution:
- **No Cloud CDN on the assistant's backend.**
- CACHE_ALL_STATIC stays on the image bucket.
- The origin keeps sending `private, no-store`.

**The Monday question for every backend:** is this response the same for every user? If not, never cache it.
