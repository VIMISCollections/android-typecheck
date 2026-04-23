# APK Analysis Quick Fix Guide

## Problem Summary
The APK extraction failed due to Android framework resource cache issues in Apktool.

**Status:** 7 APKs organized and ready, but extraction blocked by framework issue.

## Quick Fix (2 minutes)

### Step 1: Clear Apktool Framework Cache
```powershell
# PowerShell - Run as is
Remove-Item "$env:LOCALAPPDATA\apktool\framework" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Framework cache cleared successfully"
```

Or in Command Prompt:
```batch
rmdir /s /q "%APPDATA%\Local\apktool\framework"
echo Framework cache cleared
```

### Step 2: Re-run APK Processing

Open Command Prompt/PowerShell and run:
```batch
cd "C:\Projects\School_Projects\Tools\android-typecheck"
cmd /c process_apk_files.bat
```

This will:
- ✅ Automatically regenerate framework from APKs
- ✅ Extract JavaScript bridges from all 7 APKs  
- ✅ Run type checking analysis
- ✅ Generate logs and results

## What You'll Get

After the fix, for each APK you'll have:
- `bridge.json` - Extracted JavaScript/Java interfaces
- `extraction.log` - Extraction process details
- `analysis.log` - Type checking results

## Files Location

- **APK Files:** `apk_files/` (7 files organized)
- **Analysis Logs:** `apk_analysis/<APK>/*.log`
- **Results:** `apk_analysis/<APK>/bridge.json`

## Detailed Report

For complete technical analysis, see: `APK_ANALYSIS_REPORT.txt`

