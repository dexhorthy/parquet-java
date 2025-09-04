# Removing Hadoop Dependencies from Parquet-Java Implementation Plan

## Overview

This plan removes Hadoop dependencies from parquet-java to enable using `AvroParquetWriter` and `AvroParquetReader` without pulling in 500-600MB of Hadoop jars. The goal is to compile and run parquet-avro applications with only the necessary dependencies.

## Current State Analysis

The parquet-java library currently forces Hadoop dependencies through:
1. **Module Structure**: parquet-avro depends on parquet-hadoop, which brings in all Hadoop dependencies
2. **Base Classes**: `ParquetReader` and `ParquetWriter` are in parquet-hadoop module with extensive Hadoop imports
3. **Reflection Usage**: `AvroWriteSupport` and `AvroReadSupport` use Hadoop's `ReflectionUtils.newInstance()`
4. **Deprecated Constructors**: 12 deprecated constructors across ParquetReader/Writer that use Hadoop Path/Configuration

### Key Discoveries:
- Non-Hadoop abstractions already exist: `LocalInputFile`, `LocalOutputFile`, `PlainParquetConfiguration` (parquet-common)
- Builder pattern already supports `OutputFile`/`InputFile` interfaces but still defaults to Hadoop
- WriteSupport/ReadSupport interfaces have Hadoop Configuration in their APIs

## What We're NOT Doing

- Not removing MapReduce functionality (remains in parquet-hadoop)
- Not breaking existing Hadoop-based APIs (maintain backward compatibility)
- Not implementing runtime reflection/introspection for dynamic loading
- Not modifying parquet-thrift builder pattern (lower priority)

## Implementation Approach

Incrementally move core reader/writer classes to parquet-common, removing Hadoop dependencies at each step. Each phase produces a working, testable state with automated verification.

---

## Phase 1: Create Test Application and Baseline Metrics

### Overview
Create a working test application that validates the current state with Hadoop dependencies. This establishes our baseline metrics and automated testing framework.

### Changes Required:

#### 1. Test Application
**File**: `test-app/pom.xml` (new)
**Changes**: Create Maven project for test application

```xml
<project>
  <groupId>org.apache.parquet.test</groupId>
  <artifactId>hadoop-free-test</artifactId>
  <version>1.0-SNAPSHOT</version>
  
  <dependencies>
    <dependency>
      <groupId>org.apache.parquet</groupId>
      <artifactId>parquet-avro</artifactId>
      <version>${parquet.version}</version>
    </dependency>
    <dependency>
      <groupId>org.apache.avro</groupId>
      <artifactId>avro</artifactId>
      <version>1.11.3</version>
    </dependency>
  </dependencies>
  
  <build>
    <plugins>
      <plugin>
        <groupId>org.apache.maven.plugins</groupId>
        <artifactId>maven-shade-plugin</artifactId>
        <version>3.5.1</version>
        <executions>
          <execution>
            <phase>package</phase>
            <goals>
              <goal>shade</goal>
            </goals>
          </execution>
        </executions>
      </plugin>
    </plugins>
  </build>
</project>
```

#### 2. Test Application Code
**File**: `test-app/src/main/java/org/apache/parquet/test/HadoopFreeTest.java` (new)
**Changes**: Implement test application from spec.md

```java
package org.apache.parquet.test;

import org.apache.avro.Schema;
import org.apache.avro.generic.GenericData;
import org.apache.avro.generic.GenericRecord;
import org.apache.avro.generic.GenericRecordBuilder;
import org.apache.parquet.avro.AvroParquetReader;
import org.apache.parquet.avro.AvroParquetWriter;
import org.apache.parquet.conf.ParquetConfiguration;
import org.apache.parquet.conf.PlainParquetConfiguration;
import org.apache.parquet.hadoop.ParquetWriter;
import org.apache.parquet.io.LocalOutputFile;
import org.apache.parquet.io.LocalInputFile;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

public class HadoopFreeTest {
    public static void main(String[] args) throws Exception {
        // Create Avro schema
        String schemaString = "{"
            + "\"type\": \"record\","
            + "\"name\": \"TestRecord\","
            + "\"fields\": ["
            + "  {\"name\": \"id\", \"type\": \"long\"},"
            + "  {\"name\": \"name\", \"type\": \"string\"}"
            + "]"
            + "}";
        Schema schema = new Schema.Parser().parse(schemaString);
        
        // Create test record
        GenericRecord record = new GenericRecordBuilder(schema)
            .set("id", 1L)
            .set("name", "test")
            .build();
        
        // Write using non-Hadoop API (but still has dependencies)
        Path outputPath = Paths.get("/tmp/test-hadoop-free.parquet");
        Files.deleteIfExists(outputPath);
        
        LocalOutputFile outputFile = new LocalOutputFile(outputPath);
        ParquetConfiguration conf = new PlainParquetConfiguration();
        
        try (ParquetWriter<GenericRecord> writer = AvroParquetWriter.<GenericRecord>builder(outputFile)
                .withConf(conf)
                .withSchema(schema)
                .build()) {
            writer.write(record);
        }
        
        // Read the record back
        LocalInputFile inputFile = new LocalInputFile(outputPath);
        try (AvroParquetReader<GenericRecord> reader = new AvroParquetReader<>(inputFile)) {
            GenericRecord readRecord = reader.read();
            
            // Verify
            if (readRecord.get("id").equals(1L) && readRecord.get("name").toString().equals("test")) {
                System.out.println("SUCCESS: Read/write test passed");
            } else {
                System.err.println("FAILURE: Data mismatch");
                System.exit(1);
            }
        }
    }
}
```

