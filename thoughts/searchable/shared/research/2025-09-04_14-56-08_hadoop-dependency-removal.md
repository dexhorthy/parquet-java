---
date: 2025-09-04T14:56:08Z
researcher: Claude Code
git_commit: b856c0cf026dd6ab5458989879ba4fa3254ca704
branch: remove-hadoop
repository: parquet-java
topic: "Hadoop Dependencies Removal from Parquet-Java - Codebase Analysis"
tags: [research, codebase, hadoop, parquet, maven, dependencies, avro, protobuf, thrift]
status: complete
last_updated: 2025-09-04
last_updated_by: Claude Code
---

# Research: Hadoop Dependencies Removal from Parquet-Java - Codebase Analysis

**Date**: 2025-09-04T14:56:08Z  
**Researcher**: Claude Code  
**Git Commit**: b856c0cf026dd6ab5458989879ba4fa3254ca704  
**Branch**: remove-hadoop  
**Repository**: parquet-java

## Research Question

Analyze the parquet-java codebase to identify all places that might be relevant to removing Hadoop dependencies, focusing on file names, line numbers, and code flow throughout the codebase.

## Summary

The parquet-java codebase has a well-architected separation between core Parquet functionality and Hadoop integration. **Core modules (~40%) are completely Hadoop-independent**, while integration modules provide both Hadoop and non-Hadoop APIs. The main challenge is removing ~500-600MB of Hadoop dependencies while maintaining functionality. Key findings:

- **Modular Architecture**: Clear separation between core (parquet-common, parquet-column, parquet-encoding) and Hadoop-dependent modules
- **Dual APIs**: Modern APIs use `InputFile`/`OutputFile` abstractions instead of Hadoop `Path`
- **Missing Builder Pattern**: Thrift writers lack the builder pattern that Avro and Protobuf writers provide
- **Existing Infrastructure**: Build system already has mechanisms for conditional dependencies via "provided" scope

## Detailed Findings

### Maven Dependency Architecture

**Root POM Central Configuration** (`pom.xml:86`):
- Hadoop version controlled by single property: `<hadoop.version>3.3.0</hadoop.version>`
- Centralized dependency management with consistent exclusions (lines 175-223)

**Hadoop Dependencies by Module:**
- `parquet-hadoop` (lines 62-108): All Hadoop deps with `provided` scope
- `parquet-avro` (lines 67-80): Hadoop client, mapreduce, common - `provided` scope  
- `parquet-thrift` (lines 56-67): Same pattern as avro
- `parquet-protobuf` (lines 109-122): Same pattern as avro
- `parquet-cli` (lines 184-192): Variable scope `${deps.scope}` (provided/compile via profiles)

**Core Modules (Hadoop-Independent):**
- `parquet-common`, `parquet-column`, `parquet-encoding`, `parquet-format-structures`
- **Zero Maven dependencies on Hadoop**

### Core Library Structure and Abstraction Points

**Configuration Abstraction:**
- **Interface**: `ParquetConfiguration` (parquet-common)
- **Hadoop-Free**: `PlainParquetConfiguration` 
- **Hadoop**: `HadoopParquetConfiguration` (parquet-hadoop)

**File I/O Abstraction:**
- **Interfaces**: `InputFile`, `OutputFile`, `SeekableInputStream` (parquet-common)
- **Local Implementation**: `LocalInputFile.java`, `LocalOutputFile.java` (Java NIO)
- **Hadoop Implementation**: `HadoopInputFile`, `HadoopOutputFile` (Hadoop FileSystem)

**Core Processing (Completely Independent):**
- Column processing: `ColumnReader`/`ColumnWriter`, `ValuesReader`/`ValuesWriter`
- Encoding algorithms: Delta, RLE, bit packing (parquet-encoding module)
- Statistics, bloom filters, dictionary encoding
- Schema handling and metadata processing

### Thrift Writer Constructor Analysis

**Current State** (`parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetWriter.java`):
- **NO builder pattern implemented** (unlike Avro/Protobuf)
- **NO deprecated constructors** (inconsistent with project direction)

**Existing Constructors:**
- Lines 36-44: Basic constructor with `Path`, `Class<T>`, `CompressionCodecName`
- Lines 46-63: Extended constructor with block/page size, dictionary settings
- Lines 65-86: Full constructor with Hadoop `Configuration` parameter

**Problem Identified:** Missing modern builder pattern that Avro and Protobuf provide.

### Avro and Protobuf Writer Patterns

