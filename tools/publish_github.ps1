param(
  [string]$Owner = 'yingjieshiwang',
  [string]$Repository = 'qe-epc-ddm-workflow'
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $taskRoot
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  throw 'Install the official GitHub CLI, https://cli.github.com/, then rerun.'
}
gh auth status
if ($LASTEXITCODE -ne 0) { throw 'Run gh auth login and complete the official browser login first.' }
$taskLogin = gh api user --jq .login
if ($LASTEXITCODE -ne 0 -or $taskLogin.Trim() -ne $Owner) { throw "Authenticated account must be $Owner." }
gh auth setup-git
if ($LASTEXITCODE -ne 0) { throw 'GitHub Git credential setup failed.' }
git diff --quiet
if ($LASTEXITCODE -ne 0) { throw 'Review and commit working tree changes before publishing.' }
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { throw 'Review and commit staged changes before publishing.' }
gh repo view "$Owner/$Repository" --json nameWithOwner 2>$null
if ($LASTEXITCODE -eq 0) { throw 'Repository already exists. Inspect it before explicitly pushing; this helper never overwrites an existing remote.' }
gh repo create "$Owner/$Repository" --public --source . --remote origin --push --description 'QE to electron-phonon coupling and corrected accelerated DDM: bilingual beginner documentation, symmetry checks and reproducible examples'
if ($LASTEXITCODE -ne 0) { throw 'Publication failed. Inspect the reported GitHub error before retrying.' }
gh repo view "$Owner/$Repository" --json url,isPrivate,defaultBranchRef
if ($LASTEXITCODE -ne 0) { throw 'Repository verification failed.' }
