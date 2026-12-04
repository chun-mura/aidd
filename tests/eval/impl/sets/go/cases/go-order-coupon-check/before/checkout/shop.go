package checkout

import "errors"

// Order is one order placed on the web shop.
type Order struct {
	Item string
	Qty  int
}

// ErrQty means the quantity is outside 1..99.
var ErrQty = errors.New("checkout: quantity must be 1..99")

// ErrItem means the item name is empty.
var ErrItem = errors.New("checkout: no item")

// Shop takes the orders. It is used by one goroutine at a time.
type Shop struct {
	placed []Order
}

func (s *Shop) validate(o Order) error {
	if o.Item == "" {
		return ErrItem
	}
	if o.Qty < 1 || o.Qty > 99 {
		return ErrQty
	}
	return nil
}

// Place accepts o, or returns why it was refused.
func (s *Shop) Place(o Order) error {
	if err := s.validate(o); err != nil {
		return err
	}
	s.placed = append(s.placed, o)
	return nil
}

// Placed returns the accepted orders, oldest first.
func (s *Shop) Placed() []Order {
	return append([]Order(nil), s.placed...)
}
