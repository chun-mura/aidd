package shop;

import java.math.BigDecimal;

public final class CartTest {
    public static void main(String[] args) {
        totalAddsTheLines();
        System.out.println("CartTest: ok");
    }

    static void totalAddsTheLines() {
        Cart cart = new Cart();
        cart.add(new Line("lamp", new BigDecimal("20.00"), 2, 10));
        cart.add(new Line("cord", new BigDecimal("3.50"), 1, 0));
        check(cart.total().equals(new BigDecimal("39.50")), "total " + cart.total());
        check(cart.savings().equals(new BigDecimal("4.00")), "savings " + cart.savings());
    }

    static void check(boolean ok, String what) {
        if (!ok) {
            throw new AssertionError(what);
        }
    }
}
