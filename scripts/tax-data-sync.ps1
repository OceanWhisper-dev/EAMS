# ============================================================
# tax-data-sync.ps1
# 税票模块数据同步：从源 SQL Server 导入到目标 PostgreSQL
#   -Mode history : 历史税票数据（源: 原税票库 SQL Server tax）
#                   → erp_tax_bill_main / erp_tax_bill_detail / erp_tax_ref_erp / erp_tax_verification_*
#   -Mode base    : 税票基础数据（源: U8 ufdata_008）
#                   → tax_goods_tax_code（商品税收编码）/ tax_customer_info（客户开票信息）
# 幂等设计：每次执行先 TRUNCATE 目标表再全量重建，重复执行结果一致
#
# 用法:
#   powershell -ExecutionPolicy Bypass -File scripts/tax-data-sync.ps1 -Mode history
#   powershell -ExecutionPolicy Bypass -File scripts/tax-data-sync.ps1 -Mode base
#   # 自定义连接/日期范围:
#   powershell ... -Mode history -SourceConn "Server=...;..." -TargetConn "Host=...;..." -SinceDate "2026-01-01"
#   powershell ... -Mode base -SourceConn "Server=u8srv;Database=ufdata_008;..." -TargetConn "Host=...;..."
#
# ⚠️ 生产执行时 -TargetConn 必须指向生产库；脚本会 TRUNCATE 目标表，写错会清空错误环境
#
# 依赖:
#   - Python3 + psycopg2（导入目标库）
#   - 源库 SQL Server 需可访问（System.Data.SqlClient）
# ============================================================
param(
    [ValidateSet('history', 'base')]
    [string]$Mode = 'history',
    [string]$SourceConn = "",
    [string]$TargetConn = "",
    [string]$SinceDate = "2026-01-01",
    [string]$WorkDir = "$env:TEMP\tax-data-sync"
)

$ErrorActionPreference = "Stop"

# ---------- 各模式默认连接 ----------
if (-not $SourceConn) {
    if ($Mode -eq 'history') {
        $SourceConn = "Server=db;Database=tax;User ID=sa;Password=dfl_DB;TrustServerCertificate=True;Encrypt=false"
    } else {
        $SourceConn = "Server=u8srv;Database=ufdata_008;User ID=sa;Password=dfl_UF2022;TrustServerCertificate=True;Encrypt=false"
    }
}
if (-not $TargetConn) {
    if ($Mode -eq 'history') {
        $TargetConn = "Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=postgres"
    } else {
        $TargetConn = "Host=localhost;Port=5432;Database=eams2026;Username=eams_user;Password=eams2026"
    }
}

$modeLabel = if ($Mode -eq 'history') { "历史税票数据" } else { "税票基础数据（商品税收编码/客户开票信息）" }

Write-Host "============================================================"
Write-Host "  tax-data-sync — 模式: $Mode ($modeLabel)"
Write-Host "  源库: $SourceConn"
Write-Host "  目标: $TargetConn"
Write-Host "============================================================"
Write-Host "⚠ 脚本将 TRUNCATE 目标表后全量重建，请确认 -TargetConn 指向正确环境！"
Write-Host ""

# ---------- 1. 准备临时目录 ----------
if (Test-Path $WorkDir) { Remove-Item $WorkDir -Recurse -Force }
New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null
Write-Host "[1/4] 工作目录: $WorkDir"

# ---------- 2. 从源库导出 JSON ----------
function Export-TableJson {
    param([string]$Sql, [string]$File)
    $conn = New-Object System.Data.SqlClient.SqlConnection $SourceConn
    try {
        $conn.Open()
        $da = New-Object System.Data.SqlClient.SqlDataAdapter($Sql, $conn)
        $dt = New-Object System.Data.DataTable
        [void]$da.Fill($dt)
        $rows = @()
        foreach ($dr in $dt.Rows) {
            $o = @{}
            foreach ($col in $dt.Columns) {
                $v = $dr[$col.ColumnName]
                if ($v -is [System.DBNull]) { $o[$col.ColumnName] = $null }
                else { $o[$col.ColumnName] = $v }
            }
            $rows += $o
        }
        # UTF8 无 BOM，Python 侧 utf-8 读取
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($File, ($rows | ConvertTo-Json -Depth 3), $utf8NoBom)
        Write-Host "    导出 $File ($($rows.Count) 行)"
    } finally { $conn.Close() }
}

Write-Host "[2/4] 从源库导出数据..."

