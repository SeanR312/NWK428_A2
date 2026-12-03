# session_15.ps1
#=================================================================
#Part 1
#=================================================================

# controller

param($Action)

if ($Action -eq "Create") {
    Import-Module .\modules\User.psm1
    Create-NewUser -Name "John"
}

# locgic

function Create-NewUser {
    param($Name)
    Write-Output "Creating user $Name"
}

#Bad Practice
#repeated in multiple scripts
New-ADUser -Name "John"

#Good Practice
#function in a module User.psm1
function New-UserSafe {
    param($Name)
    Write-Output "Creating user $Name"
    New-ADUser -Name $Name
}

#calling the function
Import-Module .\modules\Users.psm1
New-UserSafe -Name "John"

#==================================================================

# Lazy Loading
#Only load modules when you actually need them.
#concept, if there were 30 cases and each loaded a different module 
#we would load the module at the point of being needed instead of all 30

param($Action)

if ($Action -eq "Create") {
    Import-Module .\modules\Users.psm1
    New-UserSafe -Name "John"

}

if ($Action -eq "Report") {
    Import-Module .\modules\Report.psm1
    Get-UserReport
}

#==================================================================

#bad practice
New-ADUser -Name "John"

#good practice
if (-not (Get-ADUser -Filter { Name -eq "John" })) {
    New-ADUser -Name "John"
}

try {
    New-ADUser -Name "John"
    Add-Content logs.txt "User John created sucessfully"
}
catch {
    Add-Content logs.txt "Error creating user: $_"
}

#=================================================================
#Part 2
#=================================================================

