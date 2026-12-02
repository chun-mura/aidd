package notes;

import java.util.List;
import java.util.Set;

public final class NoteFilterTest {
    static final Note PLAN = new Note("plan", Set.of("Work", "draft"));
    static final Note TRIP = new Note("trip", Set.of("home"));

    public static void main(String[] args) {
        withTagIgnoresCase();
        System.out.println("NoteFilterTest: ok");
    }

    static void withTagIgnoresCase() {
        check(new NoteFilter().withTag(" work ").apply(List.of(PLAN, TRIP)).equals(List.of(PLAN)), "work");
        check(new NoteFilter().apply(List.of(PLAN, TRIP)).equals(List.of(PLAN, TRIP)), "no filter");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