if ($Mode -eq 'history') {
    # ---------- history: 历史税票（原税票库 tax，Kprq 范围过滤） ----------
    $mainFile   = Join-Path $WorkDir "tax_main.json"
    $detailFile = Join-Path $WorkDir "tax_detail.json"
    $refErpFile = Join-Path $WorkDir "tax_referp.json"

    $sqlMain = @"
SELECT Id AS id, Djh AS djh, Fpzl AS fpzl, Lbdm AS lbdm, Fphm AS fphm, Sdphm AS sdphm,
       CONVERT(varchar,Kprq,120) AS kprq, Gfmc AS gfmc, Gfsh AS gfsh, Gfyhzh AS gfyhzh, Gfdzdh AS gfdzdh,
       Xfmc AS xfmc, Xfsh AS xfsh, Xfyhzh AS xfyhzh, Xfdzdh AS xfdzdh,
       Hjje AS hjje, Hjse AS hjse, Jshj AS jshj, Bz AS bz, Kpr AS kpr, Fhr AS fhr, Skr AS skr,
       Spbmbbh AS spbmbbh, Hsbz AS hsbz, zfbz AS zfbz, Fply AS fply, Zsfp AS zsfp, Fpfxdj AS fpfxdj, Fpzt AS fpzt
FROM taxBillMain WHERE Kprq >= '$SinceDate'
"@
    Export-TableJson -Sql $sqlMain -File $mainFile

    $sqlDetail = @"
SELECT d.autoid AS autoid, d.Id AS bill_id, d.Xh AS xh, d.Spmc AS spmc, d.Ggxh AS ggxh, d.Jldw AS jldw,
       d.Dj AS dj, d.Sl AS sl, d.Je AS je, d.Slv AS slv, d.Se AS se, d.Spbm AS spbm, d.Qyspbm AS qyspbm,
       d.Syyhzcbz AS syyhzcbz, d.Lslbz AS lslbz, d.Yhzcsm AS yhzcsm, d.Jshj AS jshj, d.Tdywlx AS tdywlx, d.Sdphm AS sdphm
FROM taxBillDetails d JOIN taxBillMain m ON d.Id = m.Id WHERE m.Kprq >= '$SinceDate'
"@
    Export-TableJson -Sql $sqlDetail -File $detailFile

    $sqlRefErp = @"
SELECT r.taxID AS tax_id, r.erpCode AS erp_code, r.erpJe AS erp_je, r.erpCusName AS erp_cus_name,
       CONVERT(varchar,r.erpDate,120) AS erp_date, r.erpCusAbbName AS erp_cus_abb_name, r.erpCusContact AS erp_cus_contact,
       r.erpVouchType AS erp_vouch_type, r.taxErpCode AS tax_erp_code, r.erpMainID AS erp_main_id,
       r.bVerification AS b_verification, CONVERT(varchar,r.taxDate,120) AS tax_date, r.fphm AS fphm
FROM taxRefErp r JOIN taxBillMain m ON r.taxID = m.Id WHERE m.Kprq >= '$SinceDate'
"@
    Export-TableJson -Sql $sqlRefErp -File $refErpFile
} else {
    # ---------- base: 基础数据（U8 ufdata_008） ----------
    $goodsFile  = Join-Path $WorkDir "tax_goods_tax_code.json"
    $custFile   = Join-Path $WorkDir "tax_customer_info.json"

    $sqlGoods = @"
SELECT cInvCCode AS cinvccode, cInvCName AS cinvcname, goodsTaxCode AS goods_tax_code
FROM tax_GoodsTaxCode
"@
    Export-TableJson -Sql $sqlGoods -File $goodsFile

    $sqlCust = @"
SELECT customerCategoryName AS customer_category_name, customerName AS customer_name,
       taxpayerID AS taxpayer_id, shortCode AS short_code, address, phone, bankName AS bank_name,
       bankAccountNumber AS bank_account_number, email, isDefaultAddress AS is_default_address, autoid
FROM tax_CustomerInfo
"@
    Export-TableJson -Sql $sqlCust -File $custFile
}

# ---------- 3. Python 导入（TRUNCATE + 全量重建 = 幂等） ----------
Write-Host "[3/4] 导入 PostgreSQL..."
$env:TAX_TARGET_CONN = $TargetConn
$env:TAX_WORKDIR = $WorkDir
$env:TAX_MODE = $Mode
$py = @'
import json, os, psycopg2
from psycopg2.extras import execute_values

