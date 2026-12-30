# RightCtrlHints

[简体中文](README.zh-CN.md) · [Setup](#setup) · [Karabiner rule template](rules/RightCtrlHints.template.json) · [License](LICENSE)

**Use a Windows keyboard on your Mac? Hold Right Ctrl to see your Mac shortcuts.**

A Windows keyboard may have a row of plain F-keys or an Fn layer with media controls in unfamiliar places. RightCtrlHints gives you a consistent layout across external keyboards. You can still press F1–F12 on their own in your editor, browser or games.

![Example of the on-screen shortcut panel. Right Ctrl and F11 are held, highlighting Volume down in blue.](docs/shortcuts-en.svg)

**Try turning the volume down.** Hold <kbd>Right Ctrl</kbd> for **0.5 seconds**. The panel appears at the bottom of the display under your pointer. Keep holding it and press <kbd>F11</kbd>. The volume goes down and F11 lights up blue. Release Right Ctrl to hide the panel.

Already know the shortcut? Press **Right Ctrl + F11** immediately. Only the panel waits half a second.

## What you install

| Component | What it does |
| --- | --- |
| [Karabiner-Elements rule](rules/RightCtrlHints.template.json) | Maps Right Ctrl + F1–F12 to macOS actions. The shortcuts keep working when the app is closed. |
| **RightCtrlHints.app** | Shows the shortcut labels and highlights the key you press. It leaves focus in your current app. It needs the rule to receive key events. |

The panel uses Simplified Chinese when your preferred language is Chinese and English otherwise.

The rule targets external keyboards only. It leaves the MacBook keyboard, left Ctrl and the keyboard's own Fn layer alone. Use both keys on the same keyboard. It must send a distinct right Control key and standard function keys.

## Shortcut reference

Hold **Right Ctrl** and press one key below.

| Key | macOS action | Key | macOS action |
| :---: | --- | :---: | --- |
| F1 | Lower display brightness | F7 | Previous track |
| F2 | Raise display brightness | F8 | Play or pause |
| F3 | Show Mission Control | F9 | Next track |
| F4 | Show apps (Launchpad key) | F10 | Mute or unmute |
| F5 | Start dictation | **F11** | **Volume down** |
| F6 | Toggle Do Not Disturb | F12 | Volume up |

## Setup

Use macOS 14 or later and [Karabiner-Elements](https://karabiner-elements.pqrs.org/) 16.0.0 or later. The rule uses `send_user_command`, [introduced in 16.0.0](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600). Complete Karabiner's permission setup before enabling the rule.

To build the app, install Xcode or its Command Line Tools with Swift 5.9 or later. The build targets your Mac's architecture. Testing so far covers Apple silicon and Karabiner-Elements 17.0.0.

### 1. Build the app and copy the rule

Run these commands as your regular macOS user. If you already have the repository, run just the last two commands from its root.

~~~sh
git clone https://github.com/carter-ya/RightCtrlHints.git
cd RightCtrlHints
make test
make copy-rule
~~~

The last command replaces your clipboard with a rule for the current account. The build leaves your Karabiner settings unchanged.

### 2. Enable the shortcuts

In Karabiner-Elements, turn on **Devices → Modify events** for your external keyboard. Go to **Complex Modifications → Add your own rule**, replace the sample JSON with the clipboard contents, review and save. If updating, edit the existing rule. Keep it above overlapping rules.

### 3. Start the panel

Copy `build/RightCtrlHints.app` to Applications in Finder and open it. The locally signed app runs without a Dock icon. Hold Right Ctrl to check the panel. For automatic startup, add the installed copy under **System Settings → General → Login Items**.

## Where is the rule file?

[View the JSON template](rules/RightCtrlHints.template.json) to inspect all 13 mappings. One tracks Right Ctrl and passes it through. The other twelve perform the actions above. The template uses `__UID__` in the local socket path. **Generate the rule on the Mac account that will use it** so the panel can receive events.

| File | How to use it |
| --- | --- |
| `build/rule.json` | Run `make rule` to generate it, then paste its contents into **Add your own rule**. `make copy-rule` also copies it for you. |
| `build/RightCtrlHints.json` | The same rule wrapped in a Karabiner asset file for distribution to that account. |

If you have the template and only need the mapping, run this from the repository root to fill in the ID and copy the JSON without compiling Swift. Follow step 2. The visual guide still requires the app.

~~~sh
sed "s/__UID__/$(id -u)/g" rules/RightCtrlHints.template.json | pbcopy
~~~

## Optional Command and Option swap

By default both modifiers keep their normal positions. To swap Command and Option on a specific keyboard model, find its **decimal** vendor and product IDs in Karabiner-EventViewer. Generate a replacement rule using those IDs in that order. The numbers below are examples.

~~~sh
build/RightCtrlHints.app/Contents/MacOS/RightCtrlHints --rule --swap 1234 5678 > build/custom.json
pbcopy < build/custom.json
~~~

Paste it into the existing rule. The four extra mappings affect all external keyboards with that exact ID pair. The left-side swap also applies with other modifiers held. The right-side swap applies without additional modifiers. To undo the swap, replace the rule with the output of `make copy-rule`.

## Troubleshooting and removal

- **No panel** — Open the app again for a three-second preview. Check that just one copy is running and that the rule was generated under the current account.
- **Unexpected media actions** — Check for `right_control` and standard `f1`–`f12` events in Karabiner-EventViewer. Some keyboards need Fn Lock or a firmware mode change.
- **A tile lights up but the action has no effect** — The tile confirms the key event. Dictation needs to be enabled in macOS. Brightness depends on the display, and playback commands depend on the media app.
- **Multiple keyboards** — The panel shares one set of pressed keys. Unplugging an external keyboard resets it.
- **Uninstall** — Remove the rule in Karabiner, remove the login item, quit RightCtrlHints in Activity Monitor and delete the app. Quitting the panel alone leaves the Karabiner mappings active.

## Development and privacy

[Shortcuts.swift](Sources/Shortcuts.swift) defines the actions, symbols and labels together. Karabiner sends the panel a key number and a pressed/released flag through a [local Unix datagram socket](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/). The app accepts key numbers 0–12. It does not capture typed text, request Input Monitoring access, send analytics or contact a network service. Karabiner manages its own permissions.

[State.swift](Sources/State.swift) handles the 500 ms delay and 110 ms tap highlight. The app schedules a one-shot timer only when a display change is due. It watches socket changes and keyboard removal through system notifications.

When changing shortcuts, regenerate the template with `sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/RightCtrlHints.template.json` after running `make rule`.

Run `make test` for the build, state transitions, device matching and JSON checks. It also compares the generated rule with the template after replacing the account ID with `__UID__`. The Karabiner CLI validates the asset when installed at its standard path. Run `make test-ui` in a logged-in desktop session to exercise the panel and socket recovery. This test uses an isolated socket and sends no media actions.

## License

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE) · [Upstream text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

This project is source-available. Section 2 excludes Anthropic and defined related parties and systems. Section 2(c) preserves independent users' choice of tools for their own non-Anthropic purposes. See the license for the full conditions.
