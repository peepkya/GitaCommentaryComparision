param (
    [string]$InputFile = "bhagavad_gita_comparison.md",
    [string]$OutputDir = "Chapters_Output"
)

# 1. Verify the input file exists
if (-not (Test-Path $InputFile)) {
    Write-Error "Input file '$InputFile' not found. Please pass the correct path using -InputFile."
    exit 1
}

# 2. Fetch open-source Bhagavad Gita Sanskrit verses (Devanagari)
Write-Host "Fetching Bhagavad Gita Sanskrit verses..." -ForegroundColor Cyan
$GitaUrl = "https://raw.githubusercontent.com/gita/gita/main/data/verse.json"
$SanskritLookup = @{}

try {
    $VersesData = Invoke-RestMethod -Uri $GitaUrl -Method Get
    foreach ($v in $VersesData) {
        $Key = "$($v.chapter_number).$($v.verse_number)"
        $SanskritLookup[$Key] = $v.text.Trim()
    }
    Write-Host "Loaded $($SanskritLookup.Count) Sanskrit verses successfully." -ForegroundColor Green
}
catch {
    Write-Warning "Could not fetch Sanskrit verses from GitHub. Proceeding with splitting only."
}

# 3. Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

# 4. Read file and organize by chapter
$Lines = Get-Content -Path $InputFile -Encoding UTF8
$IntroLines = New-Object System.Collections.Generic.List[string]
$Chapters = @{}
$CurrentChapter = 0

foreach ($Line in $Lines) {
    # Match verse headings like '### 2.11' or '#### 7.4'
    if ($Line -match '^#{3,4}\s+(\d+)\.(\d+)\s*$') {
        $ChapNum = [int]$Matches[1]
        $VerseNum = [int]$Matches[2]
        $VerseKey = "$ChapNum.$VerseNum"
        $CurrentChapter = $ChapNum

        if (-not $Chapters.ContainsKey($CurrentChapter)) {
            $Chapters[$CurrentChapter] = New-Object System.Collections.Generic.List[string]
            $Chapters[$CurrentChapter].Add("# Bhagavad Gita — Chapter $CurrentChapter (Madhva & Shankara Comparative Reading)")
            $Chapters[$CurrentChapter].Add("")
        }

        # Add the verse heading
        $Chapters[$CurrentChapter].Add($Line)

        # Insert the Sanskrit shloka right after the heading if found
        if ($SanskritLookup.ContainsKey($VerseKey)) {
            $Chapters[$CurrentChapter].Add("")
            $SanskritLines = $SanskritLookup[$VerseKey] -split "`r?`n"
            foreach ($sLine in $SanskritLines) {
                $Chapters[$CurrentChapter].Add("> $($sLine.Trim())")
            }
            $Chapters[$CurrentChapter].Add("")
        }
    }
    elseif ($CurrentChapter -eq 0) {
        # Collect header/editorial notes before Chapter 1
        $IntroLines.Add($Line)
    }
    else {
        $Chapters[$CurrentChapter].Add($Line)
    }
}

# 5. Save the introductory notes to a separate file
$IntroPath = Join-Path $OutputDir "00_Introduction_and_Sources.md"
$IntroLines | Set-Content -Path $IntroPath -Encoding UTF8
Write-Host "Saved: $IntroPath" -ForegroundColor Gray

# 6. Write each chapter to its own .md file
foreach ($Chap in ($Chapters.Keys | Sort-Object)) {
    $FileName = "Chapter_{0:D2}.md" -f $Chap
    $FilePath = Join-Path $OutputDir $FileName
    $Chapters[$Chap] | Set-Content -Path $FilePath -Encoding UTF8
    Write-Host "Saved: $FilePath" -ForegroundColor Green
}

Write-Host "`nDone! All chapter files are ready in '$OutputDir'." -ForegroundColor Cyan
