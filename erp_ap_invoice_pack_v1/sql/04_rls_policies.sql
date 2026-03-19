
-- 04_rls_policies.sql
-- تفعيل RLS
alter table ap.invoices enable row level security;
alter table ap.invoice_lines enable row level security;
alter table ap.invoice_taxes enable row level security;
alter table ap.invoice_matches enable row level security;
alter table ap.invoice_approvals enable row level security;
alter table ap.invoice_posting_preview enable row level security;

-- سياسات قراءة عامة للمستخدمين المصادقين (عدّل حسب بيئتك)
create policy if not exists ap_inv_select on ap.invoices for select to authenticated using (true);
create policy if not exists ap_lines_select on ap.invoice_lines for select to authenticated using (exists (select 1 from ap.invoices i where i.id=invoice_id));
create policy if not exists ap_taxes_select on ap.invoice_taxes for select to authenticated using (exists (select 1 from ap.invoices i where i.id=invoice_id));
create policy if not exists ap_match_select on ap.invoice_matches for select to authenticated using (exists (select 1 from ap.invoices i where i.id=invoice_id));
create policy if not exists ap_appr_select on ap.invoice_approvals for select to authenticated using (exists (select 1 from ap.invoices i where i.id=invoice_id));
create policy if not exists ap_prev_select on ap.invoice_posting_preview for select to authenticated using (exists (select 1 from ap.invoices i where i.id=invoice_id));

-- إدراج/تعديل: أدوار تشغيلية (عدّل أسماء الأدوار بما يلائمكم)
create policy if not exists ap_inv_insert on ap.invoices for insert to role ap_clerk with check (true);
create policy if not exists ap_inv_update on ap.invoices for update to role ap_clerk using (approval_status in ('DRAFT','UNDER_REVIEW')) with check (true);
create policy if not exists ap_lines_insert on ap.invoice_lines for insert to role ap_clerk with check (true);
create policy if not exists ap_lines_update on ap.invoice_lines for update to role ap_clerk using (true) with check (true);
create policy if not exists ap_taxes_insert on ap.invoice_taxes for insert to role ap_clerk with check (true);
create policy if not exists ap_taxes_update on ap.invoice_taxes for update to role ap_clerk using (true) with check (true);

-- اعتماد/ترحيل: أدوار إشرافية
create policy if not exists ap_inv_approve on ap.invoices for update to role ap_manager using (approval_status in ('UNDER_REVIEW','APPROVED')) with check (true);
-- المعاينة لا تتطلب سياسة خاصة للكتابة لأنها تُنشأ من دالة؛ إن أردت INSERT يدوي، أضف سياسة
