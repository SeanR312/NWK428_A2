# session_14.ps1
#==========================================================

function create-scheduled-task {

    $action = New-ScheduledTaskAction `
        -Execute "powershell.exe" `
        -Argument "-ExecutionPolicy Bypass -File C:\scripts\backupfiles.ps1"

    $trigger = New-ScheduledTaskTrigger `
        -Daily `
        -At 6:05PM

    $principal = New-ScheduledTaskPrincipal `
        -UserId "SYSTEM" `
        -RunLevel Highest

    $task = New-ScheduledTask `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal

    Register-ScheduledTask `
        -TaskName "FolderBackupJob" `
        -InputObject $task

}

#============================================================

$startTime = (Get-Date).AddHours(-24)

$events = Get-WinEvent -FilterHashtable @{
    LogName   = 'Security'
    ID        = 4625
    StartTime = $startTime
}

$events | Select-Object TimeCreated,
    @{Name="Username";Expression={$_.Properties[5].Value}},
    @{Name="IPAddress";Expression={$_.Properties[19].Value}},
    @{Name="FailureReason";Expression={$_.Properties[8].Value}} |
    Format-Table -AutoSize


$startTime = (Get-Date).AddHours(-24)

$events = Get-WinEvent -FilterHashtable @{
    LogName   = 'Security'
    ID        = 4625
    StartTime = $startTime
}

$events | Select-Object `
    TimeCreated,
    @{Name="Username";Expression={$_.Properties[5].Value}},
    @{Name="IPAddress";Expression={$_.Properties[19].Value}},
    @{Name="FailureReason";Expression={
        (($_.Message -split 'Failure Reason:')[1] -split "`n")[0].Trim()
    }} |
    Format-Table -AutoSize