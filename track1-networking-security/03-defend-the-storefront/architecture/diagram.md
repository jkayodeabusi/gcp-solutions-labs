# Architecture · T1·03

The interactive diagram (play the request, step through the build, break it, click any service) is [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/03-defend-the-storefront/architecture/solution-report.html). The text view:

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
