param([switch]$NoBrowser)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Invoke-Python($py, [string[]]$argv) {
    if ($py.Exe -eq 'py') {
        $all = $py.Args + $argv
        return (& py @all 2>&1)
    }
    return (& $py.Exe @argv 2>&1)
}

function Test-Python64($py) {
    $out = Invoke-Python $py @(
        '-c',
        'import struct,sys;print(sys.version_info[0],sys.version_info[1],sys.version_info[2],struct.calcsize(chr(80))*8)'
    )
    if ($LASTEXITCODE -ne 0) { return $null }
    $line = (($out | Out-String).Trim() -split "`r?`n")[-1]
    if ($line -match '(^|\s)64$') { return $line }
    return $null
}

function Find-Python {
    $pp = Join-Path $here 'python_path.txt'
    if (Test-Path $pp) {
        $raw = (Get-Content $pp -Raw).Trim()
        if ($raw) {
            $w = Join-Path (Split-Path $raw) 'pythonw.exe'
            $e = Join-Path (Split-Path $raw) 'python.exe'
            if (Test-Path $w) {
                $exe = $w
            } else {
                $exe = $e
            }
            if (Test-Path $exe) {
                $py = @{ Exe = $exe; Args = @(); Ver = 'configured' }
                $check = @{ Exe = $e; Args = @(); Ver = 'configured' }
                if (Test-Python64 $check) { return $py }
            }
        }
    }

    foreach ($v in @('3.12-64', '3.11-64', '3.10-64', '3.8-64')) {
        if (Get-Command py -ErrorAction SilentlyContinue) {
            $check = @{ Exe = 'py'; Args = @("-$v"); Ver = $v }
            if (Test-Python64 $check) { return $check }
        }
    }
    foreach ($p in (Get-Command pythonw -All -ErrorAction SilentlyContinue)) {
        if ($p.Source -match 'WindowsApps') { continue }
        $check = @{ Exe = $p.Source.Replace('pythonw.exe', 'python.exe'); Args = @(); Ver = 'path' }
        if (Test-Python64 $check) { return @{ Exe = $p.Source; Args = @(); Ver = 'path' } }
    }
    foreach ($p in (Get-Command python -All -ErrorAction SilentlyContinue)) {
        if ($p.Source -match 'WindowsApps') { continue }
        $check = @{ Exe = $p.Source; Args = @(); Ver = 'path' }
        if (Test-Python64 $check) { return $check }
    }
    if (Get-Command py -ErrorAction SilentlyContinue) {
        $check = @{ Exe = 'py'; Args = @('-3'); Ver = '3.x' }
        if (Test-Python64 $check) { return $check }
    }
    return $null
}

function Is-Listening {
    return [bool](netstat -ano | Select-String ':8901' | Select-String 'LISTENING')
}

if (-not (Is-Listening)) {
    $py = Find-Python
    if (-not $py) {
        Write-Host "[错误] 找不到可用的 64 位 Python，请先运行 install.bat。" -ForegroundColor Red
        if (-not $NoBrowser) { Read-Host "按回车退出" }
        exit 1
    }
    $app = Join-Path $here 'app.py'
    if ($py.Exe -eq 'py') {
        $all = $py.Args + @($app)
        Start-Process -FilePath 'py' -ArgumentList $all -WorkingDirectory $here -WindowStyle Hidden
    } else {
        Start-Process -FilePath $py.Exe -ArgumentList @($app) -WorkingDirectory $here -WindowStyle Hidden
    }
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 500
        if (Is-Listening) { break }
    }
}

if (-not $NoBrowser) {
    Start-Process 'http://127.0.0.1:8901'
}
Write-Host ""
Write-Host "工作台已启动：http://127.0.0.1:8901" -ForegroundColor Green
