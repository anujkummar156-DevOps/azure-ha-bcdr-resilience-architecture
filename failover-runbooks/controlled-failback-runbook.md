# Controlled Failback Runbook (Secondary DR -> Primary)

**Scope**: Post-incident restoration of workloads from Secondary DR (`centralus`) back to Primary (`eastus2`) with zero data loss.

---

## 1. Pre-Failback Prerequisites

1. Confirm Primary region (`eastus2`) has been declared **Green / Healthy** by Azure Service Health for at least 4 consecutive hours.
2. Verify no active storage or SQL platform advisories remain in Primary.
3. Schedule a maintenance window with CAB approval (failback is a **Planned** operation).

## 2. Reverse Replication & Synchronization

### Phase A: Re-Protect ASR Virtual Machines
1. In `rsv-ent-asr-dr-01`, select failed-over VMs and click **Re-protect** to reverse replication direction (`centralus -> eastus2`).
2. Wait until ASR replication status reaches `Protected` and initial synchronization (`IR`) completes (`100%`).
3. Confirm RPO lag is `< 5 minutes`.

### Phase B: Verify SQL Geo-Replication Sync
1. Confirm `fog-ent-core-*` is replicating synchronously/asynchronously back from `secondary` to `primary` (`ReplicationState = CATCH_UP / SEEDING -> SYNCHRONIZED`).

## 3. Planned Failback Execution

1. **Application Maintenance Banner**: Enable brief read-only/maintenance mode if required by stateful transactions.
2. **Planned SQL Failover Group Switchback** (zero data loss):
   ```bash
   az sql failover-group set-primary \
     --name <failover-group-name> \
     --resource-group rg-ent-bcdr-primary-01 \
     --server <primary-sql-server>
   ```
3. **Planned ASR Failback**:
   - Trigger **Planned Failover** (`centralus -> eastus2`) on the ASR Recovery Plan.
   - ASR gracefully shuts down DR VMs, flushes final delta logs, and boots Primary VMs in `vnet-ent-primary-01`.
4. **Commit & Re-Protect Original Direction**:
   - Commit the failback in ASR.
   - Re-enable forward replication (`eastus2 -> centralus`).

## 4. Traffic Restoration & Verification
1. Re-enable Traffic Manager Primary endpoint (`ep-primary-region` -> `Enabled`) and verify priority `1` receives 100% traffic within TTL (`30s`).
2. Confirm `/healthz` returns `200 OK` across all 3 Availability Zones (`1, 2, 3`).
3. Archive incident timeline and schedule a Lessons Learned review within 48 hours.
