# Architecture · T1·05

The interactive diagram (play the request, step through the build, break it, click any service) is [solution-report.html](https://jkayodeabusi.github.io/gcp-solutions-labs/track1-networking-security/05-who-can-unlock/architecture/solution-report.html). The text view:

```text
Driver's phone ──HTTPS──► Gateway API on GKE (global external ALB) ──/commands──► remote-commands
                                                                                     │ mTLS STRICT
                                                                                     ▼
                                     Cloud Service Mesh authorization: only remote-commands, only POST /unlock ──► unlock ──► car
                                     (workload certificates: managed mesh CA, or CA Service pool chosen at provisioning)

In-car AI assistant ──ask, 2 s timeout, 1 retry──► maps tool (slow)      outlier detection ejects failing pods
In-car AI assistant ──✗──► unlock   (Dataplane V2 network policy: unlock accepts only tier=platform; denies logged)

2,000,000 cars ──messages──► telemetry ──as KSA fleet/telemetry, no key──► Pub/Sub   (Workload Identity Federation for GKE)

Partner VPC ──endpoint 192.168.10.50──► Private Service Connect (accept list) ──► vehicle-status
             (registered in Service Directory: namespace fleet-partners)

Act 3: telemetry (compromised, valid certificate) ──POST /unlock──► unlock   with the authorization policy deleted = 200, car after car
```
