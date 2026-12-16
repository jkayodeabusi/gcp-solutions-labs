# ADR-001 · Internal-only workloads reach Google APIs through Private Google Access, set explicitly per subnet

**Status:** accepted (as taught in T1·01)

## Context

GPU training VMs must read datasets from Cloud Storage and publish to Vertex AI. The org policy forbids external IPs. In dev, NAT on the subnet had silently provided the path.

## Decision

Every subnet that hosts internal-only workloads has Private Google Access set to true in code, never left to a default. NAT serves only the integration subnet. A verify test reads from Cloud Storage with a deadline on every new subnet.

## Alternatives considered

- External IPs on the GPUs: forbidden by policy, and opens them to the internet
- NAT on every subnet: hides the missing setting and gives the GPUs an internet path
- Private Service Connect for Google APIs: valid, more to run; a later step (T1·05 badge)

## Consequences

- New subnets need the setting in the module, or the test fails
- The default route to the internet gateway must stay: Private Google Access uses it
- Interconnect-attached sites reaching Google APIs need their own design (restricted/private VIPs)
