package shop;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;

/** The lines a customer is about to buy. */
public final class Cart {
    private final List<Line> lines = new ArrayList<>();

    public void add(Line line) {
        lines.add(line);
    }

    public List<Line> lines() {
        return List.copyOf(lines);
    }

    /** The amount to charge: the sum of the line amounts printed on the receipt. */
    public BigDecimal total() {
        BigDecimal total = BigDecimal.ZERO;
        for (Line line : lines) {
            total = total.add(line.amount());
        }
        return total.setScale(2, RoundingMode.HALF_UP);
    }

    /** What the discounts saved, shown under the total. */
    public BigDecimal savings() {
        BigDecimal saved = BigDecimal.ZERO;
        for (Line line : lines) {
            BigDecimal gross = line.unitPrice().multiply(BigDecimal.valueOf(line.quantity()));
            saved = saved.add(gross.subtract(line.amount()));
        }
        return saved.setScale(2, RoundingMode.HALF_UP);
    }
}
