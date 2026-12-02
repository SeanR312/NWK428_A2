function function1{
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory=$true)]
        [string] $trgtComp
    )
    if(Test-Connection -ComputerName $trgtComp -Quiet -Count 2){
        return $true
        }
    else {
        return $false
    }
}

function function2{
    $clientOnline = function1 192.168.20.3

    if ($clientOnline = $true){
        Write-Host "Client is online"
    }
    else {
        Write-Host "Client i Not online"
    }
}

function function2{

    if (${function1 192.168.20.3} = $true){
        Write-Host "Client is online"
    }
    else {
        Write-Host "Client i Not online"
    }
}


#===================================================================

function NewADOU{

    [cmdletbinding()]
    param(
        [parameter(Mandatory=$true,ValueFromPipeline = $true)]
        [string] $newOUName
        )
    New-ADOrganizationalUnit -Name $newOUName -Path "DC=W2K22AD,DC=LOCAL"
}

"employeesOU" | NewADOU

#===================================================================

function createGPOHTMLReport{

    [cmdletbinding()]
    param(
        [parameter(Mandatory=$true,ValueFromPipeline = $true)]
        [string] $gpoName
        )
        $newFileName = $gpoName.Replace(' ' , '')
    Get-GPOReport -Name $gpoName -ReportType HTML -Path "C:\myReports\$newFileName.html"
}

function getAllGPOs{

    [cmdletbinding()]
    $allGPOs = Get-GPO -all

    ForEach ($gpos in $allGPOs) {
        $gpos.DisplayName | createGPOHTMLReport
    }
}