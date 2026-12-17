TDK PULSE EQ iOS — V3 build handoff

สิ่งที่มีใน Source:
- SwiftUI interface
- AVAudioEngine + AVAudioUnitEQ 20 bands
- DSP bypass, Bass Boost, Reverb, VU meter
- 45 preset ตัวอย่าง (ค่าที่สร้างขึ้นใหม่ ไม่ใช่ preset ต้นฉบับของ TDK)
- เลือกไฟล์เสียงจาก Files
- Codemagic workflow สำหรับ build unsigned IPA

ข้อจำกัด:
แอปนี้ประมวลผลเฉพาะเสียงที่เล่นในแอป ไม่สามารถปรับเสียง YouTube / Spotify ที่เล่นในแอปอื่นได้ทั่วทั้ง iOS
ไฟล์ IPA ที่ unsigned ยังติดตั้งบน iPhone โดยตรงไม่ได้ ต้องเซ็นด้วยโปรไฟล์ที่ถูกต้องก่อน

ทำต่อบน iPhone ด้วย GitHub + Codemagic:
1. ดาวน์โหลด ZIP นี้และแตกไฟล์ในแอป Files
2. เปิด Safari เข้า GitHub แล้วสร้าง repository ใหม่ เช่น `tdk-pulse-eq-ios`
3. เข้า repository > Add file > Upload files
4. อัปโหลด "เนื้อหาด้านใน" ของโฟลเดอร์ TDK_PULSE_EQ_iOS_v2 (อย่าอัปโหลด ZIP เป็นไฟล์เดียว)
   ต้องเห็นไฟล์ `project.yml`, `codemagic.yaml`, `Info.plist`, `README_TH.txt`
   และโฟลเดอร์ `TDKPULSEEQ` ที่มีไฟล์ Swift 3 ไฟล์
5. Commit การเปลี่ยนแปลง
6. เข้า Codemagic แล้วเชื่อม GitHub repository นี้
7. เลือก workflow `ios-unsigned` แล้วกด Start new build
8. เมื่อ build สำเร็จ ดาวน์โหลด artifact `TDK-PULSE-EQ-unsigned.ipa`
9. ต้องเซ็น IPA ด้วย Apple Development provisioning profile หรือ signing service ที่รองรับก่อนติดตั้ง

หาก Codemagic แจ้ง error:
- ตรวจสอบว่า `codemagic.yaml` อยู่ที่ root ของ repository
- ตรวจสอบว่า `project.yml` อยู่ที่ root และโฟลเดอร์ `TDKPULSEEQ` อยู่ระดับเดียวกัน
- ส่งข้อความ error เต็ม ๆ หรือภาพหน้าจอมา แล้วแก้จาก error จริงทีละจุด

สิ่งที่ยังต้องทำหลัง build:
- ทดสอบการเล่นไฟล์ MP3 / WAV / AAC บน iPhone
- ทดสอบหูฟัง Bluetooth และการสลับอุปกรณ์เสียง
- เพิ่ม pause/resume ที่รักษาตำแหน่ง, seek bar และ playlist
- ตรวจสอบการจัดการ interruption เช่น สายโทรเข้า
- ทดสอบ EQ และ clipping ด้วยไฟล์เสียงจริง

คำเตือน:
นี่เป็น source prototype ที่เตรียมขั้นตอน build ไว้ ไม่ได้หมายความว่า build ผ่านหรือทดสอบบน iPhone แล้ว
