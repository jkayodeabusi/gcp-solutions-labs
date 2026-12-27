OK, LT, AD, BAD, GRD = "#2F6FA8", "#7FB3D5", "#0B1F3A", "#E0245E", "#9AA7B6"

LAB = {
    "code": "T1·04",
    "folder": "04-every-app-a-front-door",
    "title": "Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager",
    "summary": "A construction and engineering group's staff built 340 apps with AI. One invoice app went live with public access, "
               "and an attacker's AI agent approved 37 fake invoices (£214,000). Every app gets the same front door: "
               "Identity-Aware Proxy, backed by who you are, what you hold and what you're on.",
    "status": "lab built 2026-12-16 · validated offline · not yet test-deployed",
    "company": "A construction and engineering group (composite): 3,000 staff, sites in three countries, hundreds of subcontractor firms on their own laptops",
    "problem": "Staff built 340 apps with AI in six months. An invoice-approval app went live with public access outside the governed folder; an AI agent found its link in a stolen subcontractor mailbox and approved 37 fake invoices",
    "must": "Staff keep building apps; subcontractors keep their own sign-in; nobody reaches an app without proving who they are, what they hold and what they're on; admin rights exist only for the job",
    "shape": "You're the architect: six forks on the decision path",
    "episode": "T1·04 · Story: Every app a front door · Track 1 · Networking & Security",
    "scenario": "The construction group didn't ban AI-built apps; the business backed them. But every one of the 340 was its own front door. "
                "The invoice-approval app was deployed in a project outside the governed folder, with public access, so it never asked who was there. "
                "An attacker broke into one subcontractor's mailbox, and an AI agent read two years of mail, found the app's link and filled in the form 37 times. "
                "The fix is one decision path that every request to every app walks, whoever built the app.",
    "story": [
        "**The ask.** Ban the apps, or back them? The board backs them, if every app gets the same front door.",
        "**Fork 1 · A link or an identity?** Identity-Aware Proxy goes on the Cloud Run service itself: every request is checked before the app loads. Only IAP's service agent may invoke the app.",
        "**Fork 2 · Password or something you hold?** Cloud Identity enforces 2-Step Verification with *Only security key* for the finance and site-manager groups: Titan keys or passkeys. A phished password alone gets nowhere.",
        "**Fork 3 · Accounts for subcontractors?** No. Workforce Identity Federation trusts each firm's own identity provider, and an attribute condition lets in only its site crew.",
        "**Fork 4 · Any device?** Chrome Enterprise Premium with Endpoint Verification reports the laptop's state; Access Context Manager turns it (and the country) into an access level that IAP demands.",
        "**Fork 5 · The old estate.** Managed Microsoft AD runs the Windows domain; OS Login makes SSH to Linux servers an IAM decision, reached through IAP's TCP forwarding.",
        "**Fork 6 · Admin power?** Privileged Access Manager: Cloud Run Admin on request, approved, for one hour, logged.",
        "**Break it.** A copy of the app with `allUsers` and no IAP. The agent needs nothing but the link. Rewind: the org policy refuses `allUsers` in the governed folder.",
    ],
    "diagram": """
Every request to every app walks the same decision path:

  site staff ──password + Titan key──► Cloud Identity (2SV: only security key) ─┐
       └──laptop──► Chrome Enterprise Premium (Endpoint Verification)            │ signed-in user
                        └─ device attributes ─► Access Context Manager ──────────┤ access level
  subcontractor crew ──own IdP──► Workforce Identity Federation (site-crew only) ┤ federated identity
                                                                                  ▼
                                                     Identity-Aware Proxy (on the Cloud Run service)
                                                          │ verified identity          │ TCP forwarding :22
                                                          ▼                            ▼
                                                  invoice app (Cloud Run)      site-ops VM ◄── OS Login (IAM decides SSH)
                                                          ▲
  engineer ──request──► Privileged Access Manager ──Cloud Run Admin, 1 h, approved──┘
  Windows estate ──► Managed Microsoft AD (forest trust to on-prem)

Act 3: attacker's AI agent ──link from a stolen mailbox──► invoice app COPY (allUsers, no IAP)  ✗ no identity asked
       Org Policy (T1·01): domain-restricted sharing refuses allUsers in the governed folder
""",
    "services": [
        ["Identity-Aware Proxy", "The front door: checks who you are, and your context, on every request before the app loads", "Anyone with the link getting in", "A verified identity: the app", "IAP on the Cloud Run service itself (GA March 2026); only IAP-secured Web App User gets in"],
        ["Cloud Identity (2SV)", "Proves the person is who they say", "A stolen password on its own", "The signed-in user: IAP", "2SV enforced per org unit or group, methods: Only security key. Hand out keys first"],
        ["Titan Security Keys", "A phishing-resistant key you hold", "Fake sign-in pages and pushed codes", "The key's proof: Cloud Identity", "Two keys per person. Passkeys count too"],
        ["Workforce Identity Federation", "Subcontractors sign in with their own firm's identity provider", "Shared accounts and copied user lists", "A federated identity: IAP", "An attribute condition: only the site-crew group. Nothing is synced"],
        ["Chrome Enterprise Premium", "Reports the laptop's state through Endpoint Verification", "The right person on an unsafe, unmanaged laptop", "Device attributes: Access Context Manager", "Endpoint Verification on every laptop that opens company apps (licence, 60-day trial)"],
        ["Access Context Manager", "Turns device and place into access levels", "Access from the wrong country or device", "An access level: IAP's condition", "The access level is a condition on the IAP binding"],
        ["Managed Microsoft AD", "Google-run domain controllers for the Windows estate", "Self-run, unpatched domain controllers on site", "Domain identities: site PCs and file shares", "A forest trust with the on-premises domain"],
        ["OS Login", "SSH access to Linux servers decided by IAM roles", "Metadata keys that outlive the person", "The login decision: the VM", "enable-oslogin = TRUE, plus the compute.requireOsLogin org policy"],
        ["Privileged Access Manager", "Admin rights on request: approved, time-boxed, logged", "Standing admin rights an attacker inherits", "A temporary role binding: IAM", "A short maximum duration and an approver who isn't the requester"],
    ],
    "props": "Cloud Run and Compute Engine are stage props. Organization Policy Service (T1·01) is a badge: domain-restricted sharing blocks allUsers in the governed folder.",
    "rules": [
        "IAP goes on the service, not on a list of apps someone remembers: a new app without it is the incident.",
        "Grant IAP-secured Web App User to groups, and put the access level on that binding as a condition, not in a separate gate.",
        "Hand out two security keys before enforcing *Only security key*, and never enforce on your own admin org unit first.",
        "Federate subcontractors; don't create accounts for them. The attribute condition is what keeps the rest of their directory out.",
        "OS Login without the requireOsLogin policy is a switch anyone with metadata rights can turn off.",
        "No standing admin on production apps: PAM with an approver, an hour at most.",
    ],
    "ai": [
        "**AI workload:** 340 apps built by staff with AI. The solution doesn't ban them; it gives each one the same front door, automatically.",
        "**AI attack:** an AI agent read a stolen mailbox, found the app's link and filled in the form 37 times. It had no identity to show, so the front door alone stops it.",
    ],
    "breakit_md": "Set `break_it = true`: a copy of the invoice app with `allUsers` as invoker and IAP off. `curl` it with no sign-in and the page comes back, which is all the agent needed. Rewind with `break_it = false`; in a real organization the T1·01 org policy (domain-restricted sharing) refuses `allUsers` in the governed folder. Mini break-it: `break_it_ssh = true` turns OS Login off and adds a project-wide SSH key that works on every VM, whoever holds it.",
    "contents": [
        "`terraform/`: Infrastructure Manager deployment, `act = 1` then `act = 2`; `break_it` and `break_it_ssh` replay the episode's mistakes",
        "Gated (default off): `enable_org_resources` (access levels, workforce pool, requireOsLogin), `enable_device_posture` (Chrome Enterprise Premium), `enable_managed_ad`",
        "`README.md`: the student guide with a console click-through; `deploy.md`; `verify.md`",
    ],
    "todo": [
        "Test-deploy into a lab project and record results in the tests table",
        "Confirm the `gcloud pam grants create` flags against the current release",
        "Confirm the Managed Microsoft AD wording on zones (domain controllers in at least two zones per region)",
    ],
    "sources": [
        "https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run",
        "https://docs.cloud.google.com/iap/docs/enabling-cloud-run",
        "https://knowledge.workspace.google.com/admin/security/deploy-2-step-verification",
        "https://docs.cloud.google.com/iam/docs/workforce-identity-federation",
        "https://docs.cloud.google.com/chrome-enterprise-premium/docs/access-protection",
        "https://docs.cloud.google.com/endpoint-verification/docs/device-information",
        "https://docs.cloud.google.com/managed-microsoft-ad/docs/overview",
        "https://docs.cloud.google.com/compute/docs/oslogin",
        "https://docs.cloud.google.com/iam/docs/pam-overview",
        "https://docs.cloud.google.com/resource-manager/docs/organization-policy/restricting-domains",
    ],
    "adr": {
        "slug": "iap-on-every-app",
        "title": "One front door (IAP) on every app, instead of a VPN or per-app sign-in",
        "context": "340 AI-built apps, many by people who aren't developers, used by staff and subcontractors on their own laptops. A VPN puts the network in trust; per-app sign-in depends on each builder getting it right.",
        "decision": "Every app runs behind Identity-Aware Proxy, turned on on the service itself. IAP demands an identity (Cloud Identity with security keys, or a federated subcontractor), an access level (country, and device with Chrome Enterprise Premium) and the IAP-secured Web App User role. Apps never see unauthenticated traffic.",
        "alternatives": ["A VPN for everyone: one stolen credential reaches every app on the network", "Sign-in built into each app: 340 chances to get it wrong", "Ban AI-built apps: the business wouldn't, and shadow apps would appear anyway"],
        "consequences": ["A new app is safe only if IAP is on: back it with org policy and a deploy template", "Device posture needs a Chrome Enterprise Premium licence", "Subcontractor access depends on their identity provider staying healthy"],
    },
    "threats": [
        ["An app deployed with public access (the incident)", "IAP on the service; org policy refuses allUsers in the governed folder", "Projects outside the governed folder: find them (Asset Inventory) and move them in"],
        ["Phished password", "2SV with Only security key", "Recovery flows and help-desk resets: lock them down"],
        ["Subcontractor's mailbox broken into", "Federation + attribute condition + access level", "Their IdP's own security: require MFA there too"],
        ["Unmanaged laptop with malware", "Endpoint Verification + device access level", "Needs the licence; without it the check is country only"],
        ["SSH key that outlives a contract", "OS Login + requireOsLogin", "Break-glass accounts: review them"],
        ["Standing admin rights", "PAM: approved, time-boxed, logged", "Approver fatigue: keep entitlements few and narrow"],
    ],
    # ---- interactive diagram ----
    "width": 1200, "height": 640,
    "playLabel": "Play the decision path",
    "howto": "<p>Pick a <b>path</b> to follow one kind of request, an <b>act</b> to see what gets built when, press <b>play</b> to walk the six forks, or <b>break it</b> to replay the incident. Click any service for its job here.</p>",
    "zones": [
        {"label": "Who", "x": 20, "y": 56, "w": 190, "h": 560},
        {"label": "Prove who and what", "x": 235, "y": 56, "w": 200, "h": 560},
        {"label": "The front door", "x": 470, "y": 56, "w": 240, "h": 560, "kind": "dashed"},
        {"label": "Apps and servers", "x": 740, "y": 56, "w": 440, "h": 560},
    ],
    "paths": [
        {"id": "req", "label": "Staff request", "color": OK, "desc": "A site manager opens the invoice app: password plus Titan key, a checked laptop, an allowed country. IAP lets the request through with a verified identity."},
        {"id": "subs", "label": "Subcontractor", "color": LT, "desc": "A subcontractor's site crew signs in with their own firm's identity provider. Workforce Identity Federation trusts it; only the site-crew group gets through."},
        {"id": "admin", "label": "Admin and servers", "color": AD, "desc": "Admin rights come from Privileged Access Manager for one job; SSH to Linux servers goes through IAP's TCP forwarding and OS Login decides who logs in."},
        {"id": "attack", "label": "Attack (Act 3)", "color": BAD, "dash": True, "desc": "The attacker's AI agent has a link from a stolen mailbox and no identity. IAP stops it at the front door; only the copy without IAP lets it in."},
        {"id": "guard", "label": "Guardrail", "color": GRD, "dash": True, "hidden": True, "desc": ""},
    ],
    "nodes": [
        {"id": "staff", "label": "Site staff", "sub": "3,000 people", "x": 115, "y": 140, "kind": "actor", "act": 1, "paths": ["req", "admin"], "role": "Staff who build and use the apps"},
        {"id": "subs", "label": "Subcontractor crew", "sub": "own firm, own laptop", "x": 115, "y": 300, "kind": "actor", "act": 2, "paths": ["subs"], "role": "Hundreds of firms on their own identity providers"},
        {"id": "agent", "label": "Attacker's AI agent", "sub": "a stolen mailbox", "x": 115, "y": 480, "kind": "attack", "act": 3, "paths": ["attack"], "role": "Reads two years of mail, finds the link, fills in the form"},
        {"id": "cid", "label": "Cloud Identity", "sub": "2-Step Verification", "x": 335, "y": 110, "svc": "Cloud Identity (2SV)", "act": 1, "paths": ["req", "admin"], "doc": "https://knowledge.workspace.google.com/admin/security/deploy-2-step-verification"},
        {"id": "titan", "label": "Titan Security Keys", "sub": "the key you hold", "x": 335, "y": 195, "svc": "Titan Security Keys", "act": 1, "paths": ["req"]},
        {"id": "wif", "label": "Workforce Identity\nFederation", "x": 335, "y": 300, "svc": "Workforce Identity Federation", "act": 2, "paths": ["subs"], "doc": "https://docs.cloud.google.com/iam/docs/workforce-identity-federation"},
        {"id": "cep", "label": "Chrome Enterprise\nPremium", "x": 335, "y": 405, "svc": "Chrome Enterprise Premium", "act": 1, "paths": ["req"], "tag": "PAID", "doc": "https://docs.cloud.google.com/chrome-enterprise-premium/docs/access-protection"},
        {"id": "acm", "label": "Access Context\nManager", "x": 335, "y": 500, "svc": "Access Context Manager", "act": 1, "paths": ["req", "subs"]},
        {"id": "iap", "label": "Identity-Aware\nProxy", "sub": "on the service", "x": 590, "y": 300, "h": 78, "w": 190, "svc": "Identity-Aware Proxy", "act": 1, "paths": ["req", "subs", "admin", "attack"], "doc": "https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run"},
        {"id": "orgpol", "label": "Org Policy", "sub": "no allUsers in the folder", "x": 590, "y": 470, "kind": "ref", "tag": "T1·01", "act": 1, "paths": ["guard"], "role": "Badge (home T1·01): domain-restricted sharing refuses allUsers in the governed folder"},
        {"id": "invoice", "label": "Invoice app", "sub": "Cloud Run", "x": 840, "y": 220, "kind": "prop", "act": 1, "paths": ["req", "subs", "admin"], "role": "Stage prop: Google's sample container stands in for the AI-built app"},
        {"id": "vm", "label": "Site-ops servers", "sub": "no external IP", "x": 840, "y": 380, "kind": "prop", "act": 1, "paths": ["admin"], "role": "Stage prop: one e2-micro VM"},
        {"id": "shadow", "label": "Invoice app copy", "sub": "allUsers · no IAP", "x": 840, "y": 555, "kind": "attack", "act": 3, "paths": ["attack"], "role": "Act 3 only (break_it = true): deployed the way the AI-built one was"},
        {"id": "pam", "label": "Privileged Access\nManager", "x": 1070, "y": 140, "svc": "Privileged Access Manager", "act": 2, "paths": ["admin"], "doc": "https://docs.cloud.google.com/iam/docs/pam-overview"},
        {"id": "oslogin", "label": "OS Login", "sub": "IAM decides SSH", "x": 1070, "y": 380, "svc": "OS Login", "act": 1, "paths": ["admin"], "doc": "https://docs.cloud.google.com/compute/docs/oslogin"},
        {"id": "mad", "label": "Managed\nMicrosoft AD", "sub": "Windows estate", "x": 1070, "y": 530, "svc": "Managed Microsoft AD", "act": 2, "paths": ["admin"], "tag": "PAID", "doc": "https://docs.cloud.google.com/managed-microsoft-ad/docs/overview"},
    ],
    "edges": [
        {"from": "staff", "to": "cid", "path": "req", "label": "sign in", "act": 1, "ly": -4},
        {"from": "titan", "to": "cid", "path": "req", "act": 1},
        {"from": "cid", "to": "iap", "path": "req", "label": "signed-in user", "via": [[455, 110], [455, 285]], "act": 1, "ly": 40, "lx": 0},
        {"from": "staff", "to": "cep", "path": "req", "label": "laptop", "via": [[205, 170], [205, 405]], "act": 1},
        {"from": "cep", "to": "acm", "path": "req", "label": "device state", "act": 1, "lx": 46},
        {"from": "acm", "to": "iap", "path": "req", "label": "access level", "via": [[520, 500], [520, 325]], "act": 1},
        {"from": "subs", "to": "wif", "path": "subs", "label": "own IdP", "act": 2, "ly": -2},
        {"from": "wif", "to": "iap", "path": "subs", "label": "federated id", "act": 2},
        {"from": "iap", "to": "invoice", "path": "req", "label": "verified identity", "act": 1},
        {"from": "iap", "to": "vm", "path": "admin", "label": "TCP :22", "act": 1},
        {"from": "oslogin", "to": "vm", "path": "admin", "label": "who may log in", "act": 1},
        {"from": "staff", "to": "pam", "path": "admin", "label": "request: fix the app", "via": [[115, 36], [1070, 36]], "act": 2},
        {"from": "pam", "to": "invoice", "path": "admin", "label": "Cloud Run Admin · 1 h", "act": 2},
        {"from": "agent", "to": "iap", "path": "attack", "label": "no identity: stopped", "via": [[230, 480], [230, 598], [500, 598], [500, 335]], "act": 3},
        {"from": "agent", "to": "shadow", "path": "attack", "label": "link from the mailbox", "via": [[115, 625], [840, 625]], "act": 3},
        {"from": "orgpol", "to": "shadow", "path": "guard", "label": "refuses allUsers", "act": 3},
    ],
    "acts": [
        {"n": 1, "title": "The front door", "build": "IAP on the invoice app; Cloud Identity 2SV with security keys; Chrome Enterprise Premium and Access Context Manager; OS Login on the site-ops servers", "lab": "<code>act = 1</code>: Cloud Run + IAP, the IAP service agent as the only invoker, access levels (org), OS Login VM. 2SV is an Admin console step"},
        {"n": 2, "title": "Everyone else", "build": "Workforce Identity Federation for subcontractors; Managed Microsoft AD; Privileged Access Manager", "lab": "<code>act = 2</code>: workforce pool (org), PAM entitlement, gated Managed AD"},
        {"n": 3, "title": "Break it", "build": "An app copy with public access and no IAP; the agent walks in", "lab": "<code>break_it = true</code>, then back to false; mini: <code>break_it_ssh = true</code>"},
    ],
    "steps": [
        {"nodes": ["staff", "cid", "titan"], "focus": "cid", "text": "<b>Fork 2.</b> A site manager signs in: a password <i>and</i> a Titan key. A phished password alone goes nowhere."},
        {"nodes": ["staff", "cep", "acm"], "focus": "acm", "text": "<b>Fork 4.</b> Endpoint Verification reports the laptop: encrypted, screen lock, company-approved. Access Context Manager turns that, and the country, into an access level."},
        {"nodes": ["staff", "cid", "acm", "iap"], "focus": "iap", "text": "<b>Fork 1.</b> Identity-Aware Proxy asks: <i>who is this, and are they allowed in?</i> Identity, access level and the IAP-secured Web App User role, on every request."},
        {"nodes": ["iap", "invoice"], "focus": "invoice", "text": "Only now does the app load, with a verified identity. The app never saw the anonymous request."},
        {"nodes": ["subs", "wif", "iap", "invoice", "acm"], "focus": "wif", "paths": ["subs", "req"], "text": "<b>Fork 3.</b> A subcontractor's crew signs in with their own firm's identity provider. Only the site-crew group passes the attribute condition."},
        {"nodes": ["staff", "iap", "vm", "oslogin", "mad"], "focus": "oslogin", "paths": ["admin"], "text": "<b>Fork 5.</b> SSH to the site-ops servers goes through IAP's TCP forwarding, and OS Login decides who logs in. Managed Microsoft AD runs the Windows estate."},
        {"nodes": ["staff", "pam", "invoice"], "focus": "pam", "paths": ["admin"], "text": "<b>Fork 6.</b> Nobody holds Cloud Run Admin. An engineer asks Privileged Access Manager, a lead approves, and it expires in an hour, logged."},
    ],
    "breakit": {
        "label": "Break it: the app that skipped the front door",
        "steps": [
            {"nodes": ["agent", "iap"], "focus": "iap", "text": "The agent tries the governed invoice app. IAP asks who it is. It has no identity: stopped before the app loads."},
            {"nodes": ["agent", "shadow"], "focus": "shadow", "text": "<code>break_it = true</code>: a copy of the app, deployed with <code>allUsers</code> and no IAP, outside the governed folder. The link is all it takes."},
            {"nodes": ["agent", "shadow"], "focus": "shadow", "text": "The agent fills in the form 37 times. Every invoice is approved: £214,000. Nobody was asked who they were."},
            {"nodes": ["orgpol", "shadow"], "off": ["shadow"], "focus": "orgpol", "text": "Rewind: <code>break_it = false</code> deletes the copy. In the governed folder, the T1·01 org policy refuses <code>allUsers</code>, so the mistake can't be made there."},
            {"nodes": ["staff", "cid", "acm", "iap", "invoice"], "focus": "iap", "text": "Every app, one front door. The safe way is the easy way."},
        ],
    },
    "tests": [
        ["Open the app as an allowed user", "Google sign-in, then the page"],
        ["Open it as anyone else, or curl with no session", "Denied before the app loads (302 / 401)"],
        ["Allowed user from a country outside the access level (org)", "Denied by the access level"],
        ["2SV test user signs in without a key", "Refused"],
        ["SSH as an ssh_users member", "In, through IAP, as the OS Login user"],
        ["PAM request, approved", "Cloud Run Admin for the grant's length, then gone"],
        ["break_it = true: curl the copy", "200: anyone with the link gets in"],
        ["break_it_ssh = true: SSH with the contractor key", "In; after restore: Permission denied (publickey)"],
    ],
}
