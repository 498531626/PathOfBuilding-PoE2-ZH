# 汉化版维护与候选包审核

默认分支为 [localization](https://github.com/498531626/PathOfBuilding-PoE2-ZH/tree/localization)。只向个人 Fork 推送。换机参见 [HANDOFF.md](HANDOFF.md)。

## 复现当前基准

在 Windows x64 使用 Git、Python 3.12 以上、PowerShell 7、curl.exe、tar.exe 和 Windows 自带的 .NET Framework 4 编译器。便携包构建不需要额外安装字体。测试在独立目录启动应用，需要可创建图形上下文的 Windows 环境。首次运行可先打印上游差异。

```powershell
python tools/zh-CN/prepare.py
python tools/zh-CN/test_prepare.py -v
$baseline = Get-Content tools/zh-CN/baseline.json -Raw | ConvertFrom-Json
$zip = "../en-$($baseline.version).zip"
curl.exe -fL --retry 2 -o $zip "https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/download/$($baseline.version)/PathOfBuildingCommunity-PoE2-Portable.zip"
if ((Get-FileHash $zip).Hash -ne $baseline.digest) { throw '上游包不匹配' }
python tools/zh-CN/package.py $zip ../dist
if ($LASTEXITCODE) { throw '打包失败' }
$tag = (Select-String -Path src/Modules/ChineseUpdate.lua -Pattern 'version = "([^"]+)"').Matches[0].Groups[1].Value
$results = "../qa-$(Get-Date -Format yyyyMMdd-HHmmss)"
./tools/zh-CN/verify.ps1 -EnglishZip $zip -ChineseZip "../dist/PoB2-zh-CN-$tag.zip" -Results $results
```

如果已有上一版正式包，先按发布记录核对它的 SHA-256。把上面的打包命令换成下列命令即可验证真实旧文件的本地升级。测试在临时目录中解压旧包、写入样例构建和设置、安装候选包，然后逐文件比对。未指定旧包时测试使用模拟旧版本。

```powershell
python tools/zh-CN/package.py $zip ../dist --previous ../PoB2-zh-CN-v0.26.0-zh.1.zip
```

仅使用 `dist` 目录的 ZIP 供试用。先完整解压至有写权限的新目录，启动根目录的 `Path of Building-PoE2.exe`。测试目录中临时追加的脚本会执行自动测试后退出。重新打包后要重新验收，编译时间及压缩元数据可能导致文件哈希不同。

## 验收汉化

运行验证会同时生成[可筛选的验收报告](AUDIT.md)。在结果目录打开 `audit/index.html`，先看疑似退化、界面英文和截断风险。严格模式请使用 `-StrictLocalization`。

## 核对词库

```powershell
python tools/zh-CN/catalog.py ../PoE2DB-cache --refresh
if ($LASTEXITCODE) { throw '来源不完整，请保留已验证词库' }
python tools/zh-CN/gems.py ../PoE2DB-cache
git diff --stat -- src/Localization docs/zh-CN
```

- [PoE2DB 简中站](https://poe2db.tw/cn/)为游戏术语来源。同页英文仅用于对齐。按页面、链接标识、词缀族和参数核对原文，排除冲突。生成器在写入前检查关键条目。缓存放在仓库外，玩家端不抓取网页。
- [宝石表](../../src/Localization/GemNames.lua)行尾是来源链接。[综合词库](../../src/Localization/Catalog.lua)行尾的第一段对应简中站索引页，后一段是该页的链接标识、属性族或标签类别。天赋的 `data/` 路径对应站点根目录，井号后为节点编号。抓取文件的 SHA-256 见[来源索引](source-index.json)。
- 当前上游树按 GameVersions.lua 最后一个版本读取。历史简中天赋仅在数字编号、stringId 和英文名称均与当前数据相同时采用，属性还须对照当前属性原文与参数。若当前数据库版本更新，检查 collect_trees 中的数据版本列表。冲突优先复查新版本，不批量猜译。
- [宝石待核清单](gems-pending.json)与[其余待核清单](pending.json)由生成器维护。添加来源或修正匹配条件后重跑，核对新增、改变和消失的条目。普通按钮文案在 Interface.lua。保留原版标识和计算，别把展示文本写回计算或存档。
- 便携包保留上游 LICENSE.md 和字形的 OFL.txt。[PoE2DB 主页](https://poe2db.tw/cn/)标有版权信息，本次未查到明确覆盖批量再分发的许可，公开发行前仍需核实相关使用条件。不得把网站缓存或个人存档上传到公开仓库。

## 自动跟进与人工发布

[自动流程](https://github.com/498531626/PathOfBuilding-PoE2-ZH/actions/workflows/zh-cn.yml)每天 UTC 04:23 检查[英文最新正式版](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/latest)。可以在 Actions 中选 PoE2 Chinese candidate，选 localization 并点击 Run workflow。若定时任务停用，先在该页点 Enable workflow。保留从上游继承的十个工作流为停用状态。新引入工作流必须复核。

1. 无新版时结束。新版本在临时检出的 candidate 分支合并、复查词库、下载及校验官方 ZIP，随后执行打包、升级测试及同版本互通。此步骤只有读取仓库权限。
2. 合并冲突、工具变化、来源异常或测试失败时查看失败步骤，原正式版保持不动。可在临时分支本地合并相应上游标签并逐文件处理冲突。不要用全量覆盖绕过冲突。重新执行本页命令，先核查基准版本及 SHA，再核查待翻译清单、存档和截图。
3. 全部通过后，独立任务校验 ZIP 和 Git 提交父节点，推送候选分支并生成未发布的 GitHub Release 草稿。审核资料在工作流产物 reviewed-files 中。出现同名候选分支时不会强制覆盖。已审核版本需合入 localization 才会推进跟踪基准。仅修改译文时递增 ChineseUpdate.lua 的汉化修订号。
4. 核对候选代码、ZIP、校验和、未验证项和所有者确认的具体版本。只有所有者明确确认后才可对该草稿进行正式发布。保留文件名 `PoB2-zh-CN-v主.次.补丁-zh.修订.zip`。玩家端只认个人 Fork 已公开的正式版，检查下载地址及 GitHub 的 SHA-256 摘要。草稿和预发布不可用于在线升级测试。
5. 升级前可备份 Builds 与 Settings.xml。更新程序先下载至安装目录下的独立暂存区，验证后逐文件替换。遇到写入异常时按逆序恢复。若异常断电或恢复失败，请先保留暂存区 previous 和个人文件，再解压上一个已验收版本到新目录，仅迁移个人构建与设置。不要覆盖未知用户目录。需要向所有玩家回退时以更高修订号重新走审核流程。

公开 Fork 的普通访客可阅读和提出拉取请求，未经授权不能直接改写维护分支。当前仓库未开启 Issues，若需接收问题单可由管理员在 Settings → General → Features 中开启。
