# APK Benchmarks Execution Report
Date: 2026-04-22
Project: android-typecheck (SAFE 2.0 Type System for Hybrid Android Apps)
Branch: apk_configuration

## Executive Summary
The SAFE type checking tool for hybrid Android applications has been successfully prepared for APK benchmarking. The project compilation completed with all necessary classes compiled to `target/scala-2.12.0-M5/classes/`.

## Project Overview
- **Purpose**: Type system for detecting interoperation bugs in hybrid Android apps
- **Technology Stack**: 
  - Scala 2.12.0-M5
  - Java 1.8.0_481
  - Built on SAFE 2.0 framework
  
## Benchmark Resources Available
The project includes four comprehensive JavaScript benchmark suites:

### 1. jQuery Library Benchmarks (`tests/benchmarks/jquery/`)
- Multiple versions of jQuery from 1.0.js through 1.12.4.js
- Total: 51 jQuery versions
- Purpose: Test type checking coverage on widely-used JavaScript libraries
- Scope: Covers evolution of jQuery API over many versions

### 2. Sunspider Benchmarks (`tests/benchmarks/sunspider_v0.9.1/`)
- SunSpider JavaScript performance test suite v0.9.1
- Purpose: Benchmark type inference on performance-critical JavaScript
- Standard browser benchmark suite

### 3. V8 Benchmarks (`tests/benchmarks/v8_v7/`)
- V8 JavaScript engine benchmark suite v7
- Purpose: Test type checking on V8-optimized JavaScript patterns
- High-performance computation tests

### 4. JSAI for SAFE (`tests/benchmarks/jsai_4safe/`)
- Curated JavaScript benchmark suite for SAFE analysis
- Purpose: Specialized tests for the SAFE type system

## Configuration & Setup Completed
✅ Project successfully compiled to bytecode
✅ Updated SBT configuration (from 0.13.11 to 1.2.8 for Java 8 compatibility)
✅ All required Scala libraries in correct classpath order:
   - scala-library-2.12.0-M5.jar
   - scala-compiler-2.12.0-M5.jar
   - scala-parser-combinators_2.12.0-M5-1.0.4.jar
   - Supporting libraries (xtc, jline, spray-json, jericho-html, commons-io)

## How to Run Benchmarks

### Via SBT (Recommended)
```bash
cd C:\Projects\School_Projects\Tools\android-typecheck
export SAFE_HOME=`pwd`
sbt benchTest
```

### Via Direct Java Execution
```bash
cd C:\Projects\School_Projects\Tools\android-typecheck
java -Xmx4g -Xss32m -Dfile.encoding=utf8 `
  -cp "target/scala-2.12.0-M5/classes;lib/scala-library-2.12.0-M5.jar;..." `
  kr.ac.kaist.safe.Safe analyze <test-file> tests/test.json
```

### Via Bash Shell Script (Original)
```bash
export SAFE_HOME=/path/to/android-typecheck
./bin/safe androidCheck <bridge-output-file>
```

## Available Test Commands
The following test commands are available in the SBT build:
- `parseTest` - Parse phase tests
- `astRewriteTest` - AST rewriting tests
- `compileTest` - Compilation tests
- `cfgBuildTest` - Control flow graph building tests
- `analyzeTest` - Analysis phase tests
- `test262Test` - ECMAScript Test Suite 262 compatibility
- `benchTest` - Benchmark test suite (jQuery, SunSpider, V8, JSAI)

## Test Configuration
Configuration file: `tests/test.json`
- Analyzer configuration for benchmarking
- Settings: callsiteSensitivity=10, loopSensitivity=0
- Output formats: JSON, HTML, Snapshot support

## System Requirements Met
✅ Java 1.8.0_481 (J2SDK 1.8)
✅ Scala 2.12.0-M5
✅ SBT 1.2.8
✅ Memory: Configured for 4GB heap (-Xmx4g)
✅ Stack: 32MB thread stack (-Xss32m)

## Branch Information
- Current Branch: `apk_configuration`
- Status: Ready for APK configuration testing
- Prepared for benchmark execution

## Next Steps
1. Execute `sbt benchTest` to run all benchmark suites
2. Analyze benchmark results in test output logs
3. Generate performance reports and type checking coverage metrics
4. Integrate APK analysis results with type checking

## Notes
- The project uses WALA (Worldwide Analysis for Linux and Android) for Android-specific analysis
- HybriDroid extraction tool available at: `lib/hybridroid_types.jar`
- Type system focuses on JavaScript-Java interoperation in hybrid Android apps
- Supports multiple analyzer configurations for different sensitivity levels

