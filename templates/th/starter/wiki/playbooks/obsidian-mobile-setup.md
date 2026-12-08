# คู่มือเชื่อมต่อ Obsidian มือถือ (iOS / Android) ด้วยปลั๊กอิน Fit

ปลั๊กอิน **Fit (`joshuakto/fit`)** ซิงค์ผ่าน **GitHub REST API (HTTPS Port 443)** โดยตรง จึงไม่ค้างเหมือน `Obsidian Git` บนมือถือ และผ่าน Firewall ที่ทำงานได้

## การตั้งค่าบนมือถือ (iOS / Android)
1. ติดตั้งแอป **Obsidian** บนมือถือ แล้วสร้าง **Vault เปล่าใหม่** (เช่นชื่อ `SecondBrain`)
2. เข้า **Settings → Community plugins → Turn on community plugins**
3. กด **Browse** ค้นหา **`Fit`** (โดย `joshuakto`) → กด **Install** และ **Enable**
4. เปิดตั้งค่าปลั๊กอิน **Fit**:
   - **GitHub Personal Access Token:** วาง Fine-grained PAT ที่จำกัดสิทธิ์เฉพาะ Repo Vault ส่วนตัวของคุณ
   - **Repository / Owner / Branch:** เลือก Repo `my-second-brain` และ Branch `main`
   - ตั้งค่า **Auto sync** หรือใช้ปุ่ม Sync บนแถบเครื่องมือ (แนะนำให้กด Sync รอ 2–3 วินาทีเมื่อเปิดแอป และกด Sync อีกครั้งหลังจดโน้ตเสร็จ)
5. **การใช้งานที่แนะนำ:**
   - เปิดอ่านภาพรวมงานทั้งหมดที่ **`00-Dashboard.md`** และ **`active/current-focus.md`**
   - จดไอเดียด่วนใส่ **`00-Inbox.md`** (แยกไฟล์ออกจากไฟล์สรุปของคอม เพื่อไม่ให้ Conflict) แล้วค่อยพิมพ์ `"ย่อยโน้ต"` / `"ingest"` เมื่อกลับมาหน้าคอม

## (ทางเลือก) กรณีเปิดโหมด `active-writer` บนคอมพิวเตอร์
หากคุณตั้งค่าให้ชอบพิมพ์จดโน้ตเองใน Obsidian Desktop ด้วย แนะนำให้ลงปลั๊กอิน **Obsidian Git** บน Obsidian Desktop ตั้ง *Pull on startup* และ *Auto commit-and-sync after stopping file edits (5 mins)* ควบคู่กับ `.gitignore` ที่ตั้งไว้ให้เรียบร้อยแล้ว
