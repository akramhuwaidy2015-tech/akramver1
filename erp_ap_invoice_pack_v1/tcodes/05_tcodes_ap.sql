
-- 05_tcodes_ap.sql
create schema if not exists admin;

create table if not exists admin.tcodes (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  module text not null,
  name text not null,
  description text,
  route text not null,
  default_params jsonb default '{}'::jsonb,
  is_active boolean default true
);

create table if not exists admin.tcode_permissions (
  id uuid primary key default gen_random_uuid(),
  tcode_id uuid references admin.tcodes(id) on delete cascade,
  role text not null,
  action text not null,
  unique (tcode_id, role, action)
);

insert into admin.tcodes(code,module,name,description,route) values
 ('AP-INV-CREATE','AP','إنشاء فاتورة مورد','إنشاء AP Invoice','/ap/invoice/create'),
 ('AP-INV-LIST','AP','قائمة فواتير الموردين','عرض/بحث فواتير AP','/ap/invoice'),
 ('AP-INV-MATCH','AP','مطابقة الفاتورة','مطابقة 3‑Way (PO/GRN/Invoice)','/ap/invoice/match'),
 ('AP-INV-APPROVE','AP','اعتماد فاتورة','اعتماد/رفض فاتورة AP','/ap/invoice/approve'),
 ('AP-INV-POST','AP','معاينة ترحيل','Posting Preview لقيد الفاتورة','/ap/invoice/post')
 on conflict (code) do nothing;

-- صلاحيات مبدئية
with t as (select id from admin.tcodes where code in ('AP-INV-CREATE','AP-INV-MATCH','AP-INV-LIST'))
insert into admin.tcode_permissions(tcode_id, role, action)
select id, 'AP_CLERK', 'OPEN' from t on conflict do nothing;

with t as (select id from admin.tcodes where code in ('AP-INV-CREATE','AP-INV-MATCH'))
insert into admin.tcode_permissions(tcode_id, role, action)
select id, 'AP_CLERK', 'CREATE' from t on conflict do nothing;

with t as (select id from admin.tcodes where code in ('AP-INV-APPROVE','AP-INV-POST'))
insert into admin.tcode_permissions(tcode_id, role, action)
select id, 'AP_MANAGER', 'MANAGE' from t on conflict do nothing;
