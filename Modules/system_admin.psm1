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
                if ($RemoteArgumentList) {
                    & $RemoteFunctionName @RemoteArgumentList
                }
                else {
                    & $RemoteFunctionName
                }
            } `
            -ArgumentList `
                $ModuleContent,
                $FunctionName,
                $ArgumentList `
            -ErrorAction Stop
        if ($null -eq $Result) {
            Write-ActivityLog `
                -FunctionName "Invoke-RemoteFunction" `
                -Message "Remote function returned null: $FunctionName"
            return $false
        }
        if ($Result -eq $false) {
            Write-ActivityLog `
                -FunctionName "Invoke-RemoteFunction" `
                -Message "Remote function failed: $FunctionName"
            return $false
        }
        Write-ActivityLog `
            -FunctionName "Invoke-RemoteFunction" `
            -Message "Remote function completed successfully: $FunctionName"
        return $Result
    }
    catch {
        Write-ActivityLog `
            -FunctionName "Invoke-RemoteFunction" `
            -Message "Remote function failed: $FunctionName"
        Write-Error $_
        return $false
    }
}

<#
.SYNOPSIS
Checks whether an Organizational Unit already exists.

.DESCRIPTION
Validates whether a specified Organizational Unit
exists in Active Directory before attempting to
create it.

.PARAMETER OUName
Name of the Organizational Unit.

.EXAMPLE
Test-OUExists `
    -OUName "Admin"
#>

