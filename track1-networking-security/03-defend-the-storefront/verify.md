# Prove it works, then break it (T1·03)

Run these in Cloud Shell after `deploy.md`. Set the store's address first:

```bash
export STORE="http://$(gcloud compute addresses describe shop-lb-ip --global --format='value(address)')"
curl -s -o /dev/null -w "%{http_code}\n" "${STORE}/"        # 200: the store is up behind the shield
```

Cloud Armor writes its verdict into the load balancer's request logs. This query shows the last few:

```bash
gcloud logging read 'resource.type="http_load_balancer" AND jsonPayload.enforcedSecurityPolicy.name:*' \
  --limit=10 --format="table(timestamp, httpRequest.requestUrl, httpRequest.status, jsonPayload.enforcedSecurityPolicy.priority, jsonPayload.enforcedSecurityPolicy.outcome)"
```

Logs take a minute or two to arrive.

## Part A (Act 1)

### 1. Certificate Manager (only with a domain)

```bash
curl -sv "https://${DOMAIN}/" -o /dev/null 2>&1 | grep -E "subject:|issuer:|HTTP/"
```

Expected: a certificate for your domain issued by Google Trust Services, and `HTTP/2 200`. TLS ended at the load
balancer, which is why Cloud Armor can read the path and the cookie below.

### 2. Cloud Armor WAF: preview first

```bash
curl -s -o /dev/null -w "%{http_code}\n" "${STORE}/search?q=1%27%20OR%20%271%27%3D%271"
```

Expected with `waf_preview = true`: **200**. The rule matched but only logged it. Find the preview verdict:

```bash
gcloud logging read 'resource.type="http_load_balancer" AND jsonPayload.previewSecurityPolicy.outcome="DENY"' \
  --limit=5 --format="table(timestamp, httpRequest.requestUrl, jsonPayload.previewSecurityPolicy.priority)"
```

You should see priority `1000` (SQL injection). Now search for something normal, like `?q=red+scarf`, and confirm it
isn't in that list: no false positive. Set `waf_preview = false`, apply, and run the attack again. Expected: **403**.

### 3. Cloud Armor rate limiting: the flood

```bash
for i in $(seq 1 150); do curl -s -o /dev/null -w "%{http_code} " "${STORE}/"; done; echo
```

Expected: `200` for the first ~120 requests in the minute, then `429`. One client hammering the store is throttled;
everyone else is unaffected.

### 4. Adaptive Protection

Adaptive Protection needs about an hour of normal traffic to learn a baseline, and a real flood to alert, so you can't
trigger it with one shell. Check that it's on:

```bash
gcloud compute security-policies describe shop-edge-policy --format="yaml(adaptiveProtectionConfig)"
```

Then open *Security → Cloud Armor policies → shop-edge-policy → Adaptive Protection* to see the dashboard. Without
Cloud Armor Enterprise you get a basic alert; with it (`enable_armor_enterprise = true`), each alert carries an attack
signature and a suggested rule, and rule 500 auto-deploys it when the thresholds are met.

### 5. Fraud Defense: the human test at checkout

From Cloud Shell, a script has no session token:

```bash
curl -s -o /dev/null -w "%{http_code} -> %{redirect_url}\n" "${STORE}/checkout"
```

Expected: **302** to a Google challenge page. Rule 2000 caught a checkout with no token.

Now open `${STORE}/` in your browser, wait two seconds (the page gets a session token), and click **Checkout**.
Expected: *Order placed*. Your browser carried the `recaptcha-ca-t` cookie with a high score, and Cloud Armor read it
inline at the edge.

### 6. The rate limit keyed on the token

In the browser, open the developer tools → *Application* → *Cookies*, and copy the value of `recaptcha-ca-t`. Then:

```bash
export TOKEN="paste-the-cookie-value"
for i in $(seq 1 15); do curl -s -o /dev/null -w "%{http_code} " --cookie "recaptcha-ca-t=${TOKEN}" "${STORE}/checkout"; done; echo
```

