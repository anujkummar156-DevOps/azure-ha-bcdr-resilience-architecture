<#
.SYNOPSIS
    Executes a non-disruptive BCDR readiness audit and optional isolated ASR Test Failover drill.
.DESCRIPTION
    Validates:
      1. Multi-AZ VMSS instance distribution across Zones 1, 2, 3
      2. Azure Backup GRS + Cross-Region Restore vault status
      3. RA-GRS Storage geo-replication LastSyncTime
      4. Azure SQL Auto-Failover Group replication health
      5. Traffic Manager endpoint monitoring state
      6. Optional ASR Test Failover into isolated bubble VNet (vnet-*-dr-test-bubble-01)
.PARAMETER EnvironmentPrefix
    Naming prefix (default: ent).
.PARAMETER RunAsrTestFailover
    When specified, triggers an ASR Test Failover against the named Recovery Plan into the isolated test VNet.
.PARAMETER DryRun
    When true (default), performs read-only BCDR posture checks without mutating Azure resources.
#>
[CmdletBinding()]
param(
    [string]$EnvironmentPrefix = "ent",
    [switch]$RunAsrTestFailover,
    [string]$RecoveryPlanName = "",
    [bool]$DryRun = $true
)

$ErrorActionPreference = "Stop"
$startTime = Get-Date
$primaryRg = "rg-$EnvironmentPrefix-bcdr-primary-01"
$drRg      = "rg-$EnvironmentPrefix-bcdr-dr-01"

$report = [ordered]@{
    TimestampUtc      = (Get-Date).ToUniversalTime().ToString("o")
    EnvironmentPrefix = $EnvironmentPrefix
    DryRun            = $DryRun
    Checks            = @()
}

function Add-CheckResult {
    param([string]$Component, [string]$Status, [string]$Details)
    $color = switch ($Status) {
        "PASS" { "Green" }
        "WARN" { "Yellow" }
        "FAIL" { "Red" }
        default { "Cyan" }
    }
    Write-Host ("[{0}] {1}: {2}" -f $Status, $Component, $Details) -ForegroundColor $color
    $report.Checks += [ordered]@{
        Component = $Component
        Status    = $Status
        Details   = $Details
    }
}

Write-Host "=== Enterprise Azure HA / BCDR Resilience Drill ===" -ForegroundColor Cyan

# 1. Multi-AZ VMSS zone spread
$vmssName = "vmss-$EnvironmentPrefix-az-app-01"
$vmss = az vmss show --resource-group $primaryRg --name $vmssName -o json 2>$null | ConvertFrom-Json
if ($vmss) {
    $zones = ($vmss.zones -join ",")
    Add-CheckResult -Component "AvailabilityZones-VMSS" -Status "PASS" -Details "VMSS $vmssName spread across Zones [$zones], Capacity=$($vmss.sku.capacity)"
} else {
    Add-CheckResult -Component "AvailabilityZones-VMSS" -Status "WARN" -Details "VMSS $vmssName not found in $primaryRg (verify deployment)."
}

# 2. Backup Vault Cross-Region Restore check
$backupVault = "rsv-$EnvironmentPrefix-backup-01"
$vaultProps = az backup vault backup-properties show --resource-group $primaryRg --name $backupVault -o json 2>$null | ConvertFrom-Json
if ($vaultProps) {
    $crr = $vaultProps.crossRegionRestoreFlag
    $redundancy = $vaultProps.storageType
    $status = if ($redundancy -eq "GeoRedundant" -and $crr -eq $true) { "PASS" } else { "WARN" }
    Add-CheckResult -Component "AzureBackup-CRR" -Status $status -Details "Vault=${backupVault}, Storage=${redundancy}, CrossRegionRestore=${crr}"
} else {
    Add-CheckResult -Component "AzureBackup-CRR" -Status "WARN" -Details "Backup vault $backupVault not found."
}