**AvroParquetWriter** (`parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java`):
- **Builder Pattern**: Lines 47-51 for both `Path` (deprecated) and `OutputFile` (modern)
- **All Constructors Deprecated**: Lines 46, 65, 88, 115, 132
- **Builder Class**: Extends `ParquetWriter.Builder<T, Builder<T>>` with fluent API

**ProtoParquetWriter** (`parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java`):
- **Builder Pattern**: Lines 107-113 for both `Path` and `OutputFile`
- **All Constructors Deprecated**: Lines 47, 71, 100
- **Consistent Pattern**: Same structure as Avro

**Recommended Thrift Pattern:**
```java
public static <T> Builder<T> builder(Path file) { return new Builder<T>(file); }     // Deprecated
public static <T> Builder<T> builder(OutputFile file) { return new Builder<T>(file); } // Modern
```

### Hadoop Usage Inventory

**Required for Core Functionality:**
- `parquet-hadoop` module: 267 files with `org.apache.hadoop` references
- MapReduce integration: InputFormat/OutputFormat classes
- Distributed storage: HDFS, S3 via Hadoop FileSystem API
- Hadoop configuration management and metrics

**Optional/Convenience:**
- Format-specific modules: Have both Hadoop and non-Hadoop APIs
- Path-based constructors: Deprecated in favor of InputFile-based
- Configuration helpers: Can use generic ParquetConfiguration

**Completely Hadoop-Independent:**
- Core processing: parquet-common, parquet-column, parquet-encoding
- Local file I/O: `LocalInputFile`/`LocalOutputFile` with Java NIO
- Schema, compression, encoding/decoding, statistics, filters

## Code References

### Key Abstraction Files
- `parquet-common/src/main/java/org/apache/parquet/io/LocalInputFile.java` - Hadoop-free file reading
- `parquet-common/src/main/java/org/apache/parquet/io/LocalOutputFile.java` - Hadoop-free file writing  
- `parquet-common/src/main/java/org/apache/parquet/conf/ParquetConfiguration.java` - Configuration abstraction

### Hadoop-Dependent Entry Points
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java:1-50` - Main reader API
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java:466-986` - Builder pattern implementation
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetFileReader.java:1-100` - Low-level file operations

### Format-Specific Writers Needing Attention
- `parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetWriter.java:36-86` - Missing builder pattern
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java:47-51` - Modern builder example
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java:107-113` - Modern builder example

### Build Configuration
- `pom.xml:86` - Hadoop version property
- `pom.xml:175-223` - Dependency management with exclusions
- `parquet-hadoop/pom.xml:62-109` - Provided scope Hadoop dependencies

## Architecture Insights

**Modular Design Strengths:**
1. **Clean Separation**: Core functionality isolated from Hadoop integration
2. **Dual APIs**: Modern non-Hadoop APIs alongside legacy Hadoop APIs  
3. **Abstraction Layers**: Configuration and I/O abstractions enable Hadoop-free operation
4. **Bundle Strategy**: `parquet-hadoop-bundle` already creates Hadoop-free JARs of core components

**Migration Path Available:**
1. **Existing Alternatives**: LocalInputFile/OutputFile for non-Hadoop environments
2. **Builder Patterns**: Modern APIs favor InputFile/OutputFile over Hadoop Path
3. **Scope Management**: Hadoop dependencies already use "provided" scope
4. **Exclusion Patterns**: Consistent SLF4J/logging exclusions across all Hadoop deps

## Historical Context (from spec.md)

**Problem Statement:**
- Hadoop dependencies add 500-600MB to every jar
- Prevents embedding in lightweight services
- Creates dangerous classpath conflicts

**Referenced Workaround:**
- Blog post: https://blakesmith.me/2024/10/05/how-to-use-parquet-java-without-hadoop.html
- Apache recognition: PARQUET-1822 in upstream project

**Testing Requirements:**
- Phase 1: `mvn clean test` compilation and test execution
- Phase 2: `maven dependency tree` analysis to verify no Hadoop dependencies
- Jar size verification with `du -h`

## Open Questions

1. **Thrift Builder Implementation**: Should ThriftParquetWriter follow the exact pattern of AvroParquetWriter.Builder with deprecated constructors?

2. **Scope vs Exclusion Strategy**: Should Hadoop dependencies be completely excluded via Maven exclusions, or continue using "provided" scope?

3. **Backward Compatibility**: How to handle existing code that relies on Hadoop Path constructors in format-specific writers?

4. **Testing Strategy**: What's the best approach to test both Hadoop-dependent and Hadoop-free code paths?

5. **Bundle Distribution**: Should the solution create new artifacts, or modify existing ones?