# Azure OpenAI Capacity & Quota Guidance

Use this guide when planning or changing Azure OpenAI deployments, especially with multiple models.

---

## 1. Key Concepts

- **Quota (per region, per model family)**
  - Example: East US, `gpt-4o` → 30K TPM, 600 RPM.
  - Hard ceiling from Microsoft. All deployments of that family in the region share this.

- **Deployment limits (per deployment)**
  - Per-deployment caps for TPM/RPM.
  - Used to prevent one deployment from consuming all family quota.

- **Model families**
  - Examples: `gpt-4o`, `gpt-4o-mini`, `text-embedding-3-small`.
  - Each family has separate quotas. Families do not compete with each other.

---

## 2. General Strategy

- **One “premium” model** for complex / critical use cases (`gpt-4o`).
- **One “fast/cheap” model** for high-volume or simple tasks (`gpt-4o-mini`).
- **Separate embeddings model** for indexing/search (`text-embedding-3-small` for volume).

Goal: keep heavy, low-value traffic off the premium model.

---

## 3. When Adding or Changing Models

1. **Estimate peak load per use case**
   - Rough numbers:
     - Requests per minute (RPM).
     - Avg prompt tokens + completion tokens → tokens per request.
   - Calculate **peak TPM**: `RPM × tokens / request`.

2. **Check existing regional quota**
   - Azure Portal → Azure OpenAI resource → Quotas.
   - Confirm quotas for each model family you plan to use.

3. **Compare demand vs quota**
   - Sum expected TPM/RPM across all deployments in a family.
   - If near or above quota:
     - Request quota increase.
     - Or shift some traffic to a different model family or region.

4. **Set per-deployment caps**
   - Assign TPM/RPM per deployment based on priority.
   - Ensure critical workloads have enough headroom.
   - Example:
     - `chat-prod (gpt-4o)`: 70–80% of family TPM/RPM.
     - `internal-tools (gpt-4o)`: 20–30% of family TPM/RPM.
     - Non-critical batch → move to `gpt-4o-mini` if possible.

---

## 4. Recommended Patterns

- **Prod vs internal**
  - `gpt-4o`: prod user flows only.
  - `gpt-4o-mini`: internal tools, experiments, bulk scripts.

- **Sync vs async**
  - Sync (user-facing): smaller, reserved TPM/RPM, tight latency SLO.
  - Async (batch/queues): looser SLO, can tolerate retries and 429s.

- **Region split (if needed)**
  - Real-time workloads in Region A.
  - Heavy batch / analytics in Region B.

---

## 5. Monitoring & Alerts

Always monitor at **deployment** level:

- Tokens-per-minute and requests-per-minute.
- 429 (rate limit) and 5xx errors.
- Latency (P95/P99).

**If you see:**

- Frequent 429s at peak:
  - Rebalance TPM/RPM between deployments.
  - Move some workloads to cheaper models or another region.
  - Request more quota or consider provisioned throughput.

- Latency spikes:
  - Check if you’re saturating quota.
  - Throttle or queue lower-priority callers.

---

## 6. Provisioned Throughput (When to Consider)

Use provisioned throughput if:

- You run **high-volume, business-critical** workloads.
- Shared quota causes:
  - Regular 429s at peak.
  - Noticeable latency variation.
- You need **guaranteed** capacity and tighter SLOs.

Even with provisioned throughput, still:

- Separate premium vs cheap workloads by model.
- Set per-deployment limits to avoid noisy neighbors.

---

## 7. Quick Checklist Before Go-Live

- [ ] For each use case: estimated peak RPM and TPM.
- [ ] Confirm regional quota per model family covers peak + 20–30% buffer.
- [ ] TPM/RPM caps set per deployment based on priority.
- [ ] Critical workloads isolated from experiments / internal tools.
- [ ] Metrics + alerts configured for:
  - [ ] TPM/RPM
  - [ ] 429s / 5xx
  - [ ] Latency P95/P99
- [ ] Run a peak-load test (or at least a scaled simulation) and review metrics.
