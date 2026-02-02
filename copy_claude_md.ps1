$targetDir = "D:\98_AI\claude_code"
$results = @()

# Search directories one by one
$topDirs = @(
    "D:\00_Chen",
    "D:\01_ChaoChing_BPD",
    "D:\01_Lin",
    "D:\01_Liu",
    "D:\01_sean",
    "D:\02_Hu",
    "D:\02_matt",
    "D:\05_date",
    "D:\90_fastAPI",
    "D:\90_node",
    "D:\93_Hsu-Yao-Wen",
    "D:\95_dataset",
    "D:\98_AI",
    "D:\99_resource",
    "D:\A_go_package",
    "D:\A_rust_package",
    "D:\A01_stable_diffusion",
    "D:\dicom_viewer",
    "D:\experiment",
    "D:\harbor",
    "D:\test_code",
    "D:\SHH_AI",
    "D:\100_Quantitative",
    "D:\2024_SHH_Aneurysm",
    "D:\30_ANTs",
    "D:\40_SynthSeg",
    "D:\45_SynthSeg_bullseye",
    "D:\50_bullseye_pipeline",
    "D:\60_Diffusion"
)

foreach ($dir in $topDirs) {
    if (Test-Path $dir) {
        Write-Host "Searching: $dir"
        $files = Get-ChildItem -Path $dir -Filter "CLAUDE.md" -Recurse -ErrorAction SilentlyContinue -Depth 5
        foreach ($file in $files) {
            $fullPath = $file.FullName
            # Get parent directories
            $parts = $fullPath.Split('\')
            $len = $parts.Length

            # Get last 2 directory levels before CLAUDE.md
            if ($len -ge 3) {
                $parent1 = $parts[$len-3]
                $parent2 = $parts[$len-2]
                $newName = "${parent1}_${parent2}_CLAUDE.md"
            } elseif ($len -ge 2) {
                $parent1 = $parts[$len-2]
                $newName = "${parent1}_CLAUDE.md"
            } else {
                $newName = "CLAUDE.md"
            }

            $destPath = Join-Path $targetDir $newName

            # Handle duplicates
            $counter = 1
            while (Test-Path $destPath) {
                $newName = $newName -replace "\.md$", "_$counter.md"
                $destPath = Join-Path $targetDir $newName
                $counter++
            }

            Write-Host "  Found: $fullPath -> $newName"
            Copy-Item -Path $fullPath -Destination $destPath -Force
            $results += [PSCustomObject]@{
                Source = $fullPath
                Destination = $destPath
            }
        }
    }
}

Write-Host "`n=== Summary ==="
Write-Host "Total files copied: $($results.Count)"
$results | Format-Table -AutoSize
