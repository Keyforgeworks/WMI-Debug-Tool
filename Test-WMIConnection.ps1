<#
.SYNOPSIS
    Tests WMI connectivity to remote computers and configures firewall rules.

.DESCRIPTION
    This script tests WMI connectivity to a remote computer by:
    1. Optionally enabling WMI firewall rules on the remote system
    2. Testing WMI queries (Win32_SystemEnclosure for serial number)
    3. Providing detailed error information for troubleshooting

.PARAMETER ComputerName
    The name or IP address of the remote computer to test WMI connectivity.

.PARAMETER Credential
    PSCredential object for authentication. If not provided, you will be prompted.

.PARAMETER EnableFirewall
    If specified, attempts to enable WMI firewall rules on the remote computer via PSRemoting.

.PARAMETER TestQuery
    The WMI class to query for testing. Defaults to Win32_SystemEnclosure.

.EXAMPLE
    .\Test-WMIConnection.ps1 -ComputerName SERVER01
    Tests WMI connectivity to SERVER01 and prompts for credentials.

.EXAMPLE
    .\Test-WMIConnection.ps1 -ComputerName SERVER01 -EnableFirewall
    Enables WMI firewall rules on SERVER01 then tests connectivity.

.EXAMPLE
    $cred = Get-Credential
    .\Test-WMIConnection.ps1 -ComputerName SERVER01 -Credential $cred -TestQuery Win32_OperatingSystem
    Tests WMI connectivity using pre-provided credentials and queries OS information.

.NOTES
    Version: 1.0
    Requires: PowerShell Remoting enabled on target for firewall configuration
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$ComputerName,

    [Parameter(Mandatory=$false)]
    [System.Management.Automation.PSCredential]$Credential,

    [Parameter(Mandatory=$false)]
    [switch]$EnableFirewall,

    [Parameter(Mandatory=$false)]
    [string]$TestQuery = "Win32_SystemEnclosure"
)

# Get credentials if not provided
if (-not $Credential) {
    Write-Host "Please provide credentials for $ComputerName" -ForegroundColor Cyan
    $Credential = Get-Credential
}

# Enable WMI Firewall Rules if requested
if ($EnableFirewall) {
    Write-Host "`nAttempting to enable WMI firewall rules on $ComputerName..." -ForegroundColor Yellow
    try {
        $session = New-PSSession -ComputerName $ComputerName -Credential $Credential -ErrorAction Stop

        Invoke-Command -Session $session -ScriptBlock {
            netsh advfirewall firewall set rule group="Windows Management Instrumentation (WMI)" new enable=yes
        }

        Remove-PSSession -Session $session
        Write-Host "WMI firewall rules enabled successfully!" -ForegroundColor Green
        Start-Sleep -Seconds 2  # Give firewall time to update
    }
    catch {
        Write-Host "ERROR: Failed to enable firewall rules via PSRemoting" -ForegroundColor Red
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Continuing with WMI test anyway...`n" -ForegroundColor Yellow
    }
}

# Test WMI Connectivity
Write-Host "`nTesting WMI connectivity to $ComputerName..." -ForegroundColor Cyan
Write-Host "Query Class: $TestQuery" -ForegroundColor Gray

try {
    # Perform WMI query based on test class
    switch ($TestQuery) {
        "Win32_SystemEnclosure" {
            $result = Get-WmiObject -Class Win32_SystemEnclosure -ComputerName $ComputerName -Credential $Credential -ErrorAction Stop
            Write-Host "`nWMI Connection Successful!" -ForegroundColor Green
            Write-Host "Serial Number: $($result.SerialNumber)" -ForegroundColor Green
        }
        "Win32_OperatingSystem" {
            $result = Get-WmiObject -Class Win32_OperatingSystem -ComputerName $ComputerName -Credential $Credential -ErrorAction Stop
            Write-Host "`nWMI Connection Successful!" -ForegroundColor Green
            Write-Host "OS: $($result.Caption)" -ForegroundColor Green
            Write-Host "Version: $($result.Version)" -ForegroundColor Green
        }
        "Win32_ComputerSystem" {
            $result = Get-WmiObject -Class Win32_ComputerSystem -ComputerName $ComputerName -Credential $Credential -ErrorAction Stop
            Write-Host "`nWMI Connection Successful!" -ForegroundColor Green
            Write-Host "Computer: $($result.Name)" -ForegroundColor Green
            Write-Host "Domain: $($result.Domain)" -ForegroundColor Green
        }
        default {
            # Generic query for any WMI class
            $result = Get-WmiObject -Class $TestQuery -ComputerName $ComputerName -Credential $Credential -ErrorAction Stop
            Write-Host "`nWMI Connection Successful!" -ForegroundColor Green
            $result | Format-List
        }
    }
}
catch {
    Write-Host "`nWMI Connection FAILED!" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red

    # Provide troubleshooting guidance
    Write-Host "`n=== TROUBLESHOOTING TIPS ===" -ForegroundColor Yellow
    Write-Host "1. Verify the computer is online: Test-Connection $ComputerName" -ForegroundColor White
    Write-Host "2. Check WMI firewall rules are enabled (see README.md)" -ForegroundColor White
    Write-Host "3. Verify credentials have admin rights on target computer" -ForegroundColor White
    Write-Host "4. Check Windows Firewall service is running on target" -ForegroundColor White
    Write-Host "5. Verify WMI service is running: Get-Service -Name Winmgmt" -ForegroundColor White
    Write-Host "6. Try running with -EnableFirewall switch if not already used" -ForegroundColor White

    exit 1
}

Write-Host "`n=== WMI Test Complete ===" -ForegroundColor Cyan