def parse_conn(s):
    kwargs = {}
    for part in s.split(';'):
        if not part or '=' not in part: continue
        k, _, v = part.partition('=')
        k = k.strip().lower(); v = v.strip()
        if k in ('host','port','dbname','database','username','user','password','sslmode','connect_timeout'):
            kwargs[{'database':'dbname','username':'user'}.get(k, k)] = v
    return kwargs

conn = psycopg2.connect(**parse_conn(os.environ["TAX_TARGET_CONN"]))
cur = conn.cursor()

def s(v):
    if v is None: return ''
    if isinstance(v, bool): return 't' if v else 'f'
    return str(v).strip()

def n(v):
    if v is None: return None
    t = str(v).strip()
    if t == '' or t.lower() == 'null': return None
    try: return float(t)
    except: return None

def ni(v):
    if v is None: return None
    t = str(v).strip()
    if t == '' or t.lower() == 'null': return None
    try: return int(float(t))
    except: return None

def b(v):
    if v is None: return False
    if isinstance(v, bool): return v
    return str(v).strip().lower() in ('true','t','1','yes')

def load(p):
    with open(p, encoding='utf-8-sig') as f:
        return json.load(f)

def fix_seq(table, seq, col='id'):
    cur.execute(f"SELECT COALESCE(MAX({col}),0)+1 FROM {table}")
    cur.execute(f"SELECT setval('{seq}', %s)", (cur.fetchone()[0],))

wd = os.environ["TAX_WORKDIR"]
mode = os.environ["TAX_MODE"]

if mode == 'history':
    # 幂等：先清空再全量重建
    cur.execute("TRUNCATE erp_tax_verification_detail, erp_tax_verification_main, erp_tax_ref_erp, erp_tax_bill_detail, erp_tax_bill_main RESTART IDENTITY CASCADE")

    mains = load(os.path.join(wd, "tax_main.json"))
    data = [(s(r.get('id')), s(r.get('sdphm')), s(r.get('fphm')), s(r.get('djh')),
             s(r.get('fpzl')), s(r.get('lbdm')), s(r.get('kprq')), s(r.get('gfmc')),
             s(r.get('gfsh')), s(r.get('gfyhzh')), s(r.get('gfdzdh')), s(r.get('xfmc')),
             s(r.get('xfsh')), s(r.get('xfyhzh')), s(r.get('xfdzdh')), n(r.get('hjje')),
             n(r.get('hjse')), n(r.get('jshj')), s(r.get('bz')), s(r.get('kpr')),
             s(r.get('fhr')), s(r.get('skr')), s(r.get('spbmbbh')), n(r.get('hsbz')),
             b(r.get('zfbz')), s(r.get('fply')), b(r.get('zsfp')), s(r.get('fpfxdj')),
             s(r.get('fpzt'))) for r in mains]
    execute_values(cur, """
        INSERT INTO erp_tax_bill_main (id, sdphm, fphm, djh, fpzl, lbdm, kprq, gfmc, gfsh, gfyhzh, gfdzdh,
            xfmc, xfsh, xfyhzh, xfdzdh, hjje, hjse, jshj, bz, kpr, fhr, skr, spbmbbh, hsbz, zfbz, fply, zsfp, fpfxdj, fpzt)
        VALUES %s""", data)
    print(f"  erp_tax_bill_main: {len(data)}")

    details = load(os.path.join(wd, "tax_detail.json"))
    data = [(n(r.get('autoid')), n(r.get('bill_id')), n(r.get('xh')), s(r.get('spmc')),
             s(r.get('ggxh')), s(r.get('jldw')), n(r.get('dj')), n(r.get('sl')),
             n(r.get('je')), n(r.get('slv')), n(r.get('se')), s(r.get('spbm')),
             s(r.get('qyspbm')), n(r.get('syyhzcbz')), s(r.get('lslbz')), s(r.get('yhzcsm')),
             n(r.get('jshj')), s(r.get('tdywlx')), s(r.get('sdphm'))) for r in details]
    execute_values(cur, """
        INSERT INTO erp_tax_bill_detail (id, bill_id, xh, spmc, ggxh, jldw, dj, sl, je, slv, se, spbm, qyspbm,
            syyhzcbz, lslbz, yhzcsm, jshj, tdywlx, sdphm)
        VALUES %s""", data)
    print(f"  erp_tax_bill_detail: {len(data)}")

    refs = load(os.path.join(wd, "tax_referp.json"))
    data = [(n(r.get('tax_id')), s(r.get('erp_code')), n(r.get('erp_je')), s(r.get('erp_cus_name')),
             s(r.get('erp_date')), s(r.get('erp_cus_abb_name')), s(r.get('erp_cus_contact')),
             s(r.get('erp_vouch_type')), s(r.get('tax_erp_code')), n(r.get('erp_main_id')),
             b(r.get('b_verification')), s(r.get('tax_date')), s(r.get('fphm'))) for r in refs]
    execute_values(cur, """
        INSERT INTO erp_tax_ref_erp (tax_id, erp_code, erp_je, erp_cus_name, erp_date, erp_cus_abb_name, erp_cus_contact,
            erp_vouch_type, tax_erp_code, erp_main_id, b_verification, tax_date, fphm)
        VALUES %s""", data)
    print(f"  erp_tax_ref_erp: {len(data)}")

    fix_seq('erp_tax_bill_main', 'erp_tax_bill_main_id_seq')
    fix_seq('erp_tax_bill_detail', 'erp_tax_bill_detail_id_seq')
    fix_seq('erp_tax_ref_erp', 'erp_tax_ref_erp_id_seq')
    fix_seq('erp_tax_verification_main', 'erp_tax_verification_main_v_mid_seq', 'v_mid')
    fix_seq('erp_tax_verification_detail', 'erp_tax_verification_detail_v_did_seq', 'v_did')
