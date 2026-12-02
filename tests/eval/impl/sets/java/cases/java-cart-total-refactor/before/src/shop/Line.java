package shop;

import java.math.BigDecimal;
import java.math.RoundingMode;

/** One line of the cart: a product, its unit price, the quantity and a percent discount. */
public record Line(String sku, BigDecimal unitPrice, int quantity, int discountPercent) {
    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);

    /** The amount of this line, rounded to cents as the receipt prints it. */
    public BigDecimal amount() {
        BigDecimal gross = unitPrice.multiply(BigDecimal.valueOf(quantity));
        BigDecimal kept = HUNDRED.subtract(BigDecimal.valueOf(discountPercent));
        return gross.multiply(kept).divide(HUNDRED).setScale(2, RoundingMode.HALF_UP);
    }
}
