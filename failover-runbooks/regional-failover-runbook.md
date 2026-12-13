# Regional Failover Runbook (Primary -> Secondary DR)

**Scope**: Controlled or emergency regional failover from Primary (`eastus2`) to Secondary DR (`centralus`).  
**Target RTO**: `< 15 minutes` (Tier 1) | **Target RPO**: `< 5 minutes`

---

## 1. Pre-Failover Decision Gates

1. Confirm primary region outage via **Azure Service Health** (`az rest` / Portal) and verify Traffic Manager probe failures for > 3 consecutive intervals (`> 30s`).
2. Obtain Incident Commander (IC) approval before initiating **Unplanned Failover** (potential data loss up to RPO window) vs **Planned Failover** (zero data loss).
3. Verify secondary DR vault (`rsv-ent-asr-dr-01`) replication health is `Normal` and RPO lag is within SLA.

## 2. Step-by-Step Failover Execution

### Phase A: Data Tier Promotion (Azure SQL & Storage)
1. **Verify or Force SQL Failover Group**:
   ```bash
   # Check current SQL Failover Group role
   az sql failover-group show \
     --name <failover-group-name> \
     --resource-group rg-ent-bcdr-primary-01 \
     --server <primary-sql-server>

   # Execute planned failover (or --allow-data-loss for hard regional outage)
   az sql failover-group set-primary \
     --name <failover-group-name> \
     --resource-group rg-ent-bcdr-dr-01 \
     --server <secondary-sql-server>
   ```
2. **Validate RA-GRS Storage Secondary Read Availability**:
   - Confirm application read-fallback targets `*.blob.core.windows.net` secondary endpoint (`-secondary`).
   - If primary storage region is permanently unrecoverable, initiate Customer-Managed Storage Account Failover (`az storage account failover`).

### Phase B: Compute Tier Failover (Azure Site Recovery)
1. Open **Recovery Services Vault** `rsv-ent-asr-dr-01` in `centralus`.
2. Execute the **ASR Recovery Plan** (`Unplanned` if primary is down; `Planned` for scheduled maintenance):
   - Pre-action script attaches NSGs and validates target subnet `snet-ent-dr-app-01` (`10.50.1.0/24`).
   - Boot Tier-1 middleware VMs first, followed by Web/API instances.
   - Post-action registers recovered VMs behind the DR Load Balancer backend pool.
3. Verify all recovered VMs reach `Succeeded` / `Running` state.

### Phase C: Global Traffic Cutover
1. Confirm Traffic Manager (`tm-ent-bcdr-*`) automatically shifts priority `1 -> 2` once primary `/healthz` fails, or manually disable primary endpoint:
   ```bash
   az network traffic-manager endpoint update \
     --name ep-primary-region \
     --profile-name <tm-profile-name> \
     --resource-group rg-ent-bcdr-primary-01 \
     --type azureEndpoints \
     --endpoint-status Disabled
   ```
2. Run synthetic smoke tests against the Traffic Manager FQDN (`200 OK`, TLS handshake, SQL read/write test).

## 3. Post-Failover Actions
- **Commit** the ASR failover once application verification passes (do not commit until smoke tests succeed).
- Notify NOC/CAB and update status page with active DR region confirmation.
