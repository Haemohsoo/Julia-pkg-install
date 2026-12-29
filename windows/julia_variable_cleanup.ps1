# Julia PATH cleanup GUI (Windows PowerShell 5.1)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
function Message($Text, $Title = 'Julia PATH cleanup') {
    [void][System.Windows.Forms.MessageBox]::Show($Text, $Title)
}
function Read-PathValue($Scope) {
    if ($Scope -eq 'User') { $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment') }
    else { $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment') }
    try {
        if ($null -eq $key -or $key.GetValueNames() -notcontains 'Path') { return $null }
        [pscustomobject]@{ Scope=$Scope; Value=[string]$key.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames); Kind=$key.GetValueKind('Path') }
    } finally { if ($key) { $key.Close() } }
}
function Notify-Environment {
    try {
        if (!('JuliaCleanup.Notify' -as [type])) {
            Add-Type -Namespace JuliaCleanup -Name Notify -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll", EntryPoint="SendMessageTimeoutW", CharSet=System.Runtime.InteropServices.CharSet.Unicode, SetLastError=true)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint m, System.UIntPtr w, string l, uint f, uint t, out System.UIntPtr r);'
        }
        $result=[UIntPtr]::Zero
        $sent=[JuliaCleanup.Notify]::SendMessageTimeout([IntPtr]65535,26,[UIntPtr]::Zero,'Environment',2,2000,[ref]$result)
        if ($sent -eq [IntPtr]::Zero) { return 'Notification failed or timed out. Sign out and back in if needed.' }
        return 'Environment notification sent to Windows.'
    } catch { return "Notification failed: $($_.Exception.Message)" }
}
function Refresh-ProcessPath {
    $parts=@(foreach ($scope in @('Machine','User')) {
        $v=[Environment]::GetEnvironmentVariable('Path',$scope)
        if ($v) { [Environment]::ExpandEnvironmentVariables($v) }
    })
    $env:Path=$parts -join ';'
}
function Verify-Julia {
    Refresh-ProcessPath
    $found=@(& "$env:SystemRoot\System32\where.exe" julia 2>$null)
    if (!$found.Count) { return 'Julia not found on refreshed PATH.' }
    $exe=Get-Command julia.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $version=if ($exe) { (& $exe.Source --version 2>&1 | Out-String).Trim() } else { 'Executable not found' }
    return "Refreshed process PATH:`r`n$($found -join "`r`n")`r`n$version"
}
try {
    $config = Join-Path $PSScriptRoot 'winpython_install_para1.ps1'
    if (!(Test-Path -LiteralPath $config -PathType Leaf)) { throw "Missing configuration: $config" }
    . $config
    if (-not $JULIA_INSTALL_PATH) { throw 'JULIA_INSTALL_PATH is not defined.' }
    $base = [IO.Path]::GetFullPath($JULIA_INSTALL_PATH).TrimEnd('\')
    if (!(Test-Path -LiteralPath $base -PathType Container)) { throw "Julia base folder not found: $base" }
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $form = New-Object Windows.Forms.Form
    $form.Text = 'Julia Environment Variable Cleanup'
    $form.Size = New-Object Drawing.Size(1100,750)
    $form.MinimumSize = New-Object Drawing.Size(780,500)
    $form.StartPosition = 'CenterScreen'
    $layout = New-Object Windows.Forms.TableLayoutPanel
    $layout.Dock='Fill'; $layout.ColumnCount=1; $layout.RowCount=4; $layout.Padding=10
    foreach ($h in @(180,35)) { [void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle('Absolute',$h))) }
    [void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle('Percent',100)))
    [void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle('Absolute',50)))
    $form.Controls.Add($layout)
    $info = New-Object Windows.Forms.TextBox
    $info.Multiline=$true; $info.ReadOnly=$true; $info.Dock='Fill'; $info.ScrollBars='Vertical'
    $layout.Controls.Add($info,0,0)
    $label = New-Object Windows.Forms.Label
    $label.Text='Check obsolete entries to remove. Valid installations and unrelated PATH entries are preserved.'; $label.Dock='Fill'
    $layout.Controls.Add($label,0,1)
    $grid = New-Object Windows.Forms.DataGridView
    $grid.Dock='Fill'; $grid.AllowUserToAddRows=$false; $grid.AllowUserToDeleteRows=$false; $grid.RowHeadersVisible=$false; $grid.AutoSizeColumnsMode='Fill'
    $check = New-Object Windows.Forms.DataGridViewCheckBoxColumn
    $check.Name='Remove'; $check.HeaderText='Remove'; $check.FillWeight=12
    [void]$grid.Columns.Add($check)
    foreach ($name in @('Scope','Status','PATH entry')) { [void]$grid.Columns.Add($name,$name); $grid.Columns[$grid.Columns.Count-1].ReadOnly=$true }
    $grid.Columns[1].FillWeight=18; $grid.Columns[2].FillWeight=30; $grid.Columns[3].FillWeight=100
    $layout.Controls.Add($grid,0,2)
    $buttons = New-Object Windows.Forms.FlowLayoutPanel
    $buttons.Dock='Fill'; $layout.Controls.Add($buttons,0,3)
    function Add-Button($caption,$action) { $b=New-Object Windows.Forms.Button; $b.Text=$caption; $b.AutoSize=$true; $b.Height=32; $b.Add_Click($action); $buttons.Controls.Add($b) }
    function Scan {
        $grid.Rows.Clear()
        $script:snapshots=@{}
        $seen=@{}
        $installed=@(Get-ChildItem -LiteralPath $base -Directory | Where-Object { $_.Name -match '^Julia-\d' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'bin\julia.exe') -PathType Leaf) })
        $info.Text="JULIA_INSTALL_PATH: $base`r`nAdministrator: $admin`r`nInstalled Julia folders:`r`n" + (($installed | ForEach-Object { $_.FullName }) -join "`r`n")
        $info.AppendText("`r`nProcess Julia PATH:`r`n" + ((@($env:Path -split ';' | Where-Object { $_ -match 'Julia' })) -join "`r`n"))
        if (!$installed.Count) { $info.AppendText('None detected; cleanup disabled for safety.') }
        foreach ($scope in @('Machine','User')) {
            $snap=Read-PathValue $scope
            if ($null -eq $snap) { continue }
            $script:snapshots[$scope]=$snap
            $entries=$snap.Value.Split(';')
            for ($i=0; $i -lt $entries.Count; $i++) {
                $entry=$entries[$i]
                $expanded=[Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"')).TrimEnd('\')
                if ($expanded -notmatch ('^'+[regex]::Escape($base)+'\\Julia-\d[^\\]*\\bin$')) { continue }
                $valid=Test-Path -LiteralPath (Join-Path $expanded 'julia.exe') -PathType Leaf
                 $duplicate=$valid -and $seen.ContainsKey($expanded)
                if ($valid) { $seen[$expanded]=$true }
                $eligible=(!$valid -and $installed.Count -gt 0 -and ($scope -eq 'User' -or $admin))
                $status=if ($duplicate) {'Valid - duplicate'} elseif ($valid) {'Valid'} elseif ($scope -eq 'Machine' -and !$admin) {'Obsolete - admin required'} else {'Obsolete'}
                $idx=$grid.Rows.Add($false,$scope,$status,$entry)
                $row=$grid.Rows[$idx]; $row.Tag=@{Scope=$scope; Index=$i; Eligible=$eligible}
                $row.Cells[0].ReadOnly=!$eligible
            }
        }
    }
    Add-Button 'Refresh' { try { Scan } catch { Message $_.Exception.Message } }
    Add-Button 'Select obsolete' { foreach ($row in $grid.Rows) { if ($row.Tag.Eligible) { $row.Cells[0].Value=$true } } }
    Add-Button 'Remove selected' {
        try {
            [void]$grid.EndEdit()
            $selected=@($grid.Rows | Where-Object { $_.Tag.Eligible -and $_.Cells[0].Value -eq $true })
            if (!$selected.Count) { Message 'No eligible entries selected.'; return }
            $description=($selected | ForEach-Object { "[$($_.Tag.Scope)] $($_.Cells[3].Value)" }) -join "`r`n"
            if ([Windows.Forms.MessageBox]::Show("Remove these PATH entries?`r`n`r`n$description",'Confirm cleanup','YesNo','Warning') -ne 'Yes') { return }
            $changes=@()
            foreach ($scope in @('User','Machine')) {
                $rows=@($selected | Where-Object { $_.Tag.Scope -eq $scope }); if (!$rows.Count) { continue }
                $old=$script:snapshots[$scope]; $current=Read-PathValue $scope
                if ($null -eq $current -or $current.Value -cne $old.Value -or $current.Kind -ne $old.Kind) { throw 'PATH changed since scan. Refresh and try again.' }
                $indices=@($rows | ForEach-Object { $_.Tag.Index })
                $entries=$old.Value.Split(';')
                foreach ($i in $indices) { $dir=[Environment]::ExpandEnvironmentVariables($entries[$i].Trim().Trim('"')); if (Test-Path -LiteralPath (Join-Path $dir 'julia.exe')) { throw 'An installation now exists. Refresh first.' } }
                $keep=for ($i=0;$i -lt $entries.Count;$i++) { if ($indices -notcontains $i) { $entries[$i] } }
                $changes+= [pscustomobject]@{Scope=$scope; Value=($keep -join ';'); Kind=$old.Kind}
            }
            $backup=Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('Julia_PATH_backup_'+(Get-Date -Format 'yyyyMMdd_HHmmss_fff')+'.json')
            @($script:snapshots.Values) | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $backup -Encoding UTF8
            $applied=0
            try {
                foreach ($change in $changes) {
                    if ($change.Scope -eq 'User') { $key=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment',$true) }
                    else { $key=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment',$true) }
                    try { $key.SetValue('Path',$change.Value,$change.Kind); $applied++ } finally { if ($key) { $key.Close() } }
                }
            } finally {
                if ($applied) { $notification=Notify-Environment; Write-Host $notification }
            }
            $verification=Verify-Julia
            Message "Cleanup completed.`r`nBackup: $backup`r`n$notification`r`n$verification`r`nExisting applications retain their own PATH. Relaunch from Explorer."
            Scan
        } catch { Message "Cleanup stopped: $($_.Exception.Message)`r`nSome changes may already have been applied. Check the backup and refresh." }
    }
    Add-Button 'Set preferred Julia' {
        try {
            $versions=@(Get-ChildItem -LiteralPath $base -Directory | Where-Object { $_.Name -match '^Julia-\d' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'bin\julia.exe') -PathType Leaf) })
            if (!$versions.Count) { Message 'No valid Julia installations.'; return }
            $pick=New-Object Windows.Forms.Form
            $pick.Text='Select preferred Julia'; $pick.Size=New-Object Drawing.Size(520,180); $pick.StartPosition='CenterParent'
            $combo=New-Object Windows.Forms.ComboBox; $combo.DropDownStyle='DropDownList'; $combo.Dock='Top'
            foreach ($v in $versions) { [void]$combo.Items.Add($v.FullName) }; $combo.SelectedIndex=0
            $ok=New-Object Windows.Forms.Button; $ok.Text='Continue'; $ok.Dock='Bottom'; $ok.DialogResult='OK'
            $pick.Controls.Add($combo); $pick.Controls.Add($ok); $pick.AcceptButton=$ok
            if ($pick.ShowDialog($form) -ne 'OK') { $pick.Dispose(); return }
            $target=Join-Path ([string]$combo.SelectedItem) 'bin'; $pick.Dispose()
            if (!(Test-Path -LiteralPath (Join-Path $target 'julia.exe') -PathType Leaf)) { throw 'Selected Julia no longer exists.' }
            $changes=@(); $original=@(); $pattern='^'+[regex]::Escape($base)+'\\Julia-\d[^\\]*\\bin$'
            $destination='User'
            if ($admin) { $destination='Machine' }
            foreach ($scope in @('Machine','User')) {
                $old=Read-PathValue $scope
                if ($null -eq $old) { $old=[pscustomobject]@{Scope=$scope; Value=''; Kind=[Microsoft.Win32.RegistryValueKind]::ExpandString; Missing=$true} }
                $original+=$old
                $entries=@(); if ($old.Value) { $entries=@($old.Value.Split(';')) }
                $matched=@($entries | Where-Object { [Environment]::ExpandEnvironmentVariables($_.Trim().Trim('"')).TrimEnd('\') -match $pattern })
                if ($scope -eq 'Machine' -and !$admin) {
                    if ($matched.Count) { throw 'System Julia PATH exists. Run as administrator to select a preferred version safely.' }
                    continue
                }
                $keep=@($entries | Where-Object { [Environment]::ExpandEnvironmentVariables($_.Trim().Trim('"')).TrimEnd('\') -notmatch $pattern })
                if ($scope -eq $destination) { $keep=@($target)+$keep }
                $new=$keep -join ';'
                if ($new -cne $old.Value) { $changes += [pscustomobject]@{Scope=$scope; Value=$new; Kind=$old.Kind; Old=$old} }
            }
            if (!$changes.Count) { Message (Verify-Julia); return }
            $preview=($changes | ForEach-Object { "[$($_.Scope)] BEFORE:`r`n$($_.Old.Value)`r`nAFTER:`r`n$($_.Value)" }) -join "`r`n`r`n"
            if ([Windows.Forms.MessageBox]::Show("Set $target as preferred? Other managed Julia PATH entries will be removed (installations are not deleted).`r`n$preview",'Confirm PATH change','YesNo','Warning') -ne 'Yes') { return }
            foreach ($c in $changes) {
                $now=Read-PathValue $c.Scope
                if ($c.Old.Missing) { if ($null -ne $now) { throw 'PATH changed; retry.' } }
                elseif ($null -eq $now -or $now.Value -cne $c.Old.Value -or $now.Kind -ne $c.Old.Kind) { throw 'PATH changed; retry.' }
            }
            $backup=Join-Path ([Environment]::GetFolderPath('MyDocuments')) ('Julia_PATH_backup_'+(Get-Date -Format 'yyyyMMdd_HHmmss_fff')+'.json')
            $original | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $backup -Encoding UTF8
            $applied=0
            try {
                foreach ($c in $changes) {
                    if ($c.Scope -eq 'User') { $key=[Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment') }
                    else { $key=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment',$true) }
                    try { $key.SetValue('Path',$c.Value,$c.Kind); $applied++ } finally { if ($key) { $key.Close() } }
                }
            } finally { if ($applied) { $notification=Notify-Environment; Write-Host $notification } }
            Message "Backup: $backup`r`n$notification`r`n$(Verify-Julia)`r`nRelaunch existing applications from Explorer."
            Scan
        } catch { Message "PATH update stopped: $($_.Exception.Message)`r`nIf changes were applied, check the backup." }
    }
    Add-Button 'Verify PATH' { try { Message (Verify-Julia) } catch { Message $_.Exception.Message } }
    Add-Button 'Close' { $form.Close() }
    Scan
    [void]$form.ShowDialog()
} catch { Message $_.Exception.Message 'Julia cleanup error'; exit 1 }
