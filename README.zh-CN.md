# RightCtrlHints

[English](README.md) · [许可证](LICENSE)

在外接键盘上按住 **右 Ctrl** 半秒，屏幕下方就会显示 F1～F12 的功能。按下功能键会执行快捷操作并高亮对应按键，松开右 Ctrl 后提示窗立即消失。熟悉快捷键后可以直接按组合键，无需等提示窗出现。

提示窗出现在鼠标所在的显示器底部，不抢焦点，也不拦截点击。系统首选语言为中文时显示简体中文，其他语言显示英文。

## 快捷键

| 按住右 Ctrl 后按下 | 功能 |
| --- | --- |
| F1 / F2 | 降低 / 提高屏幕亮度 |
| F3 / F4 | 调度中心 / 应用（Launchpad 键） |
| F5 / F6 | 听写 / 勿扰模式 |
| F7 / F8 / F9 | 上一首 / 播放或暂停 / 下一首 |
| F10 / F11 / F12 | 静音 / 减小音量 / 增大音量 |

Karabiner-Elements 负责执行快捷操作。生成的规则只匹配外接键盘，保留内置键盘的原有行为，不改键盘固件和 Fn 层。请在同一把外接键盘上按右 Ctrl 和功能键。

## 构建与安装

需要 macOS 14 或更高版本、带 Swift 5.9 或更高版本的 Xcode 或命令行工具，以及 [Karabiner-Elements](https://karabiner-elements.pqrs.org/)。构建脚本默认使用本机架构。目前在 Apple 芯片 Mac 和 Karabiner-Elements 17.0.0 上做过测试。

1. 完成 Karabiner 的初始设置，在「设备」中为外接键盘开启「修改事件」。
2. 使用日常登录的 macOS 账户，在项目根目录运行以下命令。

   ~~~sh
   make test
   make copy-rule
   ~~~

3. 在 Karabiner 中打开「复杂修改 → 添加自定义规则」。全选示例内容，粘贴剪贴板里的 JSON，检查后保存。把规则放在有冲突的规则前面。如果已经有 RightCtrlHints 规则，直接编辑原规则即可。
4. 在访达中把 `build/RightCtrlHints.app` 复制到「应用程序」后打开。程序不显示 Dock 图标。如需登录时启动，请在「系统设置 → 通用 → 登录项」中添加这份应用。
5. 长按右 Ctrl 半秒，按 F11 降低音量，再按 F12 调回。

`make copy-rule` 会替换剪贴板内容。只想查看时，运行 `make` 后打开 `build/rule.json`。另一个文件 `build/RightCtrlHints.json` 是 Karabiner 规则包。构建和复制命令均不修改 Karabiner 配置。通信路径包含当前账户的数字用户编号，换账户后请重新生成规则。应用使用本地临时签名。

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

运行 `make test` 可检查构建、按键状态、设备匹配和 JSON。若 Karabiner 命令行工具位于标准路径，还会校验规则包。登录图形桌面后可运行 `make test-ui`，通过独立套接字测试提示窗与通信恢复，不触发真实媒体操作。

## 许可证

[MIT + NO CLAUDE（MITNC-1.0）](LICENSE) · [上游原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

本项目采用源码可用许可证。第 2 条排除 Anthropic 及条款指定的关联方和系统。第 2(c) 条允许独立用户为自身且与 Anthropic 无关的目的自行选择工具。完整条件以许可证原文为准。
