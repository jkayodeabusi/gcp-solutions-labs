# Prove it works, then break it (T1·04)

Read the outputs first (deploy.md, step 3). You need `invoice_app_url` and, for the break-it, `shadow_app_url`.

```bash
export APP="https://...run.app"     # invoice_app_url
```

Use two browser profiles: **A** is an account in `app_users`, **B** is any other Google account.

## Part A (Act 1)

### 1. Identity-Aware Proxy: the front door

1. Profile **B**, open `$APP`. You get Google sign-in, then *"You don't have access"*. The app never loaded.
2. Profile **A**, open `$APP`. Sign in and the sample page loads. IAP checked you before the app saw anything.
3. From Cloud Shell, with no browser session at all:

   ```bash
   curl -s -o /dev/null -w "%{http_code}\n" "$APP"     # 302 (to sign-in) or 401: never 200
   ```

4. Only IAP's service agent can invoke the service. Check:

   ```bash
   gcloud run services get-iam-policy site-invoices --region europe-west2 --format="table(bindings.role,bindings.members)"
   ```

### 2. Access Context Manager (only with `enable_org_resources`)

- Profile **A**, from a country not in `allowed_regions` (a VPN exit elsewhere works): access denied, even though
  you're on the list. The binding carries the access level as a condition.
- With `enable_device_posture` (Chrome Enterprise Premium trial): open the app from a laptop without Endpoint
  Verification. Denied. Install the extension, sign in to Chrome, wait for the device to report, then try again.

### 3. Cloud Identity 2SV and Titan Security Keys (Admin console)

There's nothing to deploy. Section 7 of the guide sets 2SV to "Only security key" for a test org unit. Sign in as a
test user in that unit with only a password and an authenticator code: refused. With a security key (or a passkey):
in.

### 4. OS Login: SSH decided by IAM

```bash
gcloud compute ssh site-siteops --zone europe-west2-a --tunnel-through-iap
```

You log in as your OS Login user (`you_example_com`), with no key in any metadata. Remove yourself from `ssh_users`,
re-apply, and the same command fails.

## Part B (Act 2)

### 5. Privileged Access Manager: the crane key for one lift

As a requester:

```bash
gcloud pam grants create --entitlement=site-fix-invoice-app --requested-duration=1800s \
  --justification="Fix the approval limit on the invoice app" --location=global --project="${PROJECT_ID}"
```

As the approver (another account): *IAM & Admin → Privileged Access Manager → Approvals → Approve*. Then check that
the requester holds Cloud Run Admin, and that it's gone again when the grant ends. Every step is in *Logging → Logs
Explorer* under `protoPayload.serviceName="privilegedaccessmanager.googleapis.com"`.

### 6. Workforce Identity Federation (org resources, with a subcontractor provider)

Sign in through the workforce pool's console sign-in URL (guide section 7, B2) with a user from the test identity
provider who is in the `site-crew` group: in. A user outside the group: refused by the attribute condition.

### 7. Managed Microsoft AD (only with `enable_managed_ad`)

```bash
gcloud active-directory domains describe ad.site-lab.internal --format="value(state,fqdn)"   # READY
```

## 8. Break it (safely): the app that skipped the front door

1. Set `break_it = true` and apply. Read `shadow_app_url`.
2. From Cloud Shell, no sign-in at all:

   ```bash
   curl -s "$SHADOW" | head -5     # the page: anyone with the link is in
   ```

   This is the episode's invoice app: an AI agent that finds the link in a stolen mailbox needs nothing else.
3. Look at what's different, side by side:

   ```bash
   gcloud run services get-iam-policy site-invoices-shadow --region europe-west2   # allUsers: roles/run.invoker
   gcloud run services describe site-invoices --region europe-west2 --format=yaml | grep -i iap          # IAP on
   gcloud run services describe site-invoices-shadow --region europe-west2 --format=yaml | grep -i iap   # nothing
   ```

4. Set `break_it = false` and apply. The shadow app is deleted. In a real organization, the T1·01 organization
   policy (domain-restricted sharing) refuses `allUsers` in the governed folder, so this mistake can't be made there.

## 9. Mini break-it: the key that outlived the contract

1. Make a throwaway key: `ssh-keygen -t ed25519 -f contractor-test -N ""`. Put the **.pub** line in
   `contractor_ssh_public_key`, set `break_it_ssh = true`, and apply.
2. Log in as the "contractor". The VM accepts the key with no OS Login role behind it (the tunnel uses your own IAP permission):

   ```bash
   gcloud compute start-iap-tunnel site-siteops 22 --local-host-port=localhost:2222 --zone europe-west2-a &
   ssh -i contractor-test -p 2222 contractor@localhost      # in: the key works on every VM in the project
   ```

3. Set `break_it_ssh = false` and apply. OS Login is back on, so the same command gets
   `Permission denied (publickey)`. Delete `contractor-test*`.
