#!/bin/bash
# Common environment setup for all scripts

# Find and set Java 11
if [ -d "/Users/dex/homebrew/opt/openjdk@11" ]; then
    export JAVA_HOME="/Users/dex/homebrew/opt/openjdk@11"
elif [ -d "/opt/homebrew/opt/openjdk@11" ]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@11"
elif [ -d "/usr/local/opt/openjdk@11" ]; then
    export JAVA_HOME="/usr/local/opt/openjdk@11"
else
    echo "Warning: OpenJDK 11 not found in common Homebrew locations"
    echo "Please install with: brew install openjdk@11"
    echo "Or set JAVA_HOME manually"
fi

if [ -n "$JAVA_HOME" ]; then
    export PATH="$JAVA_HOME/bin:$PATH"
fi

# Verify Java version
if command -v java >/dev/null 2>&1; then
    JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | cut -d'.' -f1)
    if [ "$JAVA_VERSION" != "11" ]; then
        echo "Warning: Java version is $JAVA_VERSION, expected 11"
        echo "Tests may fail with Java 21+ due to Hadoop compatibility issues"
    fi
fi

# Set project root
export PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"