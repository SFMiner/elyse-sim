# Run the headless tests. Usage: pwsh tests/run_tests.ps1
$godot = "C:\Users\seanm\Nextcloud2\Gamedev\Godot_v4.7.2-stable_win64_console.exe"
$proj = Split-Path -Parent $PSScriptRoot
& $godot --headless --path $proj --import --quit-after 100 | Out-Null
foreach ($t in Get-ChildItem "$PSScriptRoot\test_*.gd") {
	Write-Host "== $($t.Name)"
	$p = Start-Process -FilePath $godot -ArgumentList @("--headless", "--path", $proj, "--script", "res://tests/$($t.Name)") -NoNewWindow -PassThru -Wait
	if ($p.ExitCode -ne 0) { Write-Host "FAILED: $($t.Name)"; $fail = $true }
}
if ($fail) { exit 1 }
