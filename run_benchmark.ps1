#!/usr/bin/env powershell

# Set up environment
$SAFE_HOME = "C:\Projects\School_Projects\Tools\android-typecheck"
$SV = "2.12.0-M5"
$TP = "$SAFE_HOME\lib"

# Build classpath with correct order
$CP = @(
    "$SAFE_HOME\target\scala-$SV\classes",
    "$TP\scala-library-$SV.jar",
    "$TP\scala-compiler-$SV.jar",
    "$TP\scala-parser-combinators_$SV-1.0.4.jar",
    "$TP\xtc.jar",
    "$TP\jline-2.12.jar",
    "$TP\spray-json_$SV-1.3.2.jar",
    "$TP\jericho-html-3.3.jar",
    "$TP\commons-io-1.3.2.jar"
) -join ";"

# Set Java options
$JAVA_FLAGS = "-Xmx4g -Xss32m -Dfile.encoding=utf8"

# Run benchmark tests
Write-Host "Running SAFE benchmarks..." -ForegroundColor Green
Write-Host "SAFE_HOME: $SAFE_HOME"
Write-Host "Java Classpath: $CP"
Write-Host ""

# Execute the main command
& java -Xmx4g -Xss32m "-Dfile.encoding=utf8" -cp "$CP" "kr.ac.kaist.safe.Safe" "benchTest"

