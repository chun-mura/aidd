package audit;

import java.util.LinkedHashMap;
import java.util.Map;

/** Something a user did, as written to the audit log. */
public record AuditEvent(String user, String action, String target) {
    /** The fields of the log line, in the order they are written. */
    public Map<String, String> toFields() {
        Map<String, String> fields = new LinkedHashMap<>();
        fields.put("user", user);
        fields.put("action", action);
        fields.put("target", target);
        return fields;
    }
}
