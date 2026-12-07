# Using an AI assistant for this (and doing it safely)

This whole upgrade was done with an AI coding assistant (Claude Code) that could
run commands on the computer and talk to the router over SSH. It made the job much
faster and caught problems early. It also needs some ground rules.

## Why AI helps here

- It reads and checks things you'd skip: file headers and checksums, bootloader
  version, what's listening on which port.
- It runs the same commands you would, but also **tests the result** (does the ad
  domain really resolve to nothing? does a lookup to 8.8.8.8 still get blocked?).
- It spots mistakes — in this project it caught that the "official" first-install
  image would be rejected by the ASUS page, that a "blocked domain" setting hadn't
  been rebuilt into the list yet, and that a Wi-Fi export held passwords.
- It explains what each step does, in plain language.

You can still do everything by hand from the docs. AI is a convenience, not a
requirement.

## Ground rules

1. **You stay in control of anything irreversible.** Flashing firmware, rebooting,
   changing the guest network, deleting files: have the AI say what it will do and
   wait for your yes.
2. **Never give an AI your passwords.** Not the router admin password, not your
   Wi-Fi password. Good assistants refuse to type them anyway.
   - For Wi-Fi: use [`scripts/apply-wifi-password.py`](scripts/apply-wifi-password.py).
     *You* run it in your own terminal. It reads the password from your backup and
     sends it straight to the router without printing it.
   - For router login: add a **temporary SSH key** (below) instead of sharing a password.
3. **Remove the key when finished.** Keys the AI used should not stay on the router.
4. **Keep secrets out of cloud folders.** Your settings backup and router config
   backup contain passwords. Store them outside OneDrive/Dropbox/iCloud.
5. **Don't let an AI download unofficial firmware for you.** Fetch the community
   `.trx` yourself, then let the AI inspect it read-only.

## Giving the AI router access with a temporary key

On your computer (or ask the AI to do it):

```bash
ssh-keygen -t ed25519 -N "" -C "ai-session" -f ~/router_ai_key
cat ~/router_ai_key.pub
```

Paste the public line into the router:

- **Stock ASUS:** Administration → System → Service → Enable SSH (LAN only) →
  *Authorized Keys* box. Note the SSH port shown on that page (it may not be 22).
- **OpenWrt:** LuCI → System → Administration → SSH-Keys → paste → Add key.

When finished, delete the line there, then delete `~/router_ai_key*` locally.

## A prompt to start with

Paste something like this into your AI tool (Claude Code or similar), pointing it at
this repo:

> I have an ASUS RT-AX59U and want to follow this guide to move to OpenWrt. Read
> README.md and docs/. Work one step at a time. Before anything that changes the
> router, tell me what you'll do and wait for my OK. Never ask me to type a
> password into this chat and don't try to enter passwords yourself; use SSH key
> login and the scripts in scripts/. Start with the "before you start" checks.

## Things that went wrong (so you can spot them)

- **Wrong shell habits.** On macOS the shell is zsh; a command stored in a variable
  isn't split into words like in bash. The scripts here use plain `sh`/`bash` with
  functions to avoid this.
- **Stale status.** An ad-blocker page kept warning about missing packages after
  they were installed. Restart the service, then recheck.
- **"Restart" isn't "rebuild".** Adding a blocked domain to adblock-fast needs a
  forced rebuild (`/etc/init.d/adblock-fast dl`), not just a restart.
- **Test results can lie.** A browser with its own blocker inflates an online
  ad-block test score. Test the router directly with `dig` (see `scripts/verify.sh`).
- **Sandboxes block risky actions.** When the AI tried to dump the router's full
  settings into a cloud-synced folder, its permission check stopped it. That was
  right: the dump contains passwords.

## What an AI can't do for you

- Click the stock web page's upload button for you in Safari or Chrome (those apps
  are view-only for most AI tools), so you do the upload step yourself.
- Type your passwords.
- Fix a bricked router remotely. If recovery is needed you'll be connecting cables.
