@echo off
REM Simple APK processing script
setlocal enabledelayedexpansion

set SAFE_HOME=C:\Projects\School_Projects\Tools\android-typecheck
set APK_DIR=%SAFE_HOME%\apk_files
set ANALYSIS_DIR=%SAFE_HOME%\apk_analysis
set SV=2.12.0-M5
set TP=%SAFE_HOME%\lib

REM Build classpath
set CP=%SAFE_HOME%\target\scala-%SV%\classes;%TP%\scala-library-%SV%.jar;%TP%\scala-compiler-%SV%.jar;%TP%\scala-parser-combinators_%SV%-1.0.4.jar;%TP%\xtc.jar;%TP%\jline-2.12.jar;%TP%\spray-json_%SV%-1.3.2.jar;%TP%\jericho-html-3.3.jar;%TP%\commons-io-1.3.2.jar;%TP%\android_stub.jar

echo ================================================================================
echo SAFE APK Type Checking Analysis
echo ================================================================================
echo SAFE_HOME: %SAFE_HOME%
echo APK Directory: %APK_DIR%
echo Analysis Directory: %ANALYSIS_DIR%
echo.

REM Process each APK
for %%F in (%APK_DIR%\*.apk) do (
    set apk_file=%%F
    set apk_name=%%~nF
    set apk_name_no_ext=%%~nF

    echo ================================================================================
    echo Processing: !apk_name!
    echo ================================================================================

    REM Create subdirectory
    mkdir "%ANALYSIS_DIR%\!apk_name_no_ext!" 2>nul

    REM Extract bridge
    echo [*] Extracting JavaScript bridge...
    java -Xmx4g -Xss32m "-Dfile.encoding=utf8" -jar "%TP%\hybridroid_types.jar" "!apk_file!" "%SAFE_HOME%\wala.properties" "%ANALYSIS_DIR%\!apk_name_no_ext!\bridge.json" > "%ANALYSIS_DIR%\!apk_name_no_ext!\extraction.log" 2>&1

    if exist "%ANALYSIS_DIR%\!apk_name_no_ext!\bridge.json" (
        echo [OK] Bridge extracted successfully

        REM Run type checking
        echo [*] Running type checking analysis...
        java -Xmx4g -Xss32m "-Dfile.encoding=utf8" -cp "!CP!" "kr.ac.kaist.safe.Safe" "androidCheck" "%ANALYSIS_DIR%\!apk_name_no_ext!\bridge.json" > "%ANALYSIS_DIR%\!apk_name_no_ext!\analysis.log" 2>&1

        echo [OK] Analysis completed
    ) else (
        echo [ERROR] Bridge extraction failed
        type "%ANALYSIS_DIR%\!apk_name_no_ext!\extraction.log"
    )
    echo.
)

echo ================================================================================
echo APK Processing Complete
echo Results location: %ANALYSIS_DIR%
echo ================================================================================
endlocal

