# Second Brain Kit (คู่มือภาษาไทย)

> [English Guide](./README.md) | [คู่มือติดตั้งผ่าน AI (`INSTALL_FOR_AGENTS.md`)](./INSTALL_FOR_AGENTS.md)

**เครื่องมือสร้าง AI Second Brain ส่วนตัวแบบ Custom เองได้เต็มรูปแบบ** รองรับ **Google Antigravity**, **Claude Code**, และ **OpenAI Codex CLI** ข้าม **Windows, macOS, และ Linux** พร้อมซิงค์ขึ้น **Obsidian บนคอมและมือถือ (`Fit`)** ผ่าน GitHub HTTPS

เริ่มต้นใช้งานได้ทันทีด้วยโครงสร้างมาตรฐานที่ออกแบบไว้พร้อม (แนวคิด Karpathy **LLM Wiki** + **Memory Bank** + **0-Token SessionStart Sync**) ปรับแต่งให้เข้ากับสไตล์งานของคุณผ่าน **CLI Wizard 6 ขั้นตอน** หรือสั่ง AI ด้วยคำสั่ง `"ปรับสไตล์สมอง"` และดึงอัปเดตเวอร์ชันใหม่จาก GitHub ได้เรื่อยๆ โดย **ไม่ทับโน้ตส่วนตัว กฎใน `my-style.md` และ Custom Skills ของคุณ**

---

## จุดเด่นของ `second-brain-kit`

- **สมองเดียว ใช้ได้ทั้ง 3 ค่าย AI:** เก็บความจำใน Markdown กลางชุดเดียวกัน สลับใช้งาน **Antigravity**, **Claude Code**, หรือ **Codex CLI** ข้ามเครื่องได้ไร้รอยต่อ โดยบันทึกชื่อเครื่องและค่าย AI กำกับในทุกการส่งไม้ต่อ (เช่น `mac-work [claude]`, `win-desktop [antigravity]`)
- **แยก 2 Repo ปลอดภัย 100%:** แยกตัวเครื่องมือสาธารณะ (`second-brain-kit`) ออกจากสมองส่วนตัวของคุณ (Private Repo) ป้องกันข้อมูลความลับหลุด
- **ปรับแต่งสไตล์ได้โดยไม่พังตอนอัปเดต:** ค่าที่เลือกถูกเก็บใน `.second-brain.json`, กฎเฉพาะตัวอยู่ใน `wiki/preferences/my-style.md`, และ Skill ที่คุณสร้างเองอยู่ใน `_custom/skills/` เมื่อรัน `update` จะได้ฟีเจอร์ใหม่ทันทีโดยของเดิมไม่หาย
- **ป้ายสถานะ 0-Token ตอนเปิดแชท:** `SessionStart` Hook ซิงค์ `git pull` ให้เบื้องหลังแล้วโชว์ป้ายสถานะให้คุณเห็นคนเดียว (ไม่กิน Token โมเดลจนกว่าคุณจะสั่ง `resume` หรือเลือกโหมดโหลดอัตโนมัติใน Wizard)
- **Code Repo Sync Guard:** จดจำ Git Branch และ Commit `HEAD` ของโฟลเดอร์โค้ดที่คุณทำค้างไว้ตอน `handoff` และเตือนทันทีตอน `resume` บนอีกเครื่องหากยังไม่ได้ `git pull` โค้ดล่าสุด
- **ผ่าน Firewall ที่ทำงาน & อ่านบนมือถือได้:** ซิงค์ผ่าน **GitHub HTTPS (Port 443)** + Fine-grained PAT จึงใช้ได้แม้เครือข่ายที่ทำงานบล็อก Syncthing และเชื่อมต่อกับปลั๊กอิน **Fit** บน Obsidian มือถือได้ทั้ง iOS และ Android

---

## เริ่มต้นใช้งานด่วน

### วิธีที่ 1: ให้ AI ติดตั้งให้ใน 1 ประโยค (Antigravity / Claude Code / Codex)

ก๊อปข้อความนี้ไปวางในแชท AI ของคุณได้เลย:

> ช่วย clone `https://github.com/<your-username>/second-brain-kit.git` มาไว้ที่ `~/second-brain-kit` แล้วอ่านไฟล์ `INSTALL_FOR_AGENTS.md` จากนั้นถามว่าฉันอยากใช้ค่าตั้งต้นหรือปรับแต่งเอง แล้วติดตั้ง Second Brain ให้ที

---

### วิธีที่ 2: รัน CLI Wizard 6 ขั้นตอน

**Windows (PowerShell):**
```powershell
git clone https://github.com/<your-username>/second-brain-kit.git $HOME\second-brain-kit
powershell -ExecutionPolicy Bypass -File $HOME\second-brain-kit\install.ps1
```

**macOS / Linux:**
```sh
git clone https://github.com/<your-username>/second-brain-kit.git ~/second-brain-kit
sh ~/second-brain-kit/install.sh
```

ถ้าอยากได้สไตล์ต้นฉบับครบชุดในคำสั่งเดียว ใส่ `--yes` / `-Yes`:
```sh
sh ~/second-brain-kit/install.sh --yes
```

#### สิ่งที่ CLI Wizard 6 ขั้นตอนให้คุณเลือก

