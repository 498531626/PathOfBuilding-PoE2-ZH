# Path of Building PoE2 简体中文汉化

**[下载简体中文 Windows 便携版](https://github.com/498531626/PathOfBuilding-PoE2-ZH/releases/latest)** · [首次使用与更新说明](docs/zh-CN/PLAYER.md)

在发布页选择 `PoB2-zh-CN-*.zip`，完整解压到新文件夹，打开 **Path of Building-PoE2.exe**。双击下载的压缩包直接运行可能无法加载资源。无需登录 GitHub 或下载英文版。

[首个正式版 v0.26.0-zh.1](https://github.com/498531626/PathOfBuilding-PoE2-ZH/releases/tag/v0.26.0-zh.1) 基于英文 v0.26.0，支持中英文搜索、粘贴简中装备及分享构建。仍有部分英文和待核译名。按 Ctrl+U 检查汉化正式版，选择更新前请先保存构建。下方英文项目的下载链接指向英文原版。

[![简体中文版物品页](docs/zh-CN/evidence/zh-items.jpg)](docs/zh-CN/evidence/zh-items.jpg)

[开发进度与换机指南](docs/zh-CN/HANDOFF.md) · [开发计划与验收标准](docs/zh-CN/PLAN.md) · [项目工作约定](AGENTS.md) · [待核对的宝石名称](docs/zh-CN/gems-pending.json)

专业术语以 [PoE2DB 简体中文站](https://poe2db.tw/cn/) 为依据。翻译与显示独立于构建数据，保留英文原版的内部标识和计算逻辑。

## 英文上游项目说明
## Welcome to Path of Building 2, an offline build planner for Path of Exile 2!

<p float="middle">
  <img alt="Tree tab" src="https://github.com/user-attachments/assets/225bf25f-1ac4-4639-b280-565a24d2a2fc" width="48%" />
  <img alt="Items tab" src="https://github.com/user-attachments/assets/de8e6dc0-1e1a-46c5-b8a4-18877e67d48d" width="48%" />
</p>

## Download
Head over to the [Releases](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases) page to download the install wizard or portable zip.

## Features
* Comprehensive offence + defence calculations:
  * Calculate your skill DPS, damage over time, life/mana/ES totals and much more!
  * Can factor in auras, buffs, charges, curses, monster resistances and more, to estimate your effective DPS
  * Also calculates life/mana reservations
  * Shows a summary of character stats in the side bar, as well as a detailed calculations breakdown tab which can show you how the stats were derived
  * Supports all skills and support gems, and most passives and item modifiers
    * Throughout the program, supported modifiers will show in blue and unsupported ones in red
  * Full support for minions
  * Support for party play and support builds
* Passive skill tree planner:
  * Support for jewels including most radius/conversion and timeless jewels
  * Features alternate path tracing (mouse over a sequence of nodes while holding shift, then click to allocate them all)
  * Fully integrated with the offence/defence calculations; see exactly how each node will affect your character!
  * Can import PathOfExile.com and PoEPlanner.com passive tree links; links shortened with PoEURL.com also work
* Skill planner:
  * Add any number of main or supporting skills to your build
  * Supporting skills (auras, curses, buffs) can be toggled on and off
  * Automatically applies Socketed Gem modifiers from the item a skill is socketed into
  * Automatically applies support gems granted by items
* Item planner:
  * Add items from in game by copying and pasting them straight into the program!
  * Automatically adds quality to non-corrupted items
  * Search the trade site for the most impactful items
  * Fully integrated with the offence/defence calculations; see exactly how much of an upgrade a given item is!
  * Contains a searchable database of all uniques that are currently in game (and some that aren't yet!)
    * You can choose the modifier rolls when you add a unique to your build
    * Includes all league-specific items and legacy variants
  * Features an item crafting system:
    * You can select from any of the game's base item types
    * You can select prefix/suffix modifiers from lists
    * Custom modifiers can be added, with Master and Essence modifiers available
  * Also contains a database of rare item templates:
    * Allows you to create rare items for your build to approximate the gear you will be using
    * Choose which modifiers appear on each item, and the rolls for each modifier, to suit your needs
    * Has templates that should cover the majority of builds
* Other features:
  * You can import passive tree, items, and skills from existing characters
  * Share builds with other users by generating a share code
  * Automatic updating; most updates will only take a couple of seconds to apply

## Changelog
You can find the full version history [here](CHANGELOG.md).

## Contribute
You can find instructions on how to contribute code and bug reports [here](CONTRIBUTING.md).

## Licence
[MIT](https://opensource.org/licenses/MIT)

For 3rd-party licences, see [LICENSE](LICENSE.md).
The licencing information is considered to be part of the documentation.
