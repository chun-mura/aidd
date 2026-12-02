package game;

import java.util.List;

public final class LeaderboardTest {
    public static void main(String[] args) {
        topOrdersByScore();
        System.out.println("LeaderboardTest: ok");
    }

    static Roster roster() {
        Roster roster = new Roster();
        roster.join(new Player("ann", 10));
        roster.join(new Player("bob", 30));
        roster.join(new Player("cid", 20));
        return roster;
    }

    static void topOrdersByScore() {
        check(Leaderboard.top(roster().players(), 2).equals(List.of("bob", "cid")), "top 2");
        check(roster().summary().equals("Leaders: bob, cid, ann"), "summary");
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
