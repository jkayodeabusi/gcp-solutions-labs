# T1·03 · Cloud Armor, Fraud Defense and API security: defend the storefront against human and non-human abusers

**Solution report** · status: lab built · validated offline · not yet test-deployed · interactive version: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/03-defend-the-storefront/architecture/solution-report.html)

|  |  |
|---|---|
| **Company** | A retailer (composite) on the morning of its holiday sale, with an AI shopping assistant |
| **The problem** | Bots spread across thousands of home connections stayed under every per-IP limit at checkout and bought the stock |
| **What must stay true** | Real shoppers buy; floods, bots, stolen passwords and scrapers don't; the assistant never follows a dangerous link; every new rule is watched before it blocks |
| **Story shape** | Red vs Blue: the attacker moves, Google Cloud answers, the attacker adapts |
| **Episode** | T1·03 Defend the storefront and its APIs · Track 1 · Networking & Security |

---

## 1. The business scenario

The sale opens and the attacks arrive in waves. Each one gets an answer at the one gate every request passes, the global load balancer, or in the rooms behind it. Certificate Manager lets the gate read the traffic; Cloud Armor checks every request; Adaptive Protection spots the flood that blends in; Fraud Defense scores every visitor and Cloud Armor reads that score inline. Identity Platform guards sign-in, Apigee watches the price API, and Web Risk checks links before the assistant touches them. The attacker's best move: keep every bot under the per-IP limit.

## 2. The solution, step by step

1. **Move 1 · Read the traffic.** Certificate Manager issues the store's certificates at Google's edge, so TLS ends where Cloud Armor can read requests.
2. **Move 2 · The shield.** Cloud Armor on the load balancer: OWASP CRS WAF rules (preview first) and rate limits that throttle, then ban.
3. **Move 3 · The smoke alarm.** Adaptive Protection learns normal traffic and flags a layer-7 flood where every request looks polite; with Cloud Armor Enterprise it suggests (and can auto-deploy) the rule.
4. **Move 4 · The human test.** Google Cloud Fraud Defense (formerly reCAPTCHA) scores every visitor; Cloud Armor reads the score from the session token inline, and the checkout limit is keyed on the token.
5. **Move 5 · The membership card.** Identity Platform runs customer sign-in, with bot protection (AUDIT, then ENFORCE) and MFA before a saved card changes.
6. **Move 6 · The customs desk.** Apigee Advanced API Security spots slow scraping of the price API and applies a security action.
7. **Move 7 · The food taster.** Web Risk checks a link before the AI assistant follows or repeats it.
8. **Break it.** Key the checkout limit on IP and drop the token check: bots across thousands of IPs stay under every limit. Rewind: keyed on the token, low scores challenged.

## 3. Architecture

Play it: [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/03-defend-the-storefront/architecture/solution-report.html). The text view:

```text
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
```

## 4. Every service and its job

| Service | Job in this solution | What it stops | Hands to | The one setting |
|---|---|---|---|---|
| Certificate Manager | Issues and renews the store's certificates at Google's edge | A shield that can't read what it can't decrypt | Readable requests: Cloud Armor | DNS authorization plus a certificate map, so the certificate is issued before launch. A wildcard needs two map entries |
| Cloud Armor | A security policy on the load balancer: WAF rules (OWASP CRS 4.22) and rate limiting | SQL injection, and any one client hammering the site | Allowed requests: the store. Verdicts: the logs | Every new rule in preview mode first. Throttle, then ban. The rate-limit key can be a header or a cookie, not only an IP |
| Adaptive Protection (Cloud Armor) | Machine learning that learns normal traffic and spots a flood where every request looks polite | A layer-7 flood spread across thousands of addresses | An attack signature and a suggested rule: Cloud Armor | Auto-deploy the suggested rule on thresholds you set (Cloud Armor Enterprise) |
| Google Cloud Fraud Defense (formerly reCAPTCHA) | Scores every visitor: human, bot or AI agent | Bots and agents at checkout | A score in a session token: Cloud Armor reads it inline, with no extra call | Key the checkout rate limit on the token, so one good token can't be reused. Agent policies are Preview |
| Identity Platform | Customer sign-up and sign-in, with multi-factor | Credential stuffing: leaked passwords tried at machine speed | The bot score comes from the same Fraud Defense token | Bot protection on email-password sign-in: AUDIT first, then ENFORCE. MFA before a saved card changes |
| Apigee Advanced API Security | Watches every API call: who calls what, how often, in what order | Slow scraping of every price, page by page | A flagged source: a security action | Abuse detection plus a security action (paid add-on, free in a trial org) |
| Web Risk | Checks a web address against Google's lists of unsafe sites | The assistant following or repeating a phishing link | Safe or unsafe: the assistant answers or warns | Use the Update API: a local hashed list, so customer links stay private |

