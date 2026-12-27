# T1·05 Secure Service-to-Service Traffic on GKE Using Cloud Service Mesh, mTLS and Authorization Policies

**The story:** Who can unlock 2 million cars? Service-to-service security on GKE.

Track 1 · Networking & Security · Episode 5 of 10 · SecureTechWithJKA

## 1. Watch first

▶ **Video:** [VIDEO LINK]

At 23:47 a car unlocks itself with nobody near it, then another. A carmaker's connected-car platform runs 2 million
cars on GKE with about 60 services, and has just launched an in-car AI assistant. A crafted message from one car broke
the telemetry service. Telemetry had a valid mesh identity, and nothing said who may call unlock. The episode follows
one request through the platform, hop by hop, and asks at every hop: *who else is allowed?* (The platform is a
composite. Every control in it is real.)

## 2. The solution at a glance

![The whole journey from the episode: one request, every service](img/solution-board.png)

**Architecture:** [interactive solution report](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/05-who-can-unlock/architecture/solution-report.html) (play the request, step through the acts, break it, click any service) · [text diagram](architecture/diagram.md) · [written report](architecture/solution-report.md) · [design decision](architecture/adr-001-authorize-by-identity-in-the-mesh.md) · [threat notes](architecture/threat-notes.md)

- **Act 1** follows a driver's unlock from the phone to the car. Gateway API on GKE is the only way in (the
  dispatcher). Cloud Service Mesh makes every service show ID at every door (mTLS) and says who may call what
  (authorization policy). CA Service can be the passport office behind those IDs. Mesh timeouts, retries and outlier
  detection stop one slow AI tool from taking the platform down (the fuse box).
- **Act 2** covers the walls and the ways out. Dataplane V2 network policies are the fire doors between groups of
  pods. Workload Identity Federation for GKE lets a service use Google Cloud with no key (no key to steal). Private
  Service Connect gives partners one window onto one service, and Service Directory is the board that lists it.
- **Act 3** keeps mTLS on and removes the authorization policy on unlock. Telemetry, with a perfect certificate,
  unlocks car after car.

The lab builds the same platform at small scale. Terraform (through Infrastructure Manager) builds the Google Cloud
side. Seven short YAML files in `k8s/` build the Kubernetes side, one per hop, so you can apply and test each idea on
its own. Google's sample `hello-app` stands in for every service.

## 3. What each service does in this solution

| # | Service | Job in this solution | What it stops | Hands to the next service | The one setting |
|---|---|---|---|---|---|
| 1 | Gateway API on GKE | The one way in: the platform team's Gateway, app teams' routes | Internal services reachable from the internet | A request on a known route: remote-commands | Routes owned by app teams, with weights for gradual rollouts |
| 2 | Cloud Service Mesh (mTLS) | A sidecar on every service: encrypts and identifies every call | Plain-text calls and unknown callers | The caller's identity (from its certificate): the authorization policy | `STRICT` mode. In permissive mode, plain-text calls still get through |
| 3 | Cloud Service Mesh (authorization) | Says which identity may call which service, with which method | A compromised service using its valid identity to call anything | Allow or deny: the called service | An `ALLOW` policy on every sensitive service: unlock accepts only remote-commands, only `POST /unlock` |
| 4 | Certificate Authority Service | Your own CA pool for workload certificates | Depending on a CA you can't set policy on | Certificates: the mesh | Choose the CA before the mesh is provisioned: changing it later isn't supported |
| 5 | Mesh timeouts, retries, outlier detection | Caps how long and how often one service waits on another | One slow AI tool spreading into a retry storm | A fast failure: the caller | A timeout and capped retries on every call to a tool |
| 6 | GKE Dataplane V2 | eBPF network policies in the kernel, with logging | Pods talking to groups they have no business with | The packets that are allowed: the mesh | Default deny, then allow by label. Log the denies |
| 7 | Workload Identity Federation for GKE | Each Kubernetes service account is an IAM principal | Key files in containers, and keys that leak | A short-lived token: Pub/Sub | Grant the role to one Kubernetes service account, on one resource |
| 8 | Private Service Connect | Publishes one service to partners through an endpoint in their network | Partners (or their attackers) seeing the rest of the platform | One endpoint IP: the partner | Manual acceptance with an accept list |
| 9 | Service Directory | Registers the endpoint under a name | Hard-coded IPs that drift | A name the partner looks up | Register the PSC endpoint in a namespace you choose |

Stage props (used, not taught): GKE Autopilot, Pub/Sub, Compute Engine. Badge from another episode: Cloud Load
Balancing (T1·02) sits under the Gateway.

## 4. Licences and costs

