NAME, REQ, IMG, VID, BAD = "#7FB3D5", "#2F6FA8", "#1F8A70", "#6C5BB8", "#E0245E"

LAB = {
    "code": "T1·02",
    "folder": "02-go-global-edge",
    "title": "Deliver a Global Website on Google Cloud Using Cloud DNS, Load Balancing and Cloud CDN",
    "summary": "A retailer launches worldwide with an AI shopping assistant on GPUs in several regions. At 3:07 a.m. a shopper in Lyon "
               "asked \"where's my order?\" and got someone else's order. The model and the database were fine: one Cloud CDN setting "
               "on the assistant's backend cached a private answer at the edge.",
    "status": "lab built · validated offline · not yet test-deployed",
    "company": "A retailer (composite) launching worldwide, with an AI shopping assistant on GPUs in several regions",
    "problem": "Cloud CDN with FORCE_CACHE_ALL on the assistant's backend served one shopper's private answer to the next shopper who asked the same URL",
    "must": "Shoppers everywhere reach the nearest healthy region with GPU room; photos and video come from the edge; only verified requests reach a GPU; private answers are never cached",
    "shape": "Build forward: one front door on every continent, then the night it leaked",
    "episode": "T1·02 · Story: Go global and deliver at the edge · Track 1 · Networking & Security",
    "scenario": "The retailer's launch has to work on every continent at once: a name shoppers can find, one front door that sends each of them to the nearest region with GPU room, "
                "photos and video served from Google's edge, and a check at the door so junk never reaches a GPU. "
                "It worked, until someone turned on Cloud CDN for the AI assistant's backend with FORCE_CACHE_ALL to cut latency. "
                "The next shopper to ask the same question got the previous shopper's answer.",
    "story": [
        "**The name.** Cloud Domains registers the store's name in the same project, billing and IAM; a DNSSEC-signed Cloud DNS zone is created first.",
        "**The switchboard.** Cloud DNS answers with one anycast IP; a weighted routing policy with health checks makes the cut-over gradual.",
        "**One front door on every continent.** The global external Application Load Balancer sends each shopper to the nearest healthy region with room, from an honest capacity per GPU backend.",
        "**Plug-ins.** Network endpoint groups point backend services at things that aren't VMs: serverless, internet and zonal endpoints.",
        "**The motorway.** Premium Tier carries packets on Google's backbone and makes the one IP global.",
        "**The shop window.** Cloud CDN caches images at the edge with CACHE_ALL_STATIC; the assistant's backend has no CDN.",
        "**The broadcast.** Media CDN streams the launch event from a private bucket with origin authentication.",
        "**The bouncer.** Service Extensions runs the retailer's code in the load balancer: check the signed token, set the model-tier header the URL map routes on.",
        "**The loading dock.** CDN Interconnect: explain only (cheaper links to approved third-party CDNs).",
        "**Break it.** FORCE_CACHE_ALL on the assistant's backend: bob gets alice's order. Rewind: no CDN on the assistant, answers marked private, no-store.",
    ],
    "diagram": """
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
""",
    "props": "Cloud Run, Cloud Run functions, Compute Engine and Cloud Storage are stage props. Badges: Cloud Router, Interconnect and Private Google Access (T1·01), Identity-Aware Proxy (T1·04), Cloud Armor (T1·03), PSC NEGs (T1·05).",
    "rules": [
        "Create the DNSSEC-signed zone before registering, so DNSSEC is on from the first day.",
        "Cut over with weighted DNS and a short TTL, never one big change you can't take back.",
        "Give every GPU backend an honest capacity (max rate per endpoint), or one region melts while another idles.",
        "Premium Tier for anything global; Standard only for single-region, cost-first work.",
        "Cache mode per backend: CACHE_ALL_STATIC on images, no CDN on anything personal. FORCE_CACHE_ALL ignores private, no-store.",
        "Media CDN origins stay private: origin authentication, never a public bucket.",
        "Edge extensions see headers, not bodies: carry the model tier in a signed token header.",
    ],
    "ai": [
        "**AI workload:** an AI shopping assistant on GPUs in several regions. The load balancer finds the region with GPU room; Service Extensions keeps junk off the GPUs; and the assistant's personal answers must never be cached.",
    ],
    "breakit_md": "Set `break_it = true`: the assistant's backend gets Cloud CDN with FORCE_CACHE_ALL. Shopper `alice` asks `/assistant?q=where+is+my+order`; shopper `bob` asks the same URL and gets alice's order number, a cache hit with an `Age` header. Find it in the load balancer logs (`httpRequest.cacheHit=true` on `/assistant`). Rewind with `break_it = false`.",
    "contents": [
        "`terraform/`: one Infrastructure Manager deployment, `act = 1` then `act = 2` (both change the same URL map)",
        "Small VMs in two regions stand in for the GPUs; a Cloud Run function stands in for the assistant",
        "Gated (default off): GPUs, Media CDN (sales), Service Extensions plugin (your own Wasm image). Cloud Domains registration is a console step. CDN Interconnect is explain-only",
        "`README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`",
    ],
    "todo": ["Test-deploy into a lab project and record results in the tests table"],
    "sources": [
        "https://docs.cloud.google.com/domains/docs/overview",
        "https://docs.cloud.google.com/dns/docs/routing-policies-overview",
        "https://docs.cloud.google.com/load-balancing/docs/https",
        "https://docs.cloud.google.com/load-balancing/docs/service-lb-policy",
        "https://docs.cloud.google.com/load-balancing/docs/negs",
        "https://docs.cloud.google.com/network-tiers/docs/overview",
        "https://docs.cloud.google.com/cdn/docs/caching",
        "https://docs.cloud.google.com/media-cdn/docs/overview",
        "https://docs.cloud.google.com/service-extensions/docs/lb-extensions-overview",
        "https://docs.cloud.google.com/network-connectivity/docs/cdn-interconnect",
    ],
    "adr": {
        "slug": "cache-mode-per-backend",
        "title": "Set the Cloud CDN cache mode per backend, with no CDN on personalised AI answers",
        "context": "One load balancer serves product images, video and an AI assistant whose answers are personal. Latency pressure invites turning on CDN everywhere.",
        "decision": "Cloud CDN only on static backends (images) with CACHE_ALL_STATIC; Media CDN for video; no CDN on the assistant's backend, whose responses carry Cache-Control: private, no-store. FORCE_CACHE_ALL is never used on a backend that returns user-specific content.",
        "alternatives": ["CDN everywhere with FORCE_CACHE_ALL (the incident): caches private answers", "USE_ORIGIN_HEADERS on the assistant: safe only if every response is correctly marked, one bug away from a leak", "No CDN at all: the origin buckles on launch day"],
        "consequences": ["Assistant latency comes from regions and GPU capacity, not caching", "Cache configuration is reviewed per backend in code", "A cache-hit alert on /assistant is a useful canary"],
    },
    "threats": [
        ["Private answer served to another shopper (the incident)", "No CDN on the assistant; responses private, no-store", "A future backend added with the wrong mode: review URL map changes"],
        ["Domain expires on a personal card", "Cloud Domains in the project's billing and IAM", "Registrar lock and contacts: check yearly"],
        ["DNS spoofing", "DNSSEC on the zone", "Resolvers that don't validate"],
        ["GPU region overloaded", "Honest capacity + global load balancing", "Global GPU shortage: overflow limits"],
        ["Junk and unsigned requests reach GPUs", "Service Extensions token check at the edge", "Abuse with valid tokens: T1·03 (Cloud Armor, Fraud Defense)"],
        ["Video bucket made public", "Media CDN origin authentication", "Signed URLs for paid content"],
    ],
    # ---- interactive diagram ----
    "width": 1200, "height": 640,
    "playLabel": "Play a shopper's request",
    "howto": "<p>Pick a <b>path</b> to follow one kind of request, an <b>act</b> to see what gets built when, press <b>play</b> to follow a shopper, or <b>break it</b> to replay 3:07 a.m. Click any service for its job here.</p>",
    "zones": [
        {"label": "Shoppers", "x": 20, "y": 56, "w": 180, "h": 570},
        {"label": "Google's edge", "x": 220, "y": 56, "w": 480, "h": 570, "kind": "dashed"},
        {"label": "Regions and origins", "x": 720, "y": 56, "w": 460, "h": 570},
    ],
    "paths": [
        {"id": "name", "label": "Find the store", "color": NAME, "desc": "The name (Cloud Domains), the switchboard (Cloud DNS) and one anycast IP on Google's backbone (Premium Tier)."},
        {"id": "req", "label": "Ask the assistant", "color": REQ, "desc": "The load balancer checks the token with Service Extensions, then routes to the nearest GPU region with room, or to the assistant, with no cache."},
        {"id": "img", "label": "Photos", "color": IMG, "desc": "Images come from Cloud CDN at the edge; only misses reach the bucket."},
        {"id": "vid", "label": "Launch video", "color": VID, "desc": "Media CDN streams video segments from a private bucket with origin authentication."},
        {"id": "attack", "label": "The leak (Act 3)", "color": BAD, "dash": True, "desc": "FORCE_CACHE_ALL on the assistant's backend: alice's answer is cached and served to bob."},
    ],
    "nodes": [
        {"id": "alice", "label": "Shopper (alice)", "sub": "Lyon, 3:07 a.m.", "x": 110, "y": 180, "kind": "actor", "act": 1, "paths": ["name", "req", "img"], "role": "A shopper anywhere"},
        {"id": "bob", "label": "Next shopper (bob)", "sub": "same question", "x": 110, "y": 330, "kind": "actor", "act": 3, "paths": ["attack"], "role": "Asks the same URL a moment later"},
        {"id": "viewer", "label": "Launch viewers", "sub": "live event", "x": 110, "y": 520, "kind": "actor", "act": 2, "paths": ["vid"], "role": "Watching the launch stream"},
        {"id": "domains", "label": "Cloud Domains", "sub": "the name", "x": 330, "y": 95, "svc": "Cloud Domains", "act": 1, "paths": ["name"], "doc": "https://docs.cloud.google.com/domains/docs/overview"},
        {"id": "dns", "label": "Cloud DNS", "sub": "DNSSEC · weighted", "x": 330, "y": 195, "svc": "Cloud DNS", "act": 1, "paths": ["name"], "doc": "https://docs.cloud.google.com/dns/docs/routing-policies-overview"},
        {"id": "tiers", "label": "Network Service Tiers", "sub": "Premium", "x": 330, "y": 300, "svc": "Network Service Tiers", "act": 1, "paths": ["name", "req"], "doc": "https://docs.cloud.google.com/network-tiers/docs/overview"},
        {"id": "lb", "label": "Cloud Load Balancing", "sub": "one anycast IP", "x": 565, "y": 250, "h": 70, "w": 190, "svc": "Cloud Load Balancing", "act": 1, "paths": ["req", "img", "attack"], "doc": "https://docs.cloud.google.com/load-balancing/docs/https"},
        {"id": "cdn", "label": "Cloud CDN", "sub": "CACHE_ALL_STATIC", "x": 565, "y": 110, "svc": "Cloud CDN", "act": 2, "paths": ["img", "attack"], "doc": "https://docs.cloud.google.com/cdn/docs/caching"},
        {"id": "sext", "label": "Service Extensions", "sub": "check the token", "x": 565, "y": 390, "svc": "Service Extensions", "act": 2, "paths": ["req"], "doc": "https://docs.cloud.google.com/service-extensions/docs/lb-extensions-overview"},
        {"id": "mcdn", "label": "Media CDN", "sub": "origin auth", "x": 400, "y": 520, "svc": "Media CDN", "act": 2, "paths": ["vid"], "tag": "SALES", "doc": "https://docs.cloud.google.com/media-cdn/docs/overview"},
        {"id": "negs", "label": "NEGs", "sub": "non-VM backends", "x": 820, "y": 250, "svc": "Network endpoint groups (fast beat)", "act": 1, "paths": ["req"], "doc": "https://docs.cloud.google.com/load-balancing/docs/negs"},
        {"id": "bucket", "label": "Images bucket", "sub": "Cloud Storage", "x": 820, "y": 110, "kind": "prop", "act": 2, "paths": ["img"], "role": "Stage prop"},
        {"id": "gpua", "label": "GPU backend", "sub": "region A", "x": 1070, "y": 170, "kind": "prop", "act": 1, "paths": ["req"], "role": "Stage prop (small VMs stand in for GPUs)"},
        {"id": "gpub", "label": "GPU backend", "sub": "region B", "x": 1070, "y": 270, "kind": "prop", "act": 1, "paths": ["req"], "role": "Stage prop"},
        {"id": "assist", "label": "AI assistant", "sub": "private, no-store", "x": 1070, "y": 380, "kind": "prop", "act": 1, "paths": ["req", "attack"], "role": "Stage prop: a Cloud Run function that answers one shopper"},
        {"id": "video", "label": "Video bucket", "sub": "private", "x": 820, "y": 520, "kind": "prop", "act": 2, "paths": ["vid"], "role": "Stage prop"},
        {"id": "cdni", "label": "CDN Interconnect", "sub": "explain only", "x": 1070, "y": 520, "kind": "ref", "svc": "CDN Interconnect (explain only)", "act": 2, "paths": [], "doc": "https://docs.cloud.google.com/network-connectivity/docs/cdn-interconnect"},
    ],
    "edges": [
        {"from": "domains", "to": "dns", "path": "name", "label": "name servers", "lx": 46, "act": 1},
        {"from": "alice", "to": "dns", "path": "name", "label": "where is the store?", "ly": -4, "act": 1},
        {"from": "dns", "to": "tiers", "path": "name", "label": "one anycast IP", "lx": 54, "act": 1},
        {"from": "tiers", "to": "lb", "path": "req", "label": "Google's backbone", "act": 1},
        {"from": "alice", "to": "tiers", "path": "req", "label": "request", "act": 1},
        {"from": "lb", "to": "sext", "path": "req", "label": "token check", "lx": 44, "act": 2},
        {"from": "lb", "to": "negs", "path": "req", "label": "URL map", "ly": -4, "act": 1},
        {"from": "negs", "to": "gpua", "path": "req", "label": "room?", "act": 1},
        {"from": "negs", "to": "gpub", "path": "req", "act": 1},
        {"from": "negs", "to": "assist", "path": "req", "label": "serverless NEG", "act": 1},
        {"from": "lb", "to": "cdn", "path": "img", "label": "/images", "lx": 30, "act": 2},
        {"from": "cdn", "to": "bucket", "path": "img", "label": "misses only", "act": 2},
        {"from": "viewer", "to": "mcdn", "path": "vid", "label": "segments", "act": 2},
        {"from": "mcdn", "to": "video", "path": "vid", "label": "origin auth", "act": 2},
        {"from": "assist", "to": "cdn", "path": "attack", "label": "FORCE_CACHE_ALL", "via": [[1150, 380], [1150, 60], [565, 60]], "act": 3, "lx": -300},
        {"from": "cdn", "to": "bob", "path": "attack", "label": "alice's order, to bob", "via": [[460, 110], [460, 140], [200, 140], [200, 330]], "act": 3, "lx": 10},
    ],
    "acts": [
        {"n": 1, "title": "Get shoppers to the right place", "build": "Cloud Domains, Cloud DNS, the global load balancer, NEGs, Premium Tier", "lab": "<code>act = 1</code>: DNS zone, load balancer, two regional backends, the assistant on a serverless NEG"},
        {"n": 2, "title": "Fast, and checked", "build": "Cloud CDN, Media CDN, Service Extensions, CDN Interconnect (explain only)", "lab": "<code>act = 2</code>: CDN on images; Media CDN and the plugin are gated"},
        {"n": 3, "title": "Break it", "build": "FORCE_CACHE_ALL on the assistant: a private answer leaks", "lab": "<code>break_it = true</code>, then false"},
    ],
    "steps": [
        {"nodes": ["alice", "domains", "dns"], "focus": "dns", "paths": ["name"], "text": "A shopper looks up the store. Cloud Domains holds the name; Cloud DNS answers, DNSSEC-signed, with one anycast IP."},
        {"nodes": ["alice", "tiers", "lb", "dns"], "focus": "lb", "paths": ["name", "req"], "text": "The request rides Google's backbone (Premium Tier) to the nearest edge: one front door on every continent."},
        {"nodes": ["lb", "sext"], "focus": "sext", "text": "Service Extensions checks the signed token and sets the model tier. Junk never reaches a GPU."},
        {"nodes": ["lb", "negs", "gpua", "gpub"], "focus": "negs", "paths": ["req"], "text": "The URL map picks the backend; the load balancer sends the request to the nearest region with GPU room, using each backend's honest capacity."},
        {"nodes": ["lb", "negs", "assist"], "focus": "assist", "paths": ["req"], "text": "The assistant answers alice, marked <code>private, no-store</code>. No CDN on this backend."},
        {"nodes": ["lb", "cdn", "bucket", "alice"], "focus": "cdn", "paths": ["img"], "text": "Product photos come from Cloud CDN at the edge; only misses reach the bucket."},
        {"nodes": ["viewer", "mcdn", "video"], "focus": "mcdn", "text": "The launch event streams through Media CDN from a private bucket."},
    ],
    "breakit": {
        "label": "Break it: the night it leaked",
        "steps": [
            {"nodes": ["lb", "negs", "assist", "cdn"], "focus": "cdn", "paths": ["req"], "text": "To cut latency, someone turns on Cloud CDN for the assistant's backend with FORCE_CACHE_ALL. It ignores <code>private, no-store</code>."},
            {"nodes": ["alice", "lb", "assist", "cdn"], "focus": "assist", "paths": ["attack", "req"], "text": "alice asks <code>/assistant?q=where+is+my+order</code>. Her answer, with her order number, is cached at the edge."},
            {"nodes": ["cdn", "bob"], "focus": "bob", "paths": ["attack"], "text": "bob asks the same URL. Cache hit, with an <code>Age</code> header: he gets alice's order."},
            {"nodes": ["lb", "negs", "assist"], "off": ["cdn"], "focus": "assist", "paths": ["req"], "text": "Rewind: no CDN on the assistant. Answers stream back and are never cached. Cache mode is set per backend."},
        ],
    },
    "tests": [
        ["Cloud DNS: signed zone, weighted cut-over", "DNSSEC on; answers follow the weights"],
        ["Private zone", "Answers only inside the VPC"],
        ["One IP, the right backend", "The nearest healthy region answers"],
        ["URL map routes on the model-tier header", "The header picks the backend"],
        ["Network tier", "Premium: the global IP"],
        ["GPU overflow", "Past the honest capacity, the other region takes it"],
        ["Cloud CDN on images", "Cache hits at the edge"],
        ["Break it: FORCE_CACHE_ALL on the assistant", "bob gets alice's order (cacheHit=true); after rewind: never cached"],
    ],
}
