function Test-UserExists {

    param($SamAccountName)

    return Get-ADUser -Filter {
        SamAccountName -eq $SamAccountName
    }

}

function New-ADUserSafe {

    param($Name, $SamAccountName)

    if (-not (Test-UserExists $SamAccountName)) {

        New-ADUser `
            -Name $Name `
            -SamAccountName $SamAccountName `
            -Enabled $true

    }

}

function Disable-ADUserSafe {

    param($SamAccountName)

    Disable-ADAccount `
        -Identity $SamAccountName

}

Export-ModuleMember -Function *-ADUserSafe