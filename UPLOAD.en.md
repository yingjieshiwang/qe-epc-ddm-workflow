# Uploading from another computer

Target: public repository `yingjieshiwang/qe-epc-ddm-workflow`.

This package has not been uploaded to GitHub. Extract the complete archive. The `qe-epc-ddm-workflow/` folder contains clean source files; `qe-epc-ddm-workflow.bundle` preserves the committed Git history.

## Recommended: restore the bundle and push

Install [Git](https://git-scm.com/downloads) and [GitHub CLI](https://cli.github.com/). In PowerShell, from the outer extracted directory:

```powershell
powershell -File .\upload-from-bundle.ps1
```

The helper restores a fresh local repository, starts official GitHub login if needed, verifies the account, and creates/pushes the public repository. It never takes a password/token argument and refuses an existing remote repository rather than overwriting it.

If script execution is disabled, use the manual commands without changing the system policy:

```powershell
git clone -b main .\qe-epc-ddm-workflow.bundle .\qe-epc-ddm-workflow-upload
cd .\qe-epc-ddm-workflow-upload
git remote remove origin
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
gh api user --jq .login
```

Verify the login is `yingjieshiwang`, then:

```powershell
gh auth setup-git
gh repo create yingjieshiwang/qe-epc-ddm-workflow --public --source . --remote origin --push
gh repo view yingjieshiwang/qe-epc-ddm-workflow --web
```

The workflow scope allows uploading the included GitHub Actions file. Verify the Actions run after pushing; local tests are not a claim that remote CI has run.

## Web upload alternative

Create an empty public repository on GitHub and upload the contents of `qe-epc-ddm-workflow/`, preserving subdirectories. Do not upload the ZIP, bundle, outer packaging files, or an extra enclosing source directory. Browser upload can omit hidden files, so Git upload is preferred.

## Local demo

From the source/restored directory:

```powershell
python -m venv .venv
.venv\Scripts\python.exe -m pip install -e ".[test]"
.venv\Scripts\python.exe -m pytest -q
.venv\Scripts\python.exe -m qe_ddm.cli demo --output runs/toy --threads 2
```

Dependency installation needs network access. The toy runs offline once compatible dependencies are installed. Real QE/EPW calculations need external installations and material-specific adapters; see the README and implementation-status page.

`MANIFEST.sha256` and `PACKAGE_INFO.json` record file integrity, commit identity and validation scope. Credentials, browser profiles, virtual environments and large calculation data are not included.
