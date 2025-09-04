# Hack Scripts

This folder contains helper scripts for common development tasks related to removing Hadoop dependencies from parquet-java.

## Environment Setup

All scripts automatically set up Java 11 from Homebrew to avoid Hadoop compatibility issues with Java 21+.

## Available Scripts

### `compile.sh`
Compile specific modules or all modules.

```bash
hack/compile.sh hadoop     # Compile parquet-hadoop
hack/compile.sh avro       # Compile parquet-avro
hack/compile.sh writers    # Compile all writer modules
hack/compile.sh all        # Compile everything
```

### `test.sh`
Run tests for specific modules or test classes.

```bash
hack/test.sh hadoop           # Run parquet-hadoop tests
hack/test.sh avro             # Run parquet-avro tests
hack/test.sh TestColumnIndexes # Run specific test class
hack/test.sh all              # Run all tests
hack/test.sh hadoop -v        # Verbose output
```

### `verify-phase.sh`
Verify that a specific phase of the Hadoop removal plan is complete.

```bash
hack/verify-phase.sh 1   # Verify Phase 1 (baseline)
hack/verify-phase.sh 2   # Verify Phase 2 (ParquetWriter)
hack/verify-phase.sh 3   # Verify Phase 3 (ParquetReader)
# ... etc up to phase 11
```

### `env.sh`
Common environment setup (sourced by other scripts).
- Sets JAVA_HOME to OpenJDK 11
- Verifies Java version
- Sets PROJECT_ROOT

## Java Requirements

The scripts require OpenJDK 11 due to Hadoop compatibility issues with Java 21+.

Install if needed:
```bash
brew install openjdk@11
```

The scripts will automatically find OpenJDK 11 in common Homebrew locations:
- `/Users/$USER/homebrew/opt/openjdk@11`
- `/opt/homebrew/opt/openjdk@11`
- `/usr/local/opt/openjdk@11`