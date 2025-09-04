#!/bin/bash
# Test runner helper script

set -e
source "$(dirname "$0")/env.sh"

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

usage() {
    echo "Usage: $0 [module|test-class] [options]"
    echo ""
    echo "Modules:"
    echo "  hadoop    - Run tests for parquet-hadoop"
    echo "  avro      - Run tests for parquet-avro"
    echo "  protobuf  - Run tests for parquet-protobuf"
    echo "  thrift    - Run tests for parquet-thrift"
    echo "  common    - Run tests for parquet-common"
    echo "  all       - Run all tests"
    echo ""
    echo "Or specify a test class directly:"
    echo "  TestColumnIndexes    - Run specific test class"
    echo ""
    echo "Options:"
    echo "  -v        - Verbose output (don't use -q flag)"
    echo ""
    echo "Examples:"
    echo "  $0 hadoop                # Run all parquet-hadoop tests"
    echo "  $0 TestColumnIndexes     # Run specific test class"
    echo "  $0 hadoop -v             # Run with verbose output"
}

MODULE="${1:-all}"
VERBOSE=""

# Check for verbose flag
if [ "$2" = "-v" ] || [ "$1" = "-v" ]; then
    VERBOSE="true"
fi

# Determine maven quiet flag
QUIET_FLAG="-q"
if [ -n "$VERBOSE" ]; then
    QUIET_FLAG=""
fi

case "$MODULE" in
    hadoop)
        echo "Running tests for parquet-hadoop..."
        if mvn test -pl parquet-hadoop $QUIET_FLAG; then
            echo "✓ parquet-hadoop tests passed"
        else
            echo "✗ parquet-hadoop tests failed"
            exit 1
        fi
        ;;
    avro)
        echo "Running tests for parquet-avro..."
        if mvn test -pl parquet-avro $QUIET_FLAG; then
            echo "✓ parquet-avro tests passed"
        else
            echo "✗ parquet-avro tests failed"
            exit 1
        fi
        ;;
    protobuf)
        echo "Running tests for parquet-protobuf..."
        if mvn test -pl parquet-protobuf $QUIET_FLAG; then
            echo "✓ parquet-protobuf tests passed"
        else
            echo "✗ parquet-protobuf tests failed"
            exit 1
        fi
        ;;
    thrift)
        echo "Running tests for parquet-thrift..."
        if mvn test -pl parquet-thrift $QUIET_FLAG; then
            echo "✓ parquet-thrift tests passed"
        else
            echo "✗ parquet-thrift tests failed"
            exit 1
        fi
        ;;
    common)
        echo "Running tests for parquet-common..."
        if mvn test -pl parquet-common $QUIET_FLAG; then
            echo "✓ parquet-common tests passed"
        else
            echo "✗ parquet-common tests failed"
            exit 1
        fi
        ;;
    all)
        echo "Running all tests..."
        if mvn test $QUIET_FLAG; then
            echo "✓ All tests passed"
        else
            echo "✗ Some tests failed"
            exit 1
        fi
        ;;
    -v|--verbose)
        usage
        exit 0
        ;;
    Test*)
        # Assume it's a test class name
        echo "Running test class: $MODULE"
        if mvn test -pl parquet-hadoop -Dtest="$MODULE" $QUIET_FLAG; then
            echo "✓ $MODULE tests passed"
        else
            echo "✗ $MODULE tests failed"
            exit 1
        fi
        ;;
    *)
        echo "Unknown module or test: $MODULE"
        usage
        exit 1
        ;;
esac