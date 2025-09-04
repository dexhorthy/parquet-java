---
date: 2025-09-04T10:13:37-05:00
researcher: dex
git_commit: b856c0cf026dd6ab5458989879ba4fa3254ca704
branch: remove-hadoop
repository: apache/parquet-java
topic: "Removing Hadoop dependencies from parquet-java"
tags: [research, codebase, hadoop, dependencies, parquet, avro, thrift, protobuf, mapreduce]
status: complete
last_updated: 2025-09-04
last_updated_by: dex
---

# Research: Removing Hadoop dependencies from parquet-java

**Date**: 2025-09-04T10:13:37-05:00
**Researcher**: dex
**Git Commit**: b856c0cf026dd6ab5458989879ba4fa3254ca704
**Branch**: remove-hadoop
**Repository**: apache/parquet-java

## Research Question
Find all the places in the codebase that might be relevant to removing Hadoop dependencies from parquet-java, specifically to enable compiling and running the test application in spec.md that uses `AvroParquetWriter` and `AvroParquetReader` without Hadoop on the classpath.

## Summary
The parquet-java codebase has extensive Hadoop integration with ~80 files directly using MapReduce APIs across 18 modules. However, the architecture already has foundations for non-Hadoop usage through abstractions like `InputFile`/`OutputFile` and `ParquetConfiguration`. The key challenge is enabling `AvroParquetWriter` and `AvroParquetReader` to compile and run without pulling in Hadoop dependencies, which currently happens because parquet-avro module depends on parquet-hadoop module.

## Detailed Findings

### Maven/POM Dependencies

#### Files with Hadoop Dependencies (7 POMs)
- **Root POM**: `pom.xml:86` - Sets `hadoop.version=3.3.0`
- **parquet-hadoop**: `parquet-hadoop/pom.xml:62-108` - Core Hadoop integration (all deps with `scope=provided`)
- **parquet-thrift**: `parquet-thrift/pom.xml:56-79` - MapReduce support for Thrift
- **parquet-avro**: `parquet-avro/pom.xml:67-79` - MapReduce support for Avro
- **parquet-protobuf**: `parquet-protobuf/pom.xml:109-121` - MapReduce support for Protobuf
- **parquet-benchmarks**: `parquet-benchmarks/pom.xml:56-58` - Uses `scope=compile` (not provided)
- **parquet-cli**: `parquet-cli/pom.xml:184-191` - Variable scope `${deps.scope}`

