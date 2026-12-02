# session_13.ps1
#=======================================================

New-ADOrganizationalUnit `
    -Name "HR" `
    -Path "DC=W2K22AD,DC=local" `
    -ProtectedFromAccidentalDeletion $true

New-ADOrganizationalUnit `
    -Name "Admin" `
    -Path "DC=W2K22AD,DC=local" `
    -ProtectedFromAccidentalDeletion $true

New-ADOrganizationalUnit `
    -Name "Floor" `
    -Path "DC=W2K22AD,DC=local" `
    -ProtectedFromAccidentalDeletion $true

#=======================================================

function Import-ADUsers-From-CSV {

    param (
        [Parameter(Mandatory = $true)]
        [string]$csvPath,

        [string]$userOU
    )

    $users = Import-Csv -Path $csvPath

    foreach ($user in $users) {

        $firstname = $user.FirstName
        $surname = $user.LastName
        $sam = $firstname + "." + $surname
        $defaultPassword = "Password1"

        $fullOUPath = "OU=$userOU,DC=W2K22AD,DC=local"

        $userExists = Get-ADUser -Filter {SamAccountName -eq $sam}

        if ($userExists) {

            Write-Host "User already exists"

        }
        else {

            try {

                New-ADUser `
                    -Name "$firstname $surname" `
                    -GivenName $firstname `
                    -Surname $surname `
                    -SamAccountName $sam `
                    -UserPrincipalName "$firstname.$surname@w2k22ad.local" `
                    -Path $fullOUPath `
                    -AccountPassword (ConvertTo-SecureString $defaultPassword -AsPlainText -Force) `
                    -Enabled $true

                Write-Host "User '$sam' created successfully. Added to OU: $userOU" -ForegroundColor Green

            }
            catch {

                Write-Host "Failed to create user '$sam': $_" -ForegroundColor Red

            }
        }
    }
}

Import-ADUsers-From-CSV `
    -CsvPath "Z:\SharedWithVMs\hr_users.csv" `
    -userOU "HR"

Import-ADUsers-From-CSV `
    -CsvPath "Z:\SharedWithVMs\admin_user.csv" `
    -userOU "Admin"

Import-ADUsers-From-CSV `
    -CsvPath "Z:\SharedWithVMs\floor_users.csv" `
    -userOU "Floor"

#==========================================================

New-GPO -Name "Disable Control Panel" -Comment "Prevents access to Control Panel"

Set-GPRegistryValue -Name "Disable Control Panel" `
    -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" `
    -ValueName "NoControlPanel" `
    -Type DWord `
    -Value 1

New-GPLink -Name "Disable Control Panel" -Target "OU=Floor,DC=W2K22AD,DC=local"

#==========================================================

function Configure-DHCP-Service {

    $domain = "Server1.W2K22AD.local"
    $subnetMask = "255.255.255.0"
    $rangeID = "192.168.20.0"
    $startRng = "192.168.20.150"
    $endRng = "192.168.20.200"

    function Get-This-Srvr-IP {

        return (
            (Get-NetIPAddress `
                -AddressFamily IPv4 |
                Where-Object {
                    $_.InterfaceAlias -notlike "*Loopback*"
                }).IPAddress
        )

    }

    function Get-DHCP-WindowsFeat {

        $feature = Get-WindowsFeature -Name DHCP

        if (-not $feature.Installed) {

            Install-WindowsFeature DHCP -IncludeManagementTools

            Write-Host "DHCP feature installed"

        }

    }

    function Authorize-This-Srvr {

        Add-DhcpServerInDC `
            -DnsName $domain `
            -IPAddress $(Get-This-Srvr-IP)

    }

    function Set-IPRanges-For-Clients {

        Add-DhcpServerv4Scope `
            -Name $rangeID `
            -StartRange $startRng `
            -EndRange $endRng `
            -SubnetMask $subnetMask `
            -State Active

    }

    function Set-DHCP-Client-Options {

        Set-DhcpServerv4OptionValue `
            -ScopeId $rangeID `
            -DnsServer $(Get-This-Srvr-IP) `
            -DnsDomain (Get-ADForest).RootDomain

    }

    Get-DHCP-WindowsFeat
    Authorize-This-Srvr
    Set-IPRanges-For-Clients
    Set-DHCP-Client-Options
    Restart-Service DHCP

}