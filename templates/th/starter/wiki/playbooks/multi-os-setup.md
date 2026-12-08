# คู่มือเชื่อมต่อข้ามคอมพิวเตอร์หลายเครื่อง (Windows / macOS / Linux)

## ขั้นที่ 1: เตรียม Private GitHub Repo และ Fine-grained PAT (ทำครั้งเดียว)
1. สร้าง **Private Repository** เปล่าบน GitHub (เช่น `my-second-brain`) — **ห้ามติ๊ก** สร้าง `README` หรือ `.gitignore` ล่วงหน้า
2. ไปที่ **GitHub Settings → Developer settings → Personal access tokens → Fine-grained tokens**:
   - **Repository access:** เลือก `Only select repositories` → เลือกเฉพาะ `my-second-brain`
   - **Permissions:** เปิดแค่ `Contents: Read and write`
   - แนะนำให้สร้างแยก 2 Token: ตัวหนึ่งสำหรับคอมพิวเตอร์, อีกตัวหนึ่งสำหรับมือถือ (จะได้ยกเลิกสิทธิ์แยกเครื่องได้)
3. ผูก Remote และ Push จากเครื่องแรก:
   ```sh
   git -C "<VaultPath>" remote add origin https://github.com/<your-user>/my-second-brain.git
   git -C "<VaultPath>" push -u origin main
   ```

## ขั้นที่ 2: ติดตั้งบนคอมเครื่องที่ 2 และ 3 (Windows / macOS / Linux)
1. Clone Vault ส่วนตัวของคุณลงตำแหน่งใดก็ได้ที่ต้องการ:
   ```sh
   git clone https://github.com/<your-user>/my-second-brain.git ~/second-brain
   ```
2. Clone ตัวเครื่องมือ `second-brain-kit` แล้วรัน `install`:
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
3. ตัวติดตั้งจะอ่าน `.second-brain.json` จาก Vault ของคุณมา **สืบทอดการตั้งค่าทั้งหมดให้อัตโนมัติ** (รวมถึง `_custom/skills/` และ `my-style.md`)
4. **กรณีใช้ Codex CLI:** เปิด Codex CLI แล้วพิมพ์ `/hooks` เพื่อกด Trust `SessionStart` Hook ในครั้งแรก
5. **สำคัญ (Code Repo Sync Guard):** อย่าลืม `git pull` โฟลเดอร์โค้ดโปรเจกต์ด้วย (ซึ่ง `brain-resume` จะช่วยเช็กและเตือนให้หากเลข Commit ไม่ตรงกัน!)
