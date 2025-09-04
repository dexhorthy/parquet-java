<!--
  Licensed to the Apache Software Foundation (ASF) under one
  or more contributor license agreements.  See the NOTICE file
  distributed with this work for additional information
  regarding copyright ownership.  The ASF licenses this file
  to you under the Apache License, Version 2.0 (the
  "License"); you may not use this file except in compliance
  with the License.  You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

  Unless required by applicable law or agreed to in writing,
  software distributed under the License is distributed on an
  "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
  KIND, either express or implied.  See the License for the
  specific language governing permissions and limitations
  under the License.
-->

# Removing Hadoop dependencies from parquet-java

### Problem to solve

Today, the Parquet Java cannot be included in an existing jar without pulling in all of the Hadoop dependencies, which adds about 500 or 600 megabytes to every jar and adds a bunch of stuff that is dangerous to have on the classpath.

This is preventing us from embedding it in lots of different places and services that need to be lightweight, have faster deploys, whatever.


### Desired End state

We can ship a jar with parquet that does not have any hadoop dependencies in the classpath, and does not include any hadoop-specific constructors/builders.

#### Testing - Phase 1

Ensure the parquet-java package compiles and runs tests - `mvn clean test`

#### Testing - Phase 2

We'll ship a forked version of the parquet-java jar.

An example POM will look like:

```xml
<dependencies>
  <dependency>
    <groupId>org.apache.parquet</groupId>
    <artifactId>parquet-avro</artifactId>
    <version>${parquet.version}</version>
  </dependency>
</dependencies>
```

Today the avro package brings in parquet-java which bring in hadoop dependencies.

To test, we'll use `du -h` to inspect the size of the jar.

To test, we'll set up a simple POM and we'll run `maven dependency tree` to inspect the dependencies and ensure there are no hadoop dependencies. For example, the following should not be present:

```
  <dependency>
    <groupId>org.apache.hadoop</groupId>
    <artifactId>hadoop-client</artifactId>
    <scope>provided</scope>
  </dependency>
```

```

    <dependency>
      <groupId>org.apache.hadoop</groupId>
      <artifactId>hadoop-common</artifactId>
      <scope>provided</scope>
      <exclusions>
        <exclusion>
          <groupId>org.slf4j</groupId>
          <artifactId>slf4j-api</artifactId>
        </exclusion>
        <exclusion>
          <groupId>org.slf4j</groupId>
          <artifactId>slf4j-log4j12</artifactId>
        </exclusion>
        <exclusion>
          <groupId>org.slf4j</groupId>
          <artifactId>slf4j-reload4j</artifactId>
        </exclusion>
        <exclusion>
          <groupId>ch.qos.logback</groupId>
          <artifactId>logback-core</artifactId>
        </exclusion>
        <exclusion>
          <groupId>ch.qos.logback</groupId>
          <artifactId>logback-classic</artifactId>
        </exclusion>
      </exclusions>
    </dependency>

  <dependency>
      <groupId>org.apache.hadoop</groupId>
      <artifactId>hadoop-mapreduce-client-core</artifactId>
      <scope>provided</scope>
    </dependency>
    <dependency>
      <groupId>org.apache.hadoop</groupId>
      <artifactId>hadoop-annotations</artifactId>
      <version>${hadoop.version}</version>
      <scope>provided</scope>
      <exclusions>
        <exclusion>
          <groupId>jdk.tools</groupId>
          <artifactId>jdk.tools</artifactId>
        </exclusion>
      </exclusions>
    </dependency>
```

We want to be able to use the core parquet-java library without having to pull in hadoop dependencies.

It should still be possible to use parquet with hadoop dependencies as a separate parquet-hadoop module, but that's out of scope for this project.

### Other context - Workaround

There's a current workaround well-documented at https://blakesmith.me/2024/10/05/how-to-use-parquet-java-without-hadoop.html

### Other context - draft branch

There is a branch of 


You can use a `git show` 

### Implementation Steering context

- the thrift writer doesn't have the correct non-deprecated constructors, so to make it usable, it needs to look more like the avro or protobuf writers

There are core Classes we care about being able to use without Hadoop
- `AvroParquetWriter`
- `AvroParquetReader`

A minimal test script should be run after each change to ensure the core classes are still usable 


```java
import org.apache.parquet.conf.ParquetConfiguration;
import org.apache.parquet.conf.PlainParquetConfiguration;
import org.apache.parquet.io.LocalOutputFile;
import java.nio.file.FileSystem;
import java.nio.file.FileSystems;
import java.nio.file.Path;
import java.net.URI;

public static void main(String[] args) throws Exception {
  // create a test schema
  MessageType schema = new MessageType(
    "test",
    new PrimitiveType(REQUIRED, INT64, "id"),
    new PrimitiveType(REQUIRED, STRING, "name")
  );
  
  // create a test record
  GenericRecord record = new GenericRecordBuilder(schema)
    .set("id", 1)
    .set("name", "test")
    .build();
  
  // write the record to a parquet file using modern API without Hadoop dependencies
  final FileSystem fs = FileSystems.getFileSystem(new URI("file", null, "/", null, null));
  final ParquetConfiguration parquetConf = new PlainParquetConfiguration();
  final Path nioOutputPath = fs.getPath("file:///tmp/file.parquet");
  final LocalOutputFile outputFile = new LocalOutputFile(nioOutputPath);
  
  final ParquetWriter<GenericRecord> writer = AvroParquetWriter.<GenericRecord>builder(outputFile)
      .withConf(parquetConf)
      .withSchema(schema)
      .build();
  
  writer.write(record);
  writer.close();
  
  // read the record from the parquet file
  AvroParquetReader<GenericRecord> reader = new AvroParquetReader<>(nioOutputPath);
  GenericRecord readRecord = reader.read();
  
  // verify the record is correct
  assertEquals(readRecord.get("id"), 1);
  assertEquals(readRecord.get("name"), "test");
  
  reader.close();
}
```



