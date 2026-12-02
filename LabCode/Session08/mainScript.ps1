function checkConnectionModuleImportation { 

    if (-not (Get-Module -Name "modRmtConnections")) { 

Import-Module ".\LabCode\Session08\myPSModules\modRmtConnections.psm1" -Force -ErrorAction Stop     

    }     

    return ((Get-Module -Name "modRmtConnections") -ne $null) 

} 

if(checkConnectionModuleImportation){ 
   establishRemoteConnection -rvdIPAddress 192.168.20.3 

} 