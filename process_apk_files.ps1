#!/usr/bin/env powershell
<#
.SYNOPSIS
    APK Type Checking Analysis Pipeline

.DESCRIPTION
    Processes APK files using HybriDroid to extract JavaScript/Java bridges,
    then runs SAFE type checking analysis on the extracted code.

.PARAMETER ApkFile
    Path to the APK file to analyze (optional, processes all if not specified)
#>

param(
    [string]$ApkFile
)

# Set up environment
$SAFE_HOME = "C:\Projects\School_Projects\Tools\android-typecheck"
$APK_DIR = "$SAFE_HOME\apk_files"
$ANALYSIS_DIR = "$SAFE_HOME\apk_analysis"
$RESULTS_DIR = "$SAFE_HOME\apk_results"
$WALA_PROPERTIES = "$SAFE_HOME\wala.properties"

# Scala version and library setup
$SV = "2.12.0-M5"
$TP = "$SAFE_HOME\lib"

# Build Java classpath
$CP = @(
    "$SAFE_HOME\target\scala-$SV\classes",
    "$TP\scala-library-$SV.jar",
    "$TP\scala-compiler-$SV.jar",
    "$TP\scala-parser-combinators_$SV-1.0.4.jar",
    "$TP\xtc.jar",
    "$TP\jline-2.12.jar",
    "$TP\spray-json_$SV-1.3.2.jar",
    "$TP\jericho-html-3.3.jar",
    "$TP\commons-io-1.3.2.jar",
    "$TP\android_stub.jar"
) -join ";"

# Java options - split as array for proper argument passing
$JAVA_OPTS = @("-Xmx4g", "-Xss32m", "-Dfile.encoding=utf8")

# Color functions
function Write-Header {
    param([string]$Text)
    Write-Host "`n" -NoNewline
    Write-Host "=" * 80 -ForegroundColor Cyan
    Write-Host $Text -ForegroundColor Cyan
    Write-Host "=" * 80 -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Text)
    Write-Host "✓ $Text" -ForegroundColor Green
}

function Write-Error-Custom {
    param([string]$Text)
    Write-Host "✗ $Text" -ForegroundColor Red
}

function Write-Info {
    param([string]$Text)
    Write-Host "ℹ $Text" -ForegroundColor Yellow
}

# Function to extract JavaScript from APK
function Extract-APK {
    param(
        [string]$ApkPath,
        [string]$OutputPath
    )

    $ApkName = [System.IO.Path]::GetFileNameWithoutExtension($ApkPath)
    $OutputFile = "$OutputPath\${ApkName}_bridge.json"

    Write-Info "Extracting: $ApkName"
    Write-Info "Input: $ApkPath"
    Write-Info "Output: $OutputFile"

    try {
        $StartTime = Get-Date

        # Run HybriDroid extraction
        & java $JAVA_OPTS -jar "$TP\hybridroid_types.jar" "$ApkPath" "$WALA_PROPERTIES" "$OutputFile" 2>&1 | Tee-Object -FilePath "$OutputPath\${ApkName}_extraction.log"

        $EndTime = Get-Date
        $Duration = ($EndTime - $StartTime).TotalSeconds

        if (Test-Path $OutputFile) {
            $FileSize = (Get-Item $OutputFile).Length
            Write-Success "Extraction completed in ${Duration}s (Output: $([math]::Round($FileSize/1MB, 2))MB)"
            return $OutputFile
        } else {
            Write-Error-Custom "Extraction failed - output file not created"
            return $null
        }
    }
    catch {
        Write-Error-Custom "Extraction error: $_"
        return $null
    }
}

# Function to analyze extracted bridge code
function Analyze-Bridge {
    param(
        [string]$BridgeFile,
        [string]$OutputDir
    )

    $BridgeName = [System.IO.Path]::GetFileNameWithoutExtension($BridgeFile)
    $ResultFile = "$OutputDir\${BridgeName}_analysis.json"

    Write-Info "Analyzing: $BridgeName"

    try {
        $StartTime = Get-Date

        # Run SAFE type checking
        & java $JAVA_OPTS -cp "$CP" "kr.ac.kaist.safe.Safe" "androidCheck" "$BridgeFile" 2>&1 | Tee-Object -FilePath "$OutputDir\${BridgeName}_analysis.log"

        $EndTime = Get-Date
        $Duration = ($EndTime - $StartTime).TotalSeconds

        Write-Success "Analysis completed in ${Duration}s"
        return $ResultFile
    }
    catch {
        Write-Error-Custom "Analysis error: $_"
        return $null
    }
}

# Main execution
Write-Header "SAFE APK Type Checking Analysis Pipeline"
Write-Info "SAFE_HOME: $SAFE_HOME"
Write-Info "APK Directory: $APK_DIR"
Write-Info "Analysis Directory: $ANALYSIS_DIR"
Write-Info "Results Directory: $RESULTS_DIR"

