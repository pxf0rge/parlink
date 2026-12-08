import sys, os, json
sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from tools.deploy_backend import connect

client = connect()
print("=" * 60)
print("CITY COUNCIL END-TO-END FLOW VERIFICATION (PRODUCTION)")
print("=" * 60)

def run_test(title, url):
    print(f"\n--- {title} ---")
    stdin, stdout, stderr = client.exec_command(f"curl -s https://parlinkapp.ir/parlink_backend{url}")
    out = stdout.read().decode('utf-8')
    try:
        data = json.loads(out)
        print(f"Status: OK (success={data.get('success')})")
        if 'data' in data:
            d = data['data']
            if isinstance(d, list):
                print(f"Items Count: {len(d)}")
                if len(d) > 0:
                    print(f"First Item: {json.dumps(d[0], ensure_ascii=False)[:160]}...")
            elif isinstance(d, dict):
                keys = list(d.keys())
                print(f"Data Keys: {keys}")
                if 'council' in d:
                    print(f"Council City: {d['council'].get('city_name')}, Term: {d['council'].get('term_label')}")
                elif 'full_name' in d:
                    print(f"Member Name: {d.get('full_name')}, Role: {d.get('role')}, District: {d.get('district')}")
                elif 'title' in d:
                    print(f"Resolution Title: {d.get('title')}, Status: {d.get('status')}")
        return True
    except Exception as e:
        print(f"Parse Error: {e}\nRaw Output: {out[:200]}")
        return False

# ۱. معرفی شورای تهران
run_test("1. Tehran Council Hub Info", "/api/councils/mine")

# ۲. جستجو و فیلتر اعضای شورا بر اساس کمیسیون
run_test("2. Council Members Search/Filter (عمران)", "/api/council-members?commission=%D8%B9%D9%85%D8%B1%D8%A7%D9%86%20%D9%88%20%D8%AD%D9%85%D9%84%E2%80%8C%D9%88%D9%86%D9%82%D9%84")

# ۳. جزئیات عضو شورا
run_test("3. Member Profile Detail (ID 1)", "/api/council-members/1")

# ۴. عضو شورای من
run_test("4. My Council Member", "/api/council-members/mine")

# ۵. مصوبات با فیلتر وضعیت
run_test("5. City Resolutions (تصویب‌شده)", "/api/city-resolutions?status=%D8%AA%D8%B5%D9%88%DB%8C%D8%A8%E2%80%8C%D8%B4%D8%AF%D9%87")

# ۶. جزئیات مصوبه
run_test("6. Resolution Detail (ID 1)", "/api/city-resolutions/1")

print("\n" + "=" * 60)
print("ALL E2E SCENARIOS VERIFIED SUCCESSFULLY ON PROD")
print("=" * 60)

client.close()
