# DR Drill Validation Checklist

Use this checklist during quarterly isolated DR drills (`scripts/dr-failover-drill.ps1`) and annual full-region failover exercises.

## Pre-Drill Readiness Gate
- [ ] Verify Recovery Services Vault `rsv-ent-backup-01` has `CrossRegionRestore` enabled and latest daily VM restore points are `< 24h` old.
- [ ] Verify ASR Vault `rsv-ent-asr-dr-01` shows `Healthy` replication state and RPO lag `< 15 minutes`.
- [ ] Confirm isolated DR Test Bubble VNet (`vnet-ent-dr-test-bubble-01`, `10.99.0.0/16`) has no overlapping peering with production VNets.
- [ ] Confirm Azure SQL Failover Group (`fog-ent-core-*`) `ReplicationRole` is `Primary` in `eastus2` and `Secondary` in `centralus`.
- [ ] Confirm RA-GRS Storage Account secondary geo-replication status (`LastSyncTime`) is `< 15 minutes`.

## During Isolated Test Failover
- [ ] Execute `pwsh ./scripts/dr-failover-drill.ps1 -EnvironmentPrefix "ent" -DryRun:$false` (or `-DryRun` for read-only audit).
- [ ] Confirm ASR Test Failover boots target test VMs inside `vnet-ent-dr-test-bubble-01` without impacting production traffic.
- [ ] Validate OS boot diagnostics, application service startup, and local `/healthz` HTTP 200 response inside bubble VNet.
- [ ] Record actual **Test Recovery Time (Actual RTO)** vs target (`< 15 min`).

## Post-Drill Cleanup & Sign-Off
- [ ] Execute **Cleanup Test Failover** in ASR so temporary test VMs and NICs are removed cleanly.
- [ ] Verify zero orphaned disks or public IPs remain in `rg-ent-bcdr-dr-01`.
- [ ] Export JSON/Markdown drill evidence report and attach to compliance audit ticket.
- [ ] Obtain SRE Lead and Security Officer sign-off.