# Verify directories
if (-not (Test-Path $APK_DIR)) {
    Write-Error-Custom "APK directory not found: $APK_DIR"
    exit 1
}

if (-not (Test-Path $WALA_PROPERTIES)) {
    Write-Error-Custom "WALA properties not found: $WALA_PROPERTIES"
    exit 1
}

# Get list of APKs to process
if ($ApkFile) {
    if (Test-Path $ApkFile) {
        $ApksToProcess = @($ApkFile)
    } else {
        $ApksToProcess = @(Get-ChildItem -Path $APK_DIR -Filter $ApkFile -File)
    }
} else {
    $ApksToProcess = @(Get-ChildItem -Path $APK_DIR -Filter "*.apk" -File)
}

if ($ApksToProcess.Count -eq 0) {
    Write-Error-Custom "No APK files found to process"
    exit 1
}

Write-Success "Found $($ApksToProcess.Count) APK(s) to process"

# Overall statistics
$TotalStartTime = Get-Date
$SuccessfulExtractions = 0
$SuccessfulAnalyses = 0
$ExtractionSummary = @()
$AnalysisSummary = @()

# Process each APK
foreach ($ApkItem in $ApksToProcess) {
    $ApkPath = if ($ApkItem -is [System.IO.FileInfo]) { $ApkItem.FullName } else { $ApkItem }
    $ApkName = [System.IO.Path]::GetFileName($ApkPath)

    Write-Header "Processing APK: $ApkName"

    # Create analysis subdirectory for this APK
    $ApkAnalysisDir = "$ANALYSIS_DIR\$([System.IO.Path]::GetFileNameWithoutExtension($ApkName))"
    New-Item -ItemType Directory -Path $ApkAnalysisDir -Force -ErrorAction SilentlyContinue | Out-Null

    # Step 1: Extract JavaScript/Java bridges
    Write-Host "`n--- Step 1: Bridge Extraction ---`n" -ForegroundColor Cyan
    $BridgeFile = Extract-APK $ApkPath $ApkAnalysisDir

    if ($BridgeFile -and (Test-Path $BridgeFile)) {
        $SuccessfulExtractions++
        $ExtractionSummary += @{
            APK = $ApkName
            Status = "Success"
            BridgeFile = $BridgeFile
            FileSize = (Get-Item $BridgeFile).Length
        }

        # Step 2: Type check the extracted bridge
        Write-Host "`n--- Step 2: Type Checking ---`n" -ForegroundColor Cyan
        $ResultFile = Analyze-Bridge $BridgeFile $ApkAnalysisDir

        if ($ResultFile) {
            $SuccessfulAnalyses++
            $AnalysisSummary += @{
                APK = $ApkName
                Status = "Success"
                BridgeFile = $BridgeFile
            }
        }
    } else {
        $ExtractionSummary += @{
            APK = $ApkName
            Status = "Failed"
            Error = "Bridge extraction failed"
        }
    }
}

# Generate comprehensive report
Write-Header "Analysis Summary"

Write-Host "`nExtraction Results:" -ForegroundColor Cyan
$ExtractionSummary | ForEach-Object {
    if ($_.Status -eq "Success") {
        Write-Success "$($_.APK) - Extracted (Size: $([math]::Round($_.FileSize/1MB, 2))MB)"
    } else {
        Write-Error-Custom "$($_.APK) - $($_.Error)"
    }
}

Write-Host "`nType Checking Results:" -ForegroundColor Cyan
$AnalysisSummary | ForEach-Object {
    Write-Success "$($_.APK) - Type checking completed"
}

$TotalEndTime = Get-Date
$TotalDuration = ($TotalEndTime - $TotalStartTime).TotalSeconds

Write-Host "`n" -NoNewline
Write-Host "-" * 80 -ForegroundColor Cyan
Write-Host "Total Processing Time: $([math]::Round($TotalDuration, 2)) seconds" -ForegroundColor Cyan
Write-Host "Successful Extractions: $SuccessfulExtractions / $($ApksToProcess.Count)" -ForegroundColor Cyan
Write-Host "Successful Analyses: $SuccessfulAnalyses / $($ApksToProcess.Count)" -ForegroundColor Cyan
Write-Host "-" * 80 -ForegroundColor Cyan

# Output location information
Write-Host "`nResults Location:" -ForegroundColor Green
Write-Host "  Extracted Bridges: $ANALYSIS_DIR" -ForegroundColor Green
Write-Host "  Logs: $ANALYSIS_DIR\*\*_extraction.log" -ForegroundColor Green
Write-Host "       $ANALYSIS_DIR\*\*_analysis.log" -ForegroundColor Green

Write-Header "APK Processing Complete"

