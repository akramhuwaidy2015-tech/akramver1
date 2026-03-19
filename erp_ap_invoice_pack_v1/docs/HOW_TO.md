
## HOW TO (DBeaver + Session Pooler)
1) نفّذ بالترتيب:
   - `sql/01_schema.sql`
   - `sql/02_tables.sql`
   - `sql/03_functions_triggers.sql`
   - `sql/04_rls_policies.sql`
   - (اختياري) `tcodes/05_tcodes_ap.sql`

2) اختبار سريع (يتطلب وجود PO/GRN):
```sql
-- أنشئ فاتورة تجريبية برقم AP-0001
insert into ap.invoices(inv_number, supplier_id, branch_id, currency)
select 'AP-0001', s.id, b.id, 'USD'
from masterdata.suppliers s, ref.branches b
limit 1;

-- أضف سطر، واربطه بخط PO و/أو GRN عند الرغبة
with inv as (select id from ap.invoices where inv_number='AP-0001'),
     it as (select id, default_price from masterdata.items limit 1),
     pol as (select id, price from purchasing.purchase_order_lines limit 1),
     gl as (select id, quantity_received from purchasing.grn_lines limit 1)
insert into ap.invoice_lines(invoice_id, item_id, po_line_id, grn_line_id, quantity, price, amount)
select inv.id, it.id, pol.id, gl.id, 10, coalesce(pol.price, it.default_price, 1), 10*coalesce(pol.price, it.default_price, 1)
from inv, it, pol, gl;

-- تحقق من المجاميع وحالة المطابقة
select inv_number, subtotal, tax_amount, total_amount, match_status, approval_status
from ap.invoices where inv_number='AP-0001';

-- توليد معاينة ترحيل
select ap.fn_generate_posting_preview((select id from ap.invoices where inv_number='AP-0001'));
select * from ap.invoice_posting_preview where invoice_id=(select id from ap.invoices where inv_number='AP-0001') order by line_no;
```

3) لاحقًا:
- فعّل **Approval UI/Flow** عبر `ap.invoice_approvals` (حسب أدواركم).
- اربط **Posting Preview** مع `finance.posting_rules` في الحزمة المالية القادمة للترحيل الحقيقي.
