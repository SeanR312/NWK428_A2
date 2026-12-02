<#
.SYNOPSIS
Records administrative activities to a log file.

.DESCRIPTION
Creates a timestamped entry in a log file for auditing and
troubleshooting purposes. This function is intended to be
called by all Assessment 2 functions to record activities
performed on the server.

.PARAMETER FunctionName
Name of the function performing the activity.

.PARAMETER Message
Description of the action being performed.

.PARAMETER LogPath
Path to the log file.

.EXAMPLE
Write-ActivityLog -FunctionName "Test-Function" `
                  -Message "Connection test started"

.NOTES
Author: Sean Reschke
Assessment: ICTNWK428 Assessment 2
#>
function Write-ActivityLog {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$FunctionName,

        [Parameter(Mandatory)]
        [string]$Message,

        [string]$LogPath = "C:\MyLogs\activity.log"
    )

    try {

        $logFolder = Split-Path $LogPath -Parent

        if (-not (Test-Path $logFolder)) {
            New-Item -Path $logFolder `
                     -ItemType Directory `
                     -Force | Out-Null
        }

        $timeStamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

        $logEntry = "$timeStamp | $FunctionName | $Message"

        Add-Content -Path $LogPath -Value $logEntry

        Write-Output $logEntry
    }
    catch {

        Write-Error "Unable to write log entry. $_"

    }
}