# RightCtrlHints

[简体中文](README.zh-CN.md) · [License](LICENSE)

Hold **Right Control** on an external keyboard for half a second to see what F1–F12 do. Press a function key to run the shortcut and light up its tile. Release Right Control to dismiss the panel. If you know the shortcut, press it immediately. The delay applies only to the panel.

The panel appears at the bottom of the display under the pointer. It ignores clicks and leaves keyboard focus in the active app. Labels use Simplified Chinese when the preferred language is Chinese and English otherwise.

## Shortcuts

| Hold Right Control and press | Action |
| --- | --- |
| F1 / F2 | Decrease / increase display brightness |
| F3 / F4 | Mission Control / Apps (Launchpad key) |
| F5 / F6 | Dictation / Do Not Disturb |
| F7 / F8 / F9 | Previous track / play or pause / next track |
| F10 / F11 / F12 | Mute / volume down / volume up |

Karabiner-Elements performs the actions. The generated rule matches external keyboards and leaves the built-in keyboard alone. It does not change the keyboard's firmware or Fn layer. Use Right Control and the function key on the same keyboard.

## Build and set up

You need a Mac with macOS 14 or later, Xcode or its Command Line Tools with Swift 5.9 or later, and [Karabiner-Elements](https://karabiner-elements.pqrs.org/). The local build targets the host architecture. Testing so far covers Apple silicon with Karabiner-Elements 17.0.0.

1. Finish Karabiner's setup. In **Devices**, enable **Modify events** for your external keyboard.
2. From the project root, run the following commands as your regular macOS user.

   ~~~sh
   make test
   make copy-rule
   ~~~

3. In Karabiner, open **Complex Modifications → Add your own rule**. Replace the sample JSON with the clipboard contents, review the mapping and save it. Put it above overlapping rules. If you already have a RightCtrlHints rule, edit that entry instead of adding a duplicate.
4. In Finder, copy `build/RightCtrlHints.app` to Applications and open it. The app runs without a Dock icon. To start it at login, add this copy under **System Settings → General → Login Items**.
5. Hold Right Control for half a second. Try F11 to lower the volume, then F12 to raise it.

`make copy-rule` replaces your clipboard. To inspect the rule without copying it, use `make` and read `build/rule.json`. The build also creates `build/RightCtrlHints.json`, a wrapped file for Karabiner's asset format. Neither command edits your Karabiner configuration. Regenerate the rule for each account because the socket path contains the current numeric user ID. The app is signed locally with an ad hoc signature.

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

Run `make test` for the build, state transitions, device matching and JSON checks. The Karabiner CLI also validates the asset when installed at its standard path. Run `make test-ui` in a logged-in desktop session to exercise the panel and socket recovery. This test uses an isolated socket and sends no media actions.

## License

[MIT + NO CLAUDE (MITNC-1.0)](LICENSE) · [Upstream text](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)

This project is source-available. Section 2 excludes Anthropic and defined related parties and systems. Section 2(c) preserves independent users' choice of tools for their own non-Anthropic purposes. See the license for the full conditions.
