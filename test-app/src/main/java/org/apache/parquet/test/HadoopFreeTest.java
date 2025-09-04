/*
 * Licensed to the Apache Software Foundation (ASF) under one
 * or more contributor license agreements.  See the NOTICE file
 * distributed with this work for additional information
 * regarding copyright ownership.  The ASF licenses this file
 * to you under the Apache License, Version 2.0 (the
 * "License"); you may not use this file except in compliance
 * with the License.  You may obtain a copy of the License at
 *
 *   http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing,
 * software distributed under the License is distributed on an
 * "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
 * KIND, either express or implied.  See the License for the
 * specific language governing permissions and limitations
 * under the License.
 */
package org.apache.parquet.test;

import org.apache.avro.Schema;
import org.apache.avro.generic.GenericData;
import org.apache.avro.generic.GenericRecord;
import org.apache.avro.generic.GenericRecordBuilder;
import org.apache.parquet.avro.AvroParquetReader;
import org.apache.parquet.avro.AvroParquetWriter;
import org.apache.parquet.conf.ParquetConfiguration;
import org.apache.parquet.conf.PlainParquetConfiguration;
import org.apache.parquet.hadoop.ParquetWriter;
import org.apache.parquet.hadoop.ParquetReader;
import org.apache.parquet.io.LocalOutputFile;
import org.apache.parquet.io.LocalInputFile;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

public class HadoopFreeTest {
    public static void main(String[] args) throws Exception {
        // Create Avro schema
        String schemaString = "{"
            + "\"type\": \"record\","
            + "\"name\": \"TestRecord\","
            + "\"fields\": ["
            + "  {\"name\": \"id\", \"type\": \"long\"},"
            + "  {\"name\": \"name\", \"type\": \"string\"}"
            + "]"
            + "}";
        Schema schema = new Schema.Parser().parse(schemaString);
        
        // Create test record
        GenericRecord record = new GenericRecordBuilder(schema)
            .set("id", 1L)
            .set("name", "test")
            .build();
        
        // Write using non-Hadoop API (but still has dependencies)
        Path outputPath = Paths.get("/tmp/test-hadoop-free.parquet");
        Files.deleteIfExists(outputPath);
        
        LocalOutputFile outputFile = new LocalOutputFile(outputPath);
        ParquetConfiguration conf = new PlainParquetConfiguration();
        
        try (ParquetWriter<GenericRecord> writer = AvroParquetWriter.<GenericRecord>builder(outputFile)
                .withConf(conf)
                .withSchema(schema)
                .build()) {
            writer.write(record);
        }
        
        // Read the record back
        LocalInputFile inputFile = new LocalInputFile(outputPath);
        try (ParquetReader<GenericRecord> reader = AvroParquetReader.<GenericRecord>builder(inputFile).build()) {
            GenericRecord readRecord = reader.read();
            
            // Verify
            if (readRecord.get("id").equals(1L) && readRecord.get("name").toString().equals("test")) {
                System.out.println("SUCCESS: Read/write test passed");
            } else {
                System.err.println("FAILURE: Data mismatch");
                System.exit(1);
            }
        }
    }
}