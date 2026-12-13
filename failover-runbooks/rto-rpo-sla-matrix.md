# Enterprise RTO / RPO SLA Matrix

This matrix defines recovery objectives, replication mechanisms, and automated/manual failover patterns across all workload criticality tiers.

## Tier Classification & SLA Targets

| Criticality Tier | Representative Workloads | Availability Target | RTO Target | RPO Target | Replication & Resilience Pattern | Failover Trigger |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier 0 (Foundational)** | Entra ID, Private DNS, Hub Firewall, Key Vault | `99.995%` | `< 5 min` | `0 (Zero Data Loss)` | Zone-redundant multi-AZ (`1,2,3`) + Geo-replicated KV/DNS | Automatic (Platform SLA) |
| **Tier 1 (Mission-Critical)** | Core Transactional APIs, Azure SQL DB, Payment Gateway | `99.99%` | `< 15 min` | `< 5 min` | Multi-AZ VMSS + SQL Auto-Failover Group + Traffic Manager + ASR | Automatic (SQL/TM) + Orchestrated ASR |
| **Tier 2 (Business-Essential)** | Internal ERP, Analytics Pipelines, Blob Data Lakes | `99.95%` | `< 2 hours` | `< 15 min` | ASR Cross-Region Replication + RA-GRS Storage + GRS Backups | Planned/Unplanned ASR Recovery Plan |
| **Tier 3 (Non-Critical / Dev)** | Reporting Portals, Dev/Test Environments, Batch Jobs | `99.9%` | `< 24 hours` | `< 24 hours` | Azure Backup GRS with Cross-Region Restore (CRR) | On-Demand Backup Restore |

## Validation Cadence

- **Tier 0 / Tier 1**: Automated synthetic health probes every `10s`; quarterly isolated bubble DR test failover (`scripts/dr-failover-drill.ps1`).
- **Tier 2**: Semi-annual full recovery plan simulation and checksum parity validation.
- **Tier 3**: Annual Cross-Region Restore (CRR) sampling audit.
