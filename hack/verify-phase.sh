#!/bin/bash
# Phase verification script for the Hadoop removal plan

set -e
source "$(dirname "$0")/env.sh"

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

usage() {
    echo "Usage: $0 <phase-number>"
    echo ""
    echo "Phases:"
    echo "  1  - Baseline test application and metrics"
    echo "  2  - Deprecated constructors removed from ParquetWriter"
    echo "  3  - Deprecated constructors removed from ParquetReader"
    echo "  4  - Hadoop imports removed from ParquetWriter"
    echo "  5  - Hadoop imports removed from ParquetReader"
    echo "  6  - AvroWriteSupport/AvroReadSupport reflection fixed"
    echo "  7  - ParquetWriter moved to parquet-common"
    echo "  8  - ParquetReader moved to parquet-common"
    echo "  9  - WriteSupport/ReadSupport moved to parquet-common"
    echo "  10 - parquet-avro POM dependencies updated"
    echo "  11 - Final validation and cleanup"
    echo ""
    echo "Example:"
    echo "  $0 2    # Verify Phase 2 is complete"
}

PHASE="${1}"

if [ -z "$PHASE" ]; then
    usage
    exit 1
fi

echo "=== Phase $PHASE Verification ==="
echo ""

verify_compilation() {
    local modules="$1"
    local description="$2"
    
    echo -n "Checking $description compilation... "
    if mvn clean compile -pl "$modules" -q 2>/dev/null; then
        echo -e "${GREEN}✓${NC}"
        return 0
    else
        echo -e "${RED}✗${NC}"
        return 1
    fi
}

verify_test() {
    local module="$1"
    local description="$2"
    
    echo -n "Running $description tests... "
    if mvn test -pl "$module" -q 2>/dev/null; then
        echo -e "${GREEN}✓${NC}"
        return 0
    else
        echo -e "${RED}✗${NC}"
        return 1
    fi
}

verify_no_hadoop_imports() {
    local file="$1"
    local description="$2"
    
    echo -n "Checking $description has no Hadoop imports... "
    if [ -f "$file" ]; then
        if grep -q "import org.apache.hadoop" "$file" 2>/dev/null; then
            echo -e "${RED}✗${NC} (found Hadoop imports)"
            return 1
        else
            echo -e "${GREEN}✓${NC}"
            return 0
        fi
    else
        echo -e "${RED}✗${NC} (file not found)"
        return 1
    fi
}

verify_test_app() {
    echo -n "Running test application... "
    pushd test-app > /dev/null
    if ./test-baseline.sh "$PHASE" 2>/dev/null | grep -q "SUCCESS: Read/write test passed"; then
        echo -e "${GREEN}✓${NC}"
        popd > /dev/null
        return 0
    else
        echo -e "${RED}✗${NC}"
        popd > /dev/null
        return 1
    fi
}

SUCCESS=true

case "$PHASE" in
    1)
        echo "Verifying Phase 1: Baseline test application"
        verify_test_app || SUCCESS=false
        ;;
    2)
        echo "Verifying Phase 2: ParquetWriter deprecated constructors removed"
        verify_compilation "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_compilation "parquet-avro,parquet-protobuf,parquet-thrift" "writer subclasses" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    3)
        echo "Verifying Phase 3: ParquetReader deprecated constructors removed"
        verify_compilation "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_compilation "parquet-avro,parquet-protobuf,parquet-thrift" "reader subclasses" || SUCCESS=false
        verify_test "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    4)
        echo "Verifying Phase 4: Hadoop imports removed from ParquetWriter"
        verify_compilation "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_no_hadoop_imports "parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetWriter.java" "ParquetWriter" || SUCCESS=false
        verify_test "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    5)
        echo "Verifying Phase 5: Hadoop imports removed from ParquetReader"
        verify_compilation "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_no_hadoop_imports "parquet-hadoop/src/main/java/org/apache/parquet/hadoop/ParquetReader.java" "ParquetReader" || SUCCESS=false
        verify_test "parquet-hadoop" "parquet-hadoop" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    6)
        echo "Verifying Phase 6: AvroWriteSupport/AvroReadSupport reflection fixed"
        verify_compilation "parquet-avro" "parquet-avro" || SUCCESS=false
        echo -n "Checking no ReflectionUtils usage... "
        if grep -q "ReflectionUtils" parquet-avro/src/main/java/org/apache/parquet/avro/*.java 2>/dev/null; then
            echo -e "${RED}✗${NC}"
            SUCCESS=false
        else
            echo -e "${GREEN}✓${NC}"
        fi
        verify_test "parquet-avro" "parquet-avro" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    7)
        echo "Verifying Phase 7: ParquetWriter moved to parquet-common"
        verify_compilation "parquet-common" "parquet-common" || SUCCESS=false
        verify_compilation "parquet-avro" "parquet-avro" || SUCCESS=false
        verify_test "parquet-common,parquet-avro" "parquet-common and avro" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    8)
        echo "Verifying Phase 8: ParquetReader moved to parquet-common"
        verify_compilation "parquet-common" "parquet-common" || SUCCESS=false
        verify_compilation "parquet-avro" "parquet-avro" || SUCCESS=false
        verify_test "parquet-common,parquet-avro" "parquet-common and avro" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    9)
        echo "Verifying Phase 9: WriteSupport/ReadSupport moved to parquet-common"
        verify_compilation "parquet-common" "parquet-common" || SUCCESS=false
        verify_compilation "parquet-avro" "parquet-avro" || SUCCESS=false
        verify_compilation "parquet-protobuf,parquet-thrift" "format modules" || SUCCESS=false
        verify_test "parquet-common,parquet-avro" "parquet-common and avro" || SUCCESS=false
        verify_test_app || SUCCESS=false
        ;;
    10)
        echo "Verifying Phase 10: parquet-avro POM dependencies updated"
        verify_compilation "parquet-avro" "parquet-avro" || SUCCESS=false
        verify_test_app || SUCCESS=false
        echo -n "Checking for Hadoop dependencies in test app... "
        pushd test-app > /dev/null
        if mvn dependency:tree 2>/dev/null | grep -q "hadoop"; then
            echo -e "${RED}✗${NC} (still has Hadoop dependencies)"
        else
            echo -e "${GREEN}✓${NC} (no Hadoop dependencies)"
        fi
        popd > /dev/null
        ;;
    11|FINAL)
        echo "Verifying Phase 11: Final validation"
        echo -n "Running full test suite... "
        if mvn clean test -q 2>/dev/null; then
            echo -e "${GREEN}✓${NC}"
        else
            echo -e "${RED}✗${NC}"
            SUCCESS=false
        fi
        verify_test_app || SUCCESS=false
        echo -n "Checking JAR size... "
        pushd test-app > /dev/null
        JAR_SIZE=$(du -sh target/hadoop-free-test-*.jar 2>/dev/null | cut -f1)
        popd > /dev/null
        echo "JAR size: $JAR_SIZE"
        ;;
    *)
        echo "Unknown phase: $PHASE"
        usage
        exit 1
        ;;
esac

echo ""
if [ "$SUCCESS" = true ]; then
    echo -e "${GREEN}=== Phase $PHASE verification PASSED ===${NC}"
    exit 0
else
    echo -e "${RED}=== Phase $PHASE verification FAILED ===${NC}"
    exit 1
fi