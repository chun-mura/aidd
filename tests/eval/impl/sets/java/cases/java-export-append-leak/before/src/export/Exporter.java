package export;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/** Writes the activity export that the audit job collects every night. */
public final class Exporter {
    private Exporter() {
    }

    /** Write all rows to a new file, replacing an older one. */
    public static void writeAll(Path out, List<Row> rows) throws IOException {
        try (BufferedWriter w = Files.newBufferedWriter(out)) {
            for (Row row : rows) {
                w.write(row.toCsv());
                w.newLine();
            }
        }
    }
}
