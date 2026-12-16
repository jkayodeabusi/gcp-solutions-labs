SHOP, BAD, LOGIN, API, LINK, CTL = "#2F6FA8", "#E0245E", "#6C5BB8", "#1F8A70", "#7FB3D5", "#9AA7B6"

LAB = {
    "code": "T1·03",
    "folder": "03-defend-the-storefront",
    "title": "Cloud Armor, Fraud Defense and API security: defend the storefront against human and non-human abusers",
    "summary": "Nine a.m., the holiday sale: forty thousand requests a second, then 2.1 million. Within the hour come a flood, bots "
               "buying the stock, stolen passwords, scrapers on the price API, and a poisoned link pasted into the AI shopping assistant. "
               "Six attacks, six answers, and the bots that walked under the limit.",
    "status": "lab built · validated offline · not yet test-deployed",
    "company": "A retailer (composite) on the morning of its holiday sale, with an AI shopping assistant",
    "problem": "Bots spread across thousands of home connections stayed under every per-IP limit at checkout and bought the stock",
    "must": "Real shoppers buy; floods, bots, stolen passwords and scrapers don't; the assistant never follows a dangerous link; every new rule is watched before it blocks",
    "shape": "Red vs Blue: the attacker moves, Google Cloud answers, the attacker adapts",
    "episode": "T1·03 Defend the storefront and its APIs · Track 1 · Networking & Security",
    "scenario": "The sale opens and the attacks arrive in waves. Each one gets an answer at the one gate every request passes, the global load balancer, or in the rooms behind it. "
                "Certificate Manager lets the gate read the traffic; Cloud Armor checks every request; Adaptive Protection spots the flood that blends in; "
                "Fraud Defense scores every visitor and Cloud Armor reads that score inline. Identity Platform guards sign-in, Apigee watches the price API, and Web Risk checks links before the assistant touches them. "
                "The attacker's best move: keep every bot under the per-IP limit.",
    "story": [
        "**Move 1 · Read the traffic.** Certificate Manager issues the store's certificates at Google's edge, so TLS ends where Cloud Armor can read requests.",
        "**Move 2 · The shield.** Cloud Armor on the load balancer: OWASP CRS WAF rules (preview first) and rate limits that throttle, then ban.",
        "**Move 3 · The smoke alarm.** Adaptive Protection learns normal traffic and flags a layer-7 flood where every request looks polite; with Cloud Armor Enterprise it suggests (and can auto-deploy) the rule.",
        "**Move 4 · The human test.** Google Cloud Fraud Defense (formerly reCAPTCHA) scores every visitor; Cloud Armor reads the score from the session token inline, and the checkout limit is keyed on the token.",
        "**Move 5 · The membership card.** Identity Platform runs customer sign-in, with bot protection (AUDIT, then ENFORCE) and MFA before a saved card changes.",
        "**Move 6 · The customs desk.** Apigee Advanced API Security spots slow scraping of the price API and applies a security action.",
        "**Move 7 · The food taster.** Web Risk checks a link before the AI assistant follows or repeats it.",
        "**Break it.** Key the checkout limit on IP and drop the token check: bots across thousands of IPs stay under every limit. Rewind: keyed on the token, low scores challenged.",
    ],
    "diagram": """
shopper / bots / agents ──HTTPS (Certificate Manager cert at Google's edge)──► global load balancer
                                                                                  │
                              Cloud Armor security policy: WAF (CRS, preview first) · rate limit: throttle, then ban
                              Adaptive Protection (flood alert; suggested rule + auto-deploy with Enterprise)
                              Fraud Defense session token ──score read inline──► checkout rule keyed on the token
                                                                                  ▼
                                                                   storefront (shop · search · checkout)
customers' sign-in ──► Identity Platform (bot protection AUDIT → ENFORCE, MFA) ◄── same Fraud Defense token
price API callers ──► Apigee Advanced API Security (abuse detection → security action) ──► price API
AI shopping assistant ──"is this link safe?"──► Web Risk (Update API, hashed local list)

Act 3: checkout limit keyed on IP, no token rule → bots on thousands of home IPs walk under every limit
""",
    "props": "Cloud Load Balancing (T1·02), Cloud Run functions and Cloud Storage are stage props. Badges: Identity-Aware Proxy (T1·04, staff not customers), Model Armor (T1·10, the prompts themselves).",
    "rules": [
        "Every new WAF rule starts in preview: read the logs, then enforce.",
        "Throttle, then ban: and choose the rate-limit key. An IP key loses to bots spread over home connections.",
        "Key the checkout limit on the Fraud Defense session token, so one good token can't be reused at scale.",
        "Bot protection on sign-in: AUDIT first to see the scores, then ENFORCE.",
        "Adaptive Protection's auto-deploy needs Cloud Armor Enterprise; without it you still get the alert.",
        "Use the Web Risk Update API (local hashed list) so customers' links stay private.",
    ],
    "ai": [
        "**AI attack:** bots and AI agents at checkout, scored and challenged by Fraud Defense (agent policies are Preview).",
        "**AI workload:** the AI shopping assistant checks links with Web Risk before following or repeating them.",
    ],
    "breakit_md": "Set `break_it = true`: the checkout limit is keyed on IP and the token rule is gone. A script places nine orders a minute with no token and is never banned; thousands of home connections doing the same buy the stock. The tell: every allowed checkout came without a `recaptcha-ca-t` cookie. Rewind with `break_it = false`: every token-less checkout goes to the challenge page.",
    "contents": [
        "`terraform/`: one Infrastructure Manager deployment, `act = 1` then `act = 2`; `break_it = true` replays Act 3",
        "A Cloud Run function stands in for the store: shop page with a session token, search, checkout, price API",
        "Gated (default off): Cloud Armor Enterprise, Apigee (evaluation org). Identity Platform bot protection is one REST call (in deploy.md)",
        "`README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`",
    ],
    "todo": ["Test-deploy into a lab project and record results in the tests table"],
    "sources": [
        "https://docs.cloud.google.com/certificate-manager/docs/deploy-google-managed-dns-auth",
        "https://docs.cloud.google.com/armor/docs/waf-rules",
        "https://docs.cloud.google.com/armor/docs/rate-limiting-overview",
        "https://docs.cloud.google.com/armor/docs/bot-management",
        "https://docs.cloud.google.com/armor/docs/adaptive-protection-overview",
        "https://cloud.google.com/blog/products/identity-security/introducing-google-cloud-fraud-defense-the-next-evolution-of-recaptcha",
        "https://docs.cloud.google.com/identity-platform/docs/recaptcha-enterprise",
        "https://docs.cloud.google.com/apigee/docs/api-security/security-scores",
        "https://docs.cloud.google.com/web-risk/docs/overview",
    ],
    "adr": {
        "slug": "rate-limit-on-the-token",
        "title": "Key the checkout rate limit on the Fraud Defense session token, not the client IP",
        "context": "Checkout is where bots make money. Bots run from thousands of residential IPs, each sending a few requests a minute, so any per-IP threshold that real shoppers pass, bots pass too.",
        "decision": "Cloud Armor reads the Fraud Defense session token inline. Requests with a low score or no token are redirected to the challenge page; the checkout rate limit is keyed on the token, so one good token can't be reused at scale. Every new rule ships in preview first.",
        "alternatives": ["Per-IP limits (the break-it): bots spread under them", "Block by country or ASN: hurts real shoppers, bots move", "Challenge everyone at checkout: conversion drops on the busiest day"],
        "consequences": ["The shop page must load the Fraud Defense script so shoppers get a token", "Score thresholds need tuning from AUDIT data", "Agent policies are Preview: label them as such"],
    },
    "threats": [
        ["Layer-7 flood", "Rate limiting (throttle, ban) + Adaptive Protection", "Floods that look exactly like shoppers: Enterprise suggested rules"],
        ["SQL injection and similar probes", "Cloud Armor WAF (OWASP CRS), preview then enforce", "False positives: tune sensitivity from logs"],
        ["Bots buying the stock (the break-it)", "Fraud Defense score inline + limit keyed on the token", "Human farms solving challenges"],
        ["Credential stuffing", "Identity Platform bot protection + MFA", "Phished customers: MFA before a saved card changes"],
        ["Price scraping", "Apigee Advanced API Security", "Without Apigee: per-key rate limits only"],
        ["Poisoned link via the assistant", "Web Risk check before following or repeating", "Prompt injection itself: T1·10 (Model Armor)"],
    ],
    # ---- interactive diagram ----
    "width": 1200, "height": 640,
    "playLabel": "Play the six attacks",
    "howto": "<p>Pick a <b>path</b> to follow one kind of visitor, an <b>act</b> to see what gets built when, press <b>play</b> to see each attack and its answer, or <b>break it</b> to replay the attacker's best move. Click any service for its job here.</p>",
    "zones": [
        {"label": "Visitors", "x": 20, "y": 56, "w": 180, "h": 570},
        {"label": "The gate", "x": 220, "y": 56, "w": 470, "h": 570, "kind": "dashed"},
        {"label": "The store", "x": 710, "y": 56, "w": 470, "h": 570},
    ],
    "paths": [
        {"id": "shop", "label": "Shopper", "color": SHOP, "desc": "A real shopper: TLS at the edge, Cloud Armor's checks, a good Fraud Defense score, through to checkout."},
        {"id": "bots", "label": "Bots and floods", "color": BAD, "dash": True, "desc": "Floods and bots hit the gate: rate limits throttle and ban, Adaptive Protection spots the polite flood, low scores are challenged."},
        {"id": "login", "label": "Sign-in", "color": LOGIN, "desc": "Customer sign-in on Identity Platform, with bot protection from the same Fraud Defense token and MFA."},
        {"id": "api", "label": "Price API", "color": API, "desc": "Price API calls pass Apigee Advanced API Security, which flags scrapers and applies a security action."},
        {"id": "link", "label": "Assistant's links", "color": LINK, "desc": "The AI assistant asks Web Risk before following or repeating a link."},
        {"id": "ctl", "label": "Signals", "color": CTL, "dash": True, "desc": "Certificates, scores and suggested rules feeding Cloud Armor."},
    ],
    "nodes": [
        {"id": "shopper", "label": "Shopper", "sub": "holiday sale", "x": 110, "y": 140, "kind": "actor", "act": 1, "paths": ["shop", "login"], "role": "A real customer"},
        {"id": "bots", "label": "Bots and AI agents", "sub": "thousands of IPs", "x": 110, "y": 290, "kind": "attack", "act": 1, "paths": ["bots"], "role": "Floods, stock-buying bots, agents at checkout"},
        {"id": "stuffer", "label": "Credential stuffing", "sub": "leaked passwords", "x": 110, "y": 430, "kind": "attack", "act": 2, "paths": ["login"], "role": "Leaked passwords tried at machine speed"},
        {"id": "scraper", "label": "Price scrapers", "sub": "page by page", "x": 110, "y": 560, "kind": "attack", "act": 2, "paths": ["api"], "role": "Slow scraping of every price"},
        {"id": "cm", "label": "Certificate Manager", "sub": "the wax seal", "x": 330, "y": 100, "svc": "Certificate Manager", "act": 1, "paths": ["ctl"], "doc": "https://docs.cloud.google.com/certificate-manager/docs/deploy-google-managed-dns-auth"},
        {"id": "lb", "label": "Load balancer", "sub": "the gate line", "x": 330, "y": 230, "kind": "ref", "tag": "T1·02", "act": 1, "paths": ["shop", "bots"], "role": "Badge (home T1·02): every request comes through here"},
        {"id": "fd", "label": "Fraud Defense", "sub": "the human test", "x": 330, "y": 370, "svc": "Google Cloud Fraud Defense (formerly reCAPTCHA)", "act": 1, "paths": ["shop", "bots", "login", "ctl"], "doc": "https://cloud.google.com/blog/products/identity-security/introducing-google-cloud-fraud-defense-the-next-evolution-of-recaptcha"},
        {"id": "armor", "label": "Cloud Armor", "sub": "WAF · rate limits", "x": 560, "y": 230, "h": 70, "svc": "Cloud Armor", "act": 1, "paths": ["shop", "bots", "ctl"], "doc": "https://docs.cloud.google.com/armor/docs/rate-limiting-overview"},
        {"id": "ap", "label": "Adaptive Protection", "sub": "the smoke alarm", "x": 560, "y": 100, "svc": "Adaptive Protection (Cloud Armor)", "act": 1, "paths": ["bots", "ctl"], "tag": "PAID", "doc": "https://docs.cloud.google.com/armor/docs/adaptive-protection-overview"},
        {"id": "store", "label": "Storefront", "sub": "shop · checkout", "x": 830, "y": 230, "kind": "prop", "act": 1, "paths": ["shop", "bots"], "role": "Stage prop: a Cloud Run function"},
        {"id": "idp", "label": "Identity Platform", "sub": "sign-in · MFA", "x": 830, "y": 400, "svc": "Identity Platform", "act": 2, "paths": ["login"], "doc": "https://docs.cloud.google.com/identity-platform/docs/recaptcha-enterprise"},
        {"id": "apigee", "label": "Apigee Advanced\nAPI Security", "x": 830, "y": 560, "svc": "Apigee Advanced API Security", "act": 2, "paths": ["api"], "tag": "PAID", "doc": "https://docs.cloud.google.com/apigee/docs/api-security/security-scores"},
        {"id": "priceapi", "label": "Price API", "x": 1070, "y": 560, "kind": "prop", "act": 2, "paths": ["api"], "role": "Stage prop"},
        {"id": "assist", "label": "AI shopping assistant", "sub": "reads pasted links", "x": 1070, "y": 230, "kind": "prop", "act": 2, "paths": ["link"], "role": "Stage prop"},
        {"id": "webrisk", "label": "Web Risk", "sub": "the food taster", "x": 1070, "y": 400, "svc": "Web Risk", "act": 2, "paths": ["link"], "doc": "https://docs.cloud.google.com/web-risk/docs/overview"},
    ],
    "edges": [
        {"from": "shopper", "to": "lb", "path": "shop", "label": "HTTPS", "act": 1},
        {"from": "cm", "to": "lb", "path": "ctl", "label": "certificate", "lx": 40, "act": 1},
        {"from": "bots", "to": "lb", "path": "bots", "label": "flood · bots", "act": 1},
        {"from": "lb", "to": "armor", "path": "shop", "label": "every request", "ly": -4, "act": 1},
        {"from": "ap", "to": "armor", "path": "ctl", "label": "suggested rule", "lx": 52, "act": 1},
        {"from": "fd", "to": "armor", "path": "ctl", "label": "score in the token", "act": 1},
        {"from": "shopper", "to": "fd", "path": "shop", "label": "session token", "via": [[205, 160], [205, 370]], "act": 1},
        {"from": "armor", "to": "store", "path": "shop", "label": "allowed", "ly": -4, "act": 1},
        {"from": "stuffer", "to": "idp", "path": "login", "label": "leaked passwords", "via": [[700, 430]], "act": 2, "lx": -80},
        {"from": "fd", "to": "idp", "path": "login", "label": "same token", "via": [[470, 370], [470, 385], [740, 385]], "act": 2, "lx": -40},
        {"from": "scraper", "to": "apigee", "path": "api", "label": "every price, page by page", "act": 2},
        {"from": "apigee", "to": "priceapi", "path": "api", "label": "security action", "act": 2},
        {"from": "store", "to": "assist", "path": "link", "label": "pasted link", "act": 2},
        {"from": "assist", "to": "webrisk", "path": "link", "label": "safe?", "lx": 24, "act": 2},
        {"from": "bots", "to": "store", "path": "bots", "label": "under the per-IP limit", "via": [[200, 300], [200, 318], [700, 318], [700, 245]], "act": 3, "lx": -60},
    ],
    "acts": [
        {"n": 1, "title": "Hold the door", "build": "Certificate Manager, Cloud Armor (WAF, rate limits), Adaptive Protection, Fraud Defense with the token rules", "lab": "<code>act = 1</code>; Cloud Armor Enterprise is gated"},
        {"n": 2, "title": "Guard the rooms", "build": "Identity Platform, Apigee Advanced API Security, Web Risk", "lab": "<code>act = 2</code>; Apigee is a gated evaluation org"},
        {"n": 3, "title": "Break it", "build": "Checkout limit keyed on IP, no token check: bots walk under the limit", "lab": "<code>break_it = true</code>, then false"},
    ],
    "steps": [
        {"nodes": ["shopper", "cm", "lb"], "focus": "cm", "text": "<b>Read the traffic.</b> Certificate Manager's certificate ends TLS at Google's edge, so the gate can read every request."},
        {"nodes": ["bots", "lb", "armor"], "focus": "armor", "paths": ["bots", "shop"], "text": "<b>Attack 1 and 2: the flood and the probes.</b> Cloud Armor's WAF rules (preview first) and rate limits: throttle, then ban."},
        {"nodes": ["bots", "lb", "armor", "ap"], "focus": "ap", "paths": ["bots", "shop", "ctl"], "text": "<b>The polite flood.</b> Every request looks normal. Adaptive Protection learned normal and raises the alarm, with a suggested rule."},
        {"nodes": ["shopper", "fd", "armor", "store", "lb"], "focus": "fd", "paths": ["shop", "ctl"], "text": "<b>Attack 3: bots at checkout.</b> Fraud Defense scores every visitor; Cloud Armor reads the score from the session token inline. Low scores get the challenge page."},
        {"nodes": ["stuffer", "idp", "fd"], "focus": "idp", "paths": ["login"], "text": "<b>Attack 4: stolen passwords.</b> Identity Platform's bot protection (AUDIT, then ENFORCE) and MFA before a saved card changes."},
        {"nodes": ["scraper", "apigee", "priceapi"], "focus": "apigee", "text": "<b>Attack 5: scrapers.</b> Apigee Advanced API Security spots the slow crawl of every price and applies a security action."},
        {"nodes": ["store", "assist", "webrisk"], "focus": "webrisk", "paths": ["link"], "text": "<b>Attack 6: the poisoned link.</b> Before the AI assistant follows or repeats a pasted link, Web Risk checks it."},
    ],
    "breakit": {
        "label": "Break it: bots under every limit",
        "steps": [
            {"nodes": ["bots", "lb", "armor"], "off": ["fd"], "focus": "armor", "paths": ["bots"], "text": "<code>break_it = true</code>: the checkout limit is keyed on IP, and the token rule is gone."},
            {"nodes": ["bots", "store"], "focus": "store", "paths": ["bots"], "text": "A script places nine orders a minute with no token, under the per-IP limit, and is never banned. Thousands of home connections do the same: the stock is gone."},
            {"nodes": ["bots", "store", "fd"], "off": ["fd"], "focus": "fd", "paths": ["bots"], "text": "The tell: every allowed checkout came without a <code>recaptcha-ca-t</code> cookie."},
            {"nodes": ["shopper", "fd", "armor", "store", "lb"], "focus": "armor", "paths": ["shop", "ctl"], "text": "Rewind: keyed on the token, low scores challenged. Every token-less checkout goes to the challenge page."},
        ],
    },
    "tests": [
        ["Certificate Manager (with a domain)", "Certificate ACTIVE"],
        ["Cloud Armor WAF in preview, then enforced", "Logged, then blocked (403)"],
        ["Flood past the site limit", "Throttled, then banned"],
        ["Adaptive Protection", "Alert; suggested rule with Enterprise"],
        ["Checkout without a token / with a low score", "Challenge page"],
        ["Rate limit keyed on the token", "One token can't be reused at scale"],
        ["Identity Platform bot protection", "AUDIT scores, then ENFORCE rejects token-less sign-ins"],
        ["Apigee (enable_apigee)", "Abuse detected, security action applied"],
        ["Web Risk on a test URL", "Flagged as unsafe"],
        ["Break it: limit keyed on IP, no token rule", "Token-less checkouts allowed; after rewind: challenged"],
    ],
}
