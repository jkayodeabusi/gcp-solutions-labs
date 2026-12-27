# T1·03 Protect Websites and APIs from Attacks and Bots Using Cloud Armor, Fraud Defense and Apigee

**The story:** Defend the storefront and its APIs: six attacks, six answers, and the bots that walked under the limit.

Track 1 · Networking & Security · Episode 3 of 10 · SecureTechWithJKA

## 1. Watch first

▶ **Video:** https://youtu.be/yngx0fSqWZc?si=YiXTnpjvTMXtlnCD

Nine a.m., a retailer opens its holiday sale: forty thousand requests a second, then two point one million. Within the
hour come a flood, bots buying the stock, stolen passwords, scrapers on the price API, and a poisoned link pasted into
the AI shopping assistant. The episode plays it as a fight: the attacker moves, Google Cloud answers, the attacker
adapts. (The sale morning is a composite: every move in it is real.)

## 2. The solution at a glance

![The move list from the episode: every attack and the service that answers it](img/solution-board.png)

**Architecture:** [interactive solution report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/03-defend-the-storefront/architecture/solution-report.html) (play the request, step through the acts, break it, click any service) · [text diagram](architecture/diagram.md) · [written report](architecture/solution-report.md) · [design decision](architecture/adr-001-rate-limit-on-the-token.md) · [threat notes](architecture/threat-notes.md)

Everything comes through one gate line: the global load balancer.
- **Act 1** holds the door. Certificate Manager issues the certificate (the wax seal), so TLS ends at Google's edge and
  requests can be read. Cloud Armor checks each request against WAF rules and rate limits (the shield at the door).
  Adaptive Protection watches for a flood that blends in (the smoke alarm). Fraud Defense scores every visitor, and
  Cloud Armor reads that score inline (the human test).
- **Act 2** guards the rooms inside. Identity Platform runs customer sign-in, with bot protection and multi-factor (the
  membership card). Apigee Advanced API Security watches the price API for scrapers (the customs desk). Web Risk checks
  links before the assistant touches them (the food taster).
- **Act 3** keys the checkout rate limit on IP with no token check, and replays the attack: bots spread across thousands
  of home connections stay under every per-IP limit.

The lab builds the same defence in one project. It uses one Terraform folder, applied twice: `act = 1` for Part A,
then `act = 2` for Part B. A tiny Cloud Run function stands in for the store. It has a shop page that gets a Fraud
Defense session token, a search box, a checkout and a price API.

## 3. What each service does in this solution

| # | Service | Job in this solution | What it stops | Hands to the next service | The one setting |
|---|---|---|---|---|---|
| 1 | Certificate Manager | Issues and renews the store's certificates at Google's edge | A shield that can't read what it can't decrypt | Readable requests: Cloud Armor | DNS authorization plus a certificate map, so the certificate is issued before launch. A wildcard needs two map entries |
| 2 | Cloud Armor | A security policy on the load balancer: WAF rules (OWASP CRS 4.22) and rate limiting | SQL injection, and any one client hammering the site | Allowed requests: the store. Verdicts: the logs | Every new rule in preview mode first. Throttle, then ban. The rate-limit key can be a header or a cookie, not only an IP |
| 3 | Adaptive Protection (Cloud Armor) | Machine learning that learns normal traffic and spots a flood where every request looks polite | A layer-7 flood spread across thousands of addresses | An attack signature and a suggested rule: Cloud Armor | Auto-deploy the suggested rule on thresholds you set (Cloud Armor Enterprise) |
| 4 | Google Cloud Fraud Defense (formerly reCAPTCHA) | Scores every visitor: human, bot or AI agent | Bots and agents at checkout | A score in a session token: Cloud Armor reads it inline, with no extra call | Key the checkout rate limit on the token, so one good token can't be reused. Agent policies are Preview |
| 5 | Identity Platform | Customer sign-up and sign-in, with multi-factor | Credential stuffing: leaked passwords tried at machine speed | The bot score comes from the same Fraud Defense token | Bot protection on email-password sign-in: AUDIT first, then ENFORCE. MFA before a saved card changes |
| 6 | Apigee Advanced API Security | Watches every API call: who calls what, how often, in what order | Slow scraping of every price, page by page | A flagged source: a security action | Abuse detection plus a security action (paid add-on, free in a trial org) |
| 7 | Web Risk | Checks a web address against Google's lists of unsafe sites | The assistant following or repeating a phishing link | Safe or unsafe: the assistant answers or warns | Use the Update API: a local hashed list, so customer links stay private |

