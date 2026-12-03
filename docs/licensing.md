# Paid, enterprise, quota and contract items

Every item here sits behind an `enable_*` variable that **defaults to `false`**. A plain apply on an ordinary
pay-as-you-go project never needs a licence or contract. Each gated block in the Terraform carries the same banner
with how-to-get steps.

| Lab | Item | Flag | Kind | How to get it | Without it |
|---|---|---|---|---|---|
| T1·01 | Compute Engine GPUs (NVIDIA T4) | `enable_gpu` | Quota + per-hour price | *IAM & Admin → Quotas & System Limits*: request "GPUs (all regions)" and the regional T4 quota. Pricing: <https://cloud.google.com/compute/gpus-pricing> | An e2-small CPU VM stands in. Private Google Access behaves the same |
| T1·01 | Partner Interconnect VLAN attachments | `enable_partner_interconnect` | Service provider contract | Choose a provider in your metro, apply, and give them the pairing keys: <https://docs.cloud.google.com/network-connectivity/docs/interconnect/how-to/partner/creating-vlan-attachments> | HA VPN carries the same BGP routes |
| T1·01 | Dedicated / Cross-Cloud / Cross-Site Interconnect | none | Physical ports, colocation | Explain only. You need a colocation facility and an LOA | Explained in the guide. Simulated with HA VPN |
| T1·01 | Hierarchical firewall policies (org mode) | `enable_org_resources` | May be billed per VM | <https://cloud.google.com/firewall/pricing> | Project-only mode uses a network firewall policy |
