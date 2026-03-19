-- sql/patch_snippets.sql
-- بدائل آمنة للاستخدام في مهاجراتك عند الحاجة

-- 1) بديل عن محاولة DROP FUNCTION graphql_public.graphql
-- لا تفعل DROP/ALTER. بدلاً من ذلك، امنح USAGE على المخطط إن كان مسموحًا، واعتمد على RLS لجداولك.
DO $$ BEGIN
  BEGIN
    GRANT USAGE ON SCHEMA graphql_public TO service_role;  -- قد يفشل إن لم تكن مالكًا
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Could not grant USAGE on graphql_public (non-owner). Skipping.';
  END;
END $$;

-- 2) منح صلاحيات على مخططاتك أنت (مثال: finance, config, ops, comms, admin)
GRANT USAGE ON SCHEMA finance, config, ops, comms, admin TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA finance, config, ops, comms TO service_role;

-- 3) لا تغيّر امتدادات عبر مهاجرات التطبيق؛ نفّذ ذلك بيد مسؤول DB فقط.
