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

# Source Java environment setup if available
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ENV_SCRIPT="$SCRIPT_DIR/../hack/env.sh"
if [ -f "$ENV_SCRIPT" ]; then
    source "$ENV_SCRIPT"
    cd "$SCRIPT_DIR"  # Return to test-app directory
fi

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Run command silently, show output only on failure
run_silent() {
    local description="$1"
    local command="$2"
    
    local tmp_file=$(mktemp)
    if eval "$command" > "$tmp_file" 2>&1; then
        printf "  ${GREEN}✓${NC} %s\n" "$description"
        rm -f "$tmp_file"
        return 0
    else
        local exit_code=$?
        printf "  ${RED}✗${NC} %s\n" "$description"
        printf "${RED}Command failed: %s${NC}\n" "$command"
        cat "$tmp_file"
        rm -f "$tmp_file"
        return $exit_code
    fi
}

PHASE=${1:-"Baseline"}
echo "=== Phase $PHASE: Test Application Verification ==="

# Build the test app
run_silent "Building test application" "mvn clean package"

# Check jar size
JAR_SIZE=$(du -sh target/hadoop-free-test-*.jar | cut -f1)
echo "Shaded JAR size: $JAR_SIZE"

# Check dependencies
echo "Checking for Hadoop dependencies:"
dep_tmp_file=$(mktemp)
if mvn dependency:tree > "$dep_tmp_file" 2>&1; then
    printf "  ${GREEN}✓${NC} %s\n" "Generated dependency tree"
    HADOOP_COUNT=$(grep -c hadoop "$dep_tmp_file" || true)
    if [ $HADOOP_COUNT -gt 0 ]; then
        echo "Found $HADOOP_COUNT Hadoop dependencies:"
        grep hadoop "$dep_tmp_file" | head -10
    else
        echo "NO HADOOP DEPENDENCIES FOUND!"
    fi
else
    printf "  ${RED}✗${NC} %s\n" "Failed to generate dependency tree"
    cat "$dep_tmp_file"
fi
rm -f "$dep_tmp_file"

# Run the test
echo "Running test application..."
java -cp target/hadoop-free-test-*.jar org.apache.parquet.test.HadoopFreeTest

echo "=== Phase $PHASE verification complete ==="