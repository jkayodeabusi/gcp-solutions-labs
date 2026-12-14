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
| T1·02 | Cloud Domains registration | none (console) | Yearly domain price | *Network services → Cloud Domains → Register domain*; price shown before you confirm: <https://docs.cloud.google.com/domains/docs/register-domain> | The lab zone uses `store-t102.example.com.`; query its name servers directly |
| T1·02 | Compute Engine GPUs (NVIDIA T4) | `enable_gpu` | Quota + per-hour price | *IAM & Admin → Quotas & System Limits*: "GPUs (all regions)" ≥ 2 and T4 in both regions. Pricing: <https://cloud.google.com/compute/gpus-pricing> | e2-small VMs stand in. Capacity and overflow behave the same |
| T1·02 | Media CDN | `enable_media_cdn` | Access through Google Cloud sales | Ask Google Cloud sales or your account team to enable it for the project: <https://docs.cloud.google.com/media-cdn/docs/overview> | Cloud CDN on the image bucket teaches the same caching ideas |
| T1·02 | Service Extensions plugin | `enable_service_extensions` | Build your own Wasm image (no licence) | Build from Google's plugin samples, push to Artifact Registry, set `wasm_plugin_image` | Send `x-model-tier` by hand to see the URL map's side of the hand-off |
| T1·02 | CDN Interconnect | none | Contract with an approved CDN provider | Explain only: <https://docs.cloud.google.com/network-connectivity/docs/cdn-interconnect> | Explained in the guide |
| T1·03 | Cloud Armor Enterprise (Adaptive Protection signatures, suggested rules, auto-deploy) | `enable_armor_enterprise` | Paygo $200/month per project, or Annual $3,000/month per billing account | *Security → Cloud Armor → Enterprise*: enroll the project or billing account, add the backend service: <https://docs.cloud.google.com/armor/docs/armor-enterprise-overview> | Adaptive Protection still raises a basic alert; no signature or auto-deploy |
| T1·03 | Apigee + Advanced API Security add-on | `enable_apigee` | Free 60-day evaluation org; production add-on $350 per 1M calls | Terraform creates an EVALUATION org (30-60 min). Production: pay-as-you-go Intermediate or Comprehensive environment: <https://docs.cloud.google.com/apigee/docs/api-platform/reference/pay-as-you-go-updated-overview> | Read the guide's B9 with the episode scene; the rest of the lab is unaffected |
| T1·03 | Identity Platform SMS MFA | none (usage) | Per SMS sent, only when used | Billed automatically: <https://cloud.google.com/identity-platform/pricing> | Skip the SMS factor; email-password and bot protection still work |
