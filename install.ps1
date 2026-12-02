<#
  提示词工作台 - 安装向导
  当前流程：选择 64 位 Python → 安装反推依赖 → 自动关联 ComfyUI WD14 →
  选择扩写模式 → 启动。
#>
param(
    [ValidateSet('', '1', '2', '3')]
    [string]$Mode = '',
    [switch]$NoLaunch,
    [switch]$SkipDeps
)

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
            $exe = Join-Path (Split-Path $raw) 'python.exe'
            if (Test-Path $exe) {
                $py = @{ Exe = $exe; Args = @(); Ver = 'configured' }
                if (Test-Python64 $py) { return $py }
            }
        }
    }

    # 推荐 3.10-3.12；同时保留当前已验证的 64 位 Python 3.8。
    foreach ($v in @('3.12-64', '3.11-64', '3.10-64', '3.8-64')) {
        if (Get-Command py -ErrorAction SilentlyContinue) {
            $py = @{ Exe = 'py'; Args = @("-$v"); Ver = $v }
            if (Test-Python64 $py) { return $py }
        }
    }

    foreach ($p in (Get-Command python -All -ErrorAction SilentlyContinue)) {
        if ($p.Source -match 'WindowsApps') { continue }
        $py = @{ Exe = $p.Source; Args = @(); Ver = 'path' }
        if (Test-Python64 $py) { return $py }
    }

    foreach ($v in @('312', '311', '310', '38')) {
        foreach ($base in @($env:LOCALAPPDATA, 'C:\')) {
            if ($base -eq 'C:\') {
                $cand = "C:\Python$v\python.exe"
            } else {
                $cand = Join-Path $base "Programs\Python\Python$v\python.exe"
            }
            if (Test-Path $cand) {
                $py = @{ Exe = $cand; Args = @(); Ver = "3.$($v.Substring(1))" }
                if (Test-Python64 $py) { return $py }
            }
        }
    }

    if (Get-Command py -ErrorAction SilentlyContinue) {
        $py = @{ Exe = 'py'; Args = @('-3'); Ver = '3.x' }
        if (Test-Python64 $py) { return $py }
    }
    return $null
}

function Find-WD14Model {
    $cfgPath = Join-Path $here 'wd14_config.json'
    if (Test-Path $cfgPath) {
        try {
            $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json
            $dir = [string]$cfg.model_dir
            $preferred = [string]$cfg.model
            if ($dir -and (Test-Path $dir)) {
                if ($preferred.EndsWith('.onnx')) {
                    $name = $preferred
                } else {
                    $name = "$preferred.onnx"
                }
                $mp = Join-Path $dir $name
                if ((Test-Path $mp) -and (Test-Path (Join-Path $dir ([IO.Path]::GetFileNameWithoutExtension($name) + '.csv')))) {
                    return @{ Dir = (Resolve-Path $dir).Path; Model = $name }
                }
            }
        } catch {}
    }

    $envModel = $env:WD14_MODEL
    if ($envModel -and (Test-Path $envModel)) {
        $dir = Split-Path $envModel -Parent
        $csv = Join-Path $dir ([IO.Path]::GetFileNameWithoutExtension($envModel) + '.csv')
        if (Test-Path $csv) { return @{ Dir = (Resolve-Path $dir).Path; Model = (Split-Path $envModel -Leaf) } }
    }

    $roots = @()
    foreach ($r in @(
        (Split-Path $here -Parent),
        (Split-Path (Split-Path $here -Parent) -Parent),
        $env:COMFYUI_DIR,
        (Join-Path $env:USERPROFILE 'Documents'),
        (Join-Path $env:USERPROFILE 'Desktop')
    )) {
        if ($r -and (Test-Path $r) -and ($roots -notcontains $r)) { $roots += $r }
    }

    $nodes = @()
    foreach ($root in $roots) {
        foreach ($pattern in @(
            'custom_nodes\comfyui-wd14-tagger',
            'custom_nodes\ComfyUI-WD14-Tagger',
            'ComfyUI\custom_nodes\comfyui-wd14-tagger',
            'ComfyUI\custom_nodes\ComfyUI-WD14-Tagger',
            'ComfyUI-Installs\*\ComfyUI\custom_nodes\comfyui-wd14-tagger',
            'ComfyUI-Installs\*\ComfyUI\custom_nodes\ComfyUI-WD14-Tagger'
        )) {
            $found = Get-Item (Join-Path $root $pattern) -ErrorAction SilentlyContinue
            if ($found) { $nodes += $found.FullName }
        }
        if ($nodes.Count -eq 0) {
            $nodes += Get-ChildItem -LiteralPath $root -Directory -Recurse -Depth 6 -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^comfyui-wd14-tagger$' } |
                Select-Object -ExpandProperty FullName
        }
        if ($nodes.Count -gt 0) { break }
    }

    foreach ($node in ($nodes | Select-Object -Unique)) {
        $models = Join-Path $node 'models'
        if (-not (Test-Path $models)) { continue }
        $onnx = Get-ChildItem -LiteralPath $models -Filter '*.onnx' -File -ErrorAction SilentlyContinue |
            Sort-Object { if ($_.Name -eq 'wd-v1-4-moat-tagger-v2.onnx') { 0 } else { 1 } }, Name |
            Where-Object { Test-Path (Join-Path $models ($_.BaseName + '.csv')) } |
            Select-Object -First 1
        if ($onnx) {
            return @{ Dir = (Resolve-Path $models).Path; Model = $onnx.Name }
        }
    }
    return $null
}

