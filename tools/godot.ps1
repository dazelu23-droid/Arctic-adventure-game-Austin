param([Parameter(ValueFromRemainingArguments=$true)] $Args)

function Resolve-Godot {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $stable = Get-ChildItem "$env:LOCALAPPDATA\Programs\Godot" -Filter "Godot*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($stable) { return $stable.FullName }
    $linked = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Links" -Filter "Godot*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($linked) { return $linked.FullName }
    throw "Godot executable not found. Re-run Task 1 Step 1."
}

$godotPath = Resolve-Godot
& $godotPath @Args
exit $LASTEXITCODE