Stage props (used, not taught): Cloud Load Balancing (T1·02), Cloud Run functions, Cloud Storage. Badges from other
episodes: Identity-Aware Proxy (T1·04, staff access, not customers), Model Armor (T1·10, checking the prompts themselves).

## 4. Licences and costs

> **PAID / ENTERPRISE · Cloud Armor Enterprise** (`enable_armor_enterprise`, default off)
> - **What:** Cloud Armor's paid tier: Adaptive Protection signatures, suggested rules and auto-deploy (plus threat
>   intelligence and DDoS response support).
> - **Why the solution needs it:** the smoke alarm's full version writes the rule for you during the flood.
> - **How to get it:**
>   1. *Security → Cloud Armor → Enterprise* (or search "Cloud Armor Enterprise").
>   2. Enroll the project (Paygo) or the billing account (Annual).
>   3. Add the store's backend service as a protected resource.
>   4. Set `enable_armor_enterprise = true` and re-apply.
> - **Cost:** Paygo $200/month per project (plus $200/month per protected resource after the first two). Annual
>   $3,000/month per billing account. <https://docs.cloud.google.com/armor/docs/armor-enterprise-overview>
> - **Without it:** Adaptive Protection still runs and raises a basic alert. Everything else in the lab works.

> **PAID / EVALUATION · Apigee with Advanced API Security** (`enable_apigee`, default off)
> - **What:** Apigee, Google's API management platform, with the Advanced API Security add-on.
> - **Why the solution needs it:** the customs desk on the price API: abuse detection and security actions.
> - **How to get it:**
>   1. Use a project just for this (one Apigee org per project).
>   2. Set `enable_apigee = true` with `act = 2`. Terraform creates a free 60-day **evaluation** org, an instance and the
>      `sale` environment, and turns the add-on on. Provisioning takes 30-60 minutes.
> - **Cost:** the evaluation org is free for 60 days. In production the add-on is $350 per million Advanced API Security
>   calls (pay-as-you-go, Intermediate or Comprehensive environments).
>   <https://docs.cloud.google.com/apigee/docs/api-platform/reference/pay-as-you-go-updated-overview>
> - **Without it:** read section B9 with the episode's scene. The rest of the lab is unaffected.

> **USAGE-BILLED · Fraud Defense (reCAPTCHA) assessments, Identity Platform, Web Risk, Cloud Armor Standard**
> - Fraud Defense: a free monthly allowance of assessments covers this lab. <https://cloud.google.com/security/products/recaptcha#pricing>
> - Identity Platform: free up to 50,000 monthly active users; SMS for MFA is billed per message, only when sent.
>   <https://cloud.google.com/identity-platform/pricing>
> - Web Risk: Lookup API free up to 100,000 calls a month; Update API diff calls are free. <https://cloud.google.com/web-risk/pricing>
> - Cloud Armor Standard: billed per policy, per rule and per million requests. <https://cloud.google.com/armor/pricing>
> - The load balancer's forwarding rules bill by the hour. Delete the deployment when you're done.

## 5. Prerequisites

- A Google Cloud project used only for this lab, with billing on and a budget alert set. See
  [prerequisites](../../docs/prerequisites.md).
