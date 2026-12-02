# Splits the raw eMMC head dump into per-partition images using partition-table.txt
# (name, device, start sector, size in sectors) and writes SHA-256 sums.
param(
  [string]$Image = '<project>\backup\emmc-head-2713MiB.img',
  [string]$Table = '<project>\device-audit\partition-table.txt',
  [string]$OutDir = '<project>\backup\partitions'
)
New-Item -ItemType Directory -Force $OutDir | Out-Null
$src = [IO.File]::OpenRead($Image)
$buf = New-Object byte[] (4MB)
$sums = @()
foreach ($line in Get-Content $Table) {
  $f = $line -split '\s+'
  if ($f.Count -ne 4 -or $f[2] -notmatch '^\d+$') { continue }
  $name = $f[0]; $start = [int64]$f[2] * 512; $len = [int64]$f[3] * 512
  if ($name -in 'UDISK','userdata') { continue }
  if ($start + $len -gt $src.Length) { Write-Warning "$name beyond dump, skipped"; continue }
  $out = [IO.File]::Create((Join-Path $OutDir "$name.img"))
  $src.Position = $start; $left = $len
  while ($left -gt 0) {
    $n = $src.Read($buf, 0, [int][Math]::Min([int64]$buf.Length, [int64]$left))
    $out.Write($buf, 0, $n); $left -= $n
  }
  $out.Close()
  $h = (Get-FileHash (Join-Path $OutDir "$name.img") -Algorithm SHA256).Hash.ToLower()
  $sums += "$h  $name"
}
$src.Close()
$sums | Set-Content -Encoding ascii (Join-Path $OutDir 'SHA256SUMS-pc.txt')
$sums