function Write-WD14Config($modelInfo) {
    if (-not $modelInfo) { return }
    $cfgPath = Join-Path $here 'wd14_config.json'
    $body = [ordered]@{
        model_dir = $modelInfo.Dir.Replace('\', '/')
        model = [IO.Path]::GetFileNameWithoutExtension($modelInfo.Model)
        threshold = 0.35
        character_threshold = 0.85
    } | ConvertTo-Json
    Set-Content -LiteralPath $cfgPath -Value $body -Encoding UTF8
}

function Open-Workbench {
    if ($NoLaunch) {
        Write-Host ""
        Write-Host "安装完成。运行 启动工作台.bat 或 python app.py 即可启动。" -ForegroundColor Green
        return
    }
    & (Join-Path $here 'launch.ps1')
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  提示词工作台 - 安装向导" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "[1/6] 检测 64 位 Python..." -ForegroundColor Yellow
$py = Find-Python
if (-not $py) {
    Write-Host "[错误] 没有检测到可用的 64 位 Python。" -ForegroundColor Red
    Write-Host "请安装 Python 3.10-3.12（推荐 3.12），或把 pythonw.exe 完整路径写入 python_path.txt。"
    if (-not $NoLaunch) { Read-Host "按回车退出" }
    exit 1
}
$verLine = (Invoke-Python $py @('-c', 'import sys;print(sys.version.split()[0]);print(sys.executable)')) -join ' '
Write-Host "      已找到: $($py.Exe) $($py.Args -join ' ')"
Write-Host "      $($verLine.Trim())"

Write-Host ""
Write-Host "[2/6] 安装图反推依赖..." -ForegroundColor Yellow
if ($SkipDeps) {
    Write-Host "      已跳过依赖安装（-SkipDeps）"
} else {
    $ver = (($verLine -split "`r?`n")[0]).Trim()
    if ($ver -match '^3\.8') {
        $numpySpec = 'numpy==1.24.4'
    } else {
        $numpySpec = 'numpy>=1.24,<2'
    }
    Invoke-Python $py @('-m', 'pip', 'install', '--disable-pip-version-check', '--progress-bar', 'on', 'pillow>=10.0', $numpySpec) | Write-Host
    Write-Host "      --- onnxruntime ---"
    Invoke-Python $py @('-m', 'pip', 'install', '--disable-pip-version-check', '--progress-bar', 'on', 'onnxruntime') | Write-Host
    if ($LASTEXITCODE -ne 0) {
        Write-Host "      [提示] onnxruntime 安装失败：图片反推不可用，其他功能不受影响。" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "[3/6] 关联 ComfyUI WD14 Tagger..." -ForegroundColor Yellow
$wd14 = Find-WD14Model
if ($wd14) {
    Write-WD14Config $wd14
    Write-Host "      已连接: $(Join-Path $wd14.Dir $wd14.Model)" -ForegroundColor Green
} else {
    Write-Host "      未找到 WD14 模型；图反推暂不可用。"
    Write-Host "      可先在 ComfyUI 使用一次 WD14 Tagger，或在 wd14_config.json 指定模型目录。"
}

Write-Host ""
Write-Host "[4/6] 选择扩写模式：" -ForegroundColor Yellow
Write-Host "      1 = API（推荐，需要 DeepSeek Key）"
Write-Host "      2 = 完整离线版（Ollama + 本地模型，约 7 GB）"
Write-Host "      3 = 模板/词库模式（当前默认，可稍后配置）"
if ([string]::IsNullOrWhiteSpace($Mode)) {
    $Mode = Read-Host "请输入 1 / 2 / 3 后回车（默认 3）"
    if ([string]::IsNullOrWhiteSpace($Mode)) { $Mode = '3' }
}

if ($Mode -eq '1') {
    Write-Host ""
    Write-Host "[5/6] 配置 DeepSeek API..." -ForegroundColor Yellow
    $cfg = Join-Path $here 'api_config.json'
    if (Test-Path $cfg) {
        Write-Host "      api_config.json 已存在，跳过。"
    } else {
        Copy-Item (Join-Path $here 'api_config.example.json') $cfg
        Write-Host "      已生成 api_config.json。"
        if (-not $NoLaunch) { Start-Process notepad $cfg }
    }
} elseif ($Mode -eq '2') {
    Write-Host ""
    Write-Host "[5/6] 检测并拉取 Ollama 模型..." -ForegroundColor Yellow
    if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
        Write-Host "      未检测到 Ollama，请从 https://ollama.com/download/windows 安装后重试。" -ForegroundColor Yellow
    } else {
        & ollama pull qwen2.5:7b
        & ollama pull goonsai/qwen2.5-3b-goonsai-nsfw-100k
    }
} else {
    Write-Host ""
    Write-Host "[5/6] 使用词库与模板模式，无需外部模型。" -ForegroundColor Green
}

Write-Host ""
Write-Host "[6/6] 启动..." -ForegroundColor Yellow
Open-Workbench
