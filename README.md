<div align="center">

![Azure](https://img.shields.io/badge/Microsoft_Azure-0078D4?style=for-the-badge&logo=microsoftazure&logoColor=white)
![BCDR](https://img.shields.io/badge/HA_%26_BCDR-Multi_Region-10B981?style=for-the-badge&logo=microsoftazure&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-1.7+-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Azure Site Recovery](https://img.shields.io/badge/Azure_Site_Recovery-RTO_%3C_15m-00BCF2?style=for-the-badge)
![PowerShell](https://img.shields.io/badge/PowerShell-DR_Drill_Automation-5391FE?style=for-the-badge&logo=powershell&logoColor=white)

# Enterprise Azure High Availability & BCDR Resilience Architecture

**Multi-zone High Availability and cross-region Business Continuity & Disaster Recovery (BCDR) blueprint combining Availability Zones (`1,2,3`), Azure Backup GRS + Cross-Region Restore, Azure Site Recovery (ASR), Azure SQL Auto-Failover Groups, RA-GRS Storage, executable failover/failback runbooks, and automated DR drill scripts.**

</div>

---

## Architecture Overview

This repository establishes a defense-in-depth resilience posture across paired Azure regions (`eastus2` Primary and `centralus` Secondary DR):

- **Intra-Region High Availability (`availability-zones/`)**: Zone-redundant Standard Load Balancer and balanced Linux VM Scale Set across Availability Zones `1, 2, 3` (`zone_balance = true`) eliminating single-datacenter failure modes.
- **Immutable & Geo-Redundant Backups (`backup-policies/`)**: Recovery Services Vault configured with `GeoRedundant` storage, `Cross-Region Restore (CRR)` enabled, soft-delete protection, and Grandfather-Father-Son (GFS) retention policies.
- **Cross-Region Compute Replication (`azure-site-recovery/`)**: End-to-end ASR Fabrics, Protection Containers, 24h retention / 4h app-consistent replication policy, Network Mapping, and an isolated DR Test Bubble VNet (`10.99.0.0/16`) for zero-impact DR drills.
- **Geo-Redundant Data & Global Routing (`geo-redundancy/`)**: Azure SQL Auto-Failover Group (`Automatic` failover, 60-minute grace period), `RA-GRS` Blob Storage with versioning & 30-day soft delete, and Priority-based Azure Traffic Manager.
- **Operational Runbooks & Drill Automation (`failover-runbooks/`, `recovery-validation/`, `scripts/`)**: Formal Tier 0-3 RTO/RPO SLA matrix, step-by-step failover & controlled failback runbooks, audit KQL queries, and PowerShell DR drill automation.

```mermaid
flowchart LR
    Users["Global Users"] -->|"DNS Priority Routing (TTL 30s)"| TM["Azure Traffic Manager"]
    TM -->|"Priority 1 (Primary)"| PriLB["Primary Zonal Standard LB (AZ 1,2,3)"]
    TM -->|"Priority 2 (Standby DR)"| DrLB["Secondary DR Endpoint (centralus)"]

    subgraph PrimaryRegion["Primary Region (eastus2)"]
        PriLB --> VMSS["Balanced VMSS (Zones 1, 2, 3)"]
        PriSQL["Azure SQL Primary"]
        PriBlob["Storage Account (RA-GRS)"]
        BackupVault["Backup Vault (GRS + CRR)"]
    end

    subgraph SecondaryRegion["Secondary DR Region (centralus)"]
        ASR["ASR Vault (rsv-ent-asr-dr-01)"]
        DrVNet["DR Target VNet (10.50.0.0/16)"]
        BubbleVNet["Isolated DR Test Bubble (10.99.0.0/16)"]
        SecSQL["Azure SQL Secondary"]
        SecBlob["RA-GRS Secondary Read Endpoint"]
    end

    VMSS -.->|"ASR Continuous Replication"| ASR
    ASR -->|"Production Failover"| DrVNet
    ASR -->|"Isolated DR Drill"| BubbleVNet
    PriSQL -->|"Auto-Failover Group"| SecSQL
    PriBlob -->|"Async Geo-Replication"| SecBlob
```

---

## Repository Structure

```text
azure-ha-bcdr-resilience-architecture/
├── .gitignore
├── README.md
├── main.tf
├── outputs.tf
├── providers.tf
├── terraform.tfvars.example
├── variables.tf
├── availability-zones/
│   ├── main.tf
│   ├── outputs.tf
│   └── variables.tf
├── azure-site-recovery/
│   ├── main.tf
│   ├── outputs.tf
│   └── variables.tf
├── backup-policies/
│   ├── main.tf
│   ├── outputs.tf
│   └── variables.tf
├── failover-runbooks/
│   ├── controlled-failback-runbook.md
│   ├── regional-failover-runbook.md
│   └── rto-rpo-sla-matrix.md
├── geo-redundancy/
│   ├── main.tf
│   ├── outputs.tf
│   └── variables.tf
├── recovery-validation/
│   ├── dr-drill-checklist.md
│   └── recovery-validation-queries.kql
└── scripts/
    └── dr-failover-drill.ps1
```

---

## RTO / RPO SLA Summary Matrix

| Tier | Workload Scope | SLA | RTO | RPO | Primary Mechanism |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier 0** | Identity, Private DNS, Firewall, Key Vault | `99.995%` | `< 5 min` | `0` | Multi-AZ Zone Redundancy + Geo-Replicated Control Plane |
| **Tier 1** | Core APIs, Transactional SQL, Ingress | `99.99%` | `< 15 min` | `< 5 min` | Multi-AZ VMSS + SQL Auto-Failover Group + Traffic Manager + ASR |
| **Tier 2** | Internal Apps, Analytics, Blob Lakes | `99.95%` | `< 2 hours` | `< 15 min` | ASR Recovery Plan + RA-GRS Storage + GRS Backups |
| **Tier 3** | Dev/Test, Reporting, Batch Archives | `99.9%` | `< 24 hours` | `< 24 hours` | Azure Backup GRS with Cross-Region Restore (CRR) |

---

## Quick Start

```bash
# 1. Configure variables and supply sensitive inputs via environment variables
cp terraform.tfvars.example terraform.tfvars
export TF_VAR_vm_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"
export TF_VAR_sql_admin_password="replace-with-strong-sql-password"

# 2. Initialize, validate, and plan multi-region HA/BCDR infrastructure
terraform init
terraform validate
terraform plan -out=bcdr.tfplan
terraform apply bcdr.tfplan
```

```powershell
# 3. Run read-only BCDR readiness audit (outputs JSON drill report)
pwsh ./scripts/dr-failover-drill.ps1 -EnvironmentPrefix "ent" -DryRun:$true

# 4. Trigger isolated ASR Test Failover drill into bubble VNet (non-disruptive)
pwsh ./scripts/dr-failover-drill.ps1 -EnvironmentPrefix "ent" -RunAsrTestFailover -RecoveryPlanName "rp-ent-tier1" -DryRun:$false
```