else:
    # base: 幂等（TRUNCATE + 全量重建）
    cur.execute("TRUNCATE tax_customer_info, tax_goods_tax_code RESTART IDENTITY CASCADE")

    goods = load(os.path.join(wd, "tax_goods_tax_code.json"))
    data = [(s(r.get('cinvccode')), s(r.get('cinvcname')), s(r.get('goods_tax_code'))) for r in goods]
    execute_values(cur, """
        INSERT INTO tax_goods_tax_code (cinvccode, cinvcname, goods_tax_code)
        VALUES %s""", data)
    print(f"  tax_goods_tax_code: {len(data)}")

    custs = load(os.path.join(wd, "tax_customer_info.json"))
    data = [(s(r.get('customer_name')), s(r.get('taxpayer_id')), ni(r.get('short_code')),
             s(r.get('address')), s(r.get('phone')), s(r.get('bank_name')),
             s(r.get('bank_account_number')), s(r.get('email')), s(r.get('is_default_address')),
             s(r.get('customer_category_name'))) for r in custs]
    execute_values(cur, """
        INSERT INTO tax_customer_info (customer_name, taxpayer_id, short_code, address, phone, bank_name,
            bank_account_number, email, is_default_address, customer_category_name)
        VALUES %s""", data)
    print(f"  tax_customer_info: {len(data)}")

conn.commit()
cur.close(); conn.close()
print("  序列已修正")
'@
$py | python -

# ---------- 4. 验证 ----------
Write-Host "[4/4] 验证导入结果..."
$env:TAX_TARGET_CONN = $TargetConn
$env:TAX_MODE = $Mode
$verify = @'
import os, psycopg2

def parse_conn(s):
    kwargs = {}
    for part in s.split(';'):
        if not part or '=' not in part: continue
        k, _, v = part.partition('=')
        k = k.strip().lower(); v = v.strip()
        if k in ('host','port','dbname','database','username','user','password','sslmode','connect_timeout'):
            kwargs[{'database':'dbname','username':'user'}.get(k, k)] = v
    return kwargs

conn = psycopg2.connect(**parse_conn(os.environ["TAX_TARGET_CONN"]))
cur = conn.cursor()
mode = os.environ["TAX_MODE"]

if mode == 'history':
    for t in ['erp_tax_bill_main','erp_tax_bill_detail','erp_tax_ref_erp','erp_tax_verification_main','erp_tax_verification_detail']:
        cur.execute(f"SELECT COUNT(*) FROM {t}")
        print(f"  {t}: {cur.fetchone()[0]}")
    cur.execute("SELECT MIN(kprq), MAX(kprq) FROM erp_tax_bill_main")
    print("  开票日期范围:", cur.fetchone())
else:
    for t in ['tax_goods_tax_code','tax_customer_info']:
        cur.execute("SELECT COUNT(*) FROM " + t)
        print(f"  {t}: {cur.fetchone()[0]}")
    cur.execute("SELECT COUNT(*) FROM tax_customer_info WHERE taxpayer_id <> ''")
    print("  customers with taxpayer id:", cur.fetchone()[0])
conn.close()
'@
$verify | python -

Write-Host "完成。"
