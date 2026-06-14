# Claude Code Auto Setup

Automated setup for Claude Code, WSL Ubuntu, MCP, and GitHub integration.

---

## File Structure

```
claude_setup/
├── 1_windows_setup.bat   <- Run this first (Windows + WSL + Ubuntu setup)
├── 2_ubuntu_setup.sh     <- Auto-run by step 1 (Node.js, Claude Code, Git, GitHub)
├── 3_mcp_setup.bat       <- Run this last (MCP Filesystem config)
├── README.md             <- This file
├── history.md            <- Bug-fix history and CMD/bash lessons learned
└── _test/                <- Sandbox test harness (not needed for setup itself)
    ├── test_introduction.md    <- How to run the tests
    └── test_introduction.html  <- Same, as a visual guide (open in browser)
```

> All 3 files must be in the same folder before running.

---

## Requirements

- Windows 10 or later
- Internet connection
- GitHub account
- Claude account (Pro / Max / Team / Enterprise)

---

## How to Run

### Step 1: Run 1_windows_setup.bat

Right-click the file and select **"Run as administrator"**

What it does automatically:
- Enables Developer Mode
- Configures app install source
- Checks / installs WSL
- Checks / installs Ubuntu
- Configures WSL mount permissions
- Copies and runs 2_ubuntu_setup.sh inside Ubuntu
- Checks / guides Claude Desktop install

> NOTE: If WSL or Ubuntu needs to be installed for the first time,
> a reboot may be required. Run the file again after rebooting.

---

### Step 2: Inside Ubuntu (auto-started by Step 1)

The script pauses and asks for input at these points:

| Point | What to enter |
|---|---|
| Git username | Your GitHub display name |
| Git email | Email registered on GitHub |
| GitHub login | Follow browser auth flow |
| GitHub Token | Token from github.com/settings/tokens |
| SSH key (optional) | Choose yes or no |

#### Getting a GitHub Token

1. Go to: `https://github.com/settings/tokens/new`
2. Fill in:
   ```
   Note      : Claude Code Token
   Expiration: No expiration
   Scopes    : repo / workflow / read:org
   ```
3. Click **Generate token**
4. Copy the token (starts with `ghp_`)

> The token is only shown once. Save it somewhere safe.

#### GitHub Login (browser auth in WSL)

WSL cannot open a browser automatically. When prompted:

1. Note the 8-character code shown in the terminal
2. Open a browser on Windows and go to:
   ```
   https://github.com/login/device
   ```
3. Enter the code and click **Authorize**
4. Return to the terminal

---

### Step 3: Install Claude Desktop

The script opens `claude.ai/download` automatically.

1. Click **"Download for Windows"**
2. Right-click `Claude Setup.exe`
3. Select **"Run as administrator"**
4. Press Enter in the terminal when done

---

### Step 4: Run 3_mcp_setup.bat

Right-click and select **"Run as administrator"**

What it does:
- Checks if Claude Desktop is installed
- Backs up existing config file
- Creates or updates `claude_desktop_config.json`
- Restarts Claude Desktop

After it finishes:
1. Open Claude Desktop
2. Go to **Settings > Developer**
3. Confirm `filesystem` shows **running**

---

## Verify Setup

### Claude Code
```bash
cd ~/AI/projects
claude
```

### Inside Claude Code
```
/doctor
```

### MCP Test (in Claude Desktop chat)
```
What files are in ~/AI/projects?
```

---

## What Gets Installed

| Item | Location |
|---|---|
| Node.js 22 (via nvm) | WSL Ubuntu |
| Claude Code | WSL Ubuntu |
| Git | WSL Ubuntu |
| GitHub CLI (gh) | WSL Ubuntu |
| GitHub MCP | WSL Ubuntu (~/.claude) |
| MCP Filesystem | Claude Desktop config |
| Working folder | ~/AI/projects |

---

## Already Installed? No Problem

Each step checks current state before running:

| Status | Action |
|---|---|
| Already installed | [SKIP] - moves to next step |
| Not installed | Installs automatically |
| Input required | Pauses and guides you |

---

## Log File

A log file is saved automatically in the same folder as the scripts:

```
<script folder>\claude_setup_log.txt
```

(Falls back to `C:\claude_setup_log.txt` only if the script folder is not writable.)

If the window closes unexpectedly, open this file to see where it stopped.

---

## Testing the Scripts (for developers)

All 3 scripts can be tested on an already-configured PC — **without touching
the real system** — using the sandbox harness in `_test/`.

How it works, in one line: fake (mock) versions of `wsl` / `reg` / `powershell`
/ `apt` / `gh` etc. are placed first in `PATH`, `APPDATA`/`HOME` are redirected
to throwaway folders, and prepared answer files are piped into the prompts —
so the scripts run the full "fresh PC" install path while every system call is
intercepted and logged.

```bat
:: Windows scripts (cmd)
cd /d <folder>\_test
runner.bat S1 < in_S1.txt          :: 1_windows_setup.bat  (S1-S6)
runner_mcp.bat M2 < in_M2.txt      :: 3_mcp_setup.bat      (M1-M5)
```

```bash
# Ubuntu script (inside WSL)
cd <folder>/_test
bash runner_sh.sh U1 < in_U1.txt   # 2_ubuntu_setup.sh     (U1-U3)
```

Scenarios cover: fresh PC / WSL without Ubuntu / root-only Ubuntu / everything
already installed / non-admin run / cancel, and more.

Verify results in 3 places: the on-screen [OK]/[SKIP]/[ERROR] branches,
the mock call logs (`_test/calls_*.log`), and the files generated in the fake
folders (`_test/fake_appdata/`, `_test/home_U*/`).

Full guide: `_test/test_introduction.md` (or open `_test/test_introduction.html`
in a browser for the visual version). Bugs found this way are documented in
`history.md`.

---

## Troubleshooting

| Error | Cause | Solution |
|---|---|---|
| "Run as administrator" error | Not enough rights | Right-click > Run as administrator |
| Script copy failed | Korean/spaces in path | Move files to `C:\claude_setup\` |
| Ubuntu not found after install | Reboot needed | Reboot PC then run again |
| Browser does not open (WSL) | WSL limitation | Manually open URL shown in terminal |
| Token expired | 90-day expiry | Generate new token on GitHub |
| `claude: not found` in Ubuntu | PATH not loaded | Run `source ~/.bashrc` |
| MCP not running | Config not applied | Fully quit Claude Desktop then restart |

---

## Folder Path Recommendation

```
Recommended : ~/AI/projects       (WSL home, fast, no permission issues)
Avoid       : /mnt/d/...          (Windows drive, may cause git permission errors)
```

To use a Windows drive path, add this to `/etc/wsl.conf`:
```
[automount]
options = "metadata,umask=22,fmask=11"
```
(The setup script handles this automatically)

---

## After Setup - Common Commands

### Start Claude Code
```bash
cd ~/AI/projects
claude
```

### Git workflow
```bash
git add .
git commit -m "describe your changes"
git push
```

### Or just ask Claude Code
```
Commit my changes and push to GitHub
```

---

*Last updated: June 2026 | Environment: Windows 11 + WSL2 Ubuntu + Claude Code*
