# Threat notes · T1·01

| Threat | Control in this solution | What's left (residual risk) |
|---|---|---|
| Shadow projects outside the tree | Resource Manager + org policy on the org node | Personal-account projects already out there: find and migrate them |
| Public IP on a hurried VM | Org policy vmExternalIpAccess enforced | Existing VMs: the policy isn't retroactive |
| Lateral hop from a compromised integration app to the GPUs | Layered firewall policies with secure tags | East-west threat inspection: T1·07 (NGFW Enterprise) |
| Training silently blocked (the incident) | Private Google Access explicit, tested with a deadline | A different subnet created by hand outside the module |
| Site outage on a single tunnel | HA VPN with two tunnels; 99.99% Interconnect topology | Both links in the same building: check physical diversity |
| Prod reaching non-prod | NCC star topology | Shared services in the centre: keep them few |
