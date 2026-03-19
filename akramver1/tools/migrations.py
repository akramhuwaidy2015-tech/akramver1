# akramver1/tools/migrations.py
# akramver1/tools/migrations.py (إضافة جديدة)
import json
import subprocess
import sys
from pathlib import Path
 
ROOT = Path(__file__).resolve().parents[2]  # جذر المشروع
KIT  = ROOT / "tools" / "migrations_patch_kit_v1"
SCRIPTS = KIT / "scripts"
  
def guard():
    """
    يشغّل الماسح ثم يفشل بخروج 1 إذا وُجد أي DANGER في findings.json / findings.md.
    """
    # أعِد استخدام scan أولاً لإنتاج التقرير
    scan()
 
    report_dir = KIT / "report"
    findings_json = report_dir / "findings.json"
    findings_md   = report_dir / "findings.md"
 
    # افحص findings.json إن وُجد
    dangers = 0
    if findings_json.exists():
        data = json.loads(findings_json.read_text(encoding="utf-8"))
        dangers = sum(1 for item in data if item.get("severity") == "DANGER")
 
    # تحقّق احتياطي من ملف MD أيضاً
    if dangers == 0 and findings_md.exists():
        text = findings_md.read_text(encoding="utf-8")
        if "[DANGER]" in text or "DANGER" in text:
            dangers = 1
 
    if dangers > 0:
        print("⛔ Found dangerous patterns in migrations. Review report/findings.md before proceeding.")
        raise SystemExit(1)
    else:
        print("✅ Migrations are clean. No dangerous patterns found.")

def scan():
    """تشغيل ماسح المهاجرات وإنتاج التقرير."""
    migrations_root = ROOT / "supabase" / "migrations"  # عدّل المسار إن اختلف
    out_dir = KIT / "report"
    out_dir.mkdir(parents=True, exist_ok=True)
    cmd = [sys.executable, str(SCRIPTS / "scan_migrations.py"),
           "--root", str(migrations_root),
           "--out",  str(out_dir)]
    print("▶ Running scan:", " ".join(cmd))
    subprocess.run(cmd, check=True)
    print("📄 Report:", out_dir / "findings.md")
 
def patch():
    """تطبيق التصحيح غير المدمّر على المهاجرات (مع نسخة احتياطية)."""
    migrations_root = ROOT / "supabase" / "migrations"  # عدّل المسار إن اختلف
    backup_dir = ROOT / ".backup_migrations"
    backup_dir.mkdir(parents=True, exist_ok=True)
    # Dry-run أولاً
    cmd_dry = [sys.executable, str(SCRIPTS / "patch_migrations.py"),
               "--root", str(migrations_root),
               "--backup", str(backup_dir),
               "--dry-run"]
    print("▶ Dry-run:", " ".join(cmd_dry))
    subprocess.run(cmd_dry, check=True)
    # تنفيذ فعلي
    cmd_apply = [sys.executable, str(SCRIPTS / "patch_migrations.py"),
                 "--root", str(migrations_root),
                 "--backup", str(backup_dir)]
    print("▶ Apply:", " ".join(cmd_apply))
    subprocess.run(cmd_apply, check=True)
    print("✅ Patch applied. Backup at:", backup_dir)
 