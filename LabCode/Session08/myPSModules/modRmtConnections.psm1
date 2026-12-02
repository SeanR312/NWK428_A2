function startPSSession{
    param(
        [String]$trgIPAddress
    )
    Enter-PSSession -ComputerName $trgIPAddress -Credential Administrator
}

function establishRemoteConnection{
    param(    
        [string]$rvdIPAddress
    )
    if(checkConnectionModuleImportation){       
       try{
          startPSSession -trgIPAddress $rvdIPAddress
       }
       catch{
          Write-Host "error trying to connect to remote computer"   
       }
    }
}

Export-ModuleMember -Function establishRemoteConnection 
