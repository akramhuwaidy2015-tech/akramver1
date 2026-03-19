# Migrations Patch Kit v1

**الغرض:** فحص مسار مهاجرات SQL لديك واستخراج أي أوامر تمسّ **امتدادات Postgres/Supabase** أو كائناتها (مثل `graphql_public.graphql`) بطريقة قد تفشل بسبب الملكية/الصلاحيات، ثم اقتراح **Patch آمن** أو تطبيقه اختياريًا.

> تم الإنشاء: 2026-02-21T20:48:00.028454Z

## ما الذي يفعله الكِتّ:
1) `scan_migrations.py`:
   - يمسح كل ملفات `*.sql` تحت مسار تحدّده.
   - يكتشف الأنماط الخطرة (DROP/ALTER على امتداد أو وظائفه/مخططاته، GRANT/REVOKE على كائنات لا تملكها...).
   - ينتج **تقرير Markdown** + **JSON** بما تم العثور عليه.

2) `patch_migrations.py` (اختياري):
   - يطبّق **تصحيحًا غير مدمّر** (non-destructive) عبر:
     - **تعليق** الأسطر الخطرة (prepend `-- PATCH: commented (reason)`)
     - **استبدالها** بقِطع (snippets) آمنة عند الإمكان (مثلاً منح USAGE على المخطط بدل محاولة DROP FUNCTION).
   - يدعم `--dry-run` لمعاينة التغييرات.

3) `sql/patch_snippets.sql`:
   - قِطع بديلة آمنة لاستخدامها في مهاجراتك بدل إسقاط دوال الامتدادات.

---

## أمثلة لأنماط تعتبر خطرة
- إسقاط/تعديل دالة GraphQL المُدارة:  
  `DROP FUNCTION IF EXISTS graphql_public.graphql;`  
  `ALTER FUNCTION graphql_public.graphql ...;`
- التعامل مع امتدادات:  
  `DROP EXTENSION pg_graphql;`، `ALTER EXTENSION pg_graphql ...;`
- وظائف/مخططات امتدادات أخرى:  
  `pg_net.*`, `pg_stat_statements.*`, `pgcrypto.*`, `graphql.*`, `graphql_public.*`
- منح EXECUTE/ALTER على كائن لا تملكه (غالبًا يفشل على Supabase المُدار).

> المبدأ: **لا تعدّل ولا تُسقِط** أي كائن تملكه الامتدادات أو المستخدم `postgres`. بدلاً من ذلك، اضبط الوصول عبر RLS/Policies على جداولك أنت.

---

## الاستخدام السريع

### 1) تثبيت المتطلبات
Python 3.9+ فقط. لا حزم خارجية مطلوبة.

### 2) تشغيل الماسح
```bash
python3 scripts/scan_migrations.py --root ./supabase/migrations --out ./report
```
سيتولّد:
- `report/findings.json`
- `report/findings.md`

### 3) تطبيق التصحيح (اختياري)
**ترشيح الملفات تلقائيًا ثم التصحيح مع نسخة احتياطية**:
```bash
python3 scripts/patch_migrations.py --root ./supabase/migrations --backup ./.backup_migrations --dry-run
```
- أعد تشغيله بدون `--dry-run` لتطبيق التغييرات.

> التصحيح يعلّق الأسطر الخطرة ويضيف بدائل آمنة واردة من `sql/patch_snippets.sql` وفق الحالة.

### 4) مراجعة التغييرات
افتح `report/findings.md` ولاحظ الملفات/الأسطر المعدّلة.

---

## تنبيهات مهمّة
- على Supabase المُدار:  
  لا تملك عادةً صلاحية `DROP/ALTER` على دوال الامتدادات (مثل `graphql_public.graphql`).
- استخدم RLS وسياسات على جداولك للتحكّم في GraphQL بدلاً من تعديل الدالة نفسها.
- عند الحاجة لمنح صلاحيات: امنح **USAGE على المخطط** إن كان مسموحًا، وتجنّب EXECUTE على الدالة إن لم تكن مالكًا.

---

## ماذا بعد؟
- بعد التصحيح، نفّذ المهاجرات من جديد.  
- إن ظهرت رسائل 42501 (Permission denied / must be owner)، راجع التقرير؛ غالبًا بقي سطر يحتاج تعليق.

