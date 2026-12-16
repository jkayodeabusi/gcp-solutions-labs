# Threat notes · T1·05

| Threat | Control in this solution | What's left (residual risk) |
|---|---|---|
| Compromised service calls unlock (the incident) | Authorization policy: only remote-commands, only POST /unlock | remote-commands itself compromised: rate limits and command signing to the car |
| Plain-text or spoofed calls inside the cluster | STRICT mTLS | The Gateway port is PERMISSIVE: fenced to Google's load balancer ranges |
| The AI assistant tricked into acting | Network policy: the assistant can't reach unlock; it may only ask | Prompt injection itself: T1·10 (Model Armor) |
| Slow tool cascades into an outage | Timeouts, capped retries, outlier detection | Upstream rate limits: set per tool |
| Service account key stolen from a container | Workload Identity Federation for GKE: no keys exist | Over-broad roles: grant per resource |
| Partner network used as a way in | PSC with an accept list: one service, one endpoint | The published service's own API: authenticate partners |
