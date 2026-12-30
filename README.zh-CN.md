# RightCtrlHints

[English](README.md) · [安装方法](#安装方法) · [Karabiner 规则模板](rules/RightCtrlHints.template.json) · [许可证](LICENSE)

**用 Windows 键盘接 Mac，想调音量却不知道该按哪个键？长按右 Ctrl，就能看到整排快捷键。**

有的 Windows 键盘只标了 F1～F12，有的把音量、亮度和播放键放在不同的 Fn 组合上。RightCtrlHints 让你在不同外接键盘上用同一套组合键控制 Mac，同时保留单按 F1～F12 在编辑器、浏览器和游戏里的原有功能。

![提示窗效果示意图。按住右 Ctrl 并按下 F11 时，音量减按键高亮为蓝色。](docs/shortcuts-zh-CN.svg)

**以调低音量为例**

1. 按住 <kbd>右 Ctrl</kbd> **0.5 秒**，鼠标所在的屏幕底部会显示上图中的快捷键提示。
2. 保持按住右 Ctrl，按一下 <kbd>F11</kbd>。音量降低，提示窗中的 F11 同时亮起蓝色。
3. 松开右 Ctrl，提示窗立即消失。

记住键位后，直接按 **右 Ctrl + F11** 就能调低音量。只有提示窗需要等半秒，快捷键随按随用。

## 为什么需要规则和应用？

| 组件 | 作用 |
| --- | --- |
| [Karabiner-Elements 规则](rules/RightCtrlHints.template.json) | 把右 Ctrl + F1～F12 映射为 macOS 操作。只装规则就能用快捷键，退出应用后映射仍然生效。 |
| **RightCtrlHints.app** | 在屏幕上显示每个键的功能，实时高亮正在按的键，不抢当前应用的焦点。提示窗依靠规则发送的按键通知工作。 |

系统首选语言为中文时，提示窗显示简体中文，其他语言显示英文。

规则只匹配外接键盘。MacBook 内置键盘、左 Ctrl 和键盘自带的 Fn 组合保持原样。请在同一把外接键盘上操作，键盘需要能独立发送右 Ctrl 和标准 F1～F12 键码。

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

需要 macOS 14 或更高版本，以及 [Karabiner-Elements](https://karabiner-elements.pqrs.org/) 16.0.0 或更高版本。规则依赖 [16.0.0 版新增的 `send_user_command`](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600)。启用规则前，请先按 Karabiner 的提示完成授权。

构建应用还需要带 Swift 5.9 或更高版本的 Xcode 或命令行工具。构建脚本默认使用本机架构。目前在 Apple 芯片 Mac 和 Karabiner-Elements 17.0.0 上做过测试。

### 1. 构建应用并复制规则

用日常登录的 macOS 账户打开终端，运行以下命令。如果已下载项目，在项目根目录执行最后两行即可。

~~~sh
git clone https://github.com/carter-ya/RightCtrlHints.git
cd RightCtrlHints
make test
make copy-rule
~~~

最后一条命令会把适用于当前账户的规则复制到剪贴板，覆盖原有剪贴板内容。构建过程不会自动修改 Karabiner 设置。

### 2. 启用快捷键

在 Karabiner-Elements 的「设备」中为外接键盘开启「修改事件」。进入「复杂修改 → 添加自定义规则」，全选示例内容，粘贴刚才复制的 JSON，检查后保存。已有同名规则时直接编辑原规则，并将它排在有冲突的规则前面。

### 3. 启动提示窗

在访达中把 `build/RightCtrlHints.app` 复制到「应用程序」后打开。应用使用本地临时签名，运行时不显示 Dock 图标。长按右 Ctrl 即可检查提示窗。如需登录时自动启动，在「系统设置 → 通用 → 登录项」中添加这份应用。

## 规则文件在哪里？

[查看 JSON 规则模板](rules/RightCtrlHints.template.json)。默认共 13 个映射，其中 1 个让右 Ctrl 保持原有功能，同时通知提示窗，其余 12 个执行上表中的功能。模板中的 `__UID__` 代表 macOS 账户的数字编号。**请在实际使用的账户下生成规则**，否则提示窗可能收不到按键通知。

| 文件 | 用途 |
| --- | --- |
| `build/rule.json` | 运行 `make rule` 生成。将内容粘贴到「添加自定义规则」即可。用 `make copy-rule` 还会自动复制。 |
| `build/RightCtrlHints.json` | 同一条规则的 Karabiner 规则包，适用于生成它的账户。 |

如果只需要快捷键映射，可以在项目根目录执行下面的命令，直接填入账户编号并复制规则，再按安装步骤 2 保存，无需编译 Swift。要显示提示窗，仍需安装应用。

~~~sh
sed "s/__UID__/$(id -u)/g" rules/RightCtrlHints.template.json | pbcopy
~~~

## 可选的 Command 和 Option 互换

默认保留所有键盘的修饰键位置。若只想为某一款外接键盘互换 Command 和 Option，在 Karabiner-EventViewer 中查找十进制厂商编号和产品编号，按顺序替换下面的示例数字。

~~~sh
build/RightCtrlHints.app/Contents/MacOS/RightCtrlHints --rule --swap 1234 5678 > build/custom.json
pbcopy < build/custom.json
~~~

粘贴到原规则中保存。新增的 4 个映射只对两个编号均匹配的外接键盘生效。同型号且编号相同的键盘会一起生效。左侧互换允许同时按其他修饰键，右侧互换仅在没有其他修饰键时生效。要取消互换，用 `make copy-rule` 重新生成默认规则并替换即可。

## 排查与卸载

- **没有提示窗**。再次打开运行中的应用，可预览 3 秒。检查是否只运行了一份应用，以及规则是否由当前账户生成。
- **触发了其他媒体功能**。用 Karabiner-EventViewer 确认键盘发出 `right_control` 和标准的 `f1`～`f12`。部分键盘需切换 Fn Lock 或固件模式。
- **有高亮但没效果**。高亮表示收到了按键事件。听写需要在系统设置中开启，亮度调整取决于显示器，媒体控制取决于播放软件。
- **同时使用多把键盘**。所有外接键盘共享一组按键状态，断开其中一把会重置提示窗。
- **卸载**。在 Karabiner 中删除规则，移除登录项，在活动监视器中退出 RightCtrlHints，最后删除应用。仅退出提示窗程序时，Karabiner 的键位映射仍然生效。

## 开发与隐私

[Shortcuts.swift](Sources/Shortcuts.swift) 统一定义动作、图标和标签。Karabiner 通过[本地 Unix 数据报套接字](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/)发送按键编号和按下或松开状态。程序只接受 0～12 的编号，不采集输入文字，不申请输入监控权限，不发送统计数据，也不访问网络服务。Karabiner 自行管理所需权限。

[State.swift](Sources/State.swift) 控制 500 毫秒的显示延时和 110 毫秒的短按高亮。程序仅在需要更新显示时安排一次性计时器，通过系统通知感知通信路径变化和键盘断开。

修改快捷键后，先运行 `make rule`，再用 `sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/RightCtrlHints.template.json` 更新模板。

运行 `make test` 可检查构建、按键状态、设备匹配和 JSON。测试还会把生成规则中的账户编号替换为 `__UID__`，再与模板逐字节比对。若 Karabiner 命令行工具位于标准路径，还会校验规则包。登录图形桌面后可运行 `make test-ui`，通过独立套接字测试提示窗与通信恢复，不触发真实媒体操作。

## 许可证

[MIT + NO CLAUDE（MITNC-1.0）](LICENSE) · [上游原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

本项目采用源码可用许可证。第 2 条排除 Anthropic 及条款指定的关联方和系统。第 2(c) 条允许独立用户为自身且与 Anthropic 无关的目的自行选择工具。完整条件以许可证原文为准。
