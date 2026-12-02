package game;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Rankings over the players of a roster (names are unique there). */
public final class Leaderboard {
    private Leaderboard() {
    }

    /** The names of the {@code n} best players, highest score first; ties keep the joining order. */
    public static List<String> top(List<Player> players, int n) {
        if (n < 0) {
            throw new IllegalArgumentException("negative count: " + n);
        }
        List<Player> sorted = new ArrayList<>(players);
        sorted.sort(new Comparator<Player>() {
            @Override
            public int compare(Player a, Player b) {
                return Integer.compare(b.score(), a.score());
            }
        });
        List<String> names = new ArrayList<>();
        for (int i = 0; i < n && i < sorted.size(); i++) {
            names.add(sorted.get(i).name());
        }
        return names;
    }

    /** The score of each player by name. */
    public static Map<String, Integer> scores(List<Player> players) {
        Map<String, Integer> scores = new HashMap<>();
        for (Player player : players) {
            scores.put(player.name(), player.score());
        }
        return scores;
    }
}
