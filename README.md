# WMI Debug Tool

A PowerShell tool for testing and troubleshooting WMI (Windows Management Instrumentation) connectivity to remote computers.

## Overview

This tool helps diagnose WMI connectivity issues by:
- Testing WMI queries against remote computers
- Automatically enabling WMI firewall rules via PowerShell Remoting
- Providing detailed error messages and troubleshooting guidance

## Requirements

- PowerShell 3.0 or later
- Administrator credentials on target computer
- Network connectivity to target computer
- (Optional) PowerShell Remoting enabled for firewall configuration

## Usage

### Basic Usage

```powershell
.\Test-WMIConnection.ps1 -ComputerName SERVER01
```

This will prompt for credentials and test WMI connectivity.

### Enable Firewall Rules Automatically

```powershell
.\Test-WMIConnection.ps1 -ComputerName SERVER01 -EnableFirewall
```

This attempts to enable WMI firewall rules before testing connectivity.

### Use Pre-Provided Credentials

```powershell
$cred = Get-Credential
.\Test-WMIConnection.ps1 -ComputerName SERVER01 -Credential $cred
```

### Test Different WMI Classes

```powershell
.\Test-WMIConnection.ps1 -ComputerName SERVER01 -TestQuery Win32_OperatingSystem
.\Test-WMIConnection.ps1 -ComputerName SERVER01 -TestQuery Win32_ComputerSystem
```

## Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-ComputerName` | Yes | Name or IP address of the remote computer |
| `-Credential` | No | PSCredential object (prompts if not provided) |
| `-EnableFirewall` | No | Switch to enable WMI firewall rules remotely |
| `-TestQuery` | No | WMI class to query (default: Win32_SystemEnclosure) |

## Common WMI Issues and Solutions

### 1. Firewall Blocking WMI

**Symptoms:**
- "The RPC server is unavailable" error
- Connection timeouts
- Access denied errors

**Solution:**
Run the script with `-EnableFirewall` switch, or manually enable firewall rules:

```powershell
# On the target computer, run as Administrator:
netsh advfirewall firewall set rule group="Windows Management Instrumentation (WMI)" new enable=yes
```

### 2. WMI Service Not Running

**Symptoms:**
- "Invalid class" errors
- Service unavailable errors

**Solution:**
```powershell
# Check WMI service status
Get-Service -Name Winmgmt -ComputerName SERVER01

# Start WMI service (requires PSRemoting or remote access)
Start-Service -Name Winmgmt
```

### 3. Insufficient Permissions

**Symptoms:**
- "Access denied" errors
- Authentication failures

**Solution:**
- Ensure credentials have local administrator rights on target computer
- Verify user is in appropriate WMI security groups
- Check UAC settings on target computer

### 4. DCOM Configuration Issues

**Symptoms:**
- DCOM errors in Event Viewer
- Random connection failures

**Solution:**
```powershell
# Verify DCOM settings
dcomcnfg

# Navigate to: Component Services > Computers > My Computer
# Right-click > Properties > Default Properties
# Ensure "Enable Distributed COM" is checked
```

## Required Firewall Rules

WMI requires the following firewall rules to be enabled:

### Windows Firewall Rules

```powershell
# Enable WMI-In rules
Enable-NetFirewallRule -DisplayGroup "Windows Management Instrumentation (WMI)"

# Or manually enable these specific rules:
# - WMI-RPCSS-In-TCP
# - WMI-WINMGMT-In-TCP
# - WMI-ASYNC-In-TCP
```

### Ports Required

| Port | Protocol | Purpose |
|------|----------|---------|
| 135 | TCP | RPC Endpoint Mapper |
| Dynamic | TCP | WMI/DCOM (typically 49152-65535) |

### Configure Static WMI Port (Optional)

For stricter firewall environments, you can configure WMI to use a static port:

```powershell
# Set WMI to use port 24158 (example)
winmgmt /standalonehost
net stop winmgmt
net start winmgmt

# Configure DCOM port range
netsh int ipv4 set dynamicport tcp start=24159 num=10
```

Then configure firewall:
```powershell
netsh advfirewall firewall add rule name="WMI Static" dir=in action=allow protocol=TCP localport=24158
```

## PowerShell Remoting Requirements

If using the `-EnableFirewall` switch, PowerShell Remoting must be enabled on the target:

```powershell
# On target computer, run as Administrator:
Enable-PSRemoting -Force

# Enable firewall rule for PSRemoting
Enable-NetFirewallRule -DisplayGroup "Windows Remote Management"
```

## Troubleshooting Checklist

- [ ] Target computer is online (`Test-Connection SERVER01`)
- [ ] Credentials have admin rights on target
- [ ] Windows Firewall service is running
- [ ] WMI firewall rules are enabled
- [ ] WMI service (Winmgmt) is running
- [ ] DCOM is enabled
- [ ] No network firewall blocking WMI ports
- [ ] UAC not blocking remote connections

## Advanced Diagnostics

### Test Network Connectivity
```powershell
Test-Connection -ComputerName SERVER01 -Count 4
Test-NetConnection -ComputerName SERVER01 -Port 135
```

### Check WMI Repository Health
```powershell
# On target computer:
winmgmt /verifyrepository
# If corrupt:
winmgmt /salvagerepository
# Or rebuild:
winmgmt /resetrepository
```

### View WMI Logs
```powershell
Get-EventLog -LogName Application -Source "WMI*" -Newest 20
```

### Test WMI Locally First
```powershell
# On target computer, test WMI locally:
Get-WmiObject -Class Win32_OperatingSystem
```

## Security Considerations

- Always use least-privilege credentials when possible
- Consider using PowerShell Remoting with CredSSP for multi-hop scenarios
- Audit WMI access in security-sensitive environments
- Disable WMI firewall rules when not in use on sensitive systems
- Use secure credential storage (don't hardcode passwords)

## Additional Resources

- [WMI Troubleshooting Guide (Microsoft Docs)](https://docs.microsoft.com/en-us/windows/win32/wmisdk/wmi-troubleshooting)
- [Configure Windows Firewall for WMI](https://docs.microsoft.com/en-us/windows/win32/wmisdk/connecting-to-wmi-remotely-starting-with-vista)
- [DCOM Configuration](https://docs.microsoft.com/en-us/windows/win32/wmisdk/securing-a-remote-wmi-connection)

## License

This project is provided as-is for system administration and troubleshooting purposes.

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.