Stage props and badges: Cloud Load Balancing (T1·02), Cloud Run functions and Cloud Storage are stage props. Badges: Identity-Aware Proxy (T1·04, staff not customers), Model Armor (T1·10, the prompts themselves).

## 5. Design rules (what people get wrong)

- Every new WAF rule starts in preview: read the logs, then enforce.
- Throttle, then ban: and choose the rate-limit key. An IP key loses to bots spread over home connections.
- Key the checkout limit on the Fraud Defense session token, so one good token can't be reused at scale.
- Bot protection on sign-in: AUDIT first to see the scores, then ENFORCE.
- Adaptive Protection's auto-deploy needs Cloud Armor Enterprise; without it you still get the alert.
- Use the Web Risk Update API (local hashed list) so customers' links stay private.

## 6. The AI in the mix

- **AI attack:** bots and AI agents at checkout, scored and challenged by Fraud Defense (agent policies are Preview).
- **AI workload:** the AI shopping assistant checks links with Web Risk before following or repeating them.

## 7. Break it

Set `break_it = true`: the checkout limit is keyed on IP and the token rule is gone. A script places nine orders a minute with no token and is never banned; thousands of home connections doing the same buy the stock. The tell: every allowed checkout came without a `recaptcha-ca-t` cookie. Rewind with `break_it = false`: every token-less checkout goes to the challenge page.

## 8. Build, act by act

| Act | What gets built | In the lab |
|---|---|---|
| 1 · Hold the door | Certificate Manager, Cloud Armor (WAF, rate limits), Adaptive Protection, Fraud Defense with the token rules | <code>act = 1</code>; Cloud Armor Enterprise is gated |
| 2 · Guard the rooms | Identity Platform, Apigee Advanced API Security, Web Risk | <code>act = 2</code>; Apigee is a gated evaluation org |
| 3 · Break it | Checkout limit keyed on IP, no token check: bots walk under the limit | <code>break_it = true</code>, then false |

## 9. Prove it works

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | Certificate Manager (with a domain) | Certificate ACTIVE | not yet test-deployed |
| 2 | Cloud Armor WAF in preview, then enforced | Logged, then blocked (403) | not yet test-deployed |
| 3 | Flood past the site limit | Throttled, then banned | not yet test-deployed |
| 4 | Adaptive Protection | Alert; suggested rule with Enterprise | not yet test-deployed |
| 5 | Checkout without a token / with a low score | Challenge page | not yet test-deployed |
| 6 | Rate limit keyed on the token | One token can't be reused at scale | not yet test-deployed |
| 7 | Identity Platform bot protection | AUDIT scores, then ENFORCE rejects token-less sign-ins | not yet test-deployed |
| 8 | Apigee (enable_apigee) | Abuse detected, security action applied | not yet test-deployed |
| 9 | Web Risk on a test URL | Flagged as unsafe | not yet test-deployed |
| 10 | Break it: limit keyed on IP, no token rule | Token-less checkouts allowed; after rewind: challenged | not yet test-deployed |

## 10. What the lab contains

- `terraform/`: one Infrastructure Manager deployment, `act = 1` then `act = 2`; `break_it = true` replays Act 3
- A Cloud Run function stands in for the store: shop page with a session token, search, checkout, price API
- Gated (default off): Cloud Armor Enterprise, Apigee (evaluation org). Identity Platform bot protection is one REST call (in deploy.md)
- `README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`

## 11. Still to check

- Test-deploy into a lab project and record results in the tests table

## Sources

- <https://docs.cloud.google.com/certificate-manager/docs/deploy-google-managed-dns-auth>
- <https://docs.cloud.google.com/armor/docs/waf-rules>
- <https://docs.cloud.google.com/armor/docs/rate-limiting-overview>
- <https://docs.cloud.google.com/armor/docs/bot-management>
- <https://docs.cloud.google.com/armor/docs/adaptive-protection-overview>
- <https://cloud.google.com/blog/products/identity-security/introducing-google-cloud-fraud-defense-the-next-evolution-of-recaptcha>
- <https://docs.cloud.google.com/identity-platform/docs/recaptcha-enterprise>
- <https://docs.cloud.google.com/apigee/docs/api-security/security-scores>
- <https://docs.cloud.google.com/web-risk/docs/overview>
