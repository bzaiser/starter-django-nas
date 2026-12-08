param(
    [switch]$Update,
    [switch]$Check,
    [int]$Port = 8000
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

function Invoke-Py {
    param([string[]]$ArgsList)
    & $py @ArgsList
    if ($LASTEXITCODE -ne 0) {
        throw "Befehl fehlgeschlagen (Exit $LASTEXITCODE): python $($ArgsList -join ' ')"
    }
}

$venvDir = Join-Path $PSScriptRoot ".venv"
$py = Join-Path $venvDir "Scripts\python.exe"
$firstRun = $false

if (-not (Test-Path $py)) {
    Write-Host "[1/4] Erstelle .venv..." -ForegroundColor Cyan
    python -m venv $venvDir
    if ($LASTEXITCODE -ne 0) { throw "python -m venv fehlgeschlagen (Exit $LASTEXITCODE)" }
    $firstRun = $true
}

foreach ($dir in @("data\media", "staticfiles")) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

if (-not (Test-Path ".env") -and (Test-Path ".env.example")) {
    Copy-Item ".env.example" ".env"
    Write-Host "[ok] .env aus .env.example erstellt" -ForegroundColor Green
}

if ($firstRun -or $Update) {
    Write-Host "[2/4] Installiere externe Pakete & Baukasten-Kits (lokal editable bevorzugt)..." -ForegroundColor Cyan
    $parentDir = Split-Path $PSScriptRoot -Parent
    $extDeps = @()
    $kitUrlsFallback = @()
    $localEditable = [System.Collections.Generic.List[string]]::new()

    if (Test-Path "requirements.txt") {
        foreach ($rawLine in (Get-Content "requirements.txt")) {
            $line = $rawLine.Trim()
            if (-not $line -or $line.StartsWith("#")) { continue }
            if ($line -match "/(django-design-studio|[^/]+-django-kit)/archive/") {
                $slug = $Matches[1]
                $localPath = Join-Path $parentDir $slug
                if (Test-Path $localPath) {
                    if (-not $localEditable.Contains($localPath)) { $localEditable.Add($localPath) }
                } else {
                    $kitUrlsFallback += $line
                }
            } else {
                $extDeps += $line
            }
        }
    }

    if ($extDeps.Count -gt 0) {
        Invoke-Py (@("-m", "pip", "install") + $extDeps)
    }

    $dsPath = Join-Path $parentDir "django-design-studio"
    if ((Test-Path $dsPath) -and (-not $localEditable.Contains($dsPath))) {
        $localEditable.Add($dsPath)
    }
    Get-ChildItem $parentDir -Directory -Filter "*-django-kit" -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not $localEditable.Contains($_.FullName)) { $localEditable.Add($_.FullName) }
    }

    if ($localEditable.Count -gt 0) {
        $kitArgs = @("-m", "pip", "install", "--no-deps")
        foreach ($p in $localEditable) { $kitArgs += @("-e", $p) }
        Invoke-Py $kitArgs
    }
    if ($kitUrlsFallback.Count -gt 0) {
        Invoke-Py (@("-m", "pip", "install", "--upgrade", "--no-deps") + $kitUrlsFallback)
    }
}

if ($Check) {
    Write-Host "[Check] Fuehre Pflicht-Pruefungen in .venv aus..." -ForegroundColor Cyan
    Invoke-Py @("manage.py", "check")
    Invoke-Py @("manage.py", "makemigrations", "--check", "--dry-run")
    Invoke-Py @("manage.py", "design_studio_doctor", "--strict")
    Invoke-Py @("manage.py", "test")
    Write-Host "[OK] Alle Checks bestanden." -ForegroundColor Green
    exit 0
}

Write-Host "[3/4] Pruefe Migrationen..." -ForegroundColor Cyan
Invoke-Py @("manage.py", "migrate", "--noinput")

$hasAdmin = & $py -c "import os, django; os.environ.setdefault('DJANGO_SETTINGS_MODULE','config.settings'); django.setup(); from django.contrib.auth import get_user_model; print(1 if get_user_model().objects.filter(is_superuser=True).exists() else 0)"
if ($LASTEXITCODE -eq 0 -and "$hasAdmin".Trim() -eq "0") {
    Write-Host "[!] Noch kein Admin vorhanden - bitte jetzt anlegen:" -ForegroundColor Yellow
    Invoke-Py @("manage.py", "createsuperuser")
}

Write-Host "[4/4] Starte Dev-Server (Auto-Reload aktiv) auf http://127.0.0.1:$Port ..." -ForegroundColor Green
Invoke-Py @("manage.py", "runserver", "0.0.0.0:$Port")
