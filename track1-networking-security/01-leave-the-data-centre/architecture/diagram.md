# Architecture · T1·01

The interactive diagram (play the request, step through the build, break it, click any service) is [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/01-leave-the-data-centre/architecture/solution-report.html). The text view:

```text
Organization (Resource Manager) ── folders ── projects          Organization Policy: no external IPs, no default network
                                   │
                    Shared VPC host project (one address plan) ── Cloud NGFW Essentials (layered policies, secure tags)
                                   │
  distribution centres ══Cloud Interconnect (99.99%)══╗
                                                       ╠══ Cloud Router (BGP, global dynamic routing) ══► Shared VPC routes
  depots ──Cloud VPN (HA, 2 tunnels)──────────────────╝

  GPU training VMs (no external IP) ──Private Google Access──► Cloud Storage (dataset) · Vertex AI (model)
  integration apps ──Cloud NAT (integration subnet only)──► carrier APIs on the internet
  dispatch API (Cloud Run) ──Direct VPC egress──► Shared VPC ──► warehouse system

  Network Connectivity Center (star): prod VPC · non-prod VPC at the edge, hybrid links at the centre

Act 3: Private Google Access OFF on the GPU subnet → dataset read hangs (no external IP, no NAT, no path to Google APIs)
```