> **PAID · Cloud Service Mesh** (`enable_service_mesh`, default off)
> - **What:** the managed service mesh: sidecars, mTLS, authorization policies, traffic policy.
> - **Why the solution needs it:** tests 3, 5, 8 and 9 (the heart of the episode) need it.
> - **How to get it:** no sign-up. Set `enable_service_mesh = true` **before the first apply**, so the cluster joins a
>   fleet that already has the mesh turned on.
> - **Cost:** per client (each pod with a sidecar) per hour, or included with a GKE Enterprise subscription:
>   <https://cloud.google.com/service-mesh/pricing>. This lab runs five pods.
> - **Without it:** the Gateway, network policies, Workload Identity and PSC still work. Read the mesh steps with the
>   episode scenes.

> **PAID · Certificate Authority Service** (`enable_cas`, default off)
> - **What:** a CA pool and root CA you own and set policy on.
> - **Why the solution needs it:** the passport office, when you need your own CA policy or an SLA.
> - **How to get it:** no sign-up. Set `enable_cas = true`. The lab's mesh keeps its managed CA (you choose the CA when
>   the mesh is provisioned, and can't change it after), and test 4 issues a workload certificate from your pool by
>   hand.
> - **Cost:** per CA per month and per certificate (DevOps tier is cheapest):
>   <https://cloud.google.com/certificate-authority-service/pricing>. Delete it the same day.
> - **Without it:** the mesh's managed CA issues every certificate. Read test 4.

