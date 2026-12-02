function Write-Log {

    param($Message)

    $entry = "$(Get-Date) $Message"

    Add-Content `
        -Path $Global:LogPath `
        -Value $entry

}

Export-ModuleMember -Function Write-Log