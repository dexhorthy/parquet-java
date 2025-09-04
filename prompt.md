/g_create_plan - first read spec.md, then read thoughts/shared/research/2025-09-04_10-13-37_removing-hadoop-dependencies.md

Then read the blog post at ./thoughts/shared/blake-blog.md

Then, we're going to build a plan

### plan phases

phase 1 

- figure out a failing test: write a running version of the test application in spec.md (lines 142-189) that compiles and works, verify the outputs are correct
    - ensure you can validate the the outputs with mvn dependency tree and du -sh
    - at this point, the code should compile and run, but it will have hadoop dependencies and the jar will be big
    - stop for manual verification with human here, and then this will be the foundation of our automated testing after every subsequent phase

- phase 2-N 
    - remove all of the deprecated constructors from the ParquetReader and ParquetWriter base classes
    - hunt for imports and trace the hadoop imports from things referencing/refrenced-by those code ParquetReader and ParquetWriter base classes - remove from all referenced/required files
    - move the ParquetReader and ParquetWriter base classes to parquet-common
    - move the WriteSupport and ReadSupport to parquet-common
    - work until the parquet-common module can be compiled / tests pass without hadoop dependencies
    - test to ensure the parquet-avro module can be compiled pulling those classes from parquet-common 
    - run our test application to ensure it still works

Ensure we chunk up the phases to be as small as possible, wherein each phase can be verified by running our component

### plan notes

- We're gonna move the ParquetReader and ParquetWriter base classes to parquet-common, and make them hadoop-free - there should be no hadoop dependencies in parquet-common, we should only be using generic interfaces in parquet-common

- hadoop specific IO or interfacing with the hadoop filesystem should be in a separate module - parquet-hadoop

- OPTIONAL / FINAL PHASE: to use avro writer w/ hadoop, I should instantiate a Hadoop implementation - users should be very intention about opting in to the thing they use, do not use any Class.forName detection for runtime routing, no runtime reflection/introspection
