package audit;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.StringJoiner;

/**
 * The audit log format: one event per line as space separated key=value pairs, for example
 * {@code user=ann action=login target=web}. Values never hold spaces or '='.
 */
public final class AuditLog {
    private AuditLog() {
    }

    public static String line(AuditEvent event) {
        StringJoiner out = new StringJoiner(" ");
        event.toFields().forEach((key, value) -> out.add(key + "=" + value));
        return out.toString();
    }

    public static Map<String, String> parse(String line) {
        Map<String, String> fields = new LinkedHashMap<>();
        for (String pair : line.strip().split(" +")) {
            int eq = pair.indexOf('=');
            if (eq < 1) {
                throw new IllegalArgumentException("not a key=value pair: " + pair);
            }
            fields.put(pair.substring(0, eq), pair.substring(eq + 1));
        }
        return fields;
    }
}
