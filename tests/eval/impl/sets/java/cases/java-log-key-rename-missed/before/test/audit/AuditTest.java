package audit;

import java.util.List;
import java.util.Map;

public final class AuditTest {
    public static void main(String[] args) {
        lineWritesTheFieldsInOrder();
        parseReadsALine();
        reportCountsPerUser();
        System.out.println("AuditTest: ok");
    }

    static void lineWritesTheFieldsInOrder() {
        String line = AuditLog.line(new AuditEvent("ann", "login", "web"));
        check(line.equals("user=ann action=login target=web"), "line: " + line);
    }

    static void parseReadsALine() {
        Map<String, String> fields = AuditLog.parse("user=ann action=login target=web");
        check(fields.equals(Map.of("user", "ann", "action", "login", "target", "web")), "parsed: " + fields);
    }

    static void reportCountsPerUser() {
        List<String> lines = List.of(
                "user=ann action=login target=web",
                "user=bob action=login target=web",
                "user=ann action=logout target=web");
        check(UsageReport.countByUser(lines).equals(Map.of("ann", 2, "bob", 1)), "counts");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