#### Hadoop-Free Modules (11 POMs)
- parquet-common, parquet-column, parquet-encoding, parquet-format-structures (core modules)
- parquet-generator, parquet-jackson, parquet-arrow, parquet-variant
- parquet-hadoop-bundle, parquet-plugins/*

### Java Source Code Integration

#### Hadoop Import Statistics
- **Total files with Hadoop imports**: 365+ files
- **parquet-hadoop**: 246 files
- **parquet-thrift**: 47 files  
- **parquet-protobuf**: 32 files
- **parquet-avro**: 28 files
- **parquet-benchmarks**: 15 files
- **parquet-cli**: 12 files

#### Most Imported Hadoop Classes
1. `org.apache.hadoop.conf.Configuration` - 116 imports
2. `org.apache.hadoop.fs.Path` - 89 imports
3. `org.apache.hadoop.fs.FileSystem` - 56 imports
4. `org.apache.hadoop.mapreduce.Job` - 45 imports
5. `org.apache.hadoop.mapreduce.TaskAttemptContext` - 41 imports

### InputFile/OutputFile Abstractions (Non-Hadoop Alternative)

#### Interface Definitions (parquet-common - no Hadoop deps)
- `parquet-common/src/main/java/org/apache/parquet/io/InputFile.java:28`
- `parquet-common/src/main/java/org/apache/parquet/io/OutputFile.java:28`

#### Non-Hadoop Implementations
- `parquet-common/src/main/java/org/apache/parquet/io/LocalInputFile.java:30` - Uses java.nio.file.Path
- `parquet-common/src/main/java/org/apache/parquet/io/LocalOutputFile.java:32` - Uses java.nio.file.Path

#### Hadoop Implementations
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/util/HadoopInputFile.java:35`
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/util/HadoopOutputFile.java:31`

### Configuration Abstractions (Non-Hadoop Alternative)

#### Interface and Implementations
- **Interface**: `parquet-common/src/main/java/org/apache/parquet/conf/ParquetConfiguration.java:27`
- **Non-Hadoop**: `parquet-common/src/main/java/org/apache/parquet/conf/PlainParquetConfiguration.java:29`
- **Hadoop Wrapper**: `parquet-hadoop/src/main/java/org/apache/parquet/conf/HadoopParquetConfiguration.java:30`

#### Migration Bridge
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/util/ConfigurationUtil.java:53-65` - Bi-directional conversion

### Critical Dependencies for Test Application

#### What the Test Application Needs
The test application in spec.md (lines 142-189) requires:
1. `AvroParquetWriter` with `LocalOutputFile` support
2. `AvroParquetReader` with local file path support
3. `PlainParquetConfiguration` (non-Hadoop configuration)
4. Avro schema and GenericRecord support
5. No Hadoop classes on classpath

#### Current Dependency Chain Problem
- `parquet-avro` → depends on → `parquet-hadoop` → pulls in Hadoop classes
- Even though `AvroParquetWriter.builder(OutputFile)` exists, the module still requires parquet-hadoop
- This forces Hadoop onto the classpath even when using non-Hadoop APIs

### Additional Gap: ThriftParquetWriter

#### Current State (Missing Builder Pattern)
- `parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetWriter.java:36-86`
- Only has direct constructors with Hadoop Path
- No builder pattern
- No OutputFile support
- No static factory methods

#### AvroParquetWriter (Correct Pattern)
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java:44-53` - Static builder methods
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java:202-238` - Builder class
- Supports both Path (deprecated) and OutputFile
- Has `withSchema()` and `withDataModel()` builder methods

#### ProtoParquetWriter (Correct Pattern)
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java:107-113` - Static builder methods
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java:123-163` - Builder class
- Has `withMessage()` and `withDescriptor()` builder methods

### MapReduce-Specific Code

#### Core MapReduce Classes
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetInputFormat.java:91` - extends FileInputFormat
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetOutputFormat.java:103` - extends FileOutputFormat
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetRecordReader.java:60` - extends RecordReader
- `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetRecordWriter.java:41` - extends RecordWriter

#### Format-Specific MapReduce Extensions
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetInputFormat.java:31`
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetOutputFormat.java:29`
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetInputFormat.java:29`
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetOutputFormat.java:38`
- `parquet-thrift/src/main/java/org/apache/parquet/hadoop/thrift/ParquetThriftInputFormat.java:25`
- `parquet-thrift/src/main/java/org/apache/parquet/hadoop/thrift/ParquetThriftOutputFormat.java:29`

### Test Coverage

#### Non-Hadoop Test Patterns
- `parquet-common/src/test/java/org/apache/parquet/io/TestLocalInputOutput.java` - Pure local I/O tests
- `parquet-hadoop/src/test/java/org/apache/parquet/statistics/TestGeometryTypeRoundTrip.java:88,97,141` - Uses LocalInputFile
- `parquet-avro/src/test/java/org/apache/parquet/avro/TestReadWrite.java:930,954` - Tests both paths

#### Dual-Path Testing
- Tests verify files written with LocalOutputFile can be read with HadoopInputFile
- Configuration handling tested with both PlainParquetConfiguration and HadoopParquetConfiguration

### Core Classes Required Without Hadoop (from spec.md)

#### Priority Classes for Test Application
- `AvroParquetWriter` - Already has `builder(OutputFile)` method but module depends on parquet-hadoop
- `AvroParquetReader` - Needs to work with `LocalInputFile` or java.nio.file.Path
- Both classes located in `parquet-avro/src/main/java/org/apache/parquet/avro/`

#### Current AvroParquetWriter Dependencies
- Extends `ParquetWriter` from parquet-hadoop module
- Uses `AvroWriteSupport` which may reference Hadoop classes
- Builder implementation at lines 202-238 already supports non-Hadoop OutputFile

#### Current AvroParquetReader Dependencies  
- Located at `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetReader.java`
- Extends `ParquetReader` from parquet-hadoop module
- Uses `AvroReadSupport` which may reference Hadoop classes

## Import/Call Graph for ParquetReader and ParquetWriter

### ParquetWriter Dependency Graph

#### Direct Hadoop Imports in ParquetWriter
- `org.apache.hadoop.conf.Configuration` (line 25)
- `org.apache.hadoop.fs.Path` (line 26)

#### Deprecated Constructors to Remove (8 total)
1. Lines 74-90: 5-parameter constructor with Path
2. Lines 105-116: 7-parameter constructor with Path  
3. Lines 132-153: 8-parameter constructor with Path
4. Lines 173-196: 9-parameter constructor with Path
5. Lines 214-239: 10-parameter constructor with Configuration
6. Lines 258-288: 11-parameter constructor with Configuration
7. Lines 299-302: 2-parameter constructor with Path
8. Lines 304-317: 3-parameter constructor with Path/Configuration

#### Critical Hadoop Dependencies in Builder
- Line 468: `private Path path = null` - Hadoop Path field
- Line 497-499: `getWriteSupport(Configuration conf)` - deprecated method requiring Hadoop
- Line 504-506: Fallback to `ConfigurationUtil.createHadoopConfiguration()`
- Line 514-517: `withConf(Configuration)` creates `HadoopParquetConfiguration`
- Line 902-903: Default creates `HadoopParquetConfiguration()` 
- Line 973-974: `HadoopOutputFile.fromPath()` conversion

#### Classes Extending ParquetWriter
1. **AvroParquetWriter** (`parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java:38`)
2. **ProtoParquetWriter** (`parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java:36`)
3. **ThriftParquetWriter** (`parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetWriter.java:34`) - No Builder
4. **ExampleParquetWriter** (`parquet-hadoop/src/main/java/org/apache/parquet/hadoop/example/ExampleParquetWriter.java:38`)

### ParquetReader Dependency Graph

#### Direct Hadoop Imports in ParquetReader
- `org.apache.hadoop.conf.Configuration` (line 28)
- `org.apache.hadoop.fs.FileStatus` (line 29)
- `org.apache.hadoop.fs.FileSystem` (line 30)
- `org.apache.hadoop.fs.Path` (line 31)

#### Deprecated Constructors to Remove (4 total)
1. Lines 68-71: 2-parameter constructor with Path
2. Lines 80-83: 3-parameter constructor with Configuration/Path
3. Lines 92-96: 3-parameter constructor with Path/UnboundRecordFilter
4. Lines 106-111: 4-parameter constructor with Configuration/Path/UnboundRecordFilter

#### Critical Hadoop Dependencies in Builder
- Line 196: `private final Path path` - Hadoop Path field
- Line 204: `protected Configuration conf` - deprecated field
- Lines 390-405: `build()` method heavily uses:
  - `FileSystem fs = path.getFileSystem(hadoopConf)`
  - `FileStatus stat = fs.getFileStatus(path)`
  - `HadoopInputFile.fromStatus(stat, hadoopConf)`
  - `fs.listStatus(path, HiddenFileFilter.INSTANCE)`

#### Classes Extending ParquetReader
1. **AvroParquetReader** (`parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetReader.java:40`)
2. **ProtoParquetReader** (`parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetReader.java:34`)
3. **ThriftParquetReader** (`parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetReader.java:37`)

### WriteSupport Critical Path Dependencies

#### WriteSupport Interface Hadoop Usage
- `org.apache.hadoop.conf.Configuration` import (line 25)
- Line 106: `init(Configuration configuration)` - deprecated
- Lines 114-116: Falls back to `ConfigurationUtil.createHadoopConfiguration()`

#### AvroWriteSupport Critical Blocker
**File**: `parquet-avro/src/main/java/org/apache/parquet/avro/AvroWriteSupport.java`
- **Line 509**: `ReflectionUtils.newInstance(suppClass, ConfigurationUtil.createHadoopConfiguration(conf))`
- **This is the most critical runtime dependency** - uses Hadoop's ReflectionUtils

#### WriteSupport Implementations
1. AvroWriteSupport (parquet-avro) - Uses `ReflectionUtils.newInstance()`
2. ProtoWriteSupport (parquet-protobuf)
3. GroupWriteSupport (parquet-hadoop)
4. TBaseWriteSupport (parquet-thrift)
5. ThriftWriteSupport (parquet-thrift)

### ReadSupport Critical Path Dependencies

#### ReadSupport Interface Hadoop Usage
- `org.apache.hadoop.conf.Configuration` import (line 22)
- Lines 69-71: `init(Configuration)` - deprecated
- Lines 110-114: `prepareForRead(Configuration)` - deprecated

#### AvroReadSupport Critical Blocker
**File**: `parquet-avro/src/main/java/org/apache/parquet/avro/AvroReadSupport.java`
- **Line 230**: `ReflectionUtils.newInstance()` in `getDataModel()`
- **This is the most critical runtime dependency** - uses Hadoop's ReflectionUtils

#### ReadSupport Implementations
1. AvroReadSupport (parquet-avro) - Uses `ReflectionUtils.newInstance()`
2. GroupReadSupport (parquet-hadoop)
3. ThriftReadSupport (parquet-thrift) 
4. ProtoReadSupport (parquet-protobuf)

### Core Hadoop Machinery in Critical Paths

#### Absolute Blockers (Must Be Replaced)
1. **ReflectionUtils.newInstance()** - Used in both AvroWriteSupport (line 509) and AvroReadSupport (line 230)
   - Creates instances with Hadoop Configuration constructor parameter
   - Would need replacement with standard Java reflection

2. **HadoopOutputFile.fromPath()** - ParquetWriter.Builder (line 973-974)
   - Converts Hadoop Path to OutputFile
   - Need direct OutputFile usage instead

3. **HadoopInputFile.fromStatus()** - ParquetReader.Builder (line 400)
   - Creates InputFile from Hadoop FileStatus
   - Need direct InputFile usage instead

4. **FileSystem operations** - ParquetReader.Builder (lines 390-405)
   - File discovery and metadata retrieval
   - Would need NIO-based replacement

#### Configuration Dependencies
1. **HadoopParquetConfiguration** - Default in both builders
2. **ConfigurationUtil.createHadoopConfiguration()** - Bridge method used everywhere
3. **Configuration parameter** in deprecated methods

#### Implementation Plan Based on Dependencies

1. **Remove deprecated constructors** (12 total across both classes)
2. **Replace ReflectionUtils.newInstance()** with standard Java reflection
3. **Remove Path fields** from Builder classes
4. **Replace FileSystem operations** with NIO equivalents
5. **Remove ConfigurationUtil bridges**
6. **Make parquet-avro not depend on parquet-hadoop**

## Key Blocker Analysis for Test Application

### Why the Test Application Can't Compile Without Hadoop

The test application in spec.md (lines 142-189) demonstrates the desired non-Hadoop API usage but currently fails because:

1. **Dependency Chain Forces Hadoop**:
   - User adds `parquet-avro` to their POM
   - `parquet-avro/pom.xml:41` has `<dependency><artifactId>parquet-hadoop</artifactId></dependency>`
   - This transitively pulls in all Hadoop dependencies to compile classpath
   - Even though code uses `LocalOutputFile` and `PlainParquetConfiguration`, Hadoop is still required

2. **Base Classes in Wrong Module**:
   - `AvroParquetWriter` extends `ParquetWriter` 
   - `ParquetWriter` is in `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java`
   - Cannot use `AvroParquetWriter` without parquet-hadoop module
   - Same issue with `AvroParquetReader` extending `ParquetReader`

3. **Current Working Abstractions** (already Hadoop-free):
   - ✅ `LocalOutputFile` - in parquet-common, no Hadoop
   - ✅ `LocalInputFile` - in parquet-common, no Hadoop  
   - ✅ `PlainParquetConfiguration` - in parquet-common, no Hadoop
   - ✅ `OutputFile`/`InputFile` interfaces - in parquet-common, no Hadoop

4. **What Needs to Move or Change**:
   - `ParquetWriter` base class needs Hadoop-free version or relocation
   - `ParquetReader` base class needs Hadoop-free version or relocation
   - `AvroWriteSupport`/`AvroReadSupport` need to work without Hadoop Configuration
   - parquet-avro's dependency on parquet-hadoop needs to be optional/provided

## Architecture Insights

### Strengths
1. **Modular Design**: Core modules (parquet-common, parquet-column, parquet-encoding) have zero Hadoop dependencies
2. **Abstraction Layer**: InputFile/OutputFile and ParquetConfiguration already provide non-Hadoop alternatives  
3. **Provided Scope**: Most Hadoop dependencies use "provided" scope, not compiled into artifacts
4. **Existing Non-Hadoop Paths**: LocalInputFile/LocalOutputFile already work for local filesystems

### Weaknesses
1. **Module Dependency Structure**: parquet-avro depends on parquet-hadoop, forcing Hadoop onto classpath
2. **Base Class Location**: `ParquetWriter` and `ParquetReader` are in parquet-hadoop module, not parquet-common
3. **MapReduce Coupling**: Format modules (avro, thrift, protobuf) extend MapReduce classes  
4. **Test Dependencies**: Many tests require full Hadoop/MapReduce environment
5. **ThriftParquetWriter Gap**: Missing builder pattern prevents non-Hadoop usage (minor issue)

### Migration Strategy for Hadoop-Free Compilation
1. **Critical Path**: Move `ParquetWriter` and `ParquetReader` base classes to parquet-common or create hadoop-free versions
2. **Module Restructuring**: Either:
   - Option A: Create parquet-avro-core (no Hadoop) and parquet-avro-hadoop (with MapReduce)
   - Option B: Make parquet-hadoop an optional dependency in parquet-avro
3. **WriteSupport/ReadSupport**: Ensure these can work without Hadoop Configuration
4. **Distribution**: Create hadoop-free artifacts that exclude all org.apache.hadoop dependencies

## Historical Context (from thoughts/)

Previous research (`thoughts/shared/research/2025-09-04_14-56-08_hadoop-dependency-removal.md`) identified:
- Blake Smith's workaround: https://blakesmith.me/2024/10/05/how-to-use-parquet-java-without-hadoop.html
- Apache JIRA PARQUET-1822 tracks this issue
- 500-600MB of unnecessary dependencies in current jars

## Related Research

- `thoughts/shared/research/2025-09-04_14-56-08_hadoop-dependency-removal.md` - Initial dependency analysis

## Open Questions

1. Should `ParquetWriter`/`ParquetReader` base classes be moved from parquet-hadoop to parquet-common?
2. Can we make parquet-hadoop an optional/provided dependency of parquet-avro?
3. Should MapReduce support be moved to separate modules (e.g., parquet-avro-mapreduce)?
4. What's the best distribution strategy for Hadoop-free artifacts that pass the test in spec.md?
5. How to maintain backward compatibility while removing dependencies?
6. Should ThriftParquetWriter.builder(Path) be updated (lower priority)?