- Owner on that project, or the roles in [deploy.md](deploy.md).
- Cloud Shell (it has `gcloud`, `curl` and `python3`), and a desktop browser for the Fraud Defense steps.
- **Optional:** a hostname in a DNS zone you control (for example `sale.example.com`), for the Certificate Manager
  steps. Without one, the store runs on plain HTTP at the load balancer's IP, and every other step works.
- **If your project sits in an organization:** the lab makes the store public (`allUsers` on the Cloud Run function).
  *Domain restricted sharing* (`iam.allowedPolicyMemberDomains`) refuses that. Use a project where it's relaxed, or ask
  your org admin. The org policy lesson is T1·01's.

APIs are turned on by the Terraform itself:
- Compute Engine, Cloud Run, Cloud Run functions, Cloud Build, Artifact Registry, Cloud Storage and Logging
- Certificate Manager and reCAPTCHA Enterprise (Fraud Defense)
- Part B: Identity Toolkit (Identity Platform) and Web Risk; with `enable_apigee`, Apigee and Service Networking

## 6. Option A: deploy as code

Follow [deploy.md](deploy.md): create the Infrastructure Manager service account, apply with `act = 1` (Part A), then
re-apply with `act = 2` (Part B), then turn on Identity Platform's bot protection with one REST call.

What the outputs mean:

| Output | Meaning |
|---|---|
| `store_url` | `http://lb_ip/`: the store through the gate line |
| `lb_ip` | Point your domain's A record here |
| `dns_authorization_record` | Certificate Manager's CNAME. Add it to your zone and the certificate is issued |
| `security_policy` | The Cloud Armor policy on the store's backend service |
| `waf_mode` | `PREVIEW` while you watch for false positives, `ENFORCED` after |
| `checkout_limit_key` | What the checkout limit counts. The fix: the Fraud Defense token. Anything else is the break-it |
| `session_site_key` | The Fraud Defense key the shop page loads |
| `identity_platform` | On after Part B. Bot protection is set by the REST call in deploy.md |
| `apigee_org` | The evaluation org, if `enable_apigee` is on |

## 7. Option B: console click-through

Console menus move. Every path below was checked against the docs on 2026-12-13. If a menu has moved, search the
console's top bar for the product name. Leave screenshots in `img/` as you go.

Option B assumes you already have the store behind a global external Application Load Balancer, with a backend
service called `shop-be-storefront` (the quickest way is Option A with `act = 1`, then change things by hand). Each
step below is one control.

### Part A (Act 1)

**B1. Certificate Manager: the wax seal** (needs a domain)
1. *Navigation menu → Security → Certificate Manager → DNS authorizations → Add DNS authorization*. Domain:
   `sale.example.com`. Create.
2. Copy the CNAME it shows and add it to your DNS zone.
3. *Certificates → Add certificate*. Type **Google-managed**, scope **Default**, domain `sale.example.com`,
   authorization type **DNS authorization**, and pick the one from step 1. Create. State: *Provisioning*.
4. Certificate maps aren't in the console yet. In Cloud Shell:
   `gcloud certificate-manager maps create shop-certmap`, then
   `gcloud certificate-manager maps entries create shop-entry --map=shop-certmap --hostname=sale.example.com --certificates=shop-cert`.
5. Attach the map to the HTTPS proxy:
   `gcloud compute target-https-proxies update shop-https-proxy --certificate-map=shop-certmap`.
6. Within an hour the certificate reads **Active**. ![](img/b1-certificate.png)

**B2. Cloud Armor: the shield, WAF in preview**
1. *Navigation menu → Network security → Cloud Armor policies → Create policy*. Name `shop-edge-policy`, type
   **Backend security policy**, default rule action **Allow**.
2. *Add a rule*. Mode **Advanced**. Match:
   `evaluatePreconfiguredWaf('sqli-v422-stable', {'sensitivity': 1})`. Action **Deny**, status **403**. Priority
   `1000`. Tick **Enable preview only**. Done.
3. Repeat with `xss-v422-stable`, priority `1100`, preview on.
4. *Apply policy to targets → Backend service (external application load balancer)* → `shop-be-storefront`. Create.
5. Run verify.md step 2. When the logs show no false positives, edit each WAF rule and untick **Enable preview only**.

**B3. Cloud Armor: rate limiting, the flood**
1. In `shop-edge-policy`, *Add a rule*. Mode **Basic**, match all IPs (`*`). Action **Throttle**. Exceed action
   **Deny (429)**. Enforce on key **IP**. Threshold `120` requests per `60` seconds. Priority `4000`.

**B4. Adaptive Protection: the smoke alarm**
1. Open `shop-edge-policy` → *Edit* → **Adaptive Protection** → tick **Enable**. Save.
2. With Cloud Armor Enterprise: *Adaptive Protection → Auto-deploy*, keep the default thresholds (load 0.8, confidence
   0.5), and add a rule with priority `500`, match `evaluateAdaptiveProtectionAutoDeploy()`, action **Deny (403)**.

**B5. Fraud Defense: the human test**
1. *Navigation menu → Security → reCAPTCHA* (shown as Fraud Defense in newer consoles) → **Create key**. Name
   `shop session token`, platform **Website**, add your domain (or allow all domains for the lab), and under
   *Web application firewall* pick **Cloud Armor** and feature **Session token**. Create.
2. Create a second key, `shop challenge page`, feature **Challenge page**.
3. In `shop-edge-policy` → *Edit* → **reCAPTCHA** → redirect site key: the challenge-page key.
4. Add the session key to the shop page:
   `<script src="https://www.google.com/recaptcha/enterprise.js?render=SESSION_KEY&waf=session"></script>`.
5. *Add a rule*, priority `2000`, mode **Advanced**, match
   `request.path.startsWith('/checkout') && !token.recaptcha_exemption.valid && !(token.recaptcha_session.valid && token.recaptcha_session.score >= 0.5)`.
   Action **Redirect**, type **Google reCAPTCHA**.
6. *Add a rule*, priority `3000`, match `request.path.startsWith('/checkout')`. Action **Rate-based ban**. Exceed
   **Deny (429)**. Enforce on key **HTTP cookie**, key name `recaptcha-ca-t`. Threshold `10` per `60` seconds, ban
   duration `300` seconds. ![](img/b5-armor-rules.png)

### Part B (Act 2)

**B6. Identity Platform: the membership card**
1. *Navigation menu → Security → Identity Platform → Enable Identity Platform* (opens from Marketplace the first time).
2. *Providers → Add a provider → Email / Password*. Enable, keep **Allow passwordless login** off. Save.
3. *Settings → Security → Multi-factor authentication*: enable **SMS**.
4. Bot protection on email-password sign-in has no console switch yet: run the REST call in deploy.md step 4 with
   `AUDIT`, read the scores, then run it with `ENFORCE`.

**B7. Web Risk: the food taster**
1. *Navigation menu → APIs & Services → Library* → search **Web Risk API** → **Enable**.
2. Run verify.md step 9: the Lookup API first, then the Update API.

**B8. (Optional) SMS defense**: in the same REST call, `phoneEnforcementState` turns on Fraud Defense's toll-fraud
check before an SMS code is sent. See <https://docs.cloud.google.com/identity-platform/docs/recaptcha-sms>.

**B9. Apigee Advanced API Security: the customs desk** (evaluation org)
1. *Navigation menu → Apigee → Get started → Evaluation*. Pick the region, accept the defaults. Wait for provisioning.
2. *Proxy development → API proxies → Create*. Reverse proxy, target `http://LB_IP/api/prices`. Deploy to `sale`.
3. *Add-ons → Advanced API Security → Enable* for the `sale` environment.
4. Call the proxy a few hundred times, page after page (verify.md step 8).
5. *Advanced API Security → Abuse detection*: the source IP shows an incident. *Security actions → Create*: condition
   on that IP, action **Flag** (adds a header your proxy can act on) or **Deny**. ![](img/b9-abuse.png)

