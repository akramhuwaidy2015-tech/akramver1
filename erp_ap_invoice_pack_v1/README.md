
# ERP AP Invoice Pack v1 (Supabase/Postgres)

هذه الحزمة تُنشئ **وحدة فواتير الموردين (AP Invoices)** مع مطابقة 3‑Way (PO→GRN→Invoice)، سير اعتماد مبسّط، ومعاينة ترحيل محاسبي (Posting Preview) داخل Supabase.

## المحتويات
- مخطط `ap` وجداول: `invoices`, `invoice_lines`, `invoice_taxes` (اختياري), `invoice_matches`, `invoice_approvals`, `invoice_posting_preview`.
- دوال/Triggers: تحديث المجاميع تلقائيًا + تمييز حالة المطابقة (matched/pending/failed) بناءً على حدود التحمّل.
- RLS & Policies مبدئية قابلة للتخصيص.
- T‑Codes لإدارة فواتير الموردين: إنشاء/قائمة/مطابقة/اعتماد/معاينة ترحيل.
- قوالب CSV للتجارب.

## ترتيب التنفيذ (من DBeaver عبر Session Pooler)
1) `sql/01_schema.sql`
2) `sql/02_tables.sql`
3) `sql/03_functions_triggers.sql`
4) `sql/04_rls_policies.sql`
5) (اختياري) `tcodes/05_tcodes_ap.sql`

> **اعتماديات:** يلزم وجود Master Data (suppliers/items/branches/uoms) + Purchasing (PO/GRN) المنشأة سابقًا.
