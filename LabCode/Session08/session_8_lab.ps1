function startPSSession{ 

    param( 

        [String]$trgIPAddress 

    ) 

    Enter-PSSession -ComputerName $trgIPAddress -Credential Administrator 

}

function Get-Remote-Computer-Name {

    param(
        [string]$trgIPAddress
    )

    $remoteComp = New-PSSession `
        -ComputerName $trgIPAddress `
        -Credential (Get-Credential)

    Invoke-Command -Session $remoteComp -ScriptBlock{
        Get-ComputerInfo -Property "CsDNSHostname"
    }

    Remove-PSSession -Session $remoteComp

}