Expected: `200` ten times, then `429`. Run the loop again from a different machine (your laptop): still `429`. The ban
follows the token, not the IP, so one stolen token is one client, wherever it's replayed from.

## Part B (Act 2)

### 7. Identity Platform

*Security → Identity Platform → Users → Add user* creates a shopper with email and password. With bot protection in
**AUDIT**, open *Security → reCAPTCHA* (Fraud Defense) → your Identity Platform key → *Overview* after a few sign-ins:
each one has a score, and nothing was blocked. Switch to **ENFORCE** (deploy.md step 4); a sign-in from a script with no
token is now rejected with `MISSING_RECAPTCHA_TOKEN`.

### 8. Apigee Advanced API Security (only with `enable_apigee`)

Create an API proxy in front of `${STORE}/api/prices`, deploy it to the `sale` environment, and call it a few hundred
times, page after page, like a scraper. Then *Apigee → Advanced API Security → Abuse detection*: after the detection
runs, the scraper's source IP appears with an incident. Create a **security action** that flags or blocks it. The
guide's Part B has the clicks.

### 9. Web Risk: check the link before the assistant touches it

**Lookup API** (sends the address to Google):

```bash
curl -s -H "Authorization: Bearer $(gcloud auth print-access-token)" -H "X-Goog-User-Project: ${PROJECT_ID}" \
  "https://webrisk.googleapis.com/v1/uris:search?threatTypes=MALWARE&threatTypes=SOCIAL_ENGINEERING&uri=http%3A%2F%2Ftestsafebrowsing.appspot.com%2Fs%2Fmalware.html"
```

Expected: a `threat` with `threatTypes: ["MALWARE"]`. Google's own test address is always listed.

**Update API** (the private one the episode recommends: the address never leaves you unless its hash prefix matches a
local list). Download the list once, then compute the hash of the link locally:

```bash
curl -s -H "Authorization: Bearer $(gcloud auth print-access-token)" -H "X-Goog-User-Project: ${PROJECT_ID}" \
  "https://webrisk.googleapis.com/v1/threatLists:computeDiff?threatType=MALWARE&constraints.supportedCompressions=RAW" \
  | head -c 400; echo
PREFIX=$(python3 -c "import hashlib,base64;print(base64.b64encode(hashlib.sha256(b'testsafebrowsing.appspot.com/s/malware.html').digest()[:4]).decode())")
curl -s -H "Authorization: Bearer $(gcloud auth print-access-token)" -H "X-Goog-User-Project: ${PROJECT_ID}" \
  "https://webrisk.googleapis.com/v1/hashes:search?threatTypes=MALWARE&hashPrefix=${PREFIX}"
```

Only a four-byte hash prefix went to Google, and only because it matched the local list. A real client keeps the list
updated with `computeDiff` and checks prefixes locally first.

## 10. Break it (safely): bots under every limit

The episode's Act 3: the checkout limit keyed on IP, and no token check.

1. Set `break_it = true` in `t103.tfvars` and apply. Output `checkout_limit_key` now says `IP`.
2. One script, under the limit:

   ```bash
   for i in $(seq 1 9); do curl -s -o /dev/null -w "%{http_code} " "${STORE}/checkout"; sleep 6; done; echo
   ```

   Expected: nine `200`s. *Order placed* each time, with no token at all. One home connection, nine orders a minute,
   never banned. Now picture thousands of them: a residential proxy network does exactly that, and the stock is gone in
   ninety seconds.
3. The tell, in the logs: checkout requests with no session token. Every allowed checkout had no `recaptcha-ca-t`
   cookie, which a real browser on your page always sends.
4. Rewind: set `break_it = false` and apply. Run step 2 again: every request is a **302** to the challenge page.

Attackers don't break your limits, they stay under them. So count the thing they can't fake.
