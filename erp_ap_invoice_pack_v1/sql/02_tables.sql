
-- 02_tables.sql
set client_min_messages to warning;

-- رأس الفاتورة
create table if not exists ap.invoices (
  id uuid primary key default gen_random_uuid(),
  inv_number text unique not null,
  supplier_id uuid not null references masterdata.suppliers(id),
  branch_id uuid references ref.branches(id),
  currency text not null,
  inv_date date not null default current_date,
  due_date date null,
  match_status text default 'PENDING' check (match_status in ('PENDING','MATCHED','FAILED')),
  approval_status text default 'DRAFT' check (approval_status in ('DRAFT','UNDER_REVIEW','APPROVED','REJECTED','POSTED','CANCELLED')),
  subtotal numeric(18,4) default 0,
  tax_amount numeric(18,4) default 0,
  total_amount numeric(18,4) default 0,
  tolerance_pct numeric(9,4) default 2.0, -- حد تحمّل افتراضي 2%
  notes text null,
  created_by uuid,
  created_at timestamptz default now()
);

-- سطور الفاتورة
create table if not exists ap.invoice_lines (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references ap.invoices(id) on delete cascade,
  item_id uuid references masterdata.items(id),
  po_line_id uuid references purchasing.purchase_order_lines(id),
  grn_line_id uuid references purchasing.grn_lines(id),
  description text null,
  quantity numeric(18,3) not null check (quantity > 0),
  price numeric(18,4) not null check (price >= 0),
  amount numeric(18,4) not null,
  uom_id uuid references ref.uoms(id),
  created_at timestamptz default now()
);

-- ضرائب الفاتورة (اختياري)
create table if not exists ap.invoice_taxes (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references ap.invoices(id) on delete cascade,
  tax_code text not null,
  tax_rate numeric(9,4) not null,
  tax_base numeric(18,4) not null,
  tax_amount numeric(18,4) not null,
  created_at timestamptz default now()
);

-- سجل المطابقة
create table if not exists ap.invoice_matches (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references ap.invoices(id) on delete cascade,
  line_id uuid references ap.invoice_lines(id) on delete cascade,
  po_line_id uuid references purchasing.purchase_order_lines(id),
  grn_line_id uuid references purchasing.grn_lines(id),
  qty_diff numeric(18,4) default 0,   -- فرق الكمية (فاتورة - GRN)
  price_diff numeric(18,4) default 0, -- فرق السعر (فاتورة - PO)
  amount_diff numeric(18,4) default 0,
  matched boolean default false,
  created_at timestamptz default now()
);

-- سير الاعتماد
create table if not exists ap.invoice_approvals (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references ap.invoices(id) on delete cascade,
  level int not null,
  approver_user uuid not null,
  decision text null check (decision in ('APPROVE','REJECT')),
  decided_at timestamptz null,
  comment text null,
  created_at timestamptz default now(),
  unique (invoice_id, level)
);

-- معاينة الترحيل المحاسبي (Preview)
create table if not exists ap.invoice_posting_preview (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references ap.invoices(id) on delete cascade,
  line_no int not null,
  account_code text not null,
  drcr text not null check (drcr in ('D','C')),
  amount numeric(18,4) not null,
  memo text null,
  created_at timestamptz default now(),
  unique (invoice_id, line_no)
);

-- فهارس مساعدة
create index if not exists idx_ap_inv_supplier on ap.invoices(supplier_id);
create index if not exists idx_ap_inv_branch on ap.invoices(branch_id);
create index if not exists idx_ap_lines_inv on ap.invoice_lines(invoice_id);
create index if not exists idx_ap_match_inv on ap.invoice_matches(invoice_id);
