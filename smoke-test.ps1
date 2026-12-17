$vbm  = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
$work = 'C:\toolchain\regress'
$bin  = 'C:\virtualbox\out\win.amd64\release\bin\testcase'
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $work | Out-Null
$results = New-Object System.Collections.Generic.List[object]

function Check([string]$name, [scriptblock]$block) {
    $global:LASTEXITCODE = 0
    try {
        $out = & $block 2>&1
        if ($LASTEXITCODE -eq 0) { $results.Add([pscustomobject]@{ Test = $name; Result = 'PASS' }) }
        else { $results.Add([pscustomobject]@{ Test = $name; Result = "FAIL (rc=$LASTEXITCODE)" }) }
    } catch {
        $results.Add([pscustomobject]@{ Test = $name; Result = "ERR $($_.Exception.Message)" })
    }
}

Check 'version'                { & $vbm --version }
Check 'list hostinfo'          { & $vbm list hostinfo }
Check 'list ostypes'           { & $vbm list ostypes }
Check 'list extpacks'          { & $vbm list extpacks }
Check 'createvm'               { & $vbm createvm --name VBoxRegress --ostype Windows11_64 --register --basefolder $work }
Check 'modifyvm'               { & $vbm modifyvm VBoxRegress --memory 512 --cpus 1 --nic1 none --audio none }
Check 'createmedium'           { & $vbm createmedium disk --filename "$work\regress.vdi" --size 64 }
Check 'storagectl'             { & $vbm storagectl VBoxRegress --name SATA --add sata --controller IntelAhci }
Check 'storageattach'          { & $vbm storageattach VBoxRegress --storagectl SATA --port 0 --device 0 --type hdd --medium "$work\regress.vdi" }
Check 'snapshot take'          { & $vbm snapshot VBoxRegress take snap1 }
Check 'snapshot list'          { & $vbm snapshot VBoxRegress list }
Check 'showvminfo'             { & $vbm showvminfo VBoxRegress }
Check 'export OVA'             { & $vbm export VBoxRegress --output "$work\regress.ova" }
Check 'unregister + delete'    { & $vbm unregistervm VBoxRegress --delete }
Check 'import OVA'             { & $vbm import "$work\regress.ova" }
Check 'list vms'               { & $vbm list vms }
Check 'unregister imported'    { & $vbm unregistervm VBoxRegress --delete }

'=== cycle de vie VM ==='
$results | Format-Table -AutoSize

'=== tests unitaires compiles ==='
$unit = 'tstRTTime', 'tstRTMath', 'tstRTList', 'tstUtf8', 'tstRTStrFormat', 'tstRTTimeSpec', 'tstRTUuid', 'tstVector'
$unitResults = New-Object System.Collections.Generic.List[object]
foreach ($t in $unit) {
    $exe = Join-Path $bin "$t.exe"
    if (-not (Test-Path $exe)) { $unitResults.Add([pscustomobject]@{ Test = $t; Result = 'ABSENT' }); continue }
    $p = Start-Process $exe -PassThru -WindowStyle Hidden
    $done = $p.WaitForExit(60000)
    if (-not $done) { $p.Kill(); $unitResults.Add([pscustomobject]@{ Test = $t; Result = 'TIMEOUT' }) }
    else { $unitResults.Add([pscustomobject]@{ Test = $t; Result = $(if ($p.ExitCode -eq 0) { 'PASS' } else { "FAIL (rc=$($p.ExitCode))" }) }) }
}
$unitResults | Format-Table -AutoSize

'=== resume ==='
$all = @($results) + @($unitResults)
"total : $($all.Count)  PASS : $(@($all | Where-Object Result -eq 'PASS').Count)  non-PASS : $(@($all | Where-Object Result -ne 'PASS').Count)"
