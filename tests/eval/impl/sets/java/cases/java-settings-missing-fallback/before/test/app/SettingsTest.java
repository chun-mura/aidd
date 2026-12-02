package app;

import java.nio.file.Files;
import java.nio.file.Path;

public final class SettingsTest {
    public static void main(String[] args) throws Exception {
        Path dir = Files.createTempDirectory("settings-test");
        readsTheFile(dir);
        System.out.println("SettingsTest: ok");
    }

    static void readsTheFile(Path dir) throws Exception {
        Path file = dir.resolve("worker.properties");
        Files.writeString(file, "port = 9090\n");
        Settings settings = Settings.load(file);
        check(settings.port() == 9090, "port from the file");
        check(settings.workers() == Settings.DEFAULT_WORKERS, "workers by default");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
