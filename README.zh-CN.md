# RightCtrlHints

[English](README.md) · [安装方法](#安装方法) · [开机自启](#开机自启) · [独立规则](rules/RightCtrlHints.standalone.json) · [许可证](LICENSE)

**用 Windows 键盘接 Mac，想调音量却不知道该按哪个键？长按右 Ctrl，就能看到整排快捷键。**

有的 Windows 键盘只标了 F1～F12，有的把音量、亮度和播放键放在不同的 Fn 组合上。RightCtrlHints 让你在不同外接键盘上用同一套组合键控制 Mac，同时保留单按 F1～F12 在编辑器、浏览器和游戏里的原有功能。

![提示窗效果示意图。按住右 Ctrl 并按下 F11 时，音量减按键高亮为蓝色。](docs/shortcuts-zh-CN.svg)

**以调低音量为例**

1. 按住 <kbd>右 Ctrl</kbd> **0.5 秒**，鼠标所在的屏幕底部会显示上图中的快捷键提示。
2. 保持按住右 Ctrl，按一下 <kbd>F11</kbd>。音量降低，提示窗中的 F11 同时亮起蓝色。
3. 松开右 Ctrl，提示窗立即消失。

记住键位后，直接按 **右 Ctrl + F11** 就能调低音量。只有提示窗需要等半秒，快捷键随按随用。

## 选择使用方式

| 方式 | 所需软件 | 效果 |
| --- | --- | --- |
| [只用快捷键](rules/RightCtrlHints.standalone.json) | Karabiner-Elements | 直接使用全部 12 个快捷键，无提示窗，无需安装 RightCtrlHints、编译或填写账户编号。 |
| [快捷键和提示窗](rules/RightCtrlHints.template.json) | Karabiner-Elements 和 RightCtrlHints.app | 相同的快捷键，另有长按提示和实时高亮。退出应用后快捷键仍然生效。 |

两种规则都只匹配外接键盘。MacBook 内置键盘、左 Ctrl 和键盘自带的 Fn 组合保持原样。请在同一把外接键盘上操作，键盘需要能独立发送右 Ctrl 和标准 F1～F12 键码。

提示窗按 macOS 的首选语言顺序匹配，支持简体中文、繁体中文、英语、日语、韩语、西班牙语、法语、德语、意大利语、葡萄牙语、俄语、阿拉伯语、印地语、印度尼西亚语、土耳其语和越南语。都不匹配时使用英语。修改语言偏好后请重启应用。

## 快捷键一览

按住 **右 Ctrl**，再按下表中的任意一个功能键。

| 按键 | Mac 上的功能 | 按键 | Mac 上的功能 |
| :---: | --- | :---: | --- |
| F1 | 降低屏幕亮度 | F7 | 上一首 |
| F2 | 提高屏幕亮度 | F8 | 播放或暂停 |
| F3 | 打开调度中心，查看所有窗口 | F9 | 下一首 |
| F4 | 查看应用（Launchpad 键） | F10 | 静音或取消静音 |
| F5 | 启动听写 | **F11** | **减小音量** |
| F6 | 开关勿扰模式 | F12 | 增大音量 |

## 安装方法

安装 [Karabiner-Elements](https://karabiner-elements.pqrs.org/)，按提示完成授权，并在「设备」中为外接键盘开启「修改事件」。**两种规则只启用一种。** 切换时直接替换原规则，避免重复映射。

### A. 只用快捷键

1. 打开 [RightCtrlHints.standalone.json](rules/RightCtrlHints.standalone.json)，复制完整的 JSON。如果已有项目，也可在项目根目录运行 `pbcopy < rules/RightCtrlHints.standalone.json` 或 `make copy-standalone`。
2. 在 Karabiner-Elements 中进入「复杂修改 → 添加自定义规则」，全选示例内容，粘贴刚才复制的 JSON，检查后保存。将它排在有冲突的规则前面。
3. 按 **右 Ctrl + F11** 测试降低音量。到这里就完成了。单独长按右 Ctrl 不会弹窗。

这份文件可以跨账户使用，只包含 12 个映射，不发送按键通知，也不执行 shell 命令。无需继续下面的安装步骤。

### B. 快捷键和提示窗

需要 macOS 14 或更高版本，以及 Karabiner-Elements 16.0.0 或更高版本。提示窗规则依赖 [16.0.0 版新增的 `send_user_command`](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600)。构建应用还需要带 Swift 5.9 或更高版本的 Xcode 或命令行工具。构建脚本默认使用本机架构。

使用 Xcode 26 或更高版本（或对应的命令行工具）构建，并在 macOS 26 或更高版本上运行，即可使用原生 Liquid Glass 效果。较早的系统或工具链会使用圆角毛玻璃背景。两种外观的快捷键和高亮行为相同。

#### 1. 构建应用并复制提示窗规则

用日常登录的 macOS 账户打开终端，运行以下命令。如果已下载项目，在项目根目录执行最后两行即可。

~~~sh
git clone https://github.com/carter-ya/RightCtrlHints.git
cd RightCtrlHints
make test
make copy-rule
~~~

最后一条命令会把适用于当前账户的规则复制到剪贴板，覆盖原有剪贴板内容。构建过程不会自动修改 Karabiner 设置。

#### 2. 启用快捷键

在 Karabiner-Elements 中进入「复杂修改 → 添加自定义规则」，全选示例内容，粘贴刚才复制的 JSON，检查后保存。已有同名规则时直接编辑原规则，并将它排在有冲突的规则前面。

#### 3. 启动提示窗

把 `build/RightCtrlHints.app` 复制到「应用程序」，然后打开安装好的副本。应用使用本地临时签名，运行时不显示 Dock 图标。长按右 Ctrl 即可检查提示窗。

## 开机自启

**使用提示窗（方式 B）时可选。** 添加登录项后，macOS 会在你登录账户时自动启动 RightCtrlHints。使用独立规则（方式 A）时，快捷键由 Karabiner-Elements 处理，可跳过这一步。

1. 打开「苹果菜单 → 系统设置 → 通用 → 登录项与扩展」。部分 macOS 版本中，最后一项叫「登录项」。
2. 在「登录时打开」列表下方点按 **＋**，选择「应用程序」中的 `RightCtrlHints.app`，再点按「添加」。请选择安装好的副本，以免清理项目的 `build/` 目录时影响自启。
3. 下次登录后，无需手动打开应用，在外接键盘上按住 **右 Ctrl 0.5 秒**，确认提示窗出现。

如需关闭自启，在同一列表中选中 **RightCtrlHints**，点按 **−** 即可。Karabiner 规则仍会生效。详见 [Apple 登录项设置指南](https://support.apple.com/zh-cn/guide/mac-help/mh15189/mac)。

## 提示窗规则文件

[查看 JSON 规则模板](rules/RightCtrlHints.template.json)。默认共 13 个映射，其中 1 个让右 Ctrl 保持原有功能，同时通知提示窗，其余 12 个执行上表中的功能。模板中的 `__UID__` 代表 macOS 账户的数字编号。**请在实际使用的账户下生成规则**，否则提示窗可能收不到按键通知。

| 文件 | 用途 |
| --- | --- |
| `build/rule.json` | 运行 `make rule` 生成。将内容粘贴到「添加自定义规则」即可。用 `make copy-rule` 还会自动复制。 |
| `build/RightCtrlHints.json` | 同一条规则的 Karabiner 规则包，适用于生成它的账户。 |

如果已有应用，可在项目根目录执行下面的命令，直接填入账户编号并复制提示窗规则，再按方式 B 的第 2 步保存，无需重新编译。

~~~sh
sed "s/__UID__/$(id -u)/g" rules/RightCtrlHints.template.json | pbcopy
~~~

## 可选的 Command 和 Option 互换

默认保留所有键盘的修饰键位置。若只想为某一款外接键盘互换 Command 和 Option，在 Karabiner-EventViewer 中查找十进制厂商编号和产品编号，按顺序替换下面的示例数字。生成自定义规则需要先用 `make app` 构建一次应用。

~~~sh
build/RightCtrlHints.app/Contents/MacOS/RightCtrlHints --rule --swap 1234 5678 > build/custom.json
pbcopy < build/custom.json
~~~

使用独立模式时，在 `--swap` 前加上 `--standalone`，生成后即可脱离应用使用。粘贴到原规则中保存。新增的 4 个映射只对两个编号均匹配的外接键盘生效。同型号且编号相同的键盘会一起生效。左侧互换允许同时按其他修饰键，右侧互换仅在没有其他修饰键时生效。要取消互换，恢复方式 A 或 B 的原始规则即可。

## 排查与卸载

- **没有提示窗**。确认已启用方式 B 的提示窗规则。再次打开运行中的应用，可预览 3 秒。检查是否只运行了一份应用，以及规则是否由当前账户生成。
- **触发了其他媒体功能**。用 Karabiner-EventViewer 确认键盘发出 `right_control` 和标准的 `f1`～`f12`。部分键盘需切换 Fn Lock 或固件模式。
- **有高亮但没效果**。高亮表示收到了按键事件。听写需要在系统设置中开启，亮度调整取决于显示器，媒体控制取决于播放软件。
- **同时使用多把键盘**。所有外接键盘共享一组按键状态，断开其中一把会重置提示窗。
- **卸载**。在 Karabiner 中删除规则，移除登录项，在活动监视器中退出 RightCtrlHints，最后删除应用。仅退出提示窗程序时，Karabiner 的键位映射仍然生效。

## 开发与隐私

[Shortcuts.swift](Sources/Shortcuts.swift) 统一定义两种模式的动作和图标。[PanelText.swift](Sources/PanelText.swift) 提供各语言的窗口标题和 F1～F12 标签。在提示窗模式下，Karabiner 通过[本地 Unix 数据报套接字](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/)发送按键编号和按下或松开状态。程序只接受 0～12 的编号，不采集输入文字，不申请输入监控权限，不发送统计数据，也不访问网络服务。Karabiner 自行管理所需权限。

[State.swift](Sources/State.swift) 控制 500 毫秒的显示延时和 110 毫秒的短按高亮。程序仅在需要更新显示时安排一次性计时器，通过系统通知感知通信路径变化和键盘断开。

修改快捷键后，先运行 `make rule`，再更新仓库中的两份规则文件。

~~~sh
sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/RightCtrlHints.template.json
cp build/standalone.json rules/RightCtrlHints.standalone.json
~~~

运行 `make test` 可检查构建、按键状态、设备匹配和 JSON。测试还会检查语言选择和标签宽度，并比对两份规则文件。比对前会把提示窗规则中的账户编号替换为 `__UID__`。若 Karabiner 命令行工具位于标准路径，还会校验两份规则包。登录图形桌面后可运行 `make test-ui`，通过独立套接字测试提示窗与通信恢复，不触发真实媒体操作。

## 许可证

[MIT + NO CLAUDE（MITNC-1.0）](LICENSE) · [上游原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

本项目采用源码可用许可证。第 2 条排除 Anthropic 及条款指定的关联方和系统。第 2(c) 条允许独立用户为自身且与 Anthropic 无关的目的自行选择工具。完整条件以许可证原文为准。
