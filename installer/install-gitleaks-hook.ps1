$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "========================================"
Write-Host " GripoFlow Secret Protection Installer"
Write-Host "========================================"
Write-Host ""

# --------------------------------------------------
# 1. Verify Git repository
# --------------------------------------------------

try {
    git rev-parse --show-toplevel | Out-Null
}
catch {
    Write-Host "ERROR: This script must be run inside a Git repository." -ForegroundColor Red
    exit 1
}

$repoRoot = (git rev-parse --show-toplevel).Trim()

Write-Host "[1/4] Git repository detected:"
Write-Host "      $repoRoot"
Write-Host ""

# --------------------------------------------------
# 2. Verify Gitleaks
# --------------------------------------------------

Write-Host "[2/4] Checking Gitleaks..."

$gitleaks = Get-Command gitleaks -ErrorAction SilentlyContinue

if (-not $gitleaks) {

    Write-Host "Gitleaks was not found." -ForegroundColor Yellow
    Write-Host "Installing Gitleaks using winget..."
    Write-Host ""

    winget install --id Gitleaks.Gitleaks --accept-source-agreements --accept-package-agreements

    Write-Host ""
    Write-Host "Gitleaks was installed."
    Write-Host "Please restart PowerShell and run the installer again."
    exit 0
}

$gitleaksVersion = gitleaks version

Write-Host "      Gitleaks $gitleaksVersion detected."
Write-Host ""

# --------------------------------------------------
# 3. Create Git hook
# --------------------------------------------------

Write-Host "[3/4] Installing pre-commit hook..."

$hooksDir = Join-Path $repoRoot ".githooks"
$hookPath = Join-Path $hooksDir "pre-commit"

New-Item -ItemType Directory -Force -Path $hooksDir | Out-Null

$hookContent = @'
#!/bin/sh

echo ""
echo "Running Gitleaks secret scan..."
echo ""

gitleaks git --redact

if ($LASTEXITCODE -ne 0) {
    echo ""
    echo "========================================"
    echo "COMMIT BLOCKED"
    echo "Secrets were detected by Gitleaks."
    echo "Remove the detected secrets before committing."
    echo "========================================"
    echo ""

    exit 1
}

echo ""
echo "Gitleaks scan passed."
echo ""
exit 0
'@

Set-Content -Path $hookPath -Value $hookContent -Encoding ASCII

Write-Host "      Hook created:"
Write-Host "      $hookPath"
Write-Host ""

# --------------------------------------------------
# 4. Configure Git
# --------------------------------------------------

Write-Host "[4/4] Configuring Git..."

git config core.hooksPath .githooks

Write-Host "      core.hooksPath = .githooks"
Write-Host ""

# --------------------------------------------------
# Verification
# --------------------------------------------------

Write-Host "========================================"
Write-Host " Installation Complete"
Write-Host "========================================"
Write-Host ""

Write-Host "Repository:"
Write-Host "  $repoRoot"
Write-Host ""

Write-Host "Hook:"
Write-Host "  .githooks\pre-commit"
Write-Host ""

Write-Host "Git hooks path:"
git config core.hooksPath

Write-Host ""
Write-Host "Gitleaks:"
gitleaks version

Write-Host ""
Write-Host "Secret protection is now ENABLED."
Write-Host ""