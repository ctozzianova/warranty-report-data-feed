"""Run validation queries against Databricks SQL API."""
import subprocess
import json
import sys

WAREHOUSE_ID = "9f4eaa10188059af"
PROFILE = "cesartozzi"

def run_query(label, sql):
    payload = json.dumps({
        "warehouse_id": WAREHOUSE_ID,
        "statement": sql,
        "wait_timeout": "30s"
    })
    # Write to temp file to avoid shell escaping issues
    import tempfile, os
    tmp = os.path.join(tempfile.gettempdir(), "db_query.json")
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(payload)

    result = subprocess.run(
        ["databricks", "api", "post", "/api/2.0/sql/statements",
         "-p", PROFILE, "--json", f"@{tmp}"],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        print(f"  {label}: ERROR - {result.stderr.strip()}")
        return None

    resp = json.loads(result.stdout)
    state = resp.get("status", {}).get("state", "UNKNOWN")
    if state == "SUCCEEDED":
        data = resp.get("result", {}).get("data_array", [])
        cols = [c["name"] for c in resp.get("manifest", {}).get("schema", {}).get("columns", [])]
        print(f"  {label}: {dict(zip(cols, data[0])) if data else 'no rows'}")
        return data
    else:
        msg = resp.get("status", {}).get("error", {}).get("message", state)
        print(f"  {label}: {state} - {msg}")
        return None

if __name__ == "__main__":
    schema = sys.argv[1] if len(sys.argv) > 1 else "finance.stag"
    print(f"\n=== Validation against {schema} ===\n")

    # VT-001: No UTM-RLS rows in warranty terms table
    run_query("VT-001 (UTM-RLS in terms table)",
        f"SELECT COUNT(*) AS utm_rls_rows FROM {schema}.product_warranty_terms WHERE demand_group = 'UTM-RLS'")

    # VT-002: All UTM-RLS devices get warranty via CASE fallback (should have warranty_period NOT NULL)
    run_query("VT-002 (UTM-RLS devices with NULL warranty)",
        f"SELECT COUNT(*) AS null_warranty FROM {schema}.warranty_report_data_feed WHERE `Demand Group` = 'UTM-RLS' AND `Warranty Period Months` IS NULL")

    # VT-003: UTM-RLS devices get 60 months from fallback
    run_query("VT-003 (UTM-RLS warranty period)",
        f"SELECT DISTINCT `Warranty Period Months` FROM {schema}.warranty_report_data_feed WHERE `Demand Group` = 'UTM-RLS'")

    # VT-004: Row count comparison (stag vs reference)
    run_query("VT-004 (Total row count)",
        f"SELECT COUNT(*) AS total_rows FROM {schema}.warranty_report_data_feed")

    # VT-005: Company 3 rows present
    run_query("VT-005 (Company 3 rows)",
        f"SELECT COUNT(*) AS company_3_rows FROM {schema}.warranty_report_data_feed WHERE `Company ID` = '3'")

    # VT-006: No duplicate rows from join fan-out
    run_query("VT-006 (Duplicate check)",
        f"""SELECT COUNT(*) - COUNT(DISTINCT concat_ws('|', coalesce(`Serial Number`,''), coalesce(`Demand Group`,''), coalesce(`Platform`,''))) AS duplicate_gap
            FROM {schema}.warranty_report_data_feed""")

    print("\n=== Validation complete ===")
