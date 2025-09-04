#!/bin/bash
#
# Licensed to the Apache Software Foundation (ASF) under one
# or more contributor license agreements.  See the NOTICE file
# distributed with this work for additional information
# regarding copyright ownership.  The ASF licenses this file
# to you under the Apache License, Version 2.0 (the
# "License"); you may not use this file except in compliance
# with the License.  You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing,
# software distributed under the License is distributed on an
# "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
# KIND, either express or implied.  See the License for the
# specific language governing permissions and limitations
# under the License.
#

set -e

PHASE=${1:-"Baseline"}
echo "=== Phase $PHASE: Test Application Verification ==="

# Build the test app
mvn clean package

# Check jar size
JAR_SIZE=$(du -sh target/hadoop-free-test-*.jar | cut -f1)
echo "Shaded JAR size: $JAR_SIZE"

# Check dependencies
echo "Checking for Hadoop dependencies:"
HADOOP_COUNT=$(mvn dependency:tree | grep -c hadoop || true)
if [ $HADOOP_COUNT -gt 0 ]; then
    echo "Found $HADOOP_COUNT Hadoop dependencies:"
    mvn dependency:tree | grep hadoop | head -10
else
    echo "NO HADOOP DEPENDENCIES FOUND!"
fi

# Run the test
echo "Running test application..."
java -cp target/hadoop-free-test-*.jar org.apache.parquet.test.HadoopFreeTest

echo "=== Phase $PHASE verification complete ==="