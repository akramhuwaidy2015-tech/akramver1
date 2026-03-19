# akramver1/main.py
import os
from dotenv import load_dotenv
import psycopg  # psycopg v3
 
def run_db_test():
    """
    نقطة الدخول التي يستدعيها Poetry عبر:
    [tool.poetry.scripts] db-test = "akramver1.main:run_db_test"
    اختبار اتصال قرائي فقط بقاعدة Supabase (Session Pooler).
    """
    load_dotenv()
 
    user    = os.getenv("DB_USER")
    pwd     = os.getenv("DB_PASSWORD")
    host    = os.getenv("DB_HOST")
    port    = os.getenv("DB_PORT", "5432")
    db      = os.getenv("DB_NAME", "postgres")
    sslmode = os.getenv("DB_SSLMODE", "require")
 
    try:
        # ✅ تم تمرير الحقول صراحةً، بدون URL → لا مشاكل ترميز
        with psycopg.connect(
            user=user,
            password=pwd,
            host=host,
            port=port,
            dbname=db,
            sslmode=sslmode,
        ) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT NOW() AT TIME ZONE 'UTC'")
                row = cur.fetchone()
                print(f"✅ Connected. Server UTC time: {row[0]}")
    except Exception as e:
        print(f"❌ run_db_test failed: {e}")
 
if __name__ == "__main__":
    run_db_test()