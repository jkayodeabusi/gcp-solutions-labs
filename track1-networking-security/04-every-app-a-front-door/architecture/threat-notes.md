# Threat notes · T1·04

| Threat | Control in this solution | What's left (residual risk) |
|---|---|---|
| An app deployed with public access (the incident) | IAP on the service; org policy refuses allUsers in the governed folder | Projects outside the governed folder: find them (Asset Inventory) and move them in |
| Phished password | 2SV with Only security key | Recovery flows and help-desk resets: lock them down |
| Subcontractor's mailbox broken into | Federation + attribute condition + access level | Their IdP's own security: require MFA there too |
| Unmanaged laptop with malware | Endpoint Verification + device access level | Needs the licence; without it the check is country only |
| SSH key that outlives a contract | OS Login + requireOsLogin | Break-glass accounts: review them |
| Standing admin rights | PAM: approved, time-boxed, logged | Approver fatigue: keep entitlements few and narrow |
