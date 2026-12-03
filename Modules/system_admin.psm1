<#
.SYNOPSIS
Windows Server administration module for ICTNWK428 Assessment 2.

.DESCRIPTION
Provides functions to automate Active Directory,
DHCP, monitoring, maintenance and Group Policy
administration tasks required for Assessment 2.

.NOTES
Author: Sean Reschke
Module: system_admin.psm1
Assessment: ICTNWK428 Assessment 2
#>

<#
.SYNOPSIS
Records administrative activities to a log file.

.DESCRIPTION
Creates a timestamped entry in a log file for auditing and
troubleshooting purposes. This function is intended to be
called by all Assessment 2 functions to record activities
performed on the server.

.PARAMETER FunctionName
Name of the function performing the activity.

.PARAMETER Message
Description of the action being performed.

.PARAMETER LogPath
Path to the log file.

.EXAMPLE
Write-ActivityLog -FunctionName "Test-Function" `
                  -Message "Connection test started"

#>
function Write-ActivityLog {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$FunctionName,

        [Parameter(Mandatory)]
        [string]$Message,

        [string]$LogPath = "C:\MyLogs\activity.log"
    )

    try {

        $logFolder = Split-Path $LogPath -Parent

        if (-not (Test-Path $logFolder)) {
            New-Item -Path $logFolder `
                     -ItemType Directory `
                     -Force | Out-Null
        }

        $timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

        $logEntry = "$timeStamp | $FunctionName | $Message"

        Add-Content -Path $LogPath -Value $logEntry

        Write-Host $logEntry
    }
    catch {

        Write-Error "Unable to write log entry. $_"

    }
}

<#
.SYNOPSIS
Tests server connectivity and logging functionality.

.DESCRIPTION
Verifies that commands can be executed successfully on the
server and confirms that the activity logging function is
operating correctly.

.EXAMPLE
Test-ServerConnection
#>

function Test-ServerConnection {

    [CmdletBinding()]
    param()

    try {

        Write-ActivityLog `
            -FunctionName "Test-ServerConnection" `
            -Message "Connection test started"

        $ComputerName = $env:COMPUTERNAME

        Write-Output "Connected successfully to $ComputerName"

        Write-ActivityLog `
            -FunctionName "Test-ServerConnection" `
            -Message "Connection test completed successfully"

    }
    catch {

        Write-Error $_

    }

}

<#
.SYNOPSIS
Collects credentials required for Domain Controller operations.

.DESCRIPTION
Collects administrator credentials and the Directory
Services Restore Mode password required for Domain
Controller promotion or demotion operations.

.EXAMPLE
$CredentialBundle = Get-PromotionCredential
#>

function Get-PromotionCredential {

    [CmdletBinding()]
    param()

    try {

        Write-ActivityLog `
            -FunctionName "Get-PromotionCredential" `
            -Message "Credential prompt displayed"

        $Credential = Get-Credential

        $SafeModePassword = Read-Host `
            "Enter the Directory Services Restore Mode password" `
            -AsSecureString

        Write-ActivityLog `
            -FunctionName "Get-PromotionCredential" `
            -Message "Credentials successfully collected"

        return [PSCustomObject]@{
            Credential = $Credential
            SafeModePassword = $SafeModePassword
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Installs the Active Directory Domain Services feature.

.DESCRIPTION
Installs the AD-Domain-Services role and management
tools required for Domain Controller promotion.

.EXAMPLE
Install-ADDSFeature
#>

function Install-ADDSFeature {

    [CmdletBinding()]
    param()

    try {

        Write-ActivityLog `
            -FunctionName "Install-ADDSFeature" `
            -Message "Installing AD DS feature"

        Install-WindowsFeature `
            -Name AD-Domain-Services `
            -IncludeManagementTools

        Write-ActivityLog `
            -FunctionName "Install-ADDSFeature" `
            -Message "AD DS feature installation completed"
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Checks whether Active Directory Domain Services is installed.

.DESCRIPTION
Determines whether the AD-Domain-Services feature is
already installed on the server and returns a Boolean
value indicating the result.

.EXAMPLE
Test-ADDSFeatureInstalled
#>

function Test-ADDSFeatureInstalled {

    [CmdletBinding()]
    param()
    try {
        Write-ActivityLog `
            -FunctionName "Test-ADDSFeatureInstalled" `
            -Message "Checking AD DS feature installation status"

        $Feature = Get-WindowsFeature -Name AD-Domain-Services

        if ($Feature.Installed) {

            Write-ActivityLog `
                -FunctionName "Test-ADDSFeatureInstalled" `
                -Message "AD DS feature is installed"
            return $true
        }
        else {
            Write-ActivityLog `
                -FunctionName "Test-ADDSFeatureInstalled" `
                -Message "AD DS feature is not installed"
            return $false
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Determines whether the server is already a Domain Controller.

.DESCRIPTION
Checks the current server role and returns a Boolean value
indicating whether the server has already been promoted to
a Domain Controller.

.EXAMPLE
Test-DomainController
#>

function Test-DomainController {
    [CmdletBinding()]
    param()

    try {
        Write-ActivityLog `
            -FunctionName "Test-DomainController" `
            -Message "Checking Domain Controller status"

        $ComputerSystem = Get-CimInstance Win32_ComputerSystem

        if ($ComputerSystem.DomainRole -ge 4) {
            Write-ActivityLog `
                -FunctionName "Test-DomainController" `
                -Message "Server is already a Domain Controller"
            return $true
        }
        else {
            Write-ActivityLog `
                -FunctionName "Test-DomainController" `
                -Message "Server is not a Domain Controller"
            return $false
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Retrieves the current domain name from the server.

.DESCRIPTION
Returns the current Active Directory domain name if the
server is joined to a domain. Returns $null if the server
is operating in a workgroup.

.EXAMPLE
Get-CurrentDomain
#>

function Get-CurrentDomain {
    [CmdletBinding()]
    param()
    
    try {
        Write-ActivityLog `
            -FunctionName "Get-CurrentDomain" `
            -Message "Retrieving current domain information"
        
        $ComputerSystem = Get-CimInstance Win32_ComputerSystem
        
        if ($ComputerSystem.PartOfDomain) {
            Write-ActivityLog `
                -FunctionName "Get-CurrentDomain" `
                -Message "Current domain detected: $($ComputerSystem.Domain)"
            return $ComputerSystem.Domain
        }
        else {
            Write-ActivityLog `
                -FunctionName "Get-CurrentDomain" `
                -Message "Server is operating in a workgroup"
            return $null
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Validates the current domain configuration against the
requested domain name.

.DESCRIPTION
Compares the server's current domain configuration with the
requested domain name and returns whether they match.

.PARAMETER CurrentDomain
The domain currently configured on the server.

.PARAMETER DomainName
The domain name requested for the Domain Controller promotion.

.EXAMPLE
Test-DomainConfiguration `
    -CurrentDomain "contoso.local" `
    -DomainName "contoso.local"
#>

function Test-DomainConfiguration {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$CurrentDomain,
        [Parameter(Mandatory)]
        [string]$DomainName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-DomainConfiguration" `
            -Message "Comparing domain configuration"

        if ($CurrentDomain -ieq $DomainName) {
            Write-ActivityLog `
                -FunctionName "Test-DomainConfiguration" `
                -Message "Current domain matches requested domain"
            return $true
        }
        else {
            Write-ActivityLog `
                -FunctionName "Test-DomainConfiguration" `
                -Message "Current domain does not match requested domain"
            return $false
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Requests administrator approval before replacing an
existing domain configuration.

.DESCRIPTION
Prompts the administrator to confirm whether an existing
domain configuration should be replaced by the requested
domain configuration.

.PARAMETER CurrentDomain
Current domain configured on the server.

.PARAMETER DomainName
Requested domain name for promotion.

.EXAMPLE
Confirm-DomainReplacement `
    -CurrentDomain "contoso.local" `
    -DomainName "SRmicksandmacks.local"
#>

function Confirm-DomainReplacement {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$CurrentDomain,
        [Parameter(Mandatory)]
        [string]$DomainName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Confirm-DomainReplacement" `
            -Message "Replacement approval requested"
        Write-Host "Existing Domain: $CurrentDomain" `
            -ForegroundColor Yellow
        Write-Host "Requested Domain: $DomainName" `
            -ForegroundColor Yellow
        Write-Host "WARNING: Existing Active Directory configuration will be removed." `
            -ForegroundColor Red
        Write-Host "WARNING: Server restart may be required." `
            -ForegroundColor Red
        $Confirmation = Read-Host `
            "Replace the existing domain configuration? (Y/N)"

        if ($Confirmation -match '^[Yy]$') {
            Write-ActivityLog `
                -FunctionName "Confirm-DomainReplacement" `
                -Message "Replacement approved by administrator"
            return $true
        }
        else {
            Write-ActivityLog `
                -FunctionName "Confirm-DomainReplacement" `
                -Message "Replacement denied by administrator"
            return $false
        }
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Promotes the server to a Domain Controller.

.DESCRIPTION
Creates a new Active Directory forest using the supplied
domain name and installs the required DNS services.

.PARAMETER DomainName
Domain name to be created.

.PARAMETER Credential
Administrative credential used during promotion.

.EXAMPLE
Promote-DomainController `
    -DomainName "SRmicksandmacks.local" `
    -Credential $Credential
#>

function Promote-DomainController {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$DomainName,

        [Parameter(Mandatory)]
        [PSCredential]$Credential,

        [Parameter(Mandatory)]
        [SecureString]$SafeModePassword

    )
    try {
        Write-ActivityLog `
            -FunctionName "Promote-DomainController" `
            -Message "Domain Controller promotion started"

        Install-ADDSForest `
            -DomainName $DomainName `
            -SafeModeAdministratorPassword $SafeModePassword `
            -Force

        Write-ActivityLog `
            -FunctionName "Promote-DomainController" `
            -Message "Domain Controller promotion completed"
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Demotes an existing Domain Controller.

.DESCRIPTION
Removes Active Directory Domain Services from the
server so that a replacement domain configuration
can be deployed.

.EXAMPLE
Remove-DomainController
#>

function Remove-DomainController {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [SecureString]$SafeModePassword
    )

    try {
        Write-ActivityLog `
            -FunctionName "Remove-DomainController" `
            -Message "Domain Controller demotion started"

        Uninstall-ADDSDomainController `
            -DemoteOperationMasterRole `
            -RemoveApplicationPartitions `
            -LocalAdministratorPassword $SafeModePassword `
            -IgnoreLastDCInDomainMismatch `
            -IgnoreLastDnsServerForZone `
            -LastDomainControllerInDomain `
            -Force

        Write-ActivityLog `
            -FunctionName "Remove-DomainController" `
            -Message "Domain Controller demotion completed"
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Promotes a Windows Server 2022 server to a Domain Controller.

.DESCRIPTION
Validates the current Active Directory state, installs
required Active Directory Domain Services components if
necessary, and promotes the server using the specified
domain name.

.PARAMETER DomainName
Domain name to be created during promotion.

.EXAMPLE
Install-DomainController -DomainName "SRmicksandmacks.local"

.NOTES
Future Improvement:
Support automatic demotion and reconfiguration of an
existing domain when approved by the administrator.
#>

function Install-DomainController {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$DomainName

    )

    try {

        Write-ActivityLog `
            -FunctionName "Install-DomainController" `
            -Message "Domain controller promotion started"

        $CredentialBundle = Get-PromotionCredential

        # Check if AD DS feature is installed
        # Install AD DS feature if required
        $ADDSInstalled = Test-ADDSFeatureInstalled
        if (-not $ADDSInstalled) {
            Install-ADDSFeature
        }

        # Determine whether server is already a Domain Controller
        $IsDomainController = Test-DomainController
       
        if ($IsDomainController) {

            Write-ActivityLog `
                -FunctionName "Install-DomainController" `
                -Message "Domain Controller already exists. Use Remove-DomainController if replacement is required."

            Write-Warning "A Domain Controller already exists."
            Write-Warning "Use Remove-DomainController to remove the existing domain configuration before attempting a new installation."

            return
        }

        Promote-DomainController `
            -DomainName $DomainName `
            -Credential $CredentialBundle.Credential `
            -SafeModePassword $CredentialBundle.SafeModePassword

                # Promote server to Domain Controller

        Write-ActivityLog `
            -FunctionName "Install-DomainController" `
            -Message "Domain controller promotion completed successfully"
    }

    catch {

        Write-Error $_

    }

}

<#
.SYNOPSIS
Establishes a reusable remote PowerShell session.

.DESCRIPTION
Validates connectivity to a target computer, obtains
credentials, creates a PowerShell session, validates
the session and stores it for reuse by other functions
in the system_admin module.

.PARAMETER ComputerName
Target computer name or IP address.

.EXAMPLE
Connect-RemoteServer `
    -ComputerName "SERVER1"
#>

function Connect-RemoteServer {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ComputerName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Connect-RemoteServer" `
            -Message "Remote connection process started"

        $Reachable = Test-ComputerReachable `
            -ComputerName $ComputerName

        if (-not $Reachable) {
            Write-Error "$ComputerName is unreachable."
            return
        }

        $Credential = Get-StoredCredential

        $Session = New-RemoteSession `
            -ComputerName $ComputerName `
            -Credential $Credential

        if (-not $Session) {
            Write-Error "Failed to create PowerShell session."
            return
        }

        $SessionValid = Test-RemoteSession `
            -Session $Session

        if (-not $SessionValid) {
            Remove-PSSession $Session
            Write-Error "Remote session validation failed."
            return
        }
        Write-ActivityLog `
            -FunctionName "Connect-RemoteServer" `
            -Message "Remote connection established"
        return $Session
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Retrieves a stored credential or prompts the user
to create one.

.DESCRIPTION
Returns an existing credential if one has already
been stored. If no credential exists, the user is
prompted and the credential is stored for future use.

.EXAMPLE
$Credential = Get-StoredCredential
#>

function Get-StoredCredential {

    [CmdletBinding()]
    param()

    try {
        if ($Script:ITWorksCredential) {
            return $Script:ITWorksCredential
        }
        Write-ActivityLog `
            -FunctionName "Get-StoredCredential" `
            -Message "Prompting for credentials"

        $Script:ITWorksCredential = Get-Credential

        return $Script:ITWorksCredential
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Tests whether a target computer is reachable.

.DESCRIPTION
Performs a connectivity test against a target
computer before attempting to establish a
PowerShell remote session.

.PARAMETER ComputerName
Target computer name or IP address.

.EXAMPLE
Test-ComputerReachable `
    -ComputerName "SERVER1"
#>

function Test-ComputerReachable {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$ComputerName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-ComputerReachable" `
            -Message "Testing connectivity to $ComputerName"

        $Reachable = Test-Connection `
            -ComputerName $ComputerName `
            -Count 1 `
            -Quiet

        if ($Reachable) {
            Write-ActivityLog `
                -FunctionName "Test-ComputerReachable" `
                -Message "$ComputerName is reachable"
            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-ComputerReachable" `
            -Message "$ComputerName is unreachable"

        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Creates a remote PowerShell session.

.DESCRIPTION
Creates and returns a reusable PowerShell session
to a target computer.

.PARAMETER ComputerName
Target computer name or IP address.

.PARAMETER Credential
Credential used to establish the session.

.EXAMPLE
New-RemoteSession `
    -ComputerName "SERVER1" `
    -Credential $Credential
#>

function New-RemoteSession {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$ComputerName,

        [Parameter(Mandatory)]
        [PSCredential]$Credential
    )
    try {
        Write-ActivityLog `
            -FunctionName "New-RemoteSession" `
            -Message "Creating PowerShell session to $ComputerName"

        $Session = New-PSSession `
            -ComputerName $ComputerName `
            -Credential $Credential `
            -ErrorAction Stop

        if (-not $Session) {
            throw "Failed to create PowerShell session."
        }
        Write-ActivityLog `
            -FunctionName "New-RemoteSession" `
            -Message "PowerShell session created successfully"

        return $Session
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Validates and stores a PowerShell remote session.

.DESCRIPTION
Tests a PowerShell session by executing a command on the
target computer. If validation is successful, the session
is stored for reuse by other functions within the
system_admin module.

.PARAMETER Session
PowerShell session object to validate and store.

.EXAMPLE
Test-RemoteSession `
    -Session $Session
#>

function Test-RemoteSession {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [System.Management.Automation.Runspaces.PSSession]
        $Session
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-RemoteSession" `
            -Message "Testing remote session"

        $ComputerName = Invoke-Command `
            -Session $Session `
            -ScriptBlock {$env:COMPUTERNAME}

        if ($ComputerName) {

            Write-ActivityLog `
                -FunctionName "Test-RemoteSession" `
                -Message "Session validated successfully against $ComputerName"

            $Script:ITWorksSession = $Session
            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-RemoteSession" `
            -Message "Session validation failed"

        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Executes a function on a remote computer using a stored
PowerShell session.

.DESCRIPTION
Uses the stored PowerShell session and current module
contents to execute a specified function on a remote
computer. This function centralises remoting logic so
other controller functions can focus on business logic.

.PARAMETER FunctionName
Name of the function to execute remotely.

.PARAMETER ModulePath
Path to the system_admin.psm1 module.

.PARAMETER ArgumentList
Arguments to pass to the remote function.

.EXAMPLE
Invoke-RemoteFunction `
    -FunctionName "Test-ServerConnection"

.EXAMPLE
Invoke-RemoteFunction `
    -FunctionName "Install-DomainController" `
    -ArgumentList @("SRmicksandmacks.local")
#>

function Invoke-RemoteFunction {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$FunctionName,

        [string]$ModulePath = "C:\NWK428_A2\Modules\system_admin.psm1",

        [object[]]$ArgumentList
    )
    try {
        Write-ActivityLog `
            -FunctionName "Invoke-RemoteFunction" `
            -Message "Executing remote function: $FunctionName"

        if (-not $Script:ITWorksSession) {
            throw "No active remote session found. Run Connect-RemoteServer first."
        }

        $ModuleContent = Get-Content `
            -Path $ModulePath `
            -Raw

        $Result = Invoke-Command `
            -Session $Script:ITWorksSession `
            -ScriptBlock {
                param(
                    $Code,
                    $RemoteFunctionName,
                    $RemoteArgumentList
                )
                Invoke-Expression $Code
                & $RemoteFunctionName @RemoteArgumentList
            } `
            -ArgumentList $ModuleContent,
                          $FunctionName,
                          $ArgumentList
        Write-ActivityLog `
            -FunctionName "Invoke-RemoteFunction" `
            -Message "Remote function completed: $FunctionName"
        return $Result
    }
    catch {
        Write-Error $_
    }
}