| ขั้น | รายการตั้งค่า | ค่า Default (กด Enter ผ่านได้เลย) | ตัวเลือกปรับแต่งเอง |
| :--- | :--- | :--- | :--- |
| **1** | โฟลเดอร์สมอง & ชื่อเครื่อง | `~/second-brain` + Hostname จริง | เลือกไดรฟ์/โฟลเดอร์อิสระ *(ถ้าชี้ไปสมองเดิมบนเครื่อง 2–3 จะดึงค่าจาก `.second-brain.json` ให้อัตโนมัติ)* |
| **2** | ค่าย AI ที่ใช้บนเครื่องนี้ | ตรวจจับอัตโนมัติ / `antigravity` | เลือกได้หลายตัว (`antigravity`, `claude`, `codex`) |
| **3** | สายงาน & หมวด `wiki/` | `dev` (`decisions, playbooks, preferences` + เช็ก Git โค้ด) | `general` (งานทั่วไป), `minimal`, หรือ `custom` ตั้งชื่อหมวดเอง |
| **4** | พฤติกรรมตอนเปิดแชทใหม่ | `banner` (ซิงค์เบื้องหลัง + ป้าย 0-Token) | `inject` (โหลดเข้าแชททันที) หรือ `manual` |
| **5** | ภาษาและโทนการจดโน้ต | `en` หรือ `th` (ไทยกระชับ+ศัพท์อังกฤษ) / `concise` | `th` / `en`, `concise` (กระชับ) / `detailed` (ละเอียด) |
| **6** | สไตล์ใช้ Obsidian บนคอม | `readonly` (เปิดอ่านใน Obsidian, ซิงค์ผ่าน AI) | `active-writer` (รองรับเปิดจดเองคู่ `Obsidian Git`) |

---

## คำสั่งใช้งานประจำวัน (พิมพ์คุยในแชทได้เลย)

| คำสั่ง (ไทย / อังกฤษ) | Skill | หน้าที่ |
| :--- | :--- | :--- |
| `โหลดสมอง` / `resume` | `brain-resume` | โหลด `current-focus.md`, โปรเจกต์ที่ตรงกับ Workspace, `my-style.md` และเช็ก Git โค้ดโปรเจกต์ |
| `ย้ายเครื่อง` / `handoff` | `brain-handoff` | สรุปงานลง `active/`, `00-Dashboard.md`, `wiki/`, ต่อท้าย `log.md`, สแกน Secret และ Push |
| `สลับโปรเจกต์` / `switch project` | `brain-switch` | สร้างโปรเจกต์ใหม่จากแม่แบบ หรือสลับโปรเจกต์หลักใน `current-focus.md` |
| `ย่อยโน้ต` / `ingest` | `brain-ingest` | ย่อยไอเดียจาก `00-Inbox.md` มือถือ และ `raw/` เข้าหมวด `wiki/` ของคุณ |
| `ปรับสไตล์สมอง` / `customize brain` | `brain-customize` | ให้ AI ช่วยปรับ `my-style.md`, แก้ค่า `.second-brain.json` หรือสร้าง Skill ส่วนตัวใน `_custom/skills/` |
| `อัปเดตระบบสมอง` / `update kit` | `brain-update` | ดึงอัปเดตล่าสุดจาก `second-brain-kit` โดยไม่ทับโน้ตส่วนตัวและค่าที่ Custom ไว้ |

---

## การเชื่อมต่อข้าม 3 เครื่อง + Obsidian มือถือ (`Fit`)

1. สร้าง **Private Repo** บน GitHub (เช่น `my-second-brain`) และสร้าง **Fine-grained Personal Access Token (PAT)** จำกัดสิทธิ์เฉพาะ Repo นี้ (`Contents: Read and write`)
2. ผูก Remote และ Push ครั้งแรก:
   ```sh
   git -C "<VaultPath>" remote add origin https://github.com/<your-user>/my-second-brain.git
   git -C "<VaultPath>" push -u origin main
   ```
3. **คอมเครื่องที่ 2 และ 3 (Windows / Mac / Linux):** Clone Private Repo ของสมองลงเครื่องไว้โฟลเดอร์ใดก็ได้ แล้ว Clone `second-brain-kit` มารัน `install` โดยชี้ไปที่โฟลเดอร์สมองเดิม — ตัวติดตั้งจะสืบทอดการตั้งค่าจาก `.second-brain.json` ให้ทันที!
4. **Obsidian บนมือถือ (iOS / Android):** ลง Community Plugin ชื่อ **Fit (`joshuakto/fit`)** ใส่ Fine-grained PAT เพื่อเปิดอ่านหน้า **`00-Dashboard.md`** และจดไอเดียลง **`00-Inbox.md`** (ดูคู่มือละเอียดได้ในไฟล์ `wiki/playbooks/obsidian-mobile-setup.md` ในสมองของคุณ)

---

## สำหรับเจ้าของโปรเจกต์ / ผู้พัฒนาต่อยอด (`--maintainer`)

- เปิดโหมดผู้พัฒนาด้วย `-Maintainer` / `--maintainer` เพื่อปลดล็อก Skill **`brain-evolve`**:
  - สั่ง `"evolve kit"` / `"อัปเกรด kit"` เพื่อปรับปรุง Skills หรือ Templates (ทั้งไทยและอังกฤษ) และซิงค์ทดสอบในเครื่องทันทีด้วย `-LocalOnly`
  - สั่ง `"publish kit"` / `"ปล่อยอัปเดต"` เมื่อพร้อมปล่อยเวอร์ชันใหม่: ระบบจะดึงชื่อ GitHub จริงจาก `git remote origin` มาแทน `<your-username>` อัตโนมัติ, สแกนกันข้อมูลส่วนตัว/รหัสลับหลุด, อัปเดต `VERSION` และ Push ขึ้น Public GitHub

---

## License

MIT License — ดูรายละเอียดใน [LICENSE](./LICENSE)
