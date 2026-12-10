<#
  check-posts.ps1 - 掃描 _posts，回報格式問題。只讀，不會修改任何檔案。
  用法：powershell -File scripts\check-posts.ps1 [-PostsDir _posts]
  有 ERROR 時 exit code = 1，只有 WARN 或沒有問題時 exit code = 0。
  規則說明見 docs\post-template.md。
#>
param([string]$PostsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) '_posts'))

$errors = 0; $warns = 0
function Report($level, $file, $msg) {
  if ($level -eq 'ERROR') { $script:errors++ } else { $script:warns++ }
  Write-Output ("[{0}] {1}: {2}" -f $level, $file, $msg)
}

$imgExt = '(?i)\.(jpe?g|png|gif|webp|avif|svg)(\?[^\s)]*)?$'
$files = Get-ChildItem -LiteralPath $PostsDir -File
foreach ($f in $files) {
  $name = $f.Name

  # 1. 檔名
  $m = [regex]::Match($name, '^(\d{4})-(\d{2})-(\d{2})-(\S+)\.(md|markdown)$')
  if (-not $m.Success) {
    Report 'ERROR' $name '檔名不符 YYYY-MM-DD-標題.md（需有年月日、日期後接 -、標題無空格、副檔名 .md）；Jekyll 會略過此檔，網站上看不到'
  } else {
    $d = [datetime]::MinValue
    if (-not [datetime]::TryParseExact("$($m.Groups[1].Value)-$($m.Groups[2].Value)-$($m.Groups[3].Value)", 'yyyy-MM-dd', $null, 'None', [ref]$d)) {
      Report 'ERROR' $name '檔名中的日期不是有效日期'
    }
  }

  # 2. front matter
  $text = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
  $lines = $text -split "`r?`n"
  $fmEnd = -1
  if ($lines.Count -gt 0 -and $lines[0].TrimEnd() -eq '---') {
    for ($i = 1; $i -lt $lines.Count; $i++) { if ($lines[$i].TrimEnd() -eq '---') { $fmEnd = $i; break } }
  }
  if ($fmEnd -lt 0) {
    Report 'ERROR' $name '缺少 front matter（檔案需以 --- 開頭並以 --- 結束）'
    $bodyStart = 0
  } else {
    $bodyStart = $fmEnd + 1
    $fm = $lines[1..($fmEnd - 1)] -join "`n"
    if ($fm -notmatch '(?m)^layout:\s*post\s*$') { Report 'ERROR' $name 'front matter 缺少 layout: post' }
    if ($fm -notmatch '(?m)^title:\s*\S') { Report 'ERROR' $name 'front matter 缺少 title' }
    $cat = [regex]::Match($fm, '(?m)^categories:\s*\[?\s*([^\]\r\n]*?)\s*\]?\s*$')
    if (-not $cat.Success -or $cat.Groups[1].Value -eq '') { Report 'ERROR' $name 'front matter 缺少 categories（travel 或 code）' }
    elseif ($cat.Groups[1].Value -notmatch '^(travel|code)$') { Report 'WARN' $name ("categories 是 '{0}'，分類頁只認 travel 或 code" -f $cat.Groups[1].Value) }
    $img = [regex]::Match($fm, '(?m)^image:\s*(\S+)')
    if ($img.Success -and $img.Groups[1].Value -match 'res\.cloudinary\.com' -and $img.Groups[1].Value -match 'f_auto|/w_\d+') {
      Report 'WARN' $name '封面網址已手動加了 f_auto/w_（網站會自動處理，不需要手動加）'
    }
  }

  # 3. 內文：略過 ``` 程式碼區塊
  $inFence = $false
  for ($n = $bodyStart; $n -lt $lines.Count; $n++) {
    $line = $lines[$n]
    if ($line -match '^\s*(```|~~~)') { $inFence = -not $inFence; continue }
    if ($inFence) { continue }
    $ln = $n + 1

    # 缺 ! 的圖片：[說明](圖片網址) 前面沒有 !
    foreach ($mm in [regex]::Matches($line, '(?<!!)\[[^\]]*\]\((https?://[^)\s]+)\)')) {
      $u = $mm.Groups[1].Value
      if ($u -match 'res\.cloudinary\.com/[^/]+/image/upload/') {
        Report 'ERROR' $name ("第 {0} 行：Cloudinary 圖片連結缺少開頭的 !（會變成文字連結而不是圖片）-> {1}" -f $ln, $mm.Value)
      } elseif ($u -match $imgExt) {
        Report 'WARN' $name ("第 {0} 行：連結指向圖片檔但開頭沒有 !（若本來就想做成文字連結可忽略）-> {1}" -f $ln, $mm.Value)
      }
    }
    # 裸圖片網址：整行只有一個網址
    if ($line -match '^\s*<?(https?://\S+?)>?\s*$') {
      $u = $Matches[1]
      if ($u -match 'res\.cloudinary\.com/[^/]+/image/upload/' -or $u -match $imgExt) {
        Report 'ERROR' $name ("第 {0} 行：只貼了圖片網址，不會顯示成圖片，請改成 ![說明](網址)" -f $ln)
      }
    }
    # Cloudinary 網址檢查（出現在 ![..](..) 或 <img>）
    foreach ($mm in [regex]::Matches($line, 'https?://res\.cloudinary\.com/[^\s)"''<>]+')) {
      $u = $mm.Value
      if ($u -match 'e_pixelate_region' -and $u -notmatch '/v\d+/') { Report 'ERROR' $name ("第 {0} 行：馬賽克網址缺少 /v版本號/ 片段 -> {1}" -f $ln, $u) }
      if ($u -match '/image/upload/[^v][^/]*(,|/)?.*?(f_auto|q_auto|(^|[,/])w_\d+)' -and $u -match 'f_auto|q_auto') {
        Report 'WARN' $name ("第 {0} 行：網址已手動加了 f_auto/q_auto（網站會自動處理；已含 f_auto 的網址不會再處理）" -f $ln)
      }
    }
  }
}

Write-Output ("checked {0} file(s): {1} error(s), {2} warning(s)" -f $files.Count, $errors, $warns)
if ($errors -gt 0) { exit 1 } else { exit 0 }
