# Threat notes · T1·02

| Threat | Control in this solution | What's left (residual risk) |
|---|---|---|
| Private answer served to another shopper (the incident) | No CDN on the assistant; responses private, no-store | A future backend added with the wrong mode: review URL map changes |
| Domain expires on a personal card | Cloud Domains in the project's billing and IAM | Registrar lock and contacts: check yearly |
| DNS spoofing | DNSSEC on the zone | Resolvers that don't validate |
| GPU region overloaded | Honest capacity + global load balancing | Global GPU shortage: overflow limits |
| Junk and unsigned requests reach GPUs | Service Extensions token check at the edge | Abuse with valid tokens: T1·03 (Cloud Armor, Fraud Defense) |
| Video bucket made public | Media CDN origin authentication | Signed URLs for paid content |
