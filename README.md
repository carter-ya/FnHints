# <img src="Resources/AppIcon.svg" width="48" height="48" align="center" alt=""> FnHints

[简体中文](README.zh-CN.md) · [Download DMG](https://github.com/carter-ya/FnHints/releases/latest/download/FnHints.dmg) · [Setup](#setup) · [Trigger and layout](#trigger-and-layout) · [Start at login](#start-at-login) · [Standalone rule](rules/FnHints.standalone.json) · [License](LICENSE)

**Hold a key on your Windows keyboard to see what F1–F12 do on your Mac.**

Start with Right Ctrl or pick another key in the Fn menu. The Fn key itself is optional.

A Windows keyboard may have a row of plain F-keys or an Fn layer with media controls in unfamiliar places. FnHints gives you a consistent layout across external keyboards. You can still press F1–F12 on their own in your editor, browser or games.

![Example of the on-screen shortcut panel. Right Ctrl and F11 are held, highlighting Volume down in blue.](docs/shortcuts-en.svg)

**Try the default trigger.** Hold <kbd>Right Ctrl</kbd> for **0.5 seconds**. The panel appears at the bottom of the display under your pointer. Keep holding it and press <kbd>F11</kbd>. The volume goes down and F11 lights up blue. Release Right Ctrl to hide the panel.

Already know the shortcut? Press **Right Ctrl + F11** immediately. Only the panel waits half a second.

## Choose one mode

| Mode | What you need | What you get |
| --- | --- | --- |
| [Shortcuts only](rules/FnHints.standalone.json) | Karabiner-Elements | All 12 shortcuts without the panel. No extra app, build step or account ID. |
| [Shortcuts with the panel](rules/FnHints.template.json) | Karabiner-Elements and FnHints.app | The same shortcuts plus the guide and live highlighting. The shortcuts keep working after you quit the app. |

Both files use Right Ctrl and affect only external keyboards. To change the trigger, generate a preset in the app. Use the trigger and F-key on the same keyboard.

The panel follows your macOS preferred language order. It supports English, Simplified and Traditional Chinese, Japanese, Korean, Spanish, French, German, Italian, Portuguese, Russian, Arabic, Hindi, Indonesian, Turkish and Vietnamese. It falls back to English if none match. Restart the app after changing language preferences.

## Shortcut reference

Hold your trigger (default **Right Ctrl**) and press one key below.

| Key | macOS action | Key | macOS action |
| :---: | --- | :---: | --- |
| F1 | Lower display brightness | F7 | Previous track |
| F2 | Raise display brightness | F8 | Play or pause |
| F3 | Show Mission Control | F9 | Next track |
| F4 | Show apps (Launchpad key) | F10 | Mute or unmute |
| F5 | Start dictation | **F11** | **Volume down** |
| F6 | Toggle Do Not Disturb | F12 | Volume up |

## Setup

Download **`FnHints.dmg`** and **`FnHints.dmg.sha256`** from the same [GitHub release](https://github.com/carter-ya/FnHints/releases). [Check the download](#check-the-download) before installing. Requires macOS 14 or later on Apple silicon or Intel.

**One rule handles your trigger + F1–F12 and the layout for each keyboard model.** No compiler, manual device IDs or JSON editing required.

1. Install [Karabiner-Elements](https://karabiner-elements.pqrs.org/) 16 or later, complete the permission prompts and turn on **Devices → Modify events** for your external keyboards.
2. Open the DMG, drag **FnHints** to **Applications**, then launch the installed copy. Quit any older copy first. If macOS cannot verify the developer, see [First launch](#first-launch). **FnHints Settings** opens on first launch. To reopen it, choose **Shortcuts & Keyboards…** from the Fn menu.
3. Choose a trigger from the menu or click a key in **Keyboard View**. Pick a layout for each keyboard model. Click **Preview** to see the panel. For shortcuts only, uncheck **Show after a 0.5-second hold**. Click **Save & Copy Rule** to open Karabiner. Each click copies one combined rule, even when the preset has not changed.
4. In **Complex Modifications → Add your own rule**, replace the sample with the copied rule and save. Alternatively, enable **FnHints** under **Add predefined rule**. Use only one of these methods. Test **trigger + F11** to lower the volume. With the panel enabled, hold the trigger for half a second to see the shortcuts.

**Upgrading from RightCtrlHints** — Quit the old app before starting FnHints. Existing active rules keep working. If there is no FnHints preset, the app reads your original `RightCtrlHints.generated.json`. Saving creates `FnHints.generated.json` and leaves the old file intact. Check Login Items if the old app started at login.

**When updating**, save the preset, remove previous FnHints or RightCtrlHints shortcut and swap rules from Complex Modifications, then enable the new preset. Active copies do not update automatically. FnHints writes only `FnHints.generated.json` in the [preset directory](https://karabiner-elements.pqrs.org/docs/json/location/) and leaves the active profile untouched. In shortcuts-only mode you can quit the app after enabling the rule.

### Check the download

Keep both files under their original names in Downloads. In Terminal, run

~~~sh
cd ~/Downloads && shasum -a 256 -c FnHints.dmg.sha256
~~~

Expect `FnHints.dmg: OK`. The checksum checks that the file matches the published build. If it fails, stop and download both files again from the same official release.

### First launch

The DMG is unsigned. The app has an ad hoc signature and has not been notarized by Apple. If macOS cannot verify the developer, check that you downloaded the app from this project's GitHub Releases and that the checksum matches. If you trust the app, follow [Apple's instructions](https://support.apple.com/en-us/102445). Go to **System Settings → Privacy & Security**, find **FnHints**, click **Open Anyway**, then confirm **Open**.

![Installation diagram. Drag FnHints to Applications. If the developer cannot be verified, confirm the source and checksum before using Open Anyway in Privacy and Security.](docs/install-en.svg)

Stop if macOS warns that the app is damaged, contains malware or will damage your Mac. Leave system security checks and download quarantine attributes in place.

### A. Shortcuts without installing the app

With just Karabiner-Elements, copy [FnHints.standalone.json](rules/FnHints.standalone.json) into **Complex Modifications → Add your own rule** and save. It contains just the 12 shortcuts, without swaps or panel notifications. In a local checkout, `make copy-standalone` copies it for you.

### B. Build from source

Install Xcode or Command Line Tools with Swift 5.9 or later. From the project root run

~~~sh
make test
make app
~~~

Drag `build/FnHints.app` into Applications and follow the setup steps above. The panel requires [send_user_command in Karabiner 16](https://karabiner-elements.pqrs.org/docs/releasenotes/#karabiner-elements-1600). Native Liquid Glass requires Xcode 26 or later and macOS 26 or later. Older versions use frosted glass.

[GitHub Actions](https://github.com/carter-ya/FnHints/actions/workflows/check.yml) builds the universal installer on a GitHub-hosted macOS runner. Manual runs and pushes to `release/` branches produce a `FnHints-universal` test artifact. Push a version tag matching `Info.plist` (for example, `v1.7`) to publish. CI verifies both architectures, signatures and disk image, then a separate job rechecks SHA-256 and publishes those exact files to GitHub Releases.

## Start at login

In **FnHints Settings**, check **Start FnHints** in the **At login** row. Uncheck it to turn it off. If macOS requests approval, open **System Settings → General → Login Items & Extensions**. Shortcuts-only mode needs no login item.

If FnHints cannot read or change the login item, click **Manage in System Settings…**. In the [Open at Login list](https://support.apple.com/guide/mac-help/mh15189/mac), click **+** to add your installed FnHints.app or select it and click **−** to remove it. Use this list to verify the current setting.

## Panel rule files

[View the JSON template](rules/FnHints.template.json) to inspect all 13 mappings. One tracks Right Ctrl and passes it through. The other twelve perform the actions above. The template uses `__UID__` in the local socket path. **Generate the rule on the Mac account that will use it** so the panel can receive events.

| File | How to use it |
| --- | --- |
| `build/rule.json` | Run `make rule` to generate it, then paste its contents into **Add your own rule**. `make copy-rule` also copies it for you. |
| `build/FnHints.json` | The same rule wrapped in a Karabiner asset file for distribution to that account. |

If you already have the app, run this from the repository root to prepare the panel rule without rebuilding. Paste it into **Add your own rule** and save.

~~~sh
sed "s/__UID__/$(id -u)/g" rules/FnHints.template.json | pbcopy
~~~

## Trigger and layout

- **Trigger.** Choose left or right Ctrl, Win or Alt, or choose Menu or Fn. The highlighted key in Keyboard View applies to all external keyboards. Space is for reference only. Tap Menu alone for less than half a second to retain its usual action. For Fn, use Karabiner-EventViewer to check that the keyboard sends a separate Fn event and standard F1–F12 events while Fn is held. Some keyboards handle Fn internally.
- **Layout.** Pick each model from the Keyboard menu. With Windows default, Win sends ⌘ and Alt sends ⌥. Mac layout swaps them so Alt next to Space sends ⌘. The symbols on the keycaps update. If you chose Right Alt, the physical Right Alt + F11 lowers volume in either layout.
- **Devices.** Layouts apply to [vendor and product ID pairs](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/conditions/device/#multiple-identifiers). Offline models using Mac layout stay listed until you switch them back. With no model available, you can preview layouts. Restore Defaults resets all layouts, the trigger and the panel preference when you save and re-enable the preset.
- **Separate swaps.** Use **Copy Separate Swap Rule** or `make swap` for swaps alone. For Win or Alt triggers, use the combined preset and remove any separate swap rules.

**Optional CLI workflow.** `--trigger` accepts `left_control`, `right_control`, `left_command`, `right_command` (Win), `left_option`, `right_option` (Alt), `application` (Menu) or `fn`. To combine swaps and shortcuts in one rule, repeat `--swap VENDOR_ID PRODUCT_ID`. Replace the example numbers with decimal IDs from the list. For shortcuts only, add `--standalone` after `--rule`.

~~~sh
make app
bin=build/FnHints.app/Contents/MacOS/FnHints
"$bin" --list-keyboards
"$bin" --rule --trigger right_option --swap 1234 5678 --swap 4321 8765 > build/custom.json && pbcopy < build/custom.json
~~~

Use the combined rule to replace the original shortcut rule.

## Troubleshooting and removal

- **No panel** — Confirm you enabled the rule with the panel. Open the app again for a three-second preview. Check that just one copy is running and that the rule was generated under the current account.
- **Unexpected media actions** — Check for your trigger and standard `f1`–`f12` events in Karabiner-EventViewer. Some keyboards need Fn Lock or a firmware mode change.
- **A tile lights up but the action has no effect** — The tile confirms the key event. Dictation needs to be enabled in macOS. Brightness depends on the display, and playback commands depend on the media app.
- **Multiple keyboards** — The panel shares one set of pressed keys. Unplugging an external keyboard resets it.
- **Uninstall** — Remove the rule in Karabiner, delete `~/.config/karabiner/assets/complex_modifications/FnHints.generated.json` if present, remove the login item, quit FnHints from the Fn menu in the menu bar and delete the app. Quitting the panel alone leaves the Karabiner mappings active.

## Development and privacy

[Shortcuts.swift](Sources/Shortcuts.swift) defines the shared actions and panel icons. [PanelText.swift](Sources/PanelText.swift) contains localized window titles for accessibility and the F1–F12 labels. The panel shows only the keys, icons and actions. In panel mode, Karabiner sends the panel a key number, a pressed/released flag and, on a non-default trigger press, its key code through a [local Unix datagram socket](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/send-user-command/). The app accepts key numbers 0–12. It does not capture typed text, request Input Monitoring access, send analytics or contact a network service. Karabiner manages its own permissions.

[State.swift](Sources/State.swift) handles the 500 ms delay and 110 ms tap highlight. The app schedules a one-shot timer only when a display change is due. It watches socket changes and keyboard removal through system notifications.

After changing shortcuts, run `make rule` and refresh both checked-in files.

~~~sh
sed "s|/user/$(id -u)/|/user/__UID__/|g" build/rule.json > rules/FnHints.template.json
cp build/standalone.json rules/FnHints.standalone.json
~~~

Run `make test` for the build, state transitions, device matching and JSON checks. It checks language selection and label widths, compares both rules with their checked-in versions and normalizes the panel account ID to `__UID__` for comparison. The Karabiner CLI validates the panel, standalone and multi-keyboard assets when installed at its standard path. Run `make test-ui` in a logged-in desktop session to exercise the panel and socket recovery. This test uses an isolated socket and sends no media actions.

## License

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE) · [Upstream text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

This project is source-available. Section 2 excludes Anthropic and defined related parties and systems. Section 2(c) preserves independent users' choice of tools for their own non-Anthropic purposes. See the license for the full conditions.