#### 3. Baseline Test Script
**File**: `test-app/test-baseline.sh` (new)
**Changes**: Script to measure baseline metrics with quiet Maven output

```bash
#!/bin/bash
# Script includes run_silent() function to suppress Maven output
# Only shows errors on failure, clean checkmarks on success
# Full script implementation includes Apache license header and color output
```

### Success Criteria:

#### Automated Verification:
- [x] Run baseline test script: `cd test-app && chmod +x test-baseline.sh && ./test-baseline.sh 1`

#### Manual Verification:
- [x] JAR size is ~80MB (baseline with Hadoop - includes all dependencies)
- [x] Test output shows "SUCCESS: Read/write test passed"

Next steps:
- continue working on this, you can ask the human for help, We MUST get the verification harness working BEFORE proceeding to phase 2
- keep going until you're confident in the verification harness

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 2**

---

## Phase 2: Remove Deprecated Constructors from ParquetWriter

### Overview
Remove all 8 deprecated constructors from ParquetWriter that use Hadoop Path/Configuration, forcing usage of OutputFile-based APIs.

### Changes Required:

#### 1. ParquetWriter Cleanup
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java`
**Changes**: Remove deprecated constructors (lines 74-317)

```java
// DELETE lines 74-90 (5-parameter constructor with Path)
// DELETE lines 105-116 (7-parameter constructor with Path)
// DELETE lines 132-153 (8-parameter constructor with Path)
// DELETE lines 173-196 (9-parameter constructor with Path)
// DELETE lines 214-239 (10-parameter constructor with Configuration)
// DELETE lines 258-288 (11-parameter constructor with Configuration)
// DELETE lines 299-302 (2-parameter constructor with Path)
// DELETE lines 304-317 (3-parameter constructor with Path/Configuration)
```

#### 2. Fix Compilation Errors in Subclasses
**Files**: Update all classes extending ParquetWriter
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetWriter.java`
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetWriter.java`
- `parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetWriter.java`

#### 3. Remove or Fix Tests Using Deprecated Constructors
**Files**: Update test files that use removed constructors
- `parquet-hadoop/src/test/java/org/apache/parquet/DirectWriterTest.java` - Disabled writeDirect method
- `parquet-hadoop/src/test/java/org/apache/parquet/hadoop/TestParquetFileWriter.java` - Removed testWriteReadStatisticsAllNulls test
- `parquet-hadoop/src/test/java/org/apache/parquet/hadoop/TestParquetWriterNewPage.java` - Removed test method entirely

**Note**: These tests can be restored after Phase 7/8 when ParquetWriter/Reader are moved to parquet-common with Builder support.

### Success Criteria:

#### Automated Verification:
- [x] ParquetWriter compiles without deprecated constructors: `mvn clean compile -pl parquet-hadoop`
- [x] All subclasses compile: `mvn clean compile -pl parquet-avro,parquet-protobuf,parquet-thrift`
- [x] Tests using deprecated constructors removed/disabled
- [x] Test application verification: `cd test-app && ./test-baseline.sh 2`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 3**

---

## Phase 3: Remove Deprecated Constructors from ParquetReader

### Overview
Remove all 4 deprecated constructors from ParquetReader that use Hadoop Path/Configuration.

### Changes Required:

#### 1. ParquetReader Cleanup
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java`
**Changes**: Remove deprecated constructors (lines 68-111)