function Test-OUExists {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$OUName

    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-OUExists" `
            -Message "Checking if OU exists: $OUName"

        $OU = Get-ADOrganizationalUnit `
            -Filter "Name -eq '$OUName'" `
            -ErrorAction SilentlyContinue

        if ($OU) {
            Write-ActivityLog `
                -FunctionName "Test-OUExists" `
                -Message "OU exists: $OUName"

            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-OUExists" `
            -Message "OU does not exist: $OUName"

        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Creates a new Organizational Unit in Active Directory.

.DESCRIPTION
Creates a specified Organizational Unit if it does not
already exist.

.PARAMETER OUName
Name of the Organizational Unit to create.

.EXAMPLE
New-OU `
    -OUName "Admin"
#>

function New-OU {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$OUName
    )
    try {
        Write-ActivityLog `
            -FunctionName "New-OU" `
            -Message "Creating OU: $OUName"

        # Assessment lab environment this is so i can test and retest
        New-ADOrganizationalUnit `
            -Name $OUName `          
            -ProtectedFromAccidentalDeletion $false

        Write-ActivityLog `
            -FunctionName "New-OU" `
            -Message "OU created successfully: $OUName"

        return $true
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Creates the standard Organizational Units required by
Mick And Macks Pies.

.DESCRIPTION
Validates whether required Organizational Units exist
and creates any missing Organizational Units.

.EXAMPLE
Add-NewADOU
#>

function Add-NewADOU {

    try {
        Write-ActivityLog `
            -FunctionName "Add-NewADOU" `
            -Message "OU provisioning started"

        $OrganizationalUnits = @(
            "Admin",
            "Floor",
            "HR"
        )
        foreach ($OUName in $OrganizationalUnits) {
            $OUExists = Test-OUExists `
                -OUName $OUName
            if (-not $OUExists) {
                New-OU `
                    -OUName $OUName
            }
            else {
                Write-ActivityLog `
                    -FunctionName "Add-NewADOU" `
                    -Message "OU already exists: $OUName"
            }
        }
        Write-ActivityLog `
            -FunctionName "Add-NewADOU" `
            -Message "OU provisioning completed"
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Validates that a user CSV file exists.

.DESCRIPTION
Checks whether the specified CSV file is available
before attempting to import user data.

.PARAMETER CsvPath
Path to the CSV file.

.EXAMPLE
Test-CSVPath `
    -CsvPath "C:\NWK428_A2\supportingFiles\admin_user.csv"
#>

function Test-CSVPath {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$CsvPath
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-CSVPath" `
            -Message "Validating CSV file: $CsvPath"
        if (Test-Path $CsvPath) {
            Write-ActivityLog `
                -FunctionName "Test-CSVPath" `
                -Message "CSV file found"
            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-CSVPath" `
            -Message "CSV file not found"
        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Imports user information from a CSV file.

.DESCRIPTION
Imports user records from a CSV file for processing by
the Add-NewADUsers function.

.PARAMETER CsvPath
Path to the user CSV file.

.EXAMPLE
Import-UserCSV `
    -CsvPath "C:\NWK428_A2\supportingFiles\admin_user.csv"
#>

function Import-UserCSV {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$CsvPath

    )
    try {
        Write-ActivityLog `
            -FunctionName "Import-UserCSV" `
            -Message "Importing users from $CsvPath"
        $UserData = Import-Csv `
            -Path $CsvPath
        Write-ActivityLog `
            -FunctionName "Import-UserCSV" `
            -Message "$($UserData.Count) user records imported"
        return $UserData
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Checks whether an Active Directory user already exists.

.DESCRIPTION
Validates whether a user account already exists in
Active Directory before attempting account creation.

.PARAMETER FirstName
User first name.

.PARAMETER LastName
User last name.

.PARAMETER SamAccountName
User logon name.

.EXAMPLE
Test-ADUserExists `
    -FirstName "Brylee" `
    -LastName "Buck" `
    -SamAccountName "Brylee.Buck"
#>

function Test-ADUserExists {
    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$SamAccountName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-ADUserExists" `
            -Message "Checking user: $SamAccountName"

        $User = Get-ADUser `
            -Filter "SamAccountName -eq '$SamAccountName'" `
            -ErrorAction SilentlyContinue

        if ($User) {
            Write-ActivityLog `
                -FunctionName "Test-ADUserExists" `
                -Message "User exists: $SamAccountName"
            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-ADUserExists" `
            -Message "User does not exist: $SamAccountName"
        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Creates a new Active Directory user account.

.DESCRIPTION
Creates a new Active Directory user account and places
the account into the specified Organizational Unit.

.PARAMETER FirstName
User first name.

.PARAMETER LastName
User last name.

.PARAMETER OUName
Target Organizational Unit.

.EXAMPLE
New-ADUserAccount `
    -FirstName "Brylee" `
    -LastName "Buck" `
    -OUName "Admin"
#>

function New-ADUserAccount {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$FirstName,

        [Parameter(Mandatory)]
        [string]$LastName,

        [Parameter(Mandatory)]
        [string]$OUName
    )
    try {
        $SamAccountName = "$FirstName.$LastName"

        Write-ActivityLog `
            -FunctionName "New-ADUserAccount" `
            -Message "Creating user: $SamAccountName"

        $OUPath = "OU=$OUName,DC=SRmicksandmacks,DC=local"

        $Password = ConvertTo-SecureString `
            "Password1" `
            -AsPlainText `
            -Force

        New-ADUser `
            -Name "$FirstName $LastName" `
            -GivenName $FirstName `
            -Surname $LastName `
            -SamAccountName $SamAccountName `
            -UserPrincipalName "$SamAccountName@SRmicksandmacks.local" `
            -Path $OUPath `
            -AccountPassword $Password `
            -Enabled $true

        Write-ActivityLog `
            -FunctionName "New-ADUserAccount" `
            -Message "User created successfully: $SamAccountName"

        return $true
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Prepares user import data for Active Directory provisioning.

.DESCRIPTION
Validates a CSV file, imports the user records and
automatically determines the target Organizational Unit
name from the CSV filename.

.PARAMETER CsvPath
Path to the user CSV file.

.EXAMPLE
Get-UserImportData `
    -CsvPath "C:\NWK428_A2\supportingFiles\admin_user.csv"

.EXAMPLE
Get-UserImportData `
    -CsvPath "C:\NWK428_A2\supportingFiles\floor_users.csv"
#>

function Get-UserImportData {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$CsvPath
    )
    try {
        Write-ActivityLog `
            -FunctionName "Get-UserImportData" `
            -Message "Preparing import data from $CsvPath"

        $CsvExists = Test-CSVPath `
            -CsvPath $CsvPath

        if (-not $CsvExists) {
            Write-Error "CSV file not found."
            return
        }
        $UserData = Import-UserCSV `
            -CsvPath $CsvPath
        $FileName = [System.IO.Path]::GetFileNameWithoutExtension($CsvPath)
        $OUName = ($FileName -replace '_users?', '')
        $OUName = (Get-Culture).TextInfo.ToTitleCase($OUName.ToLower())
        $UserImport = @{
            UserData = $UserData
            OUName = $OUName
        }

        Write-ActivityLog `
            -FunctionName "Get-UserImportData" `
            -Message "Import data prepared for OU: $OUName"
        return $UserImport
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Creates Active Directory users from a CSV file.

.DESCRIPTION
Imports user information from a CSV file, validates
whether user accounts already exist and creates any
missing user accounts in the specified Organizational Unit.

.PARAMETER CsvPath
Path to the user CSV file.

.PARAMETER OUName
Target Organizational Unit.

.EXAMPLE
Add-NewADUsers `
    -CsvPath "C:\NWK428_A2\supportingFiles\admin_user.csv" `
    -OUName "Admin"
#>

function Add-NewADUsers {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable]$UserImport
    )
    try {
        $UserData = $UserImport.UserData
        $OUName = $UserImport.OUName

        Write-ActivityLog `
            -FunctionName "Add-NewADUsers" `
            -Message "Validating target OU: $OUName"

        $OUExists = Test-OUExists `
            -OUName $OUName

        if (-not $OUExists) {
            Write-ActivityLog `
                -FunctionName "Add-NewADUsers" `
                -Message "Target OU does not exist: $OUName"
            Write-Error "Target OU '$OUName' does not exist."
            return
        }

        Write-ActivityLog `
            -FunctionName "Add-NewADUsers" `
            -Message "User provisioning started for $OUName"

        foreach ($User in $UserData) {
            $FirstName = $User.FirstName
            $LastName = $User.LastName
            $SamAccountName = "$FirstName.$LastName"
            $UserExists = Test-ADUserExists `
                -SamAccountName $SamAccountName

            if (-not $UserExists) {
                New-ADUserAccount `
                    -FirstName $FirstName `
                    -LastName $LastName `
                    -OUName $OUName
            }
            else {
                Write-ActivityLog `
                    -FunctionName "Add-NewADUsers" `
                    -Message "User already exists: $SamAccountName"
            }
        }
        Write-ActivityLog `
            -FunctionName "Add-NewADUsers" `
            -Message "User provisioning completed for $OUName"
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Validates that the Active Directory domain is available.

.DESCRIPTION
Checks whether the target domain is available and can
be contacted before attempting to join a computer to
the domain.

.PARAMETER DomainName
Name of the target Active Directory domain.

.EXAMPLE
Test-DomainAvailability `
    -DomainName "SRmicksandmacks.local"
#>

function Test-DomainAvailability {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$DomainName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-DomainAvailability" `
            -Message "Checking domain availability: $DomainName"

        $Domain = Get-ADDomain `
            -Identity $DomainName `
            -ErrorAction SilentlyContinue

        if ($Domain) {
            Write-ActivityLog `
                -FunctionName "Test-DomainAvailability" `
                -Message "Domain is available: $DomainName"

            return $true
        }
        Write-ActivityLog `
            -FunctionName "Test-DomainAvailability" `
            -Message "Domain is unavailable: $DomainName"
        return $false
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Joins a computer to the Active Directory domain.

.DESCRIPTION
Uses administrator credentials to join a specified
computer to the Active Directory domain.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.PARAMETER Credential
Credential used for the domain join operation.

.EXAMPLE
Join-ComputerToDomain `
    -ComputerName "W11CLIENT" `
    -Credential $Credential
#>

function Join-ComputerToDomain {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$ComputerName,

        [Parameter(Mandatory)]
        [string]$DomainName,

        [Parameter(Mandatory)]
        [PSCredential]$DomainCredential,

        [Parameter(Mandatory)]
        [PSCredential]$LocalCredential
    )
    try {
        Write-ActivityLog `
            -FunctionName "Join-ComputerToDomain" `
            -Message "Joining $ComputerName to domain $DomainName"
        Add-Computer `
            -ComputerName $ComputerName `
            -DomainName $DomainName `
            -Credential $DomainCredential `
            -LocalCredential $LocalCredential `
            -Restart `
            -Force `
            -ErrorAction Stop
        Write-ActivityLog `
            -FunctionName "Join-ComputerToDomain" `
            -Message "$ComputerName joined to domain successfully"
        return $true
    }
    catch {
        Write-ActivityLog `
            -FunctionName "Join-ComputerToDomain" `
            -Message "Domain join failed for $ComputerName"
        Write-Error $_
        return $false
    }
}

<#
.SYNOPSIS
Joins a computer to an Active Directory domain.

.DESCRIPTION
Validates connectivity to the target computer and the
target domain before joining the computer to the
specified Active Directory domain.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.PARAMETER DomainName
Name of the target Active Directory domain.

.EXAMPLE
Add-ComputerToDomain `
    -ComputerName "W11CLIENT" `
    -DomainName "SRmicksandmacks.local"

.EXAMPLE
Add-ComputerToDomain `
    -ComputerName "192.168.20.102" `
    -DomainName "SRmicksandmacks.local"
#>

function Add-ComputerToDomain {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$ComputerName,

        [Parameter(Mandatory)]
        [string]$DomainName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Add-ComputerToDomain" `
            -Message "Domain join started for $ComputerName"
        $ComputerReachable = Test-ComputerReachable `
            -ComputerName $ComputerName
        if (-not $ComputerReachable) {
            Write-ActivityLog `
                -FunctionName "Add-ComputerToDomain" `
                -Message "Computer unreachable: $ComputerName"
            Write-Error "Target computer '$ComputerName' is unreachable."
            return $false
        }
        $DomainAvailable = Test-DomainAvailability `
            -DomainName $DomainName
        if (-not $DomainAvailable) {
            Write-ActivityLog `
                -FunctionName "Add-ComputerToDomain" `
                -Message "Domain unavailable: $DomainName"
            Write-Error "Target domain '$DomainName' is unavailable."
            return $false
        }
        $DomainCredential = Get-Credential

        Write-Host `
            "Enter DOMAIN credentials for domain join." `
            -ForegroundColor Yellow

        $LocalCredential = Get-TargetComputerCredential `
            -ComputerName $ComputerName
        $JoinSuccess = Join-ComputerToDomain `
            -ComputerName $ComputerName `
            -DomainName $DomainName `
            -DomainCredential $DomainCredential `
            -LocalCredential $LocalCredential
        if (-not $JoinSuccess) {
            Write-ActivityLog `
                -FunctionName "Add-ComputerToDomain" `
                -Message "Domain join failed for $ComputerName"
            return $false
        }
        Write-ActivityLog `
            -FunctionName "Add-ComputerToDomain" `
            -Message "Domain join completed for $ComputerName"
        return $true
    }
    catch {
        Write-ActivityLog `
            -FunctionName "Add-ComputerToDomain" `
            -Message "Domain join failed for $ComputerName"
        Write-Error $_
        return $false
    }
}

function Get-TargetComputerCredential {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$ComputerName
    )
    try {
        Write-Host `
            "Enter LOCAL Administrator credentials for $ComputerName" `
            -ForegroundColor Yellow
        Write-Host `
            "Do NOT enter domain credentials." `
            -ForegroundColor Yellow
        Write-Host `
            "Example: $ComputerName\Administrator" `
            -ForegroundColor Yellow
        return Get-Credential
    }
    catch {
        Write-Error $_
    }
}

<#
.SYNOPSIS
Retrieves the domain membership status of a target computer.

.DESCRIPTION
Determines whether a computer is currently joined to a
domain and returns the detected domain information for
validation prior to domain join operations.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.EXAMPLE
Test-ComputerDomainStatus `
    -ComputerName "W11CLIENT"

.EXAMPLE
Test-ComputerDomainStatus `
    -ComputerName "192.168.20.102"
#>

function Test-ComputerDomainStatus {

    [CmdletBinding()]
    param(

        [Parameter(Mandatory)]
        [string]$ComputerName
    )
    try {
        Write-ActivityLog `
            -FunctionName "Test-ComputerDomainStatus" `
            -Message "Checking domain membership for $ComputerName"

        $ComputerSystem = Get-CimInstance `
            -ClassName Win32_ComputerSystem `
            -ComputerName $ComputerName `
            -ErrorAction Stop

        $ComputerStatus = [PSCustomObject]@{
            ComputerName = $ComputerSystem.Name
            Domain = $ComputerSystem.Domain
            PartOfDomain = $ComputerSystem.PartOfDomain
        }
        if ($ComputerSystem.PartOfDomain) {
            Write-ActivityLog `
                -FunctionName "Test-ComputerDomainStatus" `
                -Message "$($ComputerSystem.Name) is joined to domain $($ComputerSystem.Domain)"
        }
        else {
            Write-ActivityLog `
                -FunctionName "Test-ComputerDomainStatus" `
                -Message "$($ComputerSystem.Name) is not joined to a domain"
        }
        return $ComputerStatus
    }
    catch {
        Write-ActivityLog `
            -FunctionName "Test-ComputerDomainStatus" `
            -Message "Failed to retrieve domain membership for $ComputerName"
        Write-Error $_
        return $false
    }
}

<#
.SYNOPSIS
Checks whether the DHCP Server feature is installed.

.DESCRIPTION
Determines whether the DHCP Server feature is currently
installed on the server and returns a Boolean value
indicating the result.

.EXAMPLE
Test-DHCPInstalled
#>

function Test-DHCPInstalled {

	[CmdletBinding()]
	param()

	try {
		Write-ActivityLog `
			-FunctionName "Test-DHCPInstalled" `
			-Message "Checking DHCP Server installation status"
		$Feature = Get-WindowsFeature `
			-Name DHCP
		if ($Feature.Installed) {
			Write-ActivityLog `
				-FunctionName "Test-DHCPInstalled" `
				-Message "DHCP Server feature is installed"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-DHCPInstalled" `
				-Message "DHCP Server feature is not installed"
			return $false
		}
	}
    catch {
    Write-ActivityLog `
        -FunctionName "Test-DHCPInstalled" `
        -Message "Failed to retrieve DHCP installation status"
    Write-Error $_
    return $false
    }
}


<#

.SYNOPSIS
Installs the DHCP Server feature.

.DESCRIPTION
Installs the DHCP Server role and management tools
required to configure and manage DHCP services on
Windows Server 2022.

.EXAMPLE
Install-DHCPFeature

#>

function Install-DHCPFeature {

	[CmdletBinding()]
	param()

	try {
		Write-ActivityLog `
			-FunctionName "Install-DHCPFeature" `
			-Message "Installing DHCP Server feature"
		Install-WindowsFeature `
			-Name DHCP `
			-IncludeManagementTools
		Write-ActivityLog `
			-FunctionName "Install-DHCPFeature" `
			-Message "DHCP Server feature installation completed"
	}
    catch {
    Write-ActivityLog `
        -FunctionName "Install-DHCPFeature" `
        -Message "DHCP Server feature installation failed"
    Write-Error $_
    return $false
    }
}

<#
.SYNOPSIS
Authorizes the DHCP Server.

.DESCRIPTION
Authorizes the DHCP Server in Active Directory so
that DHCP services can be managed and distributed
within the domain environment.

.PARAMETER DnsName
DNS name of the DHCP Server.

.PARAMETER IPAddress
IP address of the DHCP Server.

.EXAMPLE
Add-DHCPAuthorization `
 -DnsName "Server1.SRmicksandmacks.local" `
 -IPAddress "192.168.20.3"
#>

function Add-DHCPAuthorization {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[string]$DnsName,
		[Parameter(Mandatory)]
		[string]$IPAddress

	)
	try {
		Write-ActivityLog `
			-FunctionName "Add-DHCPAuthorization" `
			-Message "Authorizing DHCP Server"
		Add-DhcpServerInDC `
			-DnsName $DnsName `
			-IPAddress $IPAddress
		Write-ActivityLog `
			-FunctionName "Add-DHCPAuthorization" `
			-Message "DHCP Server authorization completed"
	}
    catch {
    Write-ActivityLog `
        -FunctionName "Add-DHCPAuthorization" `
        -Message "DHCP Server authorization failed"
    Write-Error $_
    return $false
    }
}

<#

.SYNOPSIS

Checks whether the DHCP Server is authorized.

.DESCRIPTION

Determines whether the DHCP Server has been authorized
in Active Directory and returns a Boolean value
indicating the result.

.EXAMPLE

Test-DHCPAuthorized

#>

function Test-DHCPAuthorized {

	[CmdletBinding()]

	param()

	try {

		Write-ActivityLog `
			-FunctionName "Test-DHCPAuthorized" `
			-Message "Checking DHCP Server authorization status"

		$DHCPServer = Get-DhcpServerInDC

		if ($DHCPServer) {

			Write-ActivityLog `
				-FunctionName "Test-DHCPAuthorized" `
				-Message "DHCP Server is authorized"
			return $true

		}

		else {

			Write-ActivityLog `
				-FunctionName "Test-DHCPAuthorized" `
				-Message "DHCP Server is not authorized"
			return $false

		}

	}

    catch {
    Write-ActivityLog `
        -FunctionName "Test-DHCPAuthorized" `
        -Message "Failed to retrieve DHCP authorization status"
    Write-Error $_
    return $false
    }

}

<#

.SYNOPSIS

Checks whether a DHCP scope already exists.

.DESCRIPTION

Determines whether a DHCP IPv4 scope is currently
configured on the server and returns a Boolean
value indicating the result.

.EXAMPLE

Test-DHCPScopeExists

#>

function Test-DHCPScopeExists {

	[CmdletBinding()]
	param()

	try {
		Write-ActivityLog `
			-FunctionName "Test-DHCPScopeExists" `
			-Message "Checking DHCP scope configuration"
		$Scope = Get-DhcpServerv4Scope
		if ($Scope) {
			Write-ActivityLog `
				-FunctionName "Test-DHCPScopeExists" `
				-Message "DHCP scope exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-DHCPScopeExists" `
				-Message "DHCP scope does not exist"
			return $false
		}
	}
    catch {
    Write-ActivityLog `
        -FunctionName "Test-DHCPScopeExists" `
        -Message "Failed to retrieve DHCP scope configuration"
    Write-Error $_
    return $false
    }
}

<#
.SYNOPSIS
Creates a new DHCP IPv4 scope.

.DESCRIPTION
Creates a DHCP IPv4 scope using the specified network
configuration. The scope is used to distribute IP
addresses to DHCP clients on the network.

.PARAMETER ScopeName
Name of the DHCP scope.

.PARAMETER StartRange
Starting IP address of the DHCP scope.

.PARAMETER EndRange
Ending IP address of the DHCP scope.

.PARAMETER SubnetMask
Subnet mask assigned to the DHCP scope.

.EXAMPLE
New-DHCPScope `
 -ScopeName "MickAndMacksScope" `
 -StartRange "10.1.1.10" `
 -EndRange "10.1.1.254" `
 -SubnetMask "255.255.255.0"

#>

function New-DHCPScope {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[string]$ScopeName,
		[Parameter(Mandatory)]
		[string]$StartRange,
		[Parameter(Mandatory)]
		[string]$EndRange,
		[Parameter(Mandatory)]
		[string]$SubnetMask
	)
	try {
		Write-ActivityLog `
			-FunctionName "New-DHCPScope" `
			-Message "Creating DHCP IPv4 scope"
		Add-DhcpServerv4Scope `
			-Name $ScopeName `
			-StartRange $StartRange `
			-EndRange $EndRange `
			-SubnetMask $SubnetMask `
			-State Active
		Write-ActivityLog `
			-FunctionName "New-DHCPScope" `
			-Message "DHCP IPv4 scope created successfully"
		return $true
	}
    catch {
    Write-ActivityLog `
        -FunctionName "New-DHCPScope" `
        -Message "DHCP IPv4 scope creation failed"
    Write-Error $_
    return $false
    }
}

<#

.SYNOPSIS
Configures the DHCP Server service.

.DESCRIPTION
Validates the DHCP Server installation and authorization
status before creating a DHCP IPv4 scope. Missing DHCP
components are automatically installed and configured.

.PARAMETER ScopeName
Name of the DHCP scope.

.PARAMETER StartRange
Starting IP address of the DHCP scope.

.PARAMETER EndRange
Ending IP address of the DHCP scope.

.PARAMETER SubnetMask
Subnet mask assigned to the DHCP scope.

.PARAMETER DnsName
DNS name of the DHCP Server.

.PARAMETER IPAddress
IP address of the DHCP Server.

.EXAMPLE
Configure-DHCP `
 -ScopeName "MickAndMacksScope" `
 -StartRange "10.1.1.10" `
 -EndRange "10.1.1.254" `
 -SubnetMask "255.255.255.0" `
 -DnsName "Server1.SRmicksandmacks.local" `
 -IPAddress "192.168.20.3"

#>

function Configure-DHCP {

	[CmdletBinding()]
	param(

		[Parameter(Mandatory)]
		[string]$ScopeName,
		[Parameter(Mandatory)]
		[string]$StartRange,
		[Parameter(Mandatory)]
		[string]$EndRange,
		[Parameter(Mandatory)]
		[string]$SubnetMask,
		[Parameter(Mandatory)]
		[string]$DnsName,
		[Parameter(Mandatory)]
		[string]$IPAddress

	)
	try {
		Write-ActivityLog `
			-FunctionName "Configure-DHCP" `
			-Message "DHCP configuration started"
		$DHCPInstalled = Test-DHCPInstalled
		if (-not $DHCPInstalled) {
			Install-DHCPFeature
		}
		$DHCPAuthorized = Test-DHCPAuthorized
		if (-not $DHCPAuthorized) {
			Add-DHCPAuthorization `
				-DnsName $DnsName `
				-IPAddress $IPAddress
		}
		$ScopeExists = Test-DHCPScopeExists
		if (-not $ScopeExists) {
			New-DHCPScope `
				-ScopeName $ScopeName `
				-StartRange $StartRange `
				-EndRange $EndRange `
				-SubnetMask $SubnetMask
		}
		Write-ActivityLog `
			-FunctionName "Configure-DHCP" `
			-Message "DHCP configuration completed successfully"
		return $true
	}
    catch {
    Write-ActivityLog `
        -FunctionName "Configure-DHCP" `
        -Message "DHCP configuration failed"
    Write-Error $_
    return $false
    }
}

<#

.SYNOPSIS
Retrieves the top ten system errors from Event Viewer.

.DESCRIPTION
Retrieves the ten most recent error events from the
System log of a target computer and returns the
results for further processing.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.EXAMPLE
Get-TopTenErrors `
 -ComputerName "SERVER1"

.EXAMPLE
Get-TopTenErrors `
 -ComputerName "192.168.20.102"

#>

function Get-TopTenErrors {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[string]$ComputerName
	)
	try {
		Write-ActivityLog `
			-FunctionName "Get-TopTenErrors" `
			-Message "Retrieving top ten system errors from $ComputerName"
            $Errors = Get-WinEvent `
	            -FilterHashtable @{
		            LogName = 'System'
		            Level = 2
	            } `
	            -MaxEvents 10 `
                -ErrorAction Stop| 
	            Select-Object `
		            TimeCreated,
		            Id,
		            ProviderName,
		            Message
		Write-ActivityLog `
			-FunctionName "Get-TopTenErrors" `
			-Message "Top ten system errors retrieved successfully"
		return $Errors
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Get-TopTenErrors" `
			-Message "Failed to retrieve top ten system errors from $ComputerName"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Exports the top ten system errors to a text file.

.DESCRIPTION
Writes the top ten system errors retrieved from Event
Viewer to a text file for auditing and troubleshooting
purposes.

.PARAMETER Errors
Collection of system error events.

.EXAMPLE
Export-TopTenErrors `
 -Errors $Errors
#>

function Export-TopTenErrors {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[object[]]$Errors
	)
	try {
		Write-ActivityLog `
			-FunctionName "Export-TopTenErrors" `
			-Message "Exporting top ten system errors"
		$Errors | Out-File `
			-FilePath "C:\MyLogs\toptenerrors.txt"
		Write-ActivityLog `
			-FunctionName "Export-TopTenErrors" `
			-Message "Top ten system errors exported successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Export-TopTenErrors" `
			-Message "Failed to export top ten system errors"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Retrieves and exports the top ten system errors.

.DESCRIPTION

Validates connectivity to a target computer, retrieves
the top ten system errors from Event Viewer and exports
the results to a text file.

.PARAMETER ComputerName

Computer name or IP address of the target machine.

.EXAMPLE

Get-EventViewerErrors `
 -ComputerName "SERVER1"

.EXAMPLE

Get-EventViewerErrors `
 -ComputerName "192.168.20.102"

#>

function Get-EventViewerErrors {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[string]$ComputerName
	)
	try {
		Write-ActivityLog `
			-FunctionName "Get-EventViewerErrors" `
			-Message "Event Viewer error retrieval started for $ComputerName"
		$ComputerReachable = Test-ComputerReachable `
			-ComputerName $ComputerName
		if (-not $ComputerReachable) {
			Write-ActivityLog `
				-FunctionName "Get-EventViewerErrors" `
				-Message "Computer unreachable: $ComputerName"
			Write-Error "Target computer '$ComputerName' is unreachable."
			return $false
		}
		$Errors = Get-TopTenErrors `
			-ComputerName $ComputerName
		if (-not $Errors) {
			Write-ActivityLog `
				-FunctionName "Get-EventViewerErrors" `
				-Message "No system errors returned from $ComputerName"
			return $false
		}
		$ExportSuccess = Export-TopTenErrors `
			-Errors $Errors
		if (-not $ExportSuccess) {
			Write-ActivityLog `
				-FunctionName "Get-EventViewerErrors" `
				-Message "Failed to export Event Viewer errors"
			return $false
		}
		Write-ActivityLog `
			-FunctionName "Get-EventViewerErrors" `
			-Message "Event Viewer error retrieval completed successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Get-EventViewerErrors" `
			-Message "Event Viewer error retrieval failed for $ComputerName"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Checks whether the disk cleanup scheduled task exists.

.DESCRIPTION
Determines whether the disk cleanup scheduled task has
already been registered on the target computer and
returns a Boolean value indicating the result.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.EXAMPLE
Test-DiskCleanupTaskExists `
 -ComputerName "SERVER1"

.EXAMPLE
Test-DiskCleanupTaskExists `
 -ComputerName "192.168.20.102"

#>

function Test-DiskCleanupTaskExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-DiskCleanupTaskExists" `
			-Message "Checking disk cleanup scheduled task"
		$Task = Get-ScheduledTask `
			-TaskName "DiskCleanup" `
			-ErrorAction SilentlyContinue
		if ($Task) {
			Write-ActivityLog `
				-FunctionName "Test-DiskCleanupTaskExists" `
				-Message "Disk cleanup scheduled task exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-DiskCleanupTaskExists" `
				-Message "Disk cleanup scheduled task does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-DiskCleanupTaskExists" `
			-Message "Failed to retrieve disk cleanup scheduled task"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Registers a disk cleanup scheduled task.

.DESCRIPTION

Creates and registers a scheduled task that executes
disk cleanup daily at 6:00 AM on a target computer.
If no target computer is specified, localhost is used.

.PARAMETER ComputerName

Computer name or IP address of the target machine.

.EXAMPLE

Register-DiskCleanupTask

.EXAMPLE

Register-DiskCleanupTask `
 -ComputerName "192.168.20.102"

#>

function Register-DiskCleanupTask {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Register-DiskCleanupTask" `
			-Message "Registering disk cleanup scheduled task"
		$TaskAction = New-ScheduledTaskAction `
			-Execute "cleanmgr.exe"
        $TaskAction = New-ScheduledTaskAction `
            -Execute "cleanmgr.exe"
        $TaskTrigger = New-ScheduledTaskTrigger `
            -Daily `
            -At 6:00AM
        $TaskPrincipal = New-ScheduledTaskPrincipal `
            -UserId "SYSTEM" `
            -RunLevel Highest
        $Task = New-ScheduledTask `
            -Action $TaskAction `
            -Trigger $TaskTrigger `
            -Principal $TaskPrincipal
        Register-ScheduledTask `
            -TaskName "DiskCleanup" `
            -InputObject $Task `
            -Force
		Write-ActivityLog `
			-FunctionName "Register-DiskCleanupTask" `
			-Message "Disk cleanup scheduled task registered successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Register-DiskCleanupTask" `
			-Message "Failed to register disk cleanup scheduled task"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Configures a disk cleanup scheduled task.

.DESCRIPTION
Validates whether a disk cleanup scheduled task exists
on the target computer and registers the task when
required. If no target computer is specified, localhost
is used.

.PARAMETER ComputerName
Computer name or IP address of the target machine.

.EXAMPLE
Configure-DiskCleanupTask

.EXAMPLE
Configure-DiskCleanupTask `
 -ComputerName "192.168.20.102"

#>

function Configure-DiskCleanupTask {

	[CmdletBinding()]
	param(
		[string]$ComputerName = "localhost"
	)
	try {
		Write-ActivityLog `
			-FunctionName "Configure-DiskCleanupTask" `
			-Message "Disk cleanup task configuration started for $ComputerName"
		$TaskExists = Test-DiskCleanupTaskExists
		if (-not $TaskExists) {
			Register-DiskCleanupTask
		}
		Write-ActivityLog `
			-FunctionName "Configure-DiskCleanupTask" `
			-Message "Disk cleanup task configuration completed successfully for $ComputerName"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Configure-DiskCleanupTask" `
			-Message "Disk cleanup task configuration failed for $ComputerName"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Checks whether the shared folder exists.

.DESCRIPTION

Determines whether the mickandmacks_share shared folder
exists on the server and returns a Boolean value
indicating the result.

.EXAMPLE

Test-SharedFolderExists

#>

function Test-SharedFolderExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-SharedFolderExists" `
			-Message "Checking shared folder existence"
		$Share = Get-SmbShare `
			-Name "mickandmacks_share" `
			-ErrorAction SilentlyContinue
		if ($Share) {
			Write-ActivityLog `
				-FunctionName "Test-SharedFolderExists" `
				-Message "Shared folder exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-SharedFolderExists" `
				-Message "Shared folder does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-SharedFolderExists" `
			-Message "Failed to retrieve shared folder information"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Creates a new shared folder.

.DESCRIPTION

Creates the mickandmacks_share folder and publishes
it as an SMB share for domain users.

.EXAMPLE

New-SharedFolder

#>

function New-SharedFolder {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "New-SharedFolder" `
			-Message "Creating shared folder"
		if (-not (Test-Path "C:\mickandmacks_share")) {
			New-Item `
				-Path "C:\mickandmacks_share" `
				-ItemType Directory `
				-Force
		}
		New-SmbShare `
			-Name "mickandmacks_share" `
			-Path "C:\mickandmacks_share" `
			-FullAccess "Everyone"
		Write-ActivityLog `
			-FunctionName "New-SharedFolder" `
			-Message "Shared folder created successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "New-SharedFolder" `
			-Message "Shared folder creation failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Creates a drive mapping script.

.DESCRIPTION

Creates a PowerShell script that maps the
mickandmacks_share shared folder to drive
letter S:.

.EXAMPLE

New-DriveMappingScript

#>

function New-DriveMappingScript {

	[CmdletBinding()]
	param()
	try {

		Write-ActivityLog `
			-FunctionName "New-DriveMappingScript" `
			-Message "Creating drive mapping script"

# i have no idea why this only works like this

		$ScriptContent = @'
net use S: \\Server1\mickandmacks_share /persistent:yes
'@

		$ScriptPath = "C:\Scripts\MapDrive.ps1"
		if (-not (Test-Path "C:\Scripts")) {
			New-Item `
				-Path "C:\Scripts" `
				-ItemType Directory `
				-Force
		}
		Set-Content `
			-Path $ScriptPath `
			-Value $ScriptContent
		Write-ActivityLog `
			-FunctionName "New-DriveMappingScript" `
			-Message "Drive mapping script created successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "New-DriveMappingScript" `
			-Message "Drive mapping script creation failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Checks whether the drive mapping script exists.

.DESCRIPTION

Determines whether the drive mapping script exists
and returns a Boolean value indicating the result.

.EXAMPLE

Test-DriveMappingScriptExists

#>

function Test-DriveMappingScriptExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-DriveMappingScriptExists" `
			-Message "Checking drive mapping script existence"
		if (Test-Path "C:\Scripts\MapDrive.ps1") {
			Write-ActivityLog `
				-FunctionName "Test-DriveMappingScriptExists" `
				-Message "Drive mapping script exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-DriveMappingScriptExists" `
				-Message "Drive mapping script does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-DriveMappingScriptExists" `
			-Message "Failed to retrieve drive mapping script information"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Checks whether the drive mapping Group Policy Object exists.

.DESCRIPTION

Determines whether the drive mapping Group Policy Object
exists in Active Directory and returns a Boolean value
indicating the result.

.EXAMPLE

Test-GPOExists

#>

function Test-GPOExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-GPOExists" `
			-Message "Checking drive mapping Group Policy Object"
		$GPO = Get-GPO `
			-Name "DriveMapping" `
            -ErrorAction SilentlyContinue
		if ($GPO) {
			Write-ActivityLog `
				-FunctionName "Test-GPOExists" `
				-Message "Drive mapping Group Policy Object exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-GPOExists" `
				-Message "Drive mapping Group Policy Object does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-GPOExists" `
			-Message "Failed to retrieve drive mapping Group Policy Object"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Creates a drive mapping Group Policy Object.

.DESCRIPTION
Creates a Group Policy Object that will be used to
deploy the drive mapping script to domain computers.

.EXAMPLE
New-DriveMappingGPO

#>

function New-DriveMappingGPO {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "New-DriveMappingGPO" `
			-Message "Creating drive mapping Group Policy Object"
		New-GPO `
			-Name "DriveMapping"
		Write-ActivityLog `
			-FunctionName "New-DriveMappingGPO" `
			-Message "Drive mapping Group Policy Object created successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "New-DriveMappingGPO" `
			-Message "Drive mapping Group Policy Object creation failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Links the drive mapping Group Policy Object.

.DESCRIPTION

Links the DriveMapping Group Policy Object to the
SRmicksandmacks.local domain so that the drive
mapping policy can be applied to domain computers.

.EXAMPLE

Link-DriveMappingGPO

#>

function Link-DriveMappingGPO {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Link-DriveMappingGPO" `
			-Message "Linking drive mapping Group Policy Object"
		New-GPLink `
			-Name "DriveMapping" `
			-Target "DC=SRmicksandmacks,DC=local"
		Write-ActivityLog `
			-FunctionName "Link-DriveMappingGPO" `
			-Message "Drive mapping Group Policy Object linked successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Link-DriveMappingGPO" `
			-Message "Drive mapping Group Policy Object link failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Configures the drive mapping script in Group Policy.

.DESCRIPTION

Configures the DriveMapping Group Policy Object to
execute the MapDrive.ps1 script for domain users.

.EXAMPLE

Set-DriveMappingGPOScript

#>

function Set-DriveMappingGPOScript {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingGPOScript" `
			-Message "Configuring drive mapping Group Policy script"
		Set-GPRegistryValue `
			-Name "DriveMapping" `
			-Key "HKCU\Software\MickAndMacks\DriveMapping" `
			-ValueName "ScriptPath" `
			-Type String `
			-Value "C:\Scripts\MapDrive.ps1"
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingGPOScript" `
			-Message "Drive mapping Group Policy script configured successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingGPOScript" `
			-Message "Drive mapping Group Policy script configuration failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Configures the drive mapping logon script.

.DESCRIPTION

Creates or updates the PowerShell logon script
configuration used by the DriveMapping Group
Policy Object. Existing script entries are
preserved.

.EXAMPLE

Set-DriveMappingLogonScript

#>

function Set-DriveMappingLogonScript {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingLogonScript" `
			-Message "Configuring drive mapping logon script"

		$GPO = Get-GPO `
			-Name "DriveMapping"

		$IniPath = "C:\Windows\SYSVOL\domain\Policies\{$($GPO.Id)}\User\Scripts\psscripts.ini"

		$ScriptPath = "\\SRmicksandmacks.local\SYSVOL\SRmicksandmacks.local\scripts\MapDrive.ps1"

		if (-not (Test-Path $IniPath)) {
			@"
[Logon]
0CmdLine=$ScriptPath
0Parameters=
"@ | Set-Content `
				-Path $IniPath
		}
		else {
			$Content = Get-Content `
				-Path $IniPath
			if ($Content -notmatch [regex]::Escape($ScriptPath)) {
				Add-Content `
					-Path $IniPath `
					-Value "0CmdLine=$ScriptPath"
				Add-Content `
					-Path $IniPath `
					-Value "0Parameters="
			}
		}
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingLogonScript" `
			-Message "Drive mapping logon script configured successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Set-DriveMappingLogonScript" `
			-Message "Drive mapping logon script configuration failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Checks whether the drive mapping script exists in SYSVOL.

.DESCRIPTION

Determines whether MapDrive.ps1 exists within the
domain SYSVOL scripts directory and returns a
Boolean value indicating the result.

.EXAMPLE

Test-SYSVOLDriveMappingScriptExists

#>

function Test-SYSVOLDriveMappingScriptExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-SYSVOLDriveMappingScriptExists" `
			-Message "Checking SYSVOL drive mapping script existence"
		$ScriptExists = Test-Path `
			"\\SRmicksandmacks.local\SYSVOL\SRmicksandmacks.local\scripts\MapDrive.ps1"
		if ($ScriptExists) {
			Write-ActivityLog `
				-FunctionName "Test-SYSVOLDriveMappingScriptExists" `
				-Message "SYSVOL drive mapping script exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-SYSVOLDriveMappingScriptExists" `
				-Message "SYSVOL drive mapping script does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-SYSVOLDriveMappingScriptExists" `
			-Message "Failed to retrieve SYSVOL drive mapping script information"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Copies the drive mapping script to the SYSVOL scripts folder.

.DESCRIPTION
Copies MapDrive.ps1 to the domain SYSVOL scripts
directory so that it can be deployed through
Group Policy.

.EXAMPLE
Copy-DriveMappingScriptToSYSVOL

#>

function Copy-DriveMappingScriptToSYSVOL {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Copy-DriveMappingScriptToSYSVOL" `
			-Message "Copying drive mapping script to SYSVOL"
		$SourcePath = "C:\Scripts\MapDrive.ps1"
		$DestinationPath = "\\SRmicksandmacks.local\SYSVOL\SRmicksandmacks.local\scripts\MapDrive.ps1"
		Copy-Item `
			-Path $SourcePath `
			-Destination $DestinationPath `
			-Force
		Write-ActivityLog `
			-FunctionName "Copy-DriveMappingScriptToSYSVOL" `
			-Message "Drive mapping script copied to SYSVOL successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Copy-DriveMappingScriptToSYSVOL" `
			-Message "Failed to copy drive mapping script to SYSVOL"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Exports a Group Policy report.

.DESCRIPTION

Generates an HTML report for a specified Group Policy
Object and exports the report to the specified path.

.PARAMETER GPOName

Name of the Group Policy Object.

.PARAMETER ReportPath

Destination path for the exported report.

.EXAMPLE

Export-GPOReport `
 -GPOName "DriveMapping" `
 -ReportPath "C:\MyLogs\DriveMappingGPO.html"

#>

function Export-GPOReport {

	[CmdletBinding()]
	param(
		[Parameter(Mandatory)]
		[string]$GPOName,
		[Parameter(Mandatory)]
		[string]$ReportPath
	)
	try {
		Write-ActivityLog `
			-FunctionName "Export-GPOReport" `
			-Message "Exporting Group Policy report for $GPOName"
		Get-GPOReport `
			-Name $GPOName `
			-ReportType Html `
			-Path $ReportPath
		Write-ActivityLog `
			-FunctionName "Export-GPOReport" `
			-Message "Group Policy report exported successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Export-GPOReport" `
			-Message "Group Policy report export failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS
Configures drive mapping deployment.

.DESCRIPTION
Validates the drive mapping deployment components and
creates any missing components required to deploy the
drive mapping script through Group Policy.

.EXAMPLE
Configure-DriveMapping

#>

function Configure-DriveMapping {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Configure-DriveMapping" `
			-Message "Drive mapping configuration started"
		$SharedFolderExists = Test-SharedFolderExists
		if (-not $SharedFolderExists) {
			New-SharedFolder
		}
		$ScriptExists = Test-DriveMappingScriptExists
		if (-not $ScriptExists) {
			New-DriveMappingScript
		}
		$SYSVOLScriptExists = Test-SYSVOLDriveMappingScriptExists
		if (-not $SYSVOLScriptExists) {
			Copy-DriveMappingScriptToSYSVOL
		}
        $GPOExists = Test-GPOExists
        if (-not $GPOExists) {
            New-DriveMappingGPO
        }
        $GPOLinkExists = Test-GPOLinkExists
        if (-not $GPOLinkExists) {
            Link-DriveMappingGPO
        }
        Set-DriveMappingLogonScript
		Write-ActivityLog `
			-FunctionName "Configure-DriveMapping" `
			-Message "Drive mapping configuration completed successfully"
		return $true
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Configure-DriveMapping" `
			-Message "Drive mapping configuration failed"
		Write-Error $_
		return $false
	}
}

<#

.SYNOPSIS

Checks whether the drive mapping Group Policy Object is linked.

.DESCRIPTION

Determines whether the DriveMapping Group Policy Object
is already linked to the SRmicksandmacks.local domain
and returns a Boolean value indicating the result.

.EXAMPLE

Test-GPOLinkExists

#>

function Test-GPOLinkExists {

	[CmdletBinding()]
	param()
	try {
		Write-ActivityLog `
			-FunctionName "Test-GPOLinkExists" `
			-Message "Checking drive mapping Group Policy Object link"
		$GPOLink = Get-GPInheritance `
			-Target "DC=SRmicksandmacks,DC=local"
		$DriveMappingLink = $GPOLink.GpoLinks |
		Where-Object {$_.DisplayName -eq "DriveMapping"}

		if ($DriveMappingLink) {
			Write-ActivityLog `
				-FunctionName "Test-GPOLinkExists" `
				-Message "Drive mapping Group Policy Object link exists"
			return $true
		}
		else {
			Write-ActivityLog `
				-FunctionName "Test-GPOLinkExists" `
				-Message "Drive mapping Group Policy Object link does not exist"
			return $false
		}
	}
	catch {
		Write-ActivityLog `
			-FunctionName "Test-GPOLinkExists" `
			-Message "Failed to retrieve drive mapping Group Policy Object link"
		Write-Error $_
		return $false
	}
}