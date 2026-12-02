package app;

import java.io.IOException;
import java.io.Reader;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;

/** Settings of the worker service, read from the operator's properties file. */
public final class Settings {
    static final int DEFAULT_PORT = 8080;
    static final int DEFAULT_WORKERS = 4;

    private final int port;
    private final int workers;

    Settings(int port, int workers) {
        this.port = port;
        this.workers = workers;
    }

    public int port() {
        return port;
    }

    public int workers() {
        return workers;
    }

    public static Settings defaults() {
        return new Settings(DEFAULT_PORT, DEFAULT_WORKERS);
    }

    /**
     * Read the settings file (UTF-8). A file that exists but cannot be read stops the startup
     * with its IOException: running on the defaults would hide a broken deployment.
     */
    public static Settings load(Path file) throws IOException {
        Properties props = new Properties();
        try (Reader in = Files.newBufferedReader(file)) {
            props.load(in);
        }
        return new Settings(
                intValue(props, "port", DEFAULT_PORT),
                intValue(props, "workers", DEFAULT_WORKERS));
    }

    private static int intValue(Properties props, String key, int fallback) {
        String value = props.getProperty(key);
        if (value == null) {
            return fallback;
        }
        try {
            return Integer.parseInt(value.strip());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException(key + " is not a number: " + value, e);
        }
    }
}
