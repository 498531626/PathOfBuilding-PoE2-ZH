# 中文输入、宝石检索及兼容性验证

基准为 [v0.26.0 正式便携版](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.26.0)。开发提交 `b0b4af6f` 在 Windows 上使用两份全新解压的副本测试。测试只向自己的窗口发送消息，独立目录中关闭更新检查。两个副本均未开启开发模式。

## 如何复现

在 Windows 仓库根目录使用 PowerShell 7。将官方 ZIP 放到仓库的上级目录，结果路径须不存在。脚本先校验 ZIP 的 SHA-256，再解压到新目录，中文副本只覆盖 [文件清单](../../tools/zh-CN/overlay.txt) 中的文件。

```powershell
./tools/zh-CN/verify.ps1 -EnglishZip ../PathOfBuildingCommunity-PoE2-Portable.zip -Results ../PoB2-check-01
```

检查输出目录下 `en` 和 `zh` 的 `probe.log`、`SimpleGraphic/Screenshots`、XML、分享码与数值对照文件。临时副本中的 Launch.lua 含自动测试脚本，只用于验证。

| 项目 | 已取得的结果 |
| --- | --- |
| 中文绘制 | [测试窗口截图](evidence/zh-glyphs.jpg)显示 160 个不同汉字，另核对文字宽度、颜色标记与光标位置。 |
| 输入与编辑 | Windows 字符消息经过真实程序窗口和 GLFW 输入回调，得到「火球」。退格、向前删除、选区替换、模拟粘贴和多行插入通过。尚未验证输入法候选框与真实系统剪贴板。 |
| 宝石选择器 | 「火球」与 Fireball 搜到同一内部条目。当前选择器实例的 1,044 个已匹配标签均能取出中文并得到有效宽度。此项不是所有宝石的逐条视觉检查。 |
| 空白构建 | 637 项数值、存档 XML、分享码在两个版本间分别按字节一致。 |
| 火球与双玉戒指 | 两边均从同一合成样例加载 5 级火球和带 15% 火焰与冰霜抗性的戒指。火焰、冰霜、闪电抗性依次为 -35%、-35%、-50%。两边导出的 XML、分享码以及各自重载后的 XML 分别一致。 |
| 复载差异 | 两边在重载时都把样例技能的 includeInFullDPS 从 nil 规范化为 false。原版也发生此变化。尚未覆盖复杂构建或全部双向导入路径。 |

## 术语与字形来源

宝石只通过 PoE2DB 同一链接的英文名与简中名配对，再与原版唯一名称核对。使用[技能宝石](https://poe2db.tw/cn/Skill_Gems)、[辅助宝石](https://poe2db.tw/cn/Support_Gems)、[Spirit Gems 简中索引](https://poe2db.tw/cn/Spirit_Gems)。[生成结果](../../src/Localization/GemNames.lua)逐条附简中链接。原始 1,247 条中匹配 1,156 条，缺译或歧义的 91 条见[清单](gems-pending.json)。这些是名称匹配统计，不代表整个游戏的翻译覆盖率。

更新词库使用 Python 3 与 curl。缓存放在仓库外，去掉 `--refresh` 可重用已有页面。必须审核生成差异和待核对项。

```powershell
python tools/zh-CN/gems.py ../PoE2DB-cache --refresh
```

字形页已随源码提交，普通开发无需安装字体。重新生成时使用 Noto Sans SC 可变字体、Python 3.14 与 Pillow 12.3.0。字体 SHA-256 为 `763146584cf0710223441356b4395e279021b0806c196614377a7a0174ae074a`，字形页遵循 [SIL Open Font License](../../src/Localization/OFL.txt)。此脚本依据 Unicode 码位生成两种字号的字形页，不会改动游戏数据。

```powershell
python tools/zh-CN/glyphs.py ../NotoSansSC-VF.ttf
```

## 发布前仍需完成

真实输入法与多分辨率测试、完整翻译覆盖检查、真实中文装备导入、同名底材及未识别行回归、复杂构建双向导入、可运行便携包与更新回滚、自动准备和人工审批流程。按[七阶段计划](PLAN.md)逐项验收。
