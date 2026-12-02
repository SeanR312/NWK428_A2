# session_11.ps1
#=============================================

$newSAMsUsername = "jsmith"
$userExists = [bool](Get-ADUser -Filter "SameAccountName -eq '$newSAMsUsername'")

if($userExists){
    Write-Host "User exists in current AD"
}
else{
    Write-Host "User does not exists in current AD"
}


function Get-New-User-Data {
    param(
        [string]$FirstName,
        [string]$LastName    
    )
    return @{
        GivenName = $FirstName
        Surname   = $LastName
        Name      = "$FirstName $LastName"
        SamAccountName = ($FirstName.Substring(0,1) + $LastName).ToLower()
        UserPrincipalName = "$($FirstName.ToLower()).$($LastName.ToLower())@w2w22ad.local"
        Enabled   = $true
    }

}

$newUserData = Get-New-User-Data -FirstName "Estelle" -LastName "Diaz"
$newUserData["AccountPassword"] = ConvertTo-SecureString "Password1" -AsPlainText -Force
$newUserData["Path"] = "DC=w2k22ad,DC=local"

New-ADUser @newUserData

$newUserData["AccountPassword"] = ConvertTo-SecureString "Password1" -AsPlainText -Force

#==================================================

function Check-User-Exist{
    param(
        [string]$newSAMsUsername
    )
    return [bool](Get-ADUser -Filter "SamAccountName -eq '$newSAMsUsername'")
}

function Check-Suggested-SAMAccountName{
    param(
        [string]$newSAMsUsername
    )
    [int]$usernameNumber = 1
    [string]$newSuggestedSAMsAccountName
    do{
        $newSuggestedSAMsAccountName = $newSAMsUsername + $usernameNumber
        $usernameNumber++
    }
    while((Check-User-Exist($newSAMsUsername + $usernameNumber)))
    return $newSuggestedSAMsAccountName
}

function Get-Random-Password {

    $newPassword = ""

    $numbers = "0123456789"
    $lowerCaseLetters = "abcdefghijklmnopqrstuvwxyz"
    $specialCharacters = "!$%^.#"
    $upperCaseLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

    for ($i = 1; $i -le 8; $i++) {
        $newPassword = $newPassword +
                       (($newPassword+$lowerCaseLetters+$specialCharacters+$upperCaseLetters).ToCharArray() `
                       | Get-Random)
    }
    return $newPassword
}

function Add-New-ADOU {
    param (
        [string]$OUName,
        [string]$description    
    )
    $ouPath = "DC=w2k22ad,DC=local"
    $rootOU = "OU=$OUName,$ouPath"
    $existingOU = [bool](Get-ADOrganizationalUnit -Identity $rootOU `
                  -ErrorAction SilentlyContinue)

    if ($existingOU) {
        Write-Output "OU '$OUName' already exists in '$rootOU'."
    }
    else {
        New-ADOrganizationalUnit `
            -Name $OUName `
            -Path $ouPath `
            -Description $description `
            -ProtectedFromAccidentalDeletion $true `
    }
}

function Add-User-To-OU {
    param (
        [string]$SamAccountName,
        [string]$TargetOU
    )
    $user = Get-ADUser -Filter "$SamAccountName -eq '$SamAccountName'" -ErrorAction SilentlyContinue

    Move-ADObject -Identity $user.DistinguishedName -TargetPath $TargetOU

    Write-Output "User '$SamAccountName' successfully moved to '$TargetOU'"
}