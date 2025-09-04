#!/bin/bash
# Compilation helper script

set -e
source "$(dirname "$0")/env.sh"

usage() {
    echo "Usage: $0 [module|all]"
    echo ""
    echo "Modules:"
    echo "  hadoop    - Compile parquet-hadoop"
    echo "  avro      - Compile parquet-avro"
    echo "  protobuf  - Compile parquet-protobuf"
    echo "  thrift    - Compile parquet-thrift"
    echo "  common    - Compile parquet-common"
    echo "  writers   - Compile all writer modules (avro, protobuf, thrift)"
    echo "  all       - Compile all modules"
    echo ""
    echo "Examples:"
    echo "  $0 hadoop      # Compile only parquet-hadoop"
    echo "  $0 writers     # Compile all writer modules"
    echo "  $0 all         # Compile everything"
}

MODULE="${1:-all}"

case "$MODULE" in
    hadoop)
        echo "Compiling parquet-hadoop..."
        mvn clean compile -pl parquet-hadoop -q
        echo "✓ parquet-hadoop compiled successfully"
        ;;
    avro)
        echo "Compiling parquet-avro..."
        mvn clean compile -pl parquet-avro -q
        echo "✓ parquet-avro compiled successfully"
        ;;
    protobuf)
        echo "Compiling parquet-protobuf..."
        mvn clean compile -pl parquet-protobuf -q
        echo "✓ parquet-protobuf compiled successfully"
        ;;
    thrift)
        echo "Compiling parquet-thrift..."
        mvn clean compile -pl parquet-thrift -q
        echo "✓ parquet-thrift compiled successfully"
        ;;
    common)
        echo "Compiling parquet-common..."
        mvn clean compile -pl parquet-common -q
        echo "✓ parquet-common compiled successfully"
        ;;
    writers)
        echo "Compiling all writer modules..."
        mvn clean compile -pl parquet-avro,parquet-protobuf,parquet-thrift -q
        echo "✓ All writer modules compiled successfully"
        ;;
    all)
        echo "Compiling all modules..."
        mvn clean compile -q
        echo "✓ All modules compiled successfully"
        ;;
    *)
        echo "Unknown module: $MODULE"
        usage
        exit 1
        ;;
esac