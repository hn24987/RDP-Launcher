# Setup guide

[← Back to RDP Launcher](../README.md)

Set up a repository you control once, then use **Get RDP** to start future sessions. The owner can use the source repository directly; other users use their own fork.

## First-time setup

1. **Select a repository you control.** The project owner can enter `https://github.com/hn24987/RDP-Launcher` directly. Other users should fork the project into their account. If your fork predates this release, sync it with the updated source or replace `.github/workflows/main.yml` with the workflow included in this download.
2. Open **your fork → Actions** and enable workflows. In **Settings → Actions → General**, allow Actions and `actions/upload-artifact@v4`. Check your GitHub runner quota/billing.
3. Add these **repository secrets** under **your fork → Settings → Secrets and variables → Actions**. GitHub does **not** copy secrets when you fork:
   - `TAILSCALE_AUTH_KEY`: a valid **Auth Key**, not an API access token, from https://login.tailscale.com/admin/settings/keys. Use a reusable key for repeated launches; an ephemeral key is recommended for temporary runners. If device approval is required, pre-approve the key/devices. Configure any tags and ACLs/grants for your tailnet.
   - RDP password is optional in launcher v1.3. Leave the field blank for `123456`, or enter your own (up to the Windows limit of 127 characters). No minimum length or complexity is imposed. Custom values are encrypted into a per-session GitHub secret by the app; they are never sent as workflow inputs. The app removes this temporary secret after connection info is ready. If you close the app early, resume it to clean up or remove `RDP_PASSWORD_<session-id>` in repository Settings.
4. Install Tailscale on your Windows PC: https://tailscale.com/download/windows. Sign in to the **same tailnet** as the Auth Key, connect, and ensure your PC is online. ACLs/grants must allow your PC to access the runner on **TCP 3389**.
5. Create a **fine-grained GitHub personal access token**: https://github.com/settings/personal-access-tokens/new.
   - Select the owner of your fork, then select **only your fork** under repository access.
   - Repository permissions: **Actions: Read and write**, **Contents: Read-only**, **Secrets: Read-only** (or **Read and write** for custom RDP passwords), **Administration: Read-only**. Metadata is automatic.
   - Complete organization approval/SSO if applicable. Your GitHub account must have write access to the fork.
   - Administration read checks whether Actions is enabled; Secrets read checks secret names. The launcher does not require Contents write and does not push changes to GitHub.

## Launch a session

1. Extract the download into a **writable folder** and open `RdpLauncher.exe`.
2. On first launch, the app asks for a GitHub token. It validates the token and saves it as **`github-token.dat` beside the EXE**, encrypted using Windows DPAPI for your Windows account. On later launches, it loads automatically. Use **Add / change token** or **Forget token** to replace/delete it. Expired/revoked tokens still need replacing.
3. Paste **your repository URL**, e.g. `https://github.com/YOUR-USERNAME/RDP`. Repository names may differ; the app verifies the fork network through GitHub. The source repository requires write access; unrelated/copied repositories are rejected.
4. Choose 10–300 minutes. Optionally click **Check setup**, or click **Get RDP**, which always checks first. The app remembers your fork and restores its last run; after reopening, it automatically checks a saved fork when a token is available.
5. Wait for the IP, then click **Copy IP** or **Open Remote Desktop**. When Windows asks for credentials, do **not** sign in with your personal Microsoft or local PC account—select **More choices → Use a different account** if Windows autofills your own account, then enter:
   - **Username:** `RDP` (or `.\RDP`)
   - **Password:** `123456` (or the custom password you selected)
   Match any certificate prompt to the displayed session IP.
6. Click **Stop workflow** when finished. Closing the app or clicking **Stop monitoring** does not stop GitHub Actions. Temporary runner data is lost when the session ends.

New sessions created with the current workflow give the `RDP` account **local administrator** access. For software installation or system changes, choose **Run as administrator** and approve the normal Windows UAC prompt. This change applies to newly created machines; stop an older session and start a new run to receive the updated account permissions. Fork users must sync the updated `.github/workflows/main.yml` first. The existing launcher EXE works with this workflow update.

To return to a session, reopen the app and click **Resume run**. You can also enter its Run ID from `https://github.com/OWNER/REPO/actions/runs/RUN_ID`. Run IDs and request IDs are kept separately per fork in `%LOCALAPPDATA%\RdpLauncher\session-v2.json`; this file contains no token or RDP password. To create another session after the old one ends, clear Run ID. If a request has an uncertain result, the app asks you to check Actions before discarding that request ID, preventing accidental duplicate launches.

## Updates and language

Use **Check for updates** to compare the installed version with the latest stable release on the official GitHub repository. If a newer version is found, the app offers to open the release page. It does not silently replace the EXE or run a downloaded file. An update check needs Internet access; a network failure does not stop a running RDP session.

In **Settings**, choose **English** or **Tiếng Việt**. The language preference is saved locally. Repository names, IP addresses, paths and GitHub/Tailscale responses remain their original values.

When updating, close the old launcher and replace its EXE with the matching architecture from Releases. Keep `github-token.dat` in the same folder to retain sign-in under the same Windows account.

## Session countdown

While the launcher is open and has connection information for a monitored session, it shows the time remaining and warns once when the session reaches **10 minutes** and **5 minutes** remaining. The warnings include a sound and remind you to save files. Reopening or reconnecting to a session should not be treated as a fresh timer; the runner's published expiry time is the reference.

The clock reflects the published schedule. A workflow can still end early because it was cancelled, failed or reached a GitHub limit. Closing the launcher or suspending the local PC prevents timely reminders. The launcher cannot recover files after the runner has been removed.

## Receive files with Taildrop

Taildrop transfers files over Tailscale rather than publishing them as GitHub artifacts. This version receives files already sent to your PC's Taildrop inbox; it does not browse or pull arbitrary files from the remote filesystem automatically.

1. Keep both your PC and the RDP runner connected to Tailscale. Taildrop must be enabled by your tailnet administrator. The sending and receiving devices must be owned by the **same Tailscale user**; tagged devices and cross-user/device-sharing arrangements may not support Taildrop. Check [Tailscale's Taildrop documentation](https://tailscale.com/kb/1106/taildrop) for the current restrictions.
2. On your local PC, obtain its Tailscale IPv4 address from the Tailscale app or run `tailscale ip -4`. Use your **local PC's** address as the destination.
3. Inside the RDP session, open PowerShell and send a file you chose. Replace the sample path and destination with your own values:

   ```powershell
   & "$env:ProgramFiles\Tailscale\tailscale.exe" file cp "C:\Users\RDP\Desktop\report.zip" "100.100.100.100:"
