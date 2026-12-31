# RightCtrlHints

[简体中文](README.zh-CN.md) · [Setup](#setup) · [Start at login](#start-at-login) · [Standalone rule](rules/RightCtrlHints.standalone.json) · [License](LICENSE)

**Use a Windows keyboard on your Mac? Hold Right Ctrl to see your Mac shortcuts.**

A Windows keyboard may have a row of plain F-keys or an Fn layer with media controls in unfamiliar places. RightCtrlHints gives you a consistent layout across external keyboards. You can still press F1–F12 on their own in your editor, browser or games.

![Example of the on-screen shortcut panel. Right Ctrl and F11 are held, highlighting Volume down in blue.](docs/shortcuts-en.svg)

**Try turning the volume down.** Hold <kbd>Right Ctrl</kbd> for **0.5 seconds**. The panel appears at the bottom of the display under your pointer. Keep holding it and press <kbd>F11</kbd>. The volume goes down and F11 lights up blue. Release Right Ctrl to hide the panel.

Already know the shortcut? Press **Right Ctrl + F11** immediately. Only the panel waits half a second.

## Choose one mode

| Mode | What you need | What you get |
| --- | --- | --- |
| [Shortcuts only](rules/RightCtrlHints.standalone.json) | Karabiner-Elements | All 12 shortcuts without the panel. No extra app, build step or account ID. |
| [Shortcuts with the panel](rules/RightCtrlHints.template.json) | Karabiner-Elements and RightCtrlHints.app | The same shortcuts plus the guide and live highlighting. The shortcuts keep working after you quit the app. |

Both rules target external keyboards only. They leave the MacBook keyboard, left Ctrl and the keyboard's own Fn layer alone. Use both keys on the same keyboard. It must send a distinct right Control key and standard function keys.

The panel follows your macOS preferred language order. It supports English, Simplified and Traditional Chinese, Japanese, Korean, Spanish, French, German, Italian, Portuguese, Russian, Arabic, Hindi, Indonesian, Turkish and Vietnamese. It falls back to English if none match. Restart the app after changing language preferences.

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

Install [Karabiner-Elements](https://karabiner-elements.pqrs.org/), complete its permission setup and turn on **Devices → Modify events** for your external keyboard. **Enable one mode at a time.** To switch, replace the existing rule instead of adding a second one.

### A. Shortcuts only

1. Open [RightCtrlHints.standalone.json](rules/RightCtrlHints.standalone.json) and copy the entire JSON. If you already have the repository, run `pbcopy < rules/RightCtrlHints.standalone.json` or `make copy-standalone` from its root.
2. In Karabiner-Elements, go to **Complex Modifications → Add your own rule**, replace the sample JSON, review and save. Keep it above overlapping rules.
3. Press **Right Ctrl + F11** to lower the volume. You're done. Holding Right Ctrl alone does nothing extra.

This file works across accounts. It contains only the 12 mappings and sends no notifications or shell commands. You can skip all remaining installation steps.

### B. Shortcuts with the panel

Use macOS 14 or later and Karabiner-Elements 16.0.0 or later. The panel rule uses `send_user_command`, [introduced in 16.0.0](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600). To build the app, install Xcode or its Command Line Tools with Swift 5.9 or later. The build targets your Mac's architecture.

For native Liquid Glass, build with Xcode 26 or later (or the corresponding Command Line Tools) and run on macOS 26 or later. Older systems and builds use a rounded frosted background. Both styles share the same shortcuts and highlighting.

#### 1. Build the app and copy the panel rule

Run these commands as your regular macOS user. If you already have the repository, run just the last two commands from its root.

~~~sh
git clone https://github.com/carter-ya/RightCtrlHints.git
cd RightCtrlHints
make test
make copy-rule
~~~

The last command replaces your clipboard with a rule for the current account. The build leaves your Karabiner settings unchanged.

#### 2. Enable the shortcuts

In Karabiner-Elements, go to **Complex Modifications → Add your own rule**, replace the sample JSON with the clipboard contents, review and save. If updating, edit the existing rule. Keep it above overlapping rules.

#### 3. Start the panel

Copy `build/RightCtrlHints.app` to Applications and open the installed copy. The locally signed app runs without a Dock icon. Hold Right Ctrl to check the panel.

## Start at login

**Optional for the panel (B).** If you use the standalone rule (A), skip this step. Karabiner-Elements handles the shortcuts on its own.

1. Open **Apple menu → System Settings → General → Login Items & Extensions**. On some macOS versions, the last item is called **Login Items**.
2. Under **Open at Login**, click **+**. Select `RightCtrlHints.app` in **Applications** and click **Add**. Use the installed copy so rebuilding or cleaning the project's `build/` folder won't affect startup.
3. The next time you log in, hold **Right Ctrl** on an external keyboard for **0.5 seconds**. The panel should appear without opening the app manually.

To turn off automatic startup, select **RightCtrlHints** in the same list and click **−**. This leaves your Karabiner rule enabled. See [Apple's login items guide](https://support.apple.com/guide/mac-help/mh15189/mac).

## Panel rule files

[View the JSON template](rules/RightCtrlHints.template.json) to inspect all 13 mappings. One tracks Right Ctrl and passes it through. The other twelve perform the actions above. The template uses `__UID__` in the local socket path. **Generate the rule on the Mac account that will use it** so the panel can receive events.

| File | How to use it |
| --- | --- |
| `build/rule.json` | Run `make rule` to generate it, then paste its contents into **Add your own rule**. `make copy-rule` also copies it for you. |
| `build/RightCtrlHints.json` | The same rule wrapped in a Karabiner asset file for distribution to that account. |

If you already have the app, run this from the repository root to prepare the panel rule without rebuilding. Then follow step B2.

~~~sh
sed "s/__UID__/$(id -u)/g" rules/RightCtrlHints.template.json | pbcopy
~~~

## Optional Command and Option swap

By default both modifiers keep their normal positions. To swap Command and Option on a specific keyboard model, find its **decimal** vendor and product IDs in Karabiner-EventViewer. To generate a custom rule, build the app once with `make app` and pass those IDs in that order. The numbers below are examples.

~~~sh
build/RightCtrlHints.app/Contents/MacOS/RightCtrlHints --rule --swap 1234 5678 > build/custom.json
pbcopy < build/custom.json
~~~

For standalone mode, insert `--standalone` before `--swap`. This produces a custom rule that works without the app. Paste it into the existing rule. The four extra mappings affect all external keyboards with that exact ID pair. The left-side swap also applies with other modifiers held. The right-side swap applies without additional modifiers. To undo the swap, restore the original rule from A or B.

## Troubleshooting and removal

- **No panel** — Confirm you installed the panel rule from B. Open the app again for a three-second preview. Check that just one copy is running and that the rule was generated under the current account.
- **Unexpected media actions** — Check for `right_control` and standard `f1`–`f12` events in Karabiner-EventViewer. Some keyboards need Fn Lock or a firmware mode change.
- **A tile lights up but the action has no effect** — The tile confirms the key event. Dictation needs to be enabled in macOS. Brightness depends on the display, and playback commands depend on the media app.
- **Multiple keyboards** — The panel shares one set of pressed keys. Unplugging an external keyboard resets it.
- **Uninstall** — Remove the rule in Karabiner, remove the login item, quit RightCtrlHints in Activity Monitor and delete the app. Quitting the panel alone leaves the Karabiner mappings active.

## Development and privacy

[Shortcuts.swift](Sources/Shortcuts.swift) defines the shared actions and panel icons. [PanelText.swift](Sources/PanelText.swift) contains localized titles and F1–F12 labels. In panel mode, Karabiner sends the panel a key number and a pressed/released flag through a [local Unix datagram socket](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/). The app accepts key numbers 0–12. It does not capture typed text, request Input Monitoring access, send analytics or contact a network service. Karabiner manages its own permissions.

[State.swift](Sources/State.swift) handles the 500 ms delay and 110 ms tap highlight. The app schedules a one-shot timer only when a display change is due. It watches socket changes and keyboard removal through system notifications.

After changing shortcuts, run `make rule` and refresh both checked-in files.

~~~sh
sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/RightCtrlHints.template.json
cp build/standalone.json rules/RightCtrlHints.standalone.json
~~~

Run `make test` for the build, state transitions, device matching and JSON checks. It checks language selection and label widths, compares both rules with their checked-in versions and normalizes the panel account ID to `__UID__` for comparison. The Karabiner CLI validates both assets when installed at its standard path. Run `make test-ui` in a logged-in desktop session to exercise the panel and socket recovery. This test uses an isolated socket and sends no media actions.

## License

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE) · [Upstream text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

This project is source-available. Section 2 excludes Anthropic and defined related parties and systems. Section 2(c) preserves independent users' choice of tools for their own non-Anthropic purposes. See the license for the full conditions.