## 8. Prove it works

Step by step in [verify.md](verify.md):
1. With a domain: a Google-managed certificate, and TLS ending at the load balancer.
2. SQL injection on the search box: **200 + a preview DENY in the logs**, then **403** once enforced.
3. The flood: one client gets **429** after 120 requests a minute.
4. Adaptive Protection is on (the dashboard; a real alert needs real traffic).
5. A checkout from a script, with no token: **302** to the challenge page. From your browser: *Order placed*.
6. The same token replayed from two machines: banned after ten, on both. The limit follows the token.
7. Identity Platform scores every sign-in in AUDIT; in ENFORCE a script without a token is rejected.
8. Apigee flags the scraper (if enabled).
9. Web Risk flags Google's test malware URL, with the Lookup API and with the private Update API.

## 9. Break it (safely)

![Act 3: the attacker's best move](img/break-it.png)

[verify.md](verify.md), section "Break it":
1. Set `break_it = true` and re-apply. The checkout limit is now keyed on **IP**, and the token rule is gone.
2. A script places nine orders a minute with **no token at all**, and is never banned: it stays under the per-IP limit.
   Thousands of home connections doing the same buy the whole stock.
3. The tell: every allowed checkout came without a `recaptcha-ca-t` cookie.
4. Rewind: `break_it = false`, re-apply. Every token-less checkout goes to the challenge page.

## 10. Clean up

```bash
gcloud infra-manager deployments delete "${DEP}/t1-03" --quiet
```

Then check for anything Terraform can't remove:
- **Identity Platform stays enabled** on the project once turned on. It doesn't bill without users. Delete any test
  users in *Identity Platform → Users*.
- **The Fraud Defense (reCAPTCHA) keys** are deleted with the deployment. Keys you made by hand in Option B aren't:
  delete them in *Security → reCAPTCHA*.
- **An Apigee evaluation org** is deleted with the deployment if `enable_apigee` was on, but deleting an org can take
  a while, and the project can't create a new one until it's gone.
- **Cloud Armor Enterprise Paygo** stays enrolled until you unenroll it in *Cloud Armor → Enterprise*. It bills
  monthly per project.
- **The Artifact Registry repository** the function build created (`gcf-artifacts` in your region). Delete it in
  *Artifact Registry*.
- **DNS records** you added for Certificate Manager (the CNAME and the A record) live in your own zone.

## 11. Learn more

- Certificate Manager with DNS authorization: <https://docs.cloud.google.com/certificate-manager/docs/deploy-google-managed-dns-auth>
- Cloud Armor:
  - WAF rules (CRS 4.22): <https://docs.cloud.google.com/armor/docs/waf-rules>
  - Rate limiting: <https://docs.cloud.google.com/armor/docs/rate-limiting-overview>
  - Bot management (Fraud Defense tokens): <https://docs.cloud.google.com/armor/docs/bot-management>
  - Adaptive Protection: <https://docs.cloud.google.com/armor/docs/adaptive-protection-overview>
  - Auto-deploy: <https://docs.cloud.google.com/armor/docs/adaptive-protection-auto-deploy>
- Google Cloud Fraud Defense: <https://cloud.google.com/blog/products/identity-security/introducing-google-cloud-fraud-defense-the-next-evolution-of-recaptcha>
- Identity Platform bot protection: <https://docs.cloud.google.com/identity-platform/docs/recaptcha-enterprise>
- Apigee Advanced API Security: <https://docs.cloud.google.com/apigee/docs/api-security/security-scores>
- Web Risk (Lookup vs Update API): <https://docs.cloud.google.com/web-risk/docs/overview>

**Next:** [T1·04 Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager](../04-every-app-a-front-door/). Three thousand staff and contractors on laptops nobody manages.
