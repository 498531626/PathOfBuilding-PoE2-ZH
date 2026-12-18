# 在另一台电脑上继续 PoE2 汉化

[项目入口](../../AGENTS.md) · [七阶段开发计划](PLAN.md)

## 当前交接点

| 项目 | 记录 |
| --- | --- |
| 当前状态 | 七阶段开发已启动。第一阶段完成基础渲染及编辑验证，第二、三阶段已接入首批宝石名称和部分界面。仍在开发中。 |
| 个人 Fork | [498531626/PathOfBuilding-PoE2-ZH](https://github.com/498531626/PathOfBuilding-PoE2-ZH) |
| 开发分支 | `localization`。在另一台电脑上拉取此分支接续汉化。 |
| 英文基准 | [v0.26.0](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.26.0)，提交 `3d6df1a6600976d50131baa5698e606f31e51db5`。尚无汉化正式版。 |
| 验证情况 | 代码 `b0b4af6f` 的 [Windows 实测记录与复现命令](VERIFICATION.md)。空白构建 637 项输出一致，另有火球与双玉戒指样例。 |
| 下一步 | 验证真实输入法候选上屏和选区操作，复核 [91 条待核对宝石](gems-pending.json)，将术语覆盖扩展到天赋、装备、词缀及计算说明。 |
| 正式发布 | 尚未批准任何版本。每个候选包须单独确认。 |

**当前边界。** 已验证的宝石名称范围仅涉及选择器与检索。仍有英文界面。中文装备粘贴、复杂构建互通、汉化版更新与自动发布审核流程均待实现或验收。不要把测试目录作为发行包，测试脚本会自动退出。未经确认不要发布。

## 正常换机流程

两台电脑可使用同一个 GitHub 管理账号，也可使用获授权管理同一仓库的账号。两台电脑操作的是同一个个人 Fork。每台电脑各自登录 GitHub 和 Codex，Git 只同步已推送到远端的文件与历史。私有聊天、个人记忆、未提交改动、仅在本机的提交和本地工具配置均不会随之同步。

### 离开原电脑之前

1. 将本次范围、已完成内容、实际验证、遗留问题和下一步写回本文件。运行 `git status --short --branch` 与 `git diff --stat` 核对改动。只提交任务相关文件，提交前检查暂存区。
2. 将代码、文档和可公开的复现材料提交到同一工作分支，按授权推送到个人 Fork。工作未完成时可以使用单独的开发分支，避免将半成品合入默认分支。
3. 推送后先执行 `git fetch origin`，再对比 `git rev-parse HEAD` 与 `git rev-parse '@{upstream}'`，确认跟踪的是个人 Fork 的同名分支且提交一致。记录要交接的分支名。若尚未推送，明确说明哪些内容只在本机。
4. 同一账号也可能在两台电脑产生不同提交。切换时先停下原电脑的写入，再到新电脑同步。需要同时开发时按任务使用独立分支。

### 新电脑首次拉取

安装 Git 和 Codex。下列 PowerShell 示例使用 GitHub CLI。未安装 CLI 时可使用 Git 自带的认证流程或 GitHub Desktop。不要把令牌写进网址、文档或脚本。

先登录并确认当前账号对目标仓库有预期权限。公开仓库能下载并不证明有写入权限。如已有可用的 Git 凭据管理器，可直接使用下方克隆命令并跳过设置 GitHub CLI 凭据的步骤。

```powershell
gh auth login --hostname github.com --web
gh auth setup-git --hostname github.com
gh api user --jq '.login'
$repo = '498531626/PathOfBuilding-PoE2-ZH'
gh repo view $repo --json nameWithOwner,viewerPermission,defaultBranchRef
```

核对仓库所有者和仓库名。管理员账号应显示 `ADMIN`。在希望存放项目的父目录执行以下命令，目标目录应尚未使用。交接分支可为默认分支或上台电脑推送的工作分支。

```powershell
$branch = 'localization'
git clone --branch $branch https://github.com/498531626/PathOfBuilding-PoE2-ZH.git PoB2-ZH
Set-Location -LiteralPath .\PoB2-ZH
git status --short --branch
git log -1 --oneline
git remote
```

普通克隆只会自动建立 `origin`。确认它指向个人 Fork，若缺少 `upstream`，添加一次英文上游。该命令不会合并上游源码。

```powershell
if ((git remote) -notcontains 'upstream') {
    git remote add upstream https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2.git
}
git ls-files -- AGENTS.md docs/zh-CN/PLAN.md docs/zh-CN/HANDOFF.md
```

最后一条应显示三个文件。缺文件时先核对分支、远端和推送情况。用 Codex 打开这三个文件所在的仓库根目录，按当前交接点继续。

### 新电脑已有副本

先查看 `git status --short --branch`，再执行 `git fetch origin` 和 `git branch -vv`。确认当前分支就是交接分支、工作区干净且跟踪目标正确，才执行 `git pull --ff-only`。如果本地有修改、分支已分叉或不能快进，先保留双方工作并检查差异。不要强制覆盖、硬重置或盲目使用 GitHub 的同步 Fork 按钮。

### 给新会话的开场指令

> 请先读根目录 AGENTS.md、docs/zh-CN/PLAN.md 和 docs/zh-CN/HANDOFF.md，核对当前分支、远端来源、最新提交和本地改动。从交接点继续我本次指定的任务，检查改动并更新交接记录。未经本次对应版本的发布确认，不要正式发布。

## 后续交接模板

每次换机或完成阶段时替换上方过时的交接点。Git 历史用于追溯旧记录，不必把本次尚未生成的提交号写进它自身。

- **工作范围**　阶段、分支、上游标签、已测试的代码提交及汉化版本。
- **已完成**　可试用行为、关键文件、已变更的决策及其原因。
- **复现**　工具版本、依赖准备、可从仓库根目录执行的构建与测试命令。用相对路径，私有配置只写配置项名称。
- **验证**　每项分别注明实际通过、失败或未验证，附可共享的样例、截图或报告位置。
- **遗留与下一步**　首个可执行步骤、已知限制、需保留的工作、需要协调的分支。
- **同步与发布**　需接手的远端分支、未推送内容、候选包版本、校验值和审批状态。个人 Fork 的源代码推送与汉化正式发布分别记录。
