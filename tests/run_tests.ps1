# Run the headless tests. Usage: pwsh tests/run_tests.ps1
# A test that is still running after $limitMs is killed and counted as a failure (a script error in _ready can hang it).
$godot = "C:\Users\seanm\Nextcloud2\Gamedev\Godot_v4.7.2-stable_win64_console.exe"
$proj = Split-Path -Parent $PSScriptRoot
$limitMs = 120000
& $godot --headless --path $proj --import --quit-after 100 | Out-Null
$fail = $false
foreach ($t in Get-ChildItem "$PSScriptRoot\test_*.gd") {
	Write-Host "== $($t.Name)"
	$p = Start-Process -FilePath $godot -ArgumentList @("--headless", "--path", $proj, "--script", "res://tests/$($t.Name)") -NoNewWindow -PassThru
	if (-not $p.WaitForExit($limitMs)) {
		Write-Host "TIMEOUT after $($limitMs / 1000) s, killed: $($t.Name)"
		Stop-Process -Id $p.Id -Force
		$fail = $true
	} elseif ($p.ExitCode -ne 0) {
		Write-Host "FAILED: $($t.Name)"
		$fail = $true
	}
}
if ($fail) { exit 1 }
