# 品牌图标抓取 / 校验脚本
#
# 用法（在仓库根目录）：
#   powershell -ExecutionPolicy Bypass -File tool/fetch_brand_icons.ps1            # 抓取 $Map 里缺的文件
#   powershell -ExecutionPolicy Bypass -File tool/fetch_brand_icons.ps1 -Force    # 全部重抓（覆盖本地改动）
#   powershell -ExecutionPolicy Bypass -File tool/fetch_brand_icons.ps1 -Check    # 只校验，不联网
#
# 新增品牌：① 注册表加一条 BrandIcon（文字标只要 mark + tileColor，不需要资源）
#           ② 有资源的话在这里加一行「本地文件名 = Iconify 集合:图标名」
# 图标库浏览：https://icon-sets.iconify.design/ ；彩色优先 thesvg-color，线稿用 arcticons。

param(
  [switch]$Force,
  [switch]$Check
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $root 'assets/brand_icons'
$ProgressPreference = 'SilentlyContinue'

# 本地文件名（去掉 .svg） => Iconify 图标 id
# 名字以 `mono=` 开头表示线稿（Arcticons），抓下来会把描边加粗到 2。
$Map = [ordered]@{
  'alipay'         = 'thesvg-color:alipay'
  'wechat'         = 'thesvg-color:wechat'
  'unionpay'       = 'logos:unionpay'
  'visa'           = 'thesvg-color:visa'
  'mastercard'     = 'selfhst:mastercard'
  'paypal'         = 'thesvg-color:paypal'
  'icbc'           = 'mono=arcticons:icbc'
  'abc'            = 'mono=arcticons:agricultural-bank-of-china'
  'boc'            = 'mono=arcticons:boc'
  'ccb'            = 'mono=arcticons:china-construction-bank'
  'cmb'            = 'mono=arcticons:china-merchants-bank'
  'shengjing_bank' = 'mono=arcticons:shengjing-bank'
  'taobao'         = 'thesvg-color:taobao'
  'pinduoduo'      = 'mono=arcticons:pinduoduo'
  'meituan'        = 'thesvg-color:meituan'
  'dianping'       = 'mono=arcticons:dianping'
  'luckin'         = 'mono=arcticons:luckin-coffee'
  'mixue'          = 'thesvg-color:mixue'
  'starbucks'      = 'thesvg-color:starbucks'
  'kfc'            = 'thesvg-color:kfc'
  'mcdonalds'      = 'thesvg-color:mcdonalds'
  'burgerking'     = 'mono=arcticons:burger-king'
  'ikea'           = 'mono=arcticons:ikea'
  'didi'           = 'mono=arcticons:didi'
  'baidu_map'      = 'mono=arcticons:baidu-map'
  'ctrip'          = 'mono=arcticons:ctrip-travel'
  'bilibili'       = 'thesvg-color:bilibili'
  'netease_music'  = 'thesvg-color:netease-cloud-music'
  'iqiyi'          = 'mono=arcticons:iqiyi'
  'youku'          = 'mono=arcticons:youku'
  'qqmusic'        = 'mono=arcticons:qq-music'
  'kuaishou'       = 'thesvg-color:kuaishou'
  'netflix'        = 'thesvg-color:netflix'
  'spotify'        = 'thesvg-color:spotify'
  'openai'         = 'thesvg-color:openai-chatgpt'
  'openai_dark'    = 'thesvg-color:openai-dark'
  'gemini'         = 'thesvg-color:gemini'
  'claude'         = 'thesvg-color:claude'
  'deepseek'       = 'thesvg-color:deepseek'
  'doubao'         = 'thesvg-color:doubao'
  'kimi'           = 'thesvg-color:kimi'
  'apple'          = 'mono=arcticons:apple'
  'huawei'         = 'thesvg-color:huawei'
  'xiaomi'         = 'thesvg-color:xiaomi'
  'china_mobile'   = 'mono=arcticons:china-mobile'
  'china_unicom'   = 'mono=arcticons:china-unicom'
  'china_telecom'  = 'mono=arcticons:china-telecom'
  'steam'          = 'thesvg-color:steam'
  'zhihu'          = 'thesvg-color:zhihu'
  'xiaohongshu'    = 'thesvg-color:xiaohongshu'
}

if (-not (Test-Path $dest)) { New-Item -ItemType Directory -Force $dest | Out-Null }

# ---- 校验：注册表里需要资源的 id 都要有文件，且不能有孤儿文件 ----
$registry = Get-Content (Join-Path $root 'lib/core/brand/brand_registry.dart') -Raw
$ids = [regex]::Matches($registry, "id:\s*'([a-z0-9_]+)'") |
  ForEach-Object { $_.Groups[1].Value } |
  Sort-Object -Unique
# 文字标品牌不需要资源（按 BrandIcon( 分块判断）
$blocks = $registry -split 'BrandIcon\(' | Select-Object -Skip 1
$markIds = $blocks | Where-Object { $_ -match "mark:\s*'" } |
  ForEach-Object { if ($_ -match "id:\s*'([a-z0-9_]+)'") { $matches[1] } } |
  Sort-Object -Unique

$need = $ids | Where-Object { $markIds -notcontains $_ }
$missing = @()
foreach ($id in $need) {
  if (-not (Test-Path (Join-Path $dest "$id.svg"))) { $missing += $id }
}
$orphans = Get-ChildItem $dest -Filter *.svg |
  Where-Object { $ids -notcontains $_.BaseName -and $_.BaseName -notmatch '_dark$' } |
  ForEach-Object { $_.BaseName }

if ($missing.Count -gt 0) { Write-Host "[缺失] $($missing -join ', ')" -ForegroundColor Red }
if ($orphans.Count -gt 0) { Write-Host "[未注册] $($orphans -join ', ')" -ForegroundColor Yellow }
if ($missing.Count -eq 0 -and $orphans.Count -eq 0) {
  Write-Host "[OK] $($need.Count) 个有资源品牌齐全（另有 $($markIds.Count) 个文字标无需资源）" -ForegroundColor Green
}
if ($Check) { exit 0 }

# ---- 抓取 ----
foreach ($k in $Map.Keys) {
  $out = Join-Path $dest "$k.svg"
  if ((Test-Path $out) -and -not $Force) { continue }
  $spec = $Map[$k]
  $mono = $spec.StartsWith('mono=')
  $iconify = if ($mono) { $spec.Substring(5) } else { $spec }
  $url = "https://api.iconify.design/$($iconify.Replace(':', '/')).svg?height=48"
  try {
    Invoke-WebRequest $url -OutFile $out -TimeoutSec 60
    if ($mono) {
      # Arcticons 线稿默认描边 1（48 视窗），缩到 34px 后只剩 0.7px，加粗到 2
      $c = [System.IO.File]::ReadAllText($out)
      if ($c -notmatch 'stroke-width=') {
        $c = $c -replace 'stroke-linecap=', 'stroke-width="2" stroke-linecap='
        [System.IO.File]::WriteAllText($out, $c)
      }
    }
    $kb = [math]::Round((Get-Item $out).Length / 1KB, 1)
    Write-Host "[抓取] $k.svg  ($iconify)  $kb KB"
    Start-Sleep -Milliseconds 120
  } catch {
    Write-Host "[失败] $k  $iconify  $($_.Exception.Message)" -ForegroundColor Red
  }
}

