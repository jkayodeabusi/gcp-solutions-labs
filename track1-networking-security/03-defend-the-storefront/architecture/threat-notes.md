# Threat notes · T1·03

| Threat | Control in this solution | What's left (residual risk) |
|---|---|---|
| Layer-7 flood | Rate limiting (throttle, ban) + Adaptive Protection | Floods that look exactly like shoppers: Enterprise suggested rules |
| SQL injection and similar probes | Cloud Armor WAF (OWASP CRS), preview then enforce | False positives: tune sensitivity from logs |
| Bots buying the stock (the break-it) | Fraud Defense score inline + limit keyed on the token | Human farms solving challenges |
| Credential stuffing | Identity Platform bot protection + MFA | Phished customers: MFA before a saved card changes |
| Price scraping | Apigee Advanced API Security | Without Apigee: per-key rate limits only |
| Poisoned link via the assistant | Web Risk check before following or repeating | Prompt injection itself: T1·10 (Model Armor) |
