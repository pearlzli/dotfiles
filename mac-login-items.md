# Mac Login Items

These are the login and background items I keep enabled or disabled in Settings > General > Login Items & Extensions.

## Open at Login

- Dropbox
- Google Drive

## Background App Activity

### On

- **Cisco Secure Client** and **Cisco Secure Client - AnyConnect VPN Service:** needed for the VPN to connect.
- **Dropbox** and **DropboxUpdater:** Dropbox's updaters, not its syncing, which Open at Login covers. Keep them on to get automatic Dropbox updates.
- **Google Drive:** Drive didn't open at login with this off, even though it was under Open at Login.
- **Logi Options+** and **Logitech Inc.:** together these run the agent that applies custom mouse and keyboard settings, plus the updater. Custom mouse settings stopped working with Logitech Inc. off.

### Off

These apps keep working when opened; turning them off stops only their background updaters or helpers.

- **Adobe Acrobat Reader DC:** updates on launch or through Help > Check for Updates.
- **Brother Industries, LTD.:** printer status monitor; printing still works.
- **Citrix Systems, Inc.** and **Citrix Workspace:** turn back on if a Citrix session fails to launch or USB passthrough stops working.
- **GoogleUpdater** (also listed as Google LLC or Google Updater): Drive is always running from Open at Login and starts Google's updater itself, which also updates Chrome whenever Chrome is open.
- **LyX**, **Skim**, and **Steam**.
- **Microsoft AutoUpdate:** Office apps can still update through Help > Check for Updates.
- **Microsoft Office Licensing:** if Word or Excel says the product is unlicensed or opens in read-only mode, turn it back on.
- **Microsoft Teams:** updates from inside the app.
- **Todoist:** the quick-add shortcut works only while the app is open, whether this is on or off. To keep quick-add available, add Todoist to Open at Login; if it then doesn't start at login, turn this back on.
- **Zoom:** prompts for updates when opened.

## Resetting the List

`sudo sfltool resetbtm` clears stale entries, such as those for uninstalled apps, but it also resets every login and background item. After running it:

1. Restart.
2. Open Cisco Secure Client, Dropbox, and Google Drive once, since some entries reappear only after their app runs. Opening Dropbox and Google Drive also adds them back to Open at Login.
3. For the next day or two, watch for "Background items added" notifications and set each entry as listed above. Turn off any new entry unless I need the app's background features.
4. Check that the VPN connects and that custom mouse buttons work.
