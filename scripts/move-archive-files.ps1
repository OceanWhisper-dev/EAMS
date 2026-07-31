$src = "D:\Codes\Projects\eams2026\docs\archive"
$dst = "D:\Codes\Projects\eams2026\docs\_archive"

# Mapping: destination subfolder patterns
$map = @{
    "v0.1" = @("*v0.1*", "*v0.1*")
    "v0.2" = @("*v0.2*", "*v0.2*", "*260605*", "*20260611*")
    "v0.3" = @("*v0.3*", "*260613*", "*260614*")
    "v0.4.2026.0624" = @("*v0.4.2026.0624*", "*260618*")
    "non-project" = @("*旧版*", "*迁移分析*", "configuration*", "system-logging*", "*拆分*", "*换班*")
}

# Move all files
Get-ChildItem $src -File | ForEach-Object {
    $f = $_.Name
    $moved = $false
    foreach ($folder in $map.Keys) {
        foreach ($pattern in $map[$folder]) {
            if ($f -like $pattern) {
                $target = Join-Path (Join-Path $dst $folder) $f
                if (-not (Test-Path (Join-Path $dst $folder))) {
                    New-Item -ItemType Directory -Path (Join-Path $dst $folder) -Force | Out-Null
                }
                Move-Item $_.FullName $target -Force
                Write-Host "→ $folder\$f"
                $moved = $true
                break
            }
        }
        if ($moved) { break }
    }
    if (-not $moved) {
        Write-Host "⚠ UNMATCHED: $f"
    }
}

# Remove empty archive dir
if ((Get-ChildItem $src).Count -eq 0) { Remove-Item $src -Recurse }
