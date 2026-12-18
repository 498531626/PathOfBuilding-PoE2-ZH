# 在另一台电脑上继续 PoE2 汉化

[项目入口](../../AGENTS.md) · [七阶段开发计划](PLAN.md)

## 当前交接点

| 项目 | 记录 |
| --- | --- |
| 当前状态 | 七个阶段均有实现与测试材料，仍有未验收项。详见[验收报告](VERIFICATION.md)。 |
| 个人 Fork | [498531626/PathOfBuilding-PoE2-ZH](https://github.com/498531626/PathOfBuilding-PoE2-ZH)，公开仓库，跟踪英文正式版。 |
| 开发分支 | `localization`，首版代码 `056d4b8d`。只在个人 Fork 工作，不向上游推送。 |
| 英文基准 | [v0.26.0](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.26.0)，提交 `3d6df1a6600976d50131baa5698e606f31e51db5`。 |
| 当前正式版 | [v0.26.0-zh.1](https://github.com/498531626/PathOfBuilding-PoE2-ZH/releases/tag/v0.26.0-zh.1) 于 2026-12-18 经所有者明确确认后发布。[玩家使用说明](PLAYER.md)。ZIP 的 SHA-256 为 `2eb6f831174bcea45123cc813511da203114b632238629003dae31eb00e3b679`。 |
| 开发版 | `v0.26.0-zh.2` 已在本地打包，未发布。宝石名称匹配 1212/1247，技能说明匹配 1010/1257，灵体与野兽名称匹配 534/542。见[补译与升级验收](PATCH-2.md)。 |
| 验证 | 用户提供的稀有头盔两种格式均识别五行属性，能量护盾 199。四条双向往返中 857 个数值无差异。整包本地升级、文件校验与模拟失败测试已通过。 |
| 自动维护 | [最新工作流运行](https://github.com/498531626/PathOfBuilding-PoE2-ZH/actions/runs/50247223410)无新版，跳过构建。已停用继承的 10 个工作流，保留独立检查。[构建、复核、草稿、回滚说明](MAINTENANCE.md)。 |
| 汉化验收 | 见[使用方法和覆盖边界](AUDIT.md)。已将验收接入 verify.ps1。以后用本轮未发布的 zh.2 候选包作为对照，哈希和与 eee080f0 的比较见[补译记录](PATCH-2.md)。严格验收仍未通过。本地报告和测试程序不进玩家包。 |
| 下一步 | 优先按报告中的提示原文核对宝石、传奇物品和配置条件。再查看[待核对清单](pending.json)和[宝石清单](gems-pending.json)，复查长下拉项、动态说明、未覆盖的装备类别与真实拼音输入。补测真实上游新版及在线升级，复核术语分发条件。 |
| 正式发布 | 仅 v0.26.0-zh.1 已批准并正式发布。此版本的附件不可替换。继续开发 v0.26.0-zh.2。发布前需复核最终包，并单独取得所有者确认。 |

**换机注意**　上面记录的源码提交用于复现本正式版，开发应拉取分支最新提交以包含文档。只从 ZIP 解压试用，不从自动测试副本运行。不要将个人路径、登录信息或原始缓存随代码提交。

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