Everything else is pay-as-you-go: the Autopilot cluster (billed for the pods' requests, about 1 vCPU in total), the
Gateway's load balancer, Pub/Sub, and two e2-micro VMs in Part B. **Delete it all when you're done.**

## 5. Prerequisites

- A project used only for this lab, with billing, and a **budget alert** ([prerequisites](../../docs/prerequisites.md)).
- Owner on that project (or the narrow roles in `deploy.md`).
- Cloud Shell (it has `gcloud`, `kubectl` and `openssl`).

## 6. Option A: deploy as code

Follow [deploy.md](deploy.md): the Infrastructure Manager apply for the Google Cloud side, then `kubectl apply` for
`k8s/00` to `k8s/60`, then `act = 2` for the partner path.

The outputs:
- `cluster`: the `get-credentials` command.
- `service_mesh`: on or off, and how to check it.
- `telemetry_topic`, `telemetry_principal`: the topic, and the one Kubernetes service account allowed to publish.
- `ca_pool`: only with `enable_cas`.
- `service_attachment`, `partner_endpoint`, `service_directory_namespace`, `partner_ssh`: Part B.

## 7. Option B: console click-through

Console paths move. If one has moved, search the console for the service name. Screenshots go in `img/`.

### Part A (Act 1)

**A1 · The fleet's mesh, then the cluster**
1. *Kubernetes Engine → Service Mesh* (or *Fleet → Feature manager → Service Mesh*): turn it on, with automatic
   management.
2. *Kubernetes Engine → Clusters → Create → Autopilot*: name `fleet-platform`, region `europe-west1`. Under *Fleet
   registration*, register it to this project's fleet. Create (about 10 minutes).
3. Open the cluster's *Details*: **Dataplane V2: Enabled** and **Workload Identity: Enabled** are already there.
   Autopilot turns both on.

**A2 · The services:** in Cloud Shell, `kubectl apply` `k8s/00-namespace.yaml` and `k8s/10-workloads.yaml`. Then
*Kubernetes Engine → Workloads*: five deployments in `fleet`, each with a sidecar if the mesh is on.

**A3 · Gateway API** ([docs](https://docs.cloud.google.com/kubernetes-engine/docs/how-to/deploying-gateways))
1. Apply `k8s/20-gateway.yaml`.
2. *Kubernetes Engine → Gateways, Services & Ingress → Gateways*: `platform` gets an address in about 5 minutes.
3. *Network services → Load balancing*: GKE built a global external Application Load Balancer for it. You didn't
   click any of it.

**A4 · Cloud Service Mesh: mTLS STRICT and the authorization policy**
1. Apply `k8s/40-mtls-strict.yaml`, then `k8s/50-authz-unlock.yaml`.
2. *Kubernetes Engine → Service Mesh → Security*: the `fleet` services, with mTLS status on every edge.
3. *Service Mesh → unlock → Security*: the authorization policy lists remote-commands as the only allowed caller.

**A5 · CA Service** (paid: delete the same day)
1. *Security → Certificate Authority Service → CA pools → Create pool*: `fleet-mesh-pool`, region `europe-west1`,
   tier **DevOps**.
2. *Certificate authorities → Create CA*: root CA, self-signed, in that pool.
3. Read, don't do: *Service Mesh* is told to use this pool when it's provisioned. Then run verify.md test 4.

**A6 · Timeouts and outlier detection:** apply `k8s/60-resilience.yaml`. In *Service Mesh → maps → Traffic*, the
request latency for maps caps at about 2 seconds.

### Part B (Act 2)

**B1 · Dataplane V2 network policies** ([docs](https://docs.cloud.google.com/kubernetes-engine/docs/how-to/network-policy-logging))
1. Apply `k8s/30-network-policy.yaml`: default deny, then three allows, plus deny logging.
2. Run verify.md test 2, then *Logging → Logs Explorer* with `logName="projects/PROJECT_ID/logs/policy-action"`:
   the assistant's attempt on unlock is there, as a deny.

**B2 · Workload Identity Federation for GKE**
1. *Pub/Sub → Topics → Create*: `fleet-vehicle-telemetry`.
2. Topic *Permissions → Add principal*:
   `principal://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/PROJECT_ID.svc.id.goog/subject/ns/fleet/sa/telemetry`,
   role **Pub/Sub Publisher**. That's a Kubernetes service account, named directly. No Google service account, no
   key.
3. Run verify.md test 6.

**B3 · Private Service Connect and Service Directory** ([docs](https://docs.cloud.google.com/vpc/docs/configure-private-service-connect-services))
1. Producer: an internal passthrough Network Load Balancer in front of the vehicle-status VM, and a subnet with
   purpose *Private Service Connect*.
2. *Network services → Private Service Connect → Published services → Publish service*: target the load balancer,
   **Accept connections for selected projects**, and add your project to the accept list.
3. Consumer: *Connected endpoints → Connect endpoint*: target *Published service*, the attachment's URI, network
   `fleet-partner`, IP `192.168.10.50`. Under *Service Directory*, namespace `fleet-partners`.
4. *Network services → Service Directory*: `fleet-partners` lists the endpoint.
5. Run verify.md test 7.

## 8. Prove it works

Follow [verify.md](verify.md) sections 1-7. In short:

| Test | Expected |
|---|---|
| `GET /commands` through the Gateway / `GET /unlock` through the Gateway | 200 / 404 (no route in) |
| assistant → unlock | Refused by network policy, and logged |
| remote-commands `POST /unlock` | 200 |
| telemetry `POST /unlock` | 403: valid certificate, wrong identity |
| assistant → slow maps | 504 after about 2 seconds |
| telemetry publishes to Pub/Sub / assistant publishes | Accepted / PERMISSION_DENIED, with no key anywhere |
| Partner VM → endpoint / → anything else | Vehicle status / no route |

## 9. Break it (safely)

- **Act 3, encrypted isn't allowed** ([verify.md](verify.md) section 8): delete `k8s/50-authz-unlock.yaml`.
  Telemetry, still on STRICT mTLS with a valid certificate, gets `200` from unlock. Put it back: `403`, and the car
  stays locked.
- **Mini break-it, the retry storm** (section 9): apply `k8s/breakit/maps-no-timeout.yaml`. Every call to maps now
  waits the full 5 seconds. Re-apply `k8s/60-resilience.yaml`.

## 10. Clean up

```bash
kubectl delete -f k8s/20-gateway.yaml --ignore-not-found      # first, so GKE removes the load balancer
gcloud infra-manager deployments delete "${DEP}/t1-05" --quiet
```

Then check by hand:
- `gcloud compute forwarding-rules list` and `gcloud compute backend-services list`: nothing left from the Gateway
  (names start with `gkegw`).
- `gcloud container fleet memberships list`: the cluster's membership is gone. If not, unregister it.
- CA Service: a deleted CA waits out a grace period unless skipped (the Terraform skips it). Check
  `gcloud privateca roots list --pool fleet-mesh-pool --location europe-west1`.
- Delete `t105.tfvars` if it holds real IDs.

What keeps billing if left behind: the cluster's pods, the Gateway's load balancer, mesh clients, the CA, and the two
VMs.

## 11. Learn more

- Gateway API on GKE: <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/gateway-api>
- Cloud Service Mesh security best practices: <https://docs.cloud.google.com/service-mesh/docs/security/best-practices>
- Cloud Service Mesh with CA Service: <https://docs.cloud.google.com/service-mesh/docs/security/certificate-authority-service>
- Dataplane V2: <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/dataplane-v2>
- Workload Identity Federation for GKE: <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/workload-identity>
- Controlling access to published services (PSC): <https://docs.cloud.google.com/vpc/docs/about-controlling-access-published-services>

**Previous:** [T1·04 Secure Access to Internal Apps with Zero Trust Using Identity-Aware Proxy and Privileged Access Manager](../04-every-app-a-front-door/): the same question, asked of people.
