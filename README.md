# sudo-popup for Omarchy

> Your AI agent needs root. Again.
> Instead of handing you a command to copy, paste and pray over, it now just *asks*.

<p align="center">
  <img src="preview.png" alt="sudo-popup asking for the sudo password for pacman -Syu" width="640" />
</p>

---

## The problem

You: "Install that package."
Your AI: "Sure! Please run this in a terminal: `sudo pacman -S ...`"
You: *alt-tab, copy, paste, type password, alt-tab back, "done"*
Your AI: "Great! Now please run this one: ..."

Repeat until retirement.

## The fix

```bash
sudo-popup pacman -S --needed btop
```

A small floating window pops up, tells you **exactly** which command wants root,
asks `Run this as root? [y/N]`, then sudo asks for your password, and it is gone. The caller waits and gets the
command's real exit code back. No copy-paste. No "did you run it yet?".

Works for anything that can run a shell command: Claude Code, other agents,
install scripts, your own cron-ish hacks.

## Features

- **Floating password window** that says what is about to run as root, before you type anything.
  Every argument is shell-quoted, so spaces and sneaky escape codes are shown as plain text.
- **Always asks y/N first**, even when sudo would not ask for a password (cached ticket, NOPASSWD rules).
- **Blocks until you are done**, then returns the command's exit code (closing the window = `1`).
  The command's output shows up in the popup, not in the caller.
- **Bar icon**: a dim shield normally, a lit-up key when root is waiting for you.
  Click to jump to the window. Hover when idle to see when the last 3 requests happened and how they ended.
- **Uses real `sudo`**: your `sudoers` rules, your timeouts, your audit log. Nothing is cached, stored or bypassed.
- **No passwordless sudo.** That is the whole point. You stay the bouncer.

## Install

Dependencies (Arch): `foot`, `jq` and `hyprctl` (already on Omarchy).

```bash
sudo pacman -S --needed foot jq
omarchy plugin add https://github.com/foexig/omarchy-sudo-popup.git --enable
```

Put the command on your `PATH`:

```bash
mkdir -p ~/.local/bin
ln -s ~/.config/omarchy/plugins/fabio.sudopopup/sudo-popup ~/.local/bin/sudo-popup
```

Try it:

```bash
sudo-popup true && echo "root says hi"
```

### Teach your AI to use it

Add something like this to your agent's instructions (e.g. `~/.claude/CLAUDE.md`):

```md
When a command needs sudo, run it as `sudo-popup <command>` instead of asking me
to run it. I type the password in the popup. Use a long tool timeout (~5 min).
```

## Good to know

- The command runs with a clean environment and `PATH=/usr/bin:/bin`. For anything
  outside that, pass an absolute path: `sudo-popup /opt/thing/bin/tool --flag`.
- Pipes and redirects are not shell syntax here. Wrap them yourself:
  `sudo-popup bash -c 'echo hi > /etc/motd'`.

## Update

```bash
omarchy plugin update fabio.sudopopup
```

## Remove

```bash
omarchy plugin remove fabio.sudopopup
rm -f ~/.local/bin/sudo-popup
```

The plugin keeps a short request history (time and outcome of the last 20 requests, never
the command itself, since arguments can contain secrets) in
`$XDG_RUNTIME_DIR/sudo-popup/`, which lives in RAM and disappears on logout.

## Security notes

- Your password goes straight into `sudo` in a terminal. The plugin never sees or stores it.
- The popup shows the full command **before** anything runs and waits for your `y`. Read it.
  If your AI wants to run `rm -rf /`, this is the moment you find out.
- Tools (`foot`, `sudo`, `hyprctl`, `jq`, `bash`) are called by absolute path, never from the caller's `PATH`.
- Like every Omarchy plugin, the bar widget runs unsandboxed inside `omarchy-shell`. It only
  reads files from `$XDG_RUNTIME_DIR/sudo-popup/` and focuses the popup window by the exact
  window address the script found via its process ID (never by window title).

## License

MIT
