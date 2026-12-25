# 换电脑后上传 GitHub

目标仓库：`yingjieshiwang/qe-epc-ddm-workflow`，公开。

这个本地包尚未上传到 GitHub。里面的源码、教程和输入示例可以直接阅读；要保存已有提交历史，使用同包的 Git bundle 恢复仓库。

## 方法一：保留提交历史上传（推荐）

1. 把整个压缩包复制到新电脑并完整解压。不要只拿其中的源码子目录。
2. 安装 [Git](https://git-scm.com/downloads) 和 [GitHub CLI](https://cli.github.com/)。已有则跳过。
3. 在解压后的最外层目录打开 PowerShell，运行：

   ```powershell
   powershell -File .\upload-from-bundle.ps1
   ```

   如果系统策略不允许运行脚本，不必更改系统策略，按下面的手动命令执行即可。
4. 按 GitHub 官方浏览器提示登录 `yingjieshiwang`。脚本不接收密码或 token；也不会替你处理验证码。
5. 脚本从 bundle 恢复到新的 `qe-epc-ddm-workflow-upload` 目录，核对账号后创建公开仓库并推送。已有同名仓库时停止，不会覆盖或强推。

### 手动命令

在压缩包最外层执行：

```powershell
git clone -b main .\qe-epc-ddm-workflow.bundle .\qe-epc-ddm-workflow-upload
cd .\qe-epc-ddm-workflow-upload
git remote remove origin
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
gh api user --jq .login
```

确认输出是 `yingjieshiwang`，然后：

```powershell
gh auth setup-git
gh repo create yingjieshiwang/qe-epc-ddm-workflow --public --source . --remote origin --push
gh repo view yingjieshiwang/qe-epc-ddm-workflow --web
```

`workflow` 授权用于仓库中的 GitHub Actions 测试文件。上传后查看仓库的 **Actions** 页面是否通过；本地已通过测试不代表 GitHub CI 已实际运行。

## 方法二：网页上传源码

登录 GitHub，新建上述名字的公开空仓库，再选择 **Add file → Upload files**，上传解压后 `qe-epc-ddm-workflow` 文件夹里面的内容，保持目录结构。

不要把源码文件夹本身额外套一层，不要只上传 ZIP，也不要把 `qe-epc-ddm-workflow.bundle`、外层上传工具或校验文件放进源码仓库。网页上传可能漏掉 `.github`、`.gitignore` 等隐藏项，因此优先使用方法一。

## 新电脑本地试运行

进入源码或恢复出的仓库目录：

```powershell
python -m venv .venv
.venv\Scripts\python.exe -m pip install -e ".[test]"
.venv\Scripts\python.exe -m pytest -q
.venv\Scripts\python.exe -m qe_ddm.cli demo --output runs/toy --threads 2
```

安装依赖需要网络；已安装相容依赖后，教学例子可离线运行。真实 QE/EPW 材料整链还需要对应 HPC 环境和数据适配，见 README 与 `docs/12-status-and-provenance.md`。

## 校验压缩包

最外层 `MANIFEST.sha256` 列出包内每个文件的 SHA256，`PACKAGE_INFO.json` 给出提交号和验证范围。包不包含登录凭据、浏览器配置、虚拟环境或大型计算数据。
