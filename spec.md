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

### Other context - Workaround

There's a current workaround well-documented at https://blakesmith.me/2024/10/05/how-to-use-parquet-java-without-hadoop.html

### Other context - draft branch

There is a branch of 


You can use a `git show` 

### Implementation Steering context

- the thrift writer doesn't have the correct non-deprecated constructors, so to make it usable, it needs to look more like the avro or protobuf writers




