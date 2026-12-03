# =====================================================
# SYSTEM ADMIN CONTROLLER
# ICTNWK428 Assessment 2
# =====================================================

# Refresh module

$ModuleContent = Get-Content `
    "C:\NWK428_A2\Modules\system_admin.psm1" `
    -Raw

# =====================================================
# Connect to Server
# =====================================================

Connect-RemoteServer `
    -ComputerName "SERVER1"

# SRmicksandmacks\Administrator
# Password1

# =====================================================
# Milestone 2 - Test Function
# =====================================================

Invoke-RemoteFunction `
    -FunctionName "Test-ServerConnection"

# =====================================================
# Milestone 3 - Domain Controller Promotion
# =====================================================

Invoke-RemoteFunction `
    -FunctionName "Install-DomainController" `
    -ArgumentList @("SRmicksandmacks.local")

# =====================================================
# Milestone 5 - OU Provisioning
# =====================================================

Invoke-RemoteFunction `
    -FunctionName "Add-NewADOU"

# =====================================================
# Milestone 6 - User Provisioning
# =====================================================

$UserImportData = Get-UserImportData `
    -CsvPath "C:\NWK428_A2\supportingFiles\admin_user.csv"

Invoke-RemoteFunction `
    -FunctionName "Add-NewADUsers" `
    -ArgumentList @(
        $UserImportData
    )

$UserImportData = Get-UserImportData `
    -CsvPath "C:\NWK428_A2\supportingFiles\floor_users.csv"

Invoke-RemoteFunction `
    -FunctionName "Add-NewADUsers" `
    -ArgumentList @(
        $UserImportData
    )

$UserImportData = Get-UserImportData `
    -CsvPath "C:\NWK428_A2\supportingFiles\hr_users.csv"

Invoke-RemoteFunction `
    -FunctionName "Add-NewADUsers" `
    -ArgumentList @(
        $UserImportData
    )

# controller function automatically adjusts to csv file name 

# =====================================================
# Milestone 7 - Domain Join
# =====================================================

Invoke-RemoteFunction `
 -FunctionName "Add-ComputerToDomain" `
 -ArgumentList @(
    "192.168.20.102",
    "SRmicksandmacks.local"
 )

# Notes:
# Prompts expected:
# 1.
# SRmicksandmacks\Administrator
# Password1
# 
# (Connect-RemoteServer credential)
# 
# 2.
# W11CLIENT1\Administrator
# <local administrator password>
# Password1
# 
# (Target computer credential)


# A target computer may be specified using either:
# - Computer Name (recommended)
# - IPv4 Address
#
# Discovery of unmanaged systems was considered during
# development but was intentionally excluded from scope.
# The assessment environment assumes the target system
# is already known by the administrator.

# =====================================================
# Milestone 8 - DHCP Configuration
# =====================================================


Invoke-RemoteFunction `
 -FunctionName "Configure-DHCP" `
 -ArgumentList @(
	"MickAndMacksScope",
	"10.1.1.10",
	"10.1.1.254",
	"255.255.255.0",
	"Server1.SRmicksandmacks.local",
	"192.168.20.3"
 )

# =====================================================
# Validation Commands
# =====================================================

Invoke-Command `
    -Session $Script:ITWorksSession `
    -ScriptBlock {

        Get-ADDomain

    }

Invoke-Command `
    -Session $Script:ITWorksSession `
    -ScriptBlock {

        Get-ADOrganizationalUnit -Filter *

    }

Invoke-Command `
    -Session $Script:ITWorksSession `
    -ScriptBlock {

        Get-ADUser -Filter *

    }