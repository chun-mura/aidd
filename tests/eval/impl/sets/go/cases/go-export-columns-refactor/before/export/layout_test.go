package export

import (
	"reflect"
	"testing"
)

func TestLayout(t *testing.T) {
	l := NewLayout()
	l.AddBase(Column{Header: "ID", Field: "id"})
	l.AddView("names", Column{Header: "Name", Field: "name"})
	if h, ok := l.Header("names"); !ok || h != "ID,Name" {
		t.Fatalf("Header = %q, %v", h, ok)
	}
	lines, ok := l.Lines("names", []Row{{"id": "1", "name": "Aki"}, {"id": "2"}})
	if !ok || !reflect.DeepEqual(lines, []string{"1,Aki", "2,"}) {
		t.Fatalf("Lines = %q, %v", lines, ok)
	}
	if _, ok := l.Header("missing"); ok {
		t.Fatal("Header found a missing view")
	}
}

func TestStandardStock(t *testing.T) {
	if h, ok := Standard().Header("stock"); !ok || h != "ID,Date,Store,Quantity" {
		t.Fatalf("Header(stock) = %q, %v", h, ok)
	}
}
