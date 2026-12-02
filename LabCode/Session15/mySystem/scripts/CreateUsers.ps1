$users = Import-Csv "PSScriptRoot\..\data\users.csv"
foreach ($user in $users) {
    New-ADUserSafe -Name $user.Name -SamAccountName $user.Username
}