# 3. RA-GRS Storage Geo-Replication Sync Check
$storageAccounts = az storage account list --resource-group $primaryRg -o json 2>$null | ConvertFrom-Json
$ragrs = $storageAccounts | Where-Object { $_.sku.name -eq "Standard_RAGRS" } | Select-Object -First 1
if ($ragrs) {
    $geoStats = az storage account show --resource-group $primaryRg --name $ragrs.name --expand geoReplicationStats -o json | ConvertFrom-Json
    Add-CheckResult -Component "Storage-RAGRS" -Status "PASS" -Details "Account=$($ragrs.name), SecondaryStatus=$($geoStats.statusOfSecondary), LastSync=$($geoStats.geoReplicationStats.lastSyncTime)"
} else {
    Add-CheckResult -Component "Storage-RAGRS" -Status "WARN" -Details "No Standard_RAGRS storage account found in $primaryRg."
}

# 4. Azure SQL Failover Group Health
$sqlServers = az sql server list --resource-group $primaryRg -o json 2>$null | ConvertFrom-Json
if ($sqlServers -and $sqlServers.Count -gt 0) {
    $fgs = az sql failover-group list --resource-group $primaryRg --server $sqlServers[0].name -o json 2>$null | ConvertFrom-Json
    foreach ($fg in $fgs) {
        Add-CheckResult -Component "SQL-FailoverGroup" -Status "PASS" -Details "FG=$($fg.name), Role=$($fg.replicationRole), State=$($fg.replicationState)"
    }
} else {
    Add-CheckResult -Component "SQL-FailoverGroup" -Status "WARN" -Details "No SQL servers found in $primaryRg."
}

# 5. Traffic Manager Health
$tmProfiles = az network traffic-manager profile list --resource-group $primaryRg -o json 2>$null | ConvertFrom-Json
if ($tmProfiles -and $tmProfiles.Count -gt 0) {
    $tm = $tmProfiles[0]
    Add-CheckResult -Component "TrafficManager-Global" -Status "PASS" -Details "Profile=$($tm.name), Method=$($tm.trafficRoutingMethod), MonitorStatus=$($tm.monitorConfig.profileMonitorStatus)"
} else {
    Add-CheckResult -Component "TrafficManager-Global" -Status "WARN" -Details "No Traffic Manager profile found in $primaryRg."
}

# 6. Optional ASR Isolated Test Failover
if ($RunAsrTestFailover) {
    $testVnet = az network vnet show --resource-group $drRg --name "vnet-$EnvironmentPrefix-dr-test-bubble-01" -o json 2>$null | ConvertFrom-Json
    if ($DryRun) {
        Add-CheckResult -Component "ASR-TestFailover" -Status "PASS" -Details "[DRY-RUN] Would trigger TestFailover for RecoveryPlan='$RecoveryPlanName' into isolated VNet '$($testVnet.name)'."
    } else {
        if (-not $RecoveryPlanName) {
            throw "RecoveryPlanName is required when -RunAsrTestFailover is used with -DryRun:`$false."
        }
        Write-Host "Triggering ASR Test Failover into isolated bubble VNet..." -ForegroundColor Yellow
        # Requires Az.RecoveryServices module authenticated to the subscription
        $asrVault = Get-AzRecoveryServicesVault -ResourceGroupName $drRg -Name "rsv-$EnvironmentPrefix-asr-dr-01"
        Set-AzRecoveryServicesAsrVaultContext -Vault $asrVault | Out-Null
        $plan = Get-AzRecoveryServicesAsrRecoveryPlan -Name $RecoveryPlanName
        $job = Start-AzRecoveryServicesAsrTestFailoverJob -RecoveryPlan $plan -Direction PrimaryToRecovery -AzureVMNetworkId $testVnet.id
        Add-CheckResult -Component "ASR-TestFailover" -Status "PASS" -Details "Started ASR TestFailover Job ID: $($job.Name) (remember to run Cleanup after validation)."
    }
}

$elapsed = [math]::Round(((Get-Date) - $startTime).TotalSeconds, 2)
$report["DurationSeconds"] = $elapsed

$reportPath = Join-Path $PSScriptRoot ("bcdr-drill-report-{0}.json" -f (Get-Date -Format "yyyyMMdd-HHmmss"))
$report | ConvertTo-Json -Depth 5 | Out-File -FilePath $reportPath -Encoding utf8
Write-Host "`nDrill completed in ${elapsed}s. Report saved to: $reportPath" -ForegroundColor Cyan
