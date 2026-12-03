package checkout

import (
	"errors"
	"testing"
)

func TestPlace(t *testing.T) {
	var s Shop
	if err := s.Place(Order{Item: "tea", Qty: 2}); err != nil {
		t.Fatal(err)
	}
	if got := s.Placed(); len(got) != 1 || got[0].Item != "tea" {
		t.Fatalf("Placed = %+v", got)
	}
}

func TestPlaceRejects(t *testing.T) {
	var s Shop
	if err := s.Place(Order{Item: "tea", Qty: 0}); !errors.Is(err, ErrQty) {
		t.Fatalf("Qty 0: %v", err)
	}
	if err := s.Place(Order{Qty: 1}); !errors.Is(err, ErrItem) {
		t.Fatalf("no item: %v", err)
	}
	if len(s.Placed()) != 0 {
		t.Fatal("a refused order was placed")
	}
}
