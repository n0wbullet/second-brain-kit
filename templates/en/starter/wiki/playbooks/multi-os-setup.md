# Multi-Computer Setup Guide (Windows / macOS / Linux)

## Step 1: Create Your Private GitHub Repo & Fine-grained PAT (Once)
1. Create an empty **Private Repository** on GitHub (e.g., `my-second-brain`) — do **not** initialize with a README or `.gitignore`.
2. Go to **GitHub Settings → Developer settings → Personal access tokens → Fine-grained tokens**:
   - **Repository access:** `Only select repositories` → select only `my-second-brain`
   - **Permissions:** `Contents: Read and write`
   - Tip: Create one PAT for computers and a separate PAT for mobile so you can revoke per device anytime.
3. Link and push from your first machine:
   ```sh
   git -C "<VaultPath>" remote add origin https://github.com/<your-user>/my-second-brain.git
   git -C "<VaultPath>" push -u origin main
   ```

## Step 2: Set Up Computer 2 & 3 (Windows / macOS / Linux)
1. Clone your private Vault to any path you prefer:
   ```sh
   git clone https://github.com/<your-user>/my-second-brain.git ~/second-brain
   ```
2. Clone `second-brain-kit` and run `install` pointing to that Vault:
   - **macOS / Linux:**
     ```sh
     git clone https://github.com/<your-username>/second-brain-kit.git ~/second-brain-kit
     sh ~/second-brain-kit/install.sh --vault-path ~/second-brain --yes
     ```
   - **Windows (PowerShell):**
     ```powershell
     git clone https://github.com/<your-username>/second-brain-kit.git $HOME\second-brain-kit
     powershell -ExecutionPolicy Bypass -File $HOME\second-brain-kit\install.ps1 -VaultPath "D:\second-brain" -Yes
     ```
3. The installer detects `.second-brain.json` inside your Vault and **inherits all your custom settings automatically** (along with `_custom/skills/` and `my-style.md`).
4. **Codex CLI users:** Run `/hooks` once inside Codex CLI to trust the `SessionStart` hook.
5. **Code Repo Sync Guard:** Always remember to `git pull` your active code repos too (`brain-resume` will warn you if local `HEAD` doesn't match the handoff note!).
