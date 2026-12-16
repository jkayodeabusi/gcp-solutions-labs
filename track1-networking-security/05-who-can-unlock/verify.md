# Prove it works, then break it (T1·05)

Every test runs from inside a service's own identity: `kubectl exec` into its `caller` container. Set up a helper:

```bash
call() {  # call <from> <method> <url>
  kubectl exec -n fleet deploy/$1 -c caller -- curl -s -o /dev/null -m 8 -X "$2" -w "%{http_code} %{time_total}s\n" "$3"
}
```

## Part A (Act 1)

### 1. Gateway API: the only way in

```bash
GW=$(kubectl get gateway platform -n fleet -o jsonpath='{.status.addresses[0].value}')
curl -s "http://${GW}/commands" | head -3     # remote-commands answers
curl -s -o /dev/null -w "%{http_code}\n" "http://${GW}/unlock"    # 404: unlock has no route from the internet
```

### 2. Dataplane V2: the fire doors (Act 2 in the episode: apply `k8s/30-network-policy.yaml` first)

```bash
call assistant POST http://unlock:8080/unlock       # refused: the assistant may not even connect to unlock
call assistant GET  http://maps:8080/               # allowed by network policy (with the mesh: see test 5)
```

Without the mesh, the refused call is `000` (dropped, timed out). With the mesh, the assistant's sidecar reports it
as `503` (upstream connect error). Either way the packet never reached unlock. The drop is logged:
*Logging → Logs Explorer*, `logName="projects/${PROJECT_ID}/logs/policy-action"`, disposition `deny`.

### 3. Cloud Service Mesh: mTLS STRICT and who may call unlock (mesh on)

```bash
call remote-commands POST http://unlock:8080/unlock   # 200: the right identity, the right method
call telemetry       POST http://unlock:8080/unlock   # 403: valid certificate, wrong identity (RBAC: access denied)
call remote-commands GET  http://unlock:8080/unlock   # 403: right identity, wrong method
```

Check the mesh's view: *Kubernetes Engine → Service Mesh → Security*: every edge in `fleet` shows mTLS.

### 4. CA Service: the passport office (only with `enable_cas`)

Issue a one-day workload certificate for unlock's identity from your own pool, and read it:

```bash
gcloud privateca certificates create --issuer-pool=fleet-mesh-pool --issuer-location=europe-west1 \
  --generate-key --key-output-file=unlock.key --cert-output-file=unlock.crt \
  --uri-san="spiffe://${PROJECT_ID}.svc.id.goog/ns/fleet/sa/unlock" --validity=P1D --use-preset-profile=leaf_mtls
openssl x509 -in unlock.crt -noout -subject -ext subjectAltName -enddate
rm -f unlock.key unlock.crt
```

The URI is exactly what the mesh's authorization policy matches on: project, namespace, service account.

### 5. Timeouts and retries: the fuse box (mesh on)

```bash
call assistant GET http://maps:8080/      # 504 after ~2s: the timeout cut the slow tool off
```

### 6. Workload Identity Federation for GKE: no keys

```bash
kubectl exec -n fleet deploy/telemetry -c caller -- \
  gcloud pubsub topics publish fleet-vehicle-telemetry --message='{"car":"demo-0001","doors":"locked"}' --project "${PROJECT_ID}"
kubectl exec -n fleet deploy/assistant -c caller -- \
  gcloud pubsub topics publish fleet-vehicle-telemetry --message='test' --project "${PROJECT_ID}"    # PERMISSION_DENIED
gcloud pubsub subscriptions pull fleet-telemetry-check --auto-ack --limit=5
```

Telemetry published with no key file anywhere: its Kubernetes service account is the IAM principal. The assistant's
isn't, so it's refused.

## Part B (Act 2)

### 7. Private Service Connect and Service Directory: one window

```bash
gcloud compute ssh fleet-partner-test --zone europe-west1-b --tunnel-through-iap -- \
  'curl -s http://192.168.10.50:8080/; curl -s -m 5 http://10.50.0.2/ || echo "no route into the platform"'
gcloud service-directory services list --namespace=fleet-partners --location=europe-west1
gcloud compute service-attachments describe fleet-vehicle-status --region europe-west1 --format="yaml(connectedEndpoints)"
```

The partner reaches vehicle status through its own endpoint, and nothing else in the platform. The endpoint shows as
`ACCEPTED` because the project is on the accept list.

## 8. Break it (safely): encrypted isn't allowed

1. Telemetry is the compromised service: a crafted message from one car broke it. It has a valid mesh certificate.
2. Remove the one object that says who may call unlock:

   ```bash
   kubectl delete -f k8s/50-authz-unlock.yaml
   call telemetry POST http://unlock:8080/unlock    # 200: encrypted, authenticated, and allowed. Car after car.
   ```

   mTLS is still STRICT. Network policy still allows platform-tier pods. Nothing was unencrypted. Nobody said who may
   call unlock.
3. Rewind:

   ```bash
   kubectl apply -f k8s/50-authz-unlock.yaml
   call telemetry POST http://unlock:8080/unlock    # 403: the car stays locked
   ```

## 9. Mini break-it: the retry storm

```bash
kubectl apply -f k8s/breakit/maps-no-timeout.yaml
call assistant GET http://maps:8080/              # 200 after ~5s: every caller now waits for the slowest tool
kubectl apply -f k8s/60-resilience.yaml
call assistant GET http://maps:8080/              # 504 after ~2s again
```

Three retries across a chain of three services can turn one slow call into 27. The timeout and the retry cap are the
fuse.