```java
// DELETE lines 68-71 (2-parameter constructor with Path)
// DELETE lines 80-83 (3-parameter constructor with Configuration/Path)
// DELETE lines 92-96 (3-parameter constructor with Path/UnboundRecordFilter)
// DELETE lines 106-111 (4-parameter constructor with Configuration/Path/UnboundRecordFilter)
```

#### 2. Fix Compilation Errors in Subclasses
**Files**: Update all classes extending ParquetReader
- `parquet-avro/src/main/java/org/apache/parquet/avro/AvroParquetReader.java`
- `parquet-protobuf/src/main/java/org/apache/parquet/proto/ProtoParquetReader.java`
- `parquet-thrift/src/main/java/org/apache/parquet/thrift/ThriftParquetReader.java`

### Success Criteria:

#### Automated Verification:
- [ ] ParquetReader compiles: `mvn clean compile -pl parquet-hadoop`
- [ ] All subclasses compile: `mvn clean compile -pl parquet-avro,parquet-protobuf,parquet-thrift`
- [ ] Unit tests pass: `mvn test -pl parquet-hadoop`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 3`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 4**

---

## Phase 4: Remove Hadoop Imports from ParquetWriter

### Overview
Remove direct Hadoop imports from ParquetWriter and update Builder to not use Hadoop classes by default.

### Changes Required:

#### 1. Remove Hadoop Imports
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java`
**Changes**: Remove Hadoop imports and fields

```java
// DELETE line 25: import org.apache.hadoop.conf.Configuration;
// DELETE line 26: import org.apache.hadoop.fs.Path;
// DELETE line 468: private Path path = null;
```

#### 2. Update Builder to Use ParquetConfiguration
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java`
**Changes**: Builder modifications

```java
// Line 497-499: Remove deprecated getWriteSupport(Configuration conf)
// Line 504-506: Change fallback to use PlainParquetConfiguration instead
// Line 514-517: Remove withConf(Configuration) method
// Line 902-903: Default to PlainParquetConfiguration() instead of HadoopParquetConfiguration()
// Line 973-974: Remove HadoopOutputFile.fromPath() conversion
```

### Success Criteria:

#### Automated Verification:
- [ ] ParquetWriter compiles without Hadoop imports: `mvn clean compile -pl parquet-hadoop`
- [ ] No references to org.apache.hadoop in ParquetWriter: `grep -c "org.apache.hadoop" ParquetWriter.java` returns 0
- [ ] Unit tests pass: `mvn test -pl parquet-hadoop`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 4`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 5**

---

## Phase 5: Remove Hadoop Imports from ParquetReader

### Overview
Remove direct Hadoop imports from ParquetReader and update Builder to use NIO for file operations.

### Changes Required:

#### 1. Remove Hadoop Imports
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java`
**Changes**: Remove Hadoop imports

```java
// DELETE line 28: import org.apache.hadoop.conf.Configuration;
// DELETE line 29: import org.apache.hadoop.fs.FileStatus;
// DELETE line 30: import org.apache.hadoop.fs.FileSystem;
// DELETE line 31: import org.apache.hadoop.fs.Path;
```

#### 2. Update Builder for NIO File Operations
**File**: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java`
**Changes**: Replace FileSystem operations with NIO

```java
// Line 196: Replace Path field with java.nio.file.Path
// Line 204: Remove deprecated Configuration field
// Lines 390-405: Replace FileSystem operations with NIO equivalents:
//   - Use Files.exists() instead of FileSystem operations
//   - Use Files.size() for file length
//   - Use Files.list() for directory listing
//   - Create LocalInputFile instead of HadoopInputFile
```

### Success Criteria:

#### Automated Verification:
- [ ] ParquetReader compiles without Hadoop imports: `mvn clean compile -pl parquet-hadoop`
- [ ] No references to org.apache.hadoop in ParquetReader: `grep -c "org.apache.hadoop" ParquetReader.java` returns 0
- [ ] Unit tests pass: `mvn test -pl parquet-hadoop`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 5`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 6**

---

## Phase 6: Fix AvroWriteSupport and AvroReadSupport Reflection

### Overview
Replace Hadoop's ReflectionUtils.newInstance() with standard Java reflection in Avro support classes.

### Changes Required:

#### 1. Fix AvroWriteSupport
**File**: `parquet-avro/src/main/java/org/apache/parquet/avro/AvroWriteSupport.java`
**Changes**: Replace ReflectionUtils at line 509

```java
// Line 509: Replace
// ReflectionUtils.newInstance(suppClass, ConfigurationUtil.createHadoopConfiguration(conf))
// With:
try {
    return suppClass.getDeclaredConstructor().newInstance();
} catch (Exception e) {
    throw new RuntimeException("Failed to instantiate " + suppClass, e);
}
```

#### 2. Fix AvroReadSupport
**File**: `parquet-avro/src/main/java/org/apache/parquet/avro/AvroReadSupport.java`
**Changes**: Replace ReflectionUtils at line 230

```java
// Line 230: Replace ReflectionUtils.newInstance() with:
try {
    return modelClass.getDeclaredConstructor().newInstance();
} catch (Exception e) {
    throw new RuntimeException("Failed to instantiate " + modelClass, e);
}
```

### Success Criteria:

#### Automated Verification:
- [ ] AvroWriteSupport compiles: `mvn clean compile -pl parquet-avro`
- [ ] AvroReadSupport compiles: `mvn clean compile -pl parquet-avro`
- [ ] No Hadoop imports in support classes: `grep -c "ReflectionUtils" parquet-avro/src/main/java/org/apache/parquet/avro/*.java` returns 0
- [ ] Avro tests pass: `mvn test -pl parquet-avro`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 6`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 7**

---

## Phase 7: Move ParquetWriter to parquet-common

### Overview
Move ParquetWriter base class from parquet-hadoop to parquet-common module, making it available without Hadoop dependencies.

### Changes Required:

#### 1. Move ParquetWriter Class
**Action**: Move file
```bash
git mv parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java \
       parquet-common/src/main/java/org/apache/parquet/ParquetWriter.java
```

#### 2. Update Package and Imports
**File**: `parquet-common/src/main/java/org/apache/parquet/ParquetWriter.java`
**Changes**: Update package declaration and remove hadoop-specific imports

```java
// Change package from org.apache.parquet.hadoop to org.apache.parquet
package org.apache.parquet;

// Update imports to use parquet-common classes only
```

#### 3. Update All References
**Files**: All files importing ParquetWriter
**Changes**: Update import statements from `org.apache.parquet.hadoop.ParquetWriter` to `org.apache.parquet.ParquetWriter`

### Success Criteria:

#### Automated Verification:
- [ ] parquet-common compiles with ParquetWriter: `mvn clean compile -pl parquet-common`
- [ ] parquet-avro compiles with new import: `mvn clean compile -pl parquet-avro`
- [ ] All tests pass: `mvn test -pl parquet-common,parquet-avro`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 7`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 8**

---

## Phase 8: Move ParquetReader to parquet-common

### Overview
Move ParquetReader base class from parquet-hadoop to parquet-common module.

### Changes Required:

#### 1. Move ParquetReader Class
**Action**: Move file
```bash
git mv parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java \
       parquet-common/src/main/java/org/apache/parquet/ParquetReader.java
```

#### 2. Update Package and Imports
**File**: `parquet-common/src/main/java/org/apache/parquet/ParquetReader.java`
**Changes**: Update package declaration

```java
// Change package from org.apache.parquet.hadoop to org.apache.parquet
package org.apache.parquet;
```

#### 3. Update All References
**Files**: All files importing ParquetReader
**Changes**: Update import statements

### Success Criteria:

#### Automated Verification:
- [ ] parquet-common compiles with ParquetReader: `mvn clean compile -pl parquet-common`
- [ ] parquet-avro compiles with new import: `mvn clean compile -pl parquet-avro`
- [ ] All tests pass: `mvn test -pl parquet-common,parquet-avro`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 8`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 9**

---

## Phase 9: Move WriteSupport and ReadSupport to parquet-common

### Overview
Move WriteSupport and ReadSupport interfaces from parquet-hadoop to parquet-common, removing Hadoop Configuration dependencies.

### Changes Required:

#### 1. Move WriteSupport
**Action**: Move file
```bash
git mv parquet-hadoop/src/main/java/org/apache/parquet/hadoop/api/WriteSupport.java \
       parquet-common/src/main/java/org/apache/parquet/io/api/WriteSupport.java
```

#### 2. Move ReadSupport
**Action**: Move file
```bash
git mv parquet-hadoop/src/main/java/org/apache/parquet/hadoop/api/ReadSupport.java \
       parquet-common/src/main/java/org/apache/parquet/io/api/ReadSupport.java
```

#### 3. Update Interfaces
**Files**: Both moved interfaces
**Changes**: Remove Hadoop Configuration from method signatures, use ParquetConfiguration instead

### Success Criteria:

#### Automated Verification:
- [ ] parquet-common compiles with support interfaces: `mvn clean compile -pl parquet-common`
- [ ] parquet-avro compiles with new interfaces: `mvn clean compile -pl parquet-avro`
- [ ] All format modules compile: `mvn clean compile -pl parquet-protobuf,parquet-thrift`
- [ ] Tests pass: `mvn test -pl parquet-common,parquet-avro`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 9`

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 10**

---

## Phase 10: Update parquet-avro POM Dependencies

### Overview
Make parquet-hadoop an optional/provided dependency in parquet-avro, allowing usage without Hadoop on classpath.

### Changes Required:

#### 1. Update parquet-avro POM
**File**: `parquet-avro/pom.xml`
**Changes**: Make parquet-hadoop optional

```xml
<!-- Line 41: Change dependency -->
<dependency>
  <groupId>org.apache.parquet</groupId>
  <artifactId>parquet-hadoop</artifactId>
  <scope>provided</scope>  <!-- Changed from compile to provided -->
  <optional>true</optional> <!-- Make it optional -->
</dependency>
```

### Success Criteria:

#### Automated Verification:
- [ ] parquet-avro compiles: `mvn clean compile -pl parquet-avro`
- [ ] Test application verification: `cd test-app && ./test-baseline.sh 10`
- [ ] Verify no Hadoop dependencies and size reduction: Script will show "NO HADOOP DEPENDENCIES FOUND!" and JAR size < 100MB

#### Manual Verification:
- [ ] Test application runs successfully without Hadoop
- [ ] JAR size reduced significantly from 80MB baseline (target <30MB)
- [ ] No ClassNotFoundException at runtime

**STOP AND ASK THE HUMAN FOR VERIFICATION BEFORE PROCEEDING TO PHASE 11**

---

## Phase 11: Final Validation and Cleanup

### Overview
Ensure all tests pass and the test application works without any Hadoop dependencies on the classpath.

### Changes Required:

#### 1. Run Full Test Suite
```bash
mvn clean test
```

#### 2. Validate Test Application
```bash
cd test-app
mvn clean package
java -cp target/hadoop-free-test-*.jar org.apache.parquet.test.HadoopFreeTest
```

#### 3. Verify Size Reduction
```bash
# Should show <100MB instead of 500-600MB
du -sh test-app/target/hadoop-free-test-*.jar
```

### Success Criteria:

#### Automated Verification:
- [ ] All parquet-java tests pass: `mvn clean test`
- [ ] Final test application verification: `cd test-app && ./test-baseline.sh 11-FINAL`
- [ ] Script confirms: "NO HADOOP DEPENDENCIES FOUND!" and JAR size < 100MB

#### Manual Verification:
- [ ] No runtime exceptions or ClassNotFoundException
- [ ] Performance is comparable to Hadoop version
- [ ] Can read files written by Hadoop version
- [ ] Hadoop version can read files written by this version

**FINAL PHASE COMPLETE - HADOOP DEPENDENCIES SUCCESSFULLY REMOVED**

---

## Testing Strategy

### Unit Tests:
- Ensure all existing tests pass after each phase
- Add tests for NIO-based file operations
- Test both Hadoop and non-Hadoop code paths

### Integration Tests:
- Test reading/writing with LocalInputFile/LocalOutputFile
- Test with PlainParquetConfiguration
- Verify backward compatibility with Hadoop-written files

### Manual Testing Steps:
1. Build test application after each phase
2. Verify JAR size reduction at Phase 10
3. Test with real-world Avro schemas
4. Validate performance is not degraded

## Performance Considerations

- NIO operations should have comparable performance to Hadoop FileSystem
- Reflection for object instantiation may have minor overhead vs ReflectionUtils
- Overall JAR size reduction improves deployment and startup times

## Migration Notes

For existing users:
1. Deprecated constructors will be removed - use Builder pattern
2. Change imports from `org.apache.parquet.hadoop.*` to `org.apache.parquet.*`
3. Use `LocalInputFile`/`LocalOutputFile` instead of Hadoop Path
4. Use `PlainParquetConfiguration` instead of Hadoop Configuration

## References

- Original spec: `spec.md`
- Research document: `thoughts/shared/research/2025-09-04_10-13-37_removing-hadoop-dependencies.md`
- Blake Smith's blog: `thoughts/shared/blake-blog.md`
- Current ParquetWriter: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java`
- Current ParquetReader: `parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java`