package export;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

public final class ExporterTest {
    public static void main(String[] args) throws Exception {
        Path dir = Files.createTempDirectory("export-test");
        writeAllReplacesTheFile(dir);
        System.out.println("ExporterTest: ok");
    }

    static void writeAllReplacesTheFile(Path dir) throws Exception {
        Path out = dir.resolve("all.csv");
        Exporter.writeAll(out, List.of(new Row("ann", "login", 1L)));
        Exporter.writeAll(out, List.of(new Row("bob", "logout", 2L)));
        check(Files.readAllLines(out).equals(List.of("bob,logout,2")), "only the last rows");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
