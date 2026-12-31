# <img src="Resources/AppIcon.svg" width="48" height="48" align="center" alt=""> FnHints

[English](README.md) · [下载 DMG](https://github.com/carter-ya/FnHints/releases/latest/download/FnHints.dmg) · [安装方法](#安装方法) · [选择触发键和布局](#选择触发键和布局) · [开机自启](#开机自启) · [独立规则](rules/FnHints.standalone.json) · [许可证](LICENSE)

**用 Windows 键盘接 Mac，想调音量却不知道该按哪个键？长按触发键就能看到 F1～F12 的功能。**

默认按住右 Ctrl，也可以在菜单栏的 Fn 图标中改选其他键。键盘上没有 Fn 键也能用。

有的 Windows 键盘只标了 F1～F12，有的把音量、亮度和播放键放在不同的 Fn 组合上。FnHints 让你在不同外接键盘上用同一套组合键控制 Mac，同时保留单按 F1～F12 在编辑器、浏览器和游戏里的原有功能。

![提示窗效果示意图。按住右 Ctrl 并按下 F11 时，音量减按键高亮为蓝色。](docs/shortcuts-zh-CN.svg)

**以默认的右 Ctrl 调低音量为例**

1. 按住 <kbd>右 Ctrl</kbd> **0.5 秒**，鼠标所在的屏幕底部会显示 F1～F12、图标和功能名称。
2. 保持按住右 Ctrl，按一下 <kbd>F11</kbd>。音量降低，提示窗中的 F11 同时亮起蓝色。
3. 松开右 Ctrl，提示窗立即消失。

记住键位后，直接按 **右 Ctrl + F11** 就能调低音量。只有提示窗需要等半秒，快捷键随按随用。

## 选择使用方式

| 方式 | 所需软件 | 效果 |
| --- | --- | --- |
| [只用快捷键](rules/FnHints.standalone.json) | Karabiner-Elements | 直接使用全部 12 个快捷键，无提示窗，无需安装 FnHints、编译或填写账户编号。 |
| [快捷键和提示窗](rules/FnHints.template.json) | Karabiner-Elements 和 FnHints.app | 相同的快捷键，另有长按提示和实时高亮。退出应用后快捷键仍然生效。 |

两种规则都只匹配外接键盘。上面两个文件默认使用右 Ctrl。要换触发键，请用应用生成预设。请在同一把外接键盘上按触发键和功能键。

提示窗按 macOS 的首选语言顺序匹配，支持简体中文、繁体中文、英语、日语、韩语、西班牙语、法语、德语、意大利语、葡萄牙语、俄语、阿拉伯语、印地语、印度尼西亚语、土耳其语和越南语。都不匹配时使用英语。修改语言偏好后请重启应用。

## 快捷键一览

按住所选触发键（默认 **右 Ctrl**），再按下表中的任意一个功能键。

| 按键 | Mac 上的功能 | 按键 | Mac 上的功能 |
| :---: | --- | :---: | --- |
| F1 | 降低屏幕亮度 | F7 | 上一首 |
| F2 | 提高屏幕亮度 | F8 | 播放或暂停 |
| F3 | 打开调度中心，查看所有窗口 | F9 | 下一首 |
| F4 | 查看应用（Launchpad 键） | F10 | 静音或取消静音 |
| F5 | 启动听写 | **F11** | **减小音量** |
| F6 | 开关勿扰模式 | F12 | 增大音量 |

## 安装方法

从 [GitHub Releases](https://github.com/carter-ya/FnHints/releases) 下载同一版本的 **`FnHints.dmg`** 和 **`FnHints.dmg.sha256`**。[核对校验值](#核对下载文件)后再安装。支持 macOS 14 或更高版本的 Apple 芯片和 Intel Mac。

**一条规则即可启用所选触发键 + F1～F12 和各型号的键盘布局。** 无需编译、查编号或编辑 JSON。

1. 安装 [Karabiner-Elements](https://karabiner-elements.pqrs.org/) 16 或更高版本，按提示完成授权。在「设备」中为外接键盘打开「修改事件」。
2. 打开 DMG，把 **FnHints** 拖进「应用程序」，再从「应用程序」打开。升级前先退出旧版。若提示无法验证开发者，见[首次打开](#首次打开)。首次启动会显示「FnHints 设置」，以后可从菜单栏的 Fn 图标选择「快捷键与键盘设置…」打开。
3. 选择触发键和各型号的键盘布局，也可以打开「键盘视图」点选实体键帽。点「预览」可查看提示窗。只用快捷键时，取消勾选「长按触发键 0.5 秒后显示」。点 **「保存并复制规则」** 会打开 Karabiner。每次点击都会复制当前的单条合并规则，即使预设没有变化。
4. 在 Karabiner 的「复杂修改 → 添加自定义规则」中全选示例，粘贴并保存。也可以直接在「添加预设规则」中启用 **FnHints**。两种方式选一种，避免重复。按 **触发键 + F11** 测试音量。启用提示窗时，长按触发键半秒即可查看快捷键。

**从 RightCtrlHints 升级**时，退出旧版，安装并启动 FnHints，避免两个应用同时运行。已启用的旧规则仍可使用。首次打开设置会读取原来的 `RightCtrlHints.generated.json`，保存时会另写 `FnHints.generated.json`，保留旧文件。若曾开启登录自启，请检查「登录项」中是否仍指向旧版。

**升级或修改选择**时，保存新预设后，先在「复杂修改」中移除旧的 FnHints 或 RightCtrlHints 快捷键和单独互换规则，再添加新预设。已启用的副本不会自动更新。应用只写入[预设目录](https://karabiner-elements.pqrs.org/docs/json/location/)中的 `FnHints.generated.json`，不改写当前配置。仅快捷键模式保存并启用后即可退出应用。

### 核对下载文件

将两个文件保存在「下载」文件夹，保留原文件名。打开「终端」，运行以下命令。

~~~sh
cd ~/Downloads && shasum -a 256 -c FnHints.dmg.sha256
~~~

应看到 `FnHints.dmg: OK`。校验值能帮助检查文件是否与发布版本一致。若校验失败，请停止安装，重新从同一个官方发布页下载这两个文件。

### 首次打开

DMG 未签名，应用使用临时签名，未经 Apple 公证。如果首次打开时 macOS 提示无法验证开发者，请先确认下载来自本项目的 GitHub Releases，且校验通过。确认信任后，按 [Apple 的指引](https://support.apple.com/zh-cn/102445)打开「系统设置 → 隐私与安全性」，找到 **FnHints**，点「仍要打开」，再确认「打开」。

![安装示意图。把应用拖到应用程序，若无法验证开发者，确认来源和校验值后可在隐私与安全性中选择仍要打开。](docs/install-zh-CN.svg)

如果系统警告应用已损坏、含有恶意软件或将损坏电脑，请停止安装。无需关闭系统安全检查或清除下载隔离属性。

### A. 只用快捷键，不安装应用

只需 Karabiner-Elements。复制 [FnHints.standalone.json](rules/FnHints.standalone.json) 的完整内容，粘贴到「复杂修改 → 添加自定义规则」中并保存。这个文件只包含 12 个快捷键，不含互换或提示窗。已有项目时也可用 `make copy-standalone` 复制。

### B. 从源码构建

安装带 Swift 5.9 或更高版本的 Xcode 或命令行工具。在项目根目录运行以下命令。

~~~sh
make test
make app
~~~

将 `build/FnHints.app` 拖到「应用程序」，然后按上面的步骤设置。提示窗依赖 [Karabiner 16 新增的 send_user_command](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600)。使用 Xcode 26 或更高版本构建并在 macOS 26 或更高版本运行时显示原生 Liquid Glass，较早版本使用毛玻璃。

正式安装包由 [GitHub Actions](https://github.com/carter-ya/FnHints/actions/workflows/check.yml) 的托管 macOS 环境编译。手动运行工作流或推送 `release/` 分支可生成 `FnHints-universal` 测试包。推送与 `Info.plist` 版本一致的标签（例如 `v1.7`）后，CI 会校验两种架构、签名和 DMG，并在独立任务中复核 SHA-256，随后将同一份 DMG 和校验文件发布到 GitHub Releases。

## 开机自启

在「FnHints 设置」的「登录时」一行勾选「启动 FnHints」，取消勾选即可关闭。如果 macOS 要求批准，请在系统设置中确认。仅快捷键模式无需自启。

如果应用无法读取或更改登录项，点击「在系统设置中管理…」。在[登录项与扩展](https://support.apple.com/zh-cn/guide/mac-help/mh15189/mac)的「登录时打开」列表中，点「+」添加已安装的 FnHints.app，或选中后点「−」移除。以系统列表为准。

## 提示窗规则文件

[查看 JSON 规则模板](rules/FnHints.template.json)。默认共 13 个映射，其中 1 个让右 Ctrl 保持原有功能，同时通知提示窗，其余 12 个执行上表中的功能。模板中的 `__UID__` 代表 macOS 账户的数字编号。**请在实际使用的账户下生成规则**，否则提示窗可能收不到按键通知。

| 文件 | 用途 |
| --- | --- |
| `build/rule.json` | 运行 `make rule` 生成。将内容粘贴到「添加自定义规则」即可。用 `make copy-rule` 还会自动复制。 |
| `build/FnHints.json` | 同一条规则的 Karabiner 规则包，适用于生成它的账户。 |

如果已有应用，可在项目根目录执行下面的命令，直接填入账户编号并复制提示窗规则，再粘贴到「添加自定义规则」中保存，无需重新编译。

~~~sh
sed "s/__UID__/$(id -u)/g" rules/FnHints.template.json | pbcopy
~~~

## 选择触发键和布局

- **触发键**。选择左、右 Ctrl、Win、Alt 或 Menu、Fn。所有外接键盘共用一个触发键。「键盘视图」中高亮的键帽是当前触发键，空格仅供对照。选 Menu 时，单独轻点（不到半秒）仍发送菜单键。选 Fn 时，先用 Karabiner-EventViewer 确认键盘能独立发送 Fn，组合时也能发送标准 F1～F12。部分键盘固件会自行处理 Fn。
- **布局**。在「外接键盘」菜单中逐个选择型号。Windows 默认布局中 Win 是 ⌘，Alt 是 ⌥。Mac 布局将两者互换，让紧邻空格的 Alt 成为 ⌘。例如，选了右 Alt 后，两种布局都按实体右 Alt + F11 调低音量。键帽上的符号会随布局变化。
- **设备范围**。布局按[厂商和产品编号组合](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/conditions/device/#multiple-identifiers)保存。相同编号的键盘一起生效。选过 Mac 布局的离线键盘仍会列出，切回 Windows 默认即可取消。未连接键盘时可预览布局。「恢复默认」重置所有型号的布局、触发键和提示窗选项，保存并重新启用后生效。
- **单独互换规则**。菜单中的「单独复制互换规则」和 `make swap` 适用于只需要互换的场景。使用 Win 或 Alt 触发快捷键时，请使用合并预设，移除旧的单独互换规则。

**命令行可选。** `--trigger` 接受 `left_control`、`right_control`、`left_command`、`right_command`（Win）、`left_option`、`right_option`（Alt）、`application`（Menu）或 `fn`。若要把互换和快捷键合并在同一条规则中，可重复传入 `--swap 厂商编号 产品编号`。用列表中的十进制编号替换示例数字。仅快捷键模式在 `--rule` 后加 `--standalone`。

~~~sh
make app
bin=build/FnHints.app/Contents/MacOS/FnHints
"$bin" --list-keyboards
"$bin" --rule --trigger right_option --swap 1234 5678 --swap 4321 8765 > build/custom.json && pbcopy < build/custom.json
~~~

将生成的内容粘贴到原快捷键规则中并保存。

## 排查与卸载

- **没有提示窗**。确认已启用「快捷键和提示窗」规则。再次打开运行中的应用，可预览 3 秒。检查是否只运行了一份应用，以及规则是否由当前账户生成。
- **触发了其他媒体功能**。用 Karabiner-EventViewer 确认键盘发出所选触发键和标准的 `f1`～`f12`。部分键盘需切换 Fn Lock 或固件模式。
- **有高亮但没效果**。高亮表示收到了按键事件。听写需要在系统设置中开启，亮度调整取决于显示器，媒体控制取决于播放软件。
- **同时使用多把键盘**。所有外接键盘共享一组按键状态，断开其中一把会重置提示窗。
- **卸载**。在 Karabiner 中删除规则，按需删除 `~/.config/karabiner/assets/complex_modifications/FnHints.generated.json`，移除登录项，从菜单栏的 Fn 图标退出 FnHints，最后删除应用。仅退出提示窗程序时，Karabiner 的键位映射仍然生效。

## 开发与隐私

[Shortcuts.swift](Sources/Shortcuts.swift) 统一定义两种模式的动作和图标。[PanelText.swift](Sources/PanelText.swift) 提供各语言的辅助功能窗口标题和 F1～F12 标签。触发键名称不占用提示窗的显示空间。在提示窗模式下，Karabiner 通过[本地 Unix 数据报套接字](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/)发送按键编号和按下或松开状态，按下非默认触发键时还会发送其键码。程序只接受 0～12 的编号，不采集输入文字，不申请输入监控权限，不发送统计数据，也不访问网络服务。Karabiner 自行管理所需权限。

[State.swift](Sources/State.swift) 控制 500 毫秒的显示延时和 110 毫秒的短按高亮。程序仅在需要更新显示时安排一次性计时器，通过系统通知感知通信路径变化和键盘断开。

修改快捷键后，先运行 `make rule`，再更新仓库中的两份规则文件。

~~~sh
sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/FnHints.template.json
cp build/standalone.json rules/FnHints.standalone.json
~~~

运行 `make test` 可检查构建、按键状态、设备匹配和 JSON。测试还会检查语言选择和标签宽度，并比对两份规则文件。比对前会把提示窗规则中的账户编号替换为 `__UID__`。若 Karabiner 命令行工具位于标准路径，还会校验提示窗、独立和多键盘规则包。登录图形桌面后可运行 `make test-ui`，通过独立套接字测试提示窗与通信恢复，不触发真实媒体操作。

## 许可证

[MIT + NO CLAUDE（MITNC-1.0）](LICENSE) · [上游原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

本项目采用源码可用许可证。第 2 条排除 Anthropic 及条款指定的关联方和系统。第 2(c) 条允许独立用户为自身且与 Anthropic 无关的目的自行选择工具。完整条件以许可证原文为准。
