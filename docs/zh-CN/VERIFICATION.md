# 简体中文 Windows 首版实测

基准为 [v0.26.0 英文正式便携版](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.26.0)，[v0.26.0-zh.1 正式版](https://github.com/498531626/PathOfBuilding-PoE2-ZH/releases/tag/v0.26.0-zh.1)的代码为 [056d4b8d](https://github.com/498531626/PathOfBuilding-PoE2-ZH/commit/056d4b8dfc5f18e5714c10be496a1b3aa5ac2bc0)。[复现步骤与维护说明](MAINTENANCE.md) · [分阶段验收标准](PLAN.md)

- 文件名为 `PoB2-zh-CN-v0.26.0-zh.1.zip`。SHA-256 为 `2eb6f831174bcea45123cc813511da203114b632238629003dae31eb00e3b679`。
- 候选包从上游完整 ZIP 构建。另取干净副本，不注入测试代码，独立启动并正常关闭，退出码 0，设置文件与 Builds 目录在便携目录内。自动测试只改临时解压副本，英文和中文均为非开发模式。
- 本轮覆盖固定样例，不代表全量内容或所有硬件都已验收。2026-12-18，所有者确认按本页所列哈希发布首个正式版。后续版本仍需再确认。

以下统计对应首版。后续开发进度见[第二版补译与升级验收](PATCH-2.md)。

## 七阶段结果与缺口

| 阶段 | 已验证 | 仍需复核 |
| --- | --- | --- |
| 1 输入与显示 | 通过独立 Windows 窗口消息与 GLFW 回调输入“火球”，校验 160 个汉字的测宽、选区替换、退格、前删、光标与模拟粘贴。[字形截图](evidence/zh-glyphs.jpg) | 实际拼音候选框、真实剪贴板、不同系统字体与分辨率。 |
| 2 术语 | 宝石 1156/1247，底材 1826/1842，传奇名称 420/433，天赋名称 2015/2189，技能说明 968/1257。另有 3000 条属性模板和 1689 条天赋属性原文对应。 | 分类分母不同，不可相加。未核对项和一对多关系继续保留英文。见[首版综合清单](https://github.com/498531626/PathOfBuilding-PoE2-ZH/blob/v0.26.0-zh.1/docs/zh-CN/pending.json)和[首版宝石清单](https://github.com/498531626/PathOfBuilding-PoE2-ZH/blob/v0.26.0-zh.1/docs/zh-CN/gems-pending.json)。 |
| 3 页面与检索 | 依次打开九个构建页，在 125% 缩放下打开选项与中文帮助，虚拟尺寸 1536×807。技能选择器的 1044 个已匹配标签可测宽。火球、闪避节点和无始之时的中英文检索都命中同一条目。[火球提示](evidence/fireball.txt) | 未覆盖每种技能变体、所有错误提示、旧更新记录和动态组合。长下拉选项可能截断，例如 Guardian 的待核提示。 |
| 4 中文装备 | 实际头盔文本按原消息单行及恢复换行两种输入测试。数值、同名戒指与未知行见下文。 | 还需覆盖更多类别、复杂插槽、不同客户端格式和未确认底材。 |
| 5 互通 | 对照原版，空白构建 637 个数值相同。复杂样例的 XML 与分享码四条往返路径均通过，857 个数值无差异。[可复查报告](evidence/report.json) | 不能由有限样例推断全部构建兼容。原版显示中文稀有名与未识别行时会看到编码。 |
| 6 更新 | 真实安装代码用模拟旧版本标记升级到本候选包，2095 个文件逐个校验一致，设置和测试构建未变。哈希错误、截断、路径越界、写入设置、写入失败回滚均通过。离线、非正式版本过滤、对话框关闭和启动参数用模拟响应或模拟进程验证。 | 尚无两个公开汉化版本可实测联网下载重启链路。未测试安装中断电。 |
| 7 维护 | [GitHub 实际运行](https://github.com/498531626/PathOfBuilding-PoE2-ZH/actions/runs/50245020082)确认无新版不重复构建、不触发草稿。五种编排情形的本地模拟测试通过。 | 首版草稿由维护端创建，经确认后正式发布。仍需真实新版触发云端合并、图形测试、候选分支与草稿全流程。核查术语使用与分发条件。 |

## 界面证据

截图来自应用内部截图功能。九个构建页均记录在本地验收输出，以下为可公开复查的样例。

[配置](evidence/zh-config.jpg) · [天赋树](evidence/zh-tree.jpg) · [技能](evidence/zh-skills.jpg) · [物品](evidence/zh-items.jpg) · [计算](evidence/zh-calcs.jpg)

## 装备和计算

[卡马萨冠冕](https://poe2db.tw/cn/Kamasan_Tiara)匹配 Kamasan Tiara。物品等级 81，需求等级 75，智慧 90，品质 0。识别能量护盾提高 93%、属性需求降低 15%、命中值 +18、照亮范围提高 5%、火焰抗性 +30%。词缀区间和等阶不作为属性数值。计算得到能量护盾 199。加入测试未知词缀 +999% 后保留原文，仍为 199，提示框与[红色警告行](evidence/partial.txt)均通过断言。提示文件中的 ^1 表示红色。

[双玉戒指](https://poe2db.tw/cn/Two-Stone_Ring)按固有属性确定底材。三件均为 15%，已装备上述头盔。按火、冰、电顺序检查结果。

| 内部标识末段 | 火焰 | 冰霜 | 闪电 |
| --- | ---: | ---: | ---: |
| FourRing13a | -5% | -35% | -50% |
| FourRing13b | -5% | -50% | -35% |
| FourRing13c | -20% | -35% | -35% |

缺少区分同名底材的信息时拒绝猜选。中文装备导入保留原品质。为了防止原版过滤非 ASCII 字符，稀有名称与未知行在原有文本字段内用可逆标记保存，中文端显示原文。未知行不作为有效属性参与计算。

## 双向往返

[测试构建](evidence/example.xml) · [分享码](evidence/example.txt) · [全部 857 项数值](evidence/example-values.txt)

固定 81 级，含火球、召唤物、天赋 13828、敌人已被点燃、头盔和戒指。每一端真实打开 XML 或解码载入分享码，再保存和重新导出。英文 → 中文 → 英文、中文 → 英文 → 中文分别对两种格式执行。此次初始文件、中间文件和回传文件同格式逐字节相同。早期样例分配节点却使用自动等级，原版自行重载时也会由 1 级变到 2 级，故改为显式固定等级，未修改计算公式。

## 术语与字形来源

宝石只通过 PoE2DB 同一链接的英文名与简中名配对，再与原版唯一名称核对。使用[技能宝石](https://poe2db.tw/cn/Skill_Gems)、[辅助宝石](https://poe2db.tw/cn/Support_Gems)、[Spirit Gems 简中索引](https://poe2db.tw/cn/Spirit_Gems)。[生成结果](../../src/Localization/GemNames.lua)逐条附简中链接。原始 1,247 条中匹配 1,156 条，缺译或歧义的 91 条见[首版清单](https://github.com/498531626/PathOfBuilding-PoE2-ZH/blob/v0.26.0-zh.1/docs/zh-CN/gems-pending.json)。这些是名称匹配统计，不代表整个游戏的翻译覆盖率。

更新词库使用 Python 3 与 curl。缓存放在仓库外，去掉 `--refresh` 可重用已有页面。必须审核生成差异和待核对项。

```powershell
python tools/zh-CN/gems.py ../PoE2DB-cache --refresh
```

字形页已随源码提交，普通开发无需安装字体。重新生成时使用 Noto Sans SC 可变字体、Python 3.14 与 Pillow 12.3.0。字体 SHA-256 为 `763146584cf0710223441356b4395e279021b0806c196614377a7a0174ae074a`，字形页遵循 [SIL Open Font License](../../src/Localization/OFL.txt)。此脚本依据 Unicode 码位生成两种字号的字形页，不会改动游戏数据。

```powershell
python tools/zh-CN/glyphs.py ../NotoSansSC-VF.ttf
```
