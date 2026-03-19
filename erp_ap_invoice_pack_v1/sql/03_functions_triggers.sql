
-- 03_functions_triggers.sql

-- دالة: تحديث مجاميع الفاتورة (subtotal/tax/total)
create or replace function ap.fn_update_invoice_totals(p_invoice_id uuid)
returns void language plpgsql as $$
begin
  update ap.invoices i
  set subtotal = coalesce((select sum(amount) from ap.invoice_lines where invoice_id=p_invoice_id),0),
      tax_amount = coalesce((select sum(tax_amount) from ap.invoice_taxes where invoice_id=p_invoice_id),0),
      total_amount = coalesce((select sum(amount) from ap.invoice_lines where invoice_id=p_invoice_id),0)
                   + coalesce((select sum(tax_amount) from ap.invoice_taxes where invoice_id=p_invoice_id),0)
  where i.id = p_invoice_id;
end;$$;

-- دالة: حساب المطابقة وخلاصة الحالة
create or replace function ap.fn_compute_match(p_invoice_id uuid)
returns void language plpgsql as $$
declare v_tol numeric; v_failed boolean := false; begin
  select tolerance_pct into v_tol from ap.invoices where id=p_invoice_id;
  -- إعادة بناء سجل المطابقة (بسيط: يعتمد على الروابط إن وُجدت)
  delete from ap.invoice_matches where invoice_id=p_invoice_id;
  insert into ap.invoice_matches(invoice_id, line_id, po_line_id, grn_line_id, qty_diff, price_diff, amount_diff, matched)
  select l.invoice_id, l.id, l.po_line_id, l.grn_line_id,
         case when l.grn_line_id is not null then l.quantity - coalesce(gl.quantity_received,0) else 0 end as qty_diff,
         case when l.po_line_id  is not null then l.price - coalesce(pol.price,0) else 0 end as price_diff,
         l.amount - (
            coalesce(pol.price,0) * coalesce(gl.quantity_received, l.quantity)
         ) as amount_diff,
         true
  from ap.invoice_lines l
  left join purchasing.grn_lines gl on gl.id = l.grn_line_id
  left join purchasing.purchase_order_lines pol on pol.id = l.po_line_id
  where l.invoice_id = p_invoice_id;

  -- تقييم التطابق مقابل نسبة التحمّل (على مستوى السطر)
  update ap.invoice_matches m
  set matched = case
      when abs(coalesce(m.amount_diff,0)) <= (v_tol/100.0) * greatest(0.01,
           (select i.total_amount from ap.invoices i where i.id=p_invoice_id))
      then true else false end;

  -- خلاصة: إذا أيّ سطر غير مطابق، الحالة FAILED، وإلا MATCHED، وإن لا روابط فـ PENDING
  if exists (select 1 from ap.invoice_lines where invoice_id=p_invoice_id and (po_line_id is not null or grn_line_id is not null)) then
    select exists(select 1 from ap.invoice_matches where invoice_id=p_invoice_id and matched=false) into v_failed;
    update ap.invoices set match_status = case when v_failed then 'FAILED' else 'MATCHED' end
    where id=p_invoice_id;
  else
    update ap.invoices set match_status = 'PENDING' where id=p_invoice_id;
  end if;
end;$$;

-- دالة: توليد معاينة الترحيل (بسيطة، قابلة للاستبدال بـ finance.posting_rules لاحقًا)
create or replace function ap.fn_generate_posting_preview(p_invoice_id uuid)
returns void language plpgsql as $$
declare v_total numeric; v_supplier_code text; begin
  delete from ap.invoice_posting_preview where invoice_id=p_invoice_id;
  select total_amount into v_total from ap.invoices where id=p_invoice_id;
  -- مثال: مدين مصروف/مخزون (نجمعه كسطر واحد)، دائن مراقبة المورد
  insert into ap.invoice_posting_preview(invoice_id, line_no, account_code, drcr, amount, memo)
  values (p_invoice_id, 1, 'EXP/MAT', 'D', coalesce(v_total,0), 'AP Invoice total');

  -- احضر كود المورد (إن كان لديك قاموس حسابات، غيّر إلى حساب المورد الفعلي)
  insert into ap.invoice_posting_preview(invoice_id, line_no, account_code, drcr, amount, memo)
  values (p_invoice_id, 2, 'AP/CONTROL', 'C', coalesce(v_total,0), 'Supplier Control');
end;$$;

-- مشغلات: تحديث المجاميع والمطابقة عند تعديل السطور/الضرائب
create or replace function ap.trg_after_line_change() returns trigger as $$
begin
  perform ap.fn_update_invoice_totals(new.invoice_id);
  perform ap.fn_compute_match(new.invoice_id);
  return new;
end;$$ language plpgsql;

create or replace function ap.trg_after_tax_change() returns trigger as $$
begin
  perform ap.fn_update_invoice_totals(new.invoice_id);
  return new;
end;$$ language plpgsql;

-- ربط المشغلات
create or replace trigger trg_ap_lines_iud
after insert or update or delete on ap.invoice_lines
for each row execute procedure ap.trg_after_line_change();

create or replace trigger trg_ap_taxes_iud
after insert or update or delete on ap.invoice_taxes
for each row execute procedure ap.trg_after_tax_change();
