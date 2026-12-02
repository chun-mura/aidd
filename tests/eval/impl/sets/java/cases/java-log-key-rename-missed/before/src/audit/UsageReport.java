package audit;

import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** The monthly usage report: how many audited actions each user made. */
public final class UsageReport {
    private UsageReport() {
    }

    /** Count the actions per user in the lines of the audit log. */
    public static Map<String, Integer> countByUser(List<String> logLines) {
        Map<String, Integer> counts = new TreeMap<>();
        for (String line : logLines) {
            Map<String, String> fields = AuditLog.parse(line);
            counts.merge(fields.getOrDefault("user", "(unknown)"), 1, Integer::sum);
        }
        return counts;
    }
}
