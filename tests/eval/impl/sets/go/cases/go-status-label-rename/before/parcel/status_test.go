package parcel

import (
	"reflect"
	"testing"
)

func TestString(t *testing.T) {
	if Shipped.String() != "shipped" || Returned.String() != "returned" {
		t.Fatalf("labels: %s, %s", Shipped.String(), Returned.String())
	}
	if Status(9).String() != "unknown" {
		t.Fatalf("Status(9) = %s", Status(9).String())
	}
}

func TestParseStatus(t *testing.T) {
	for _, s := range all {
		got, ok := ParseStatus(s.String())
		if !ok || got != s {
			t.Errorf("ParseStatus(%s) = %d, %v", s.String(), got, ok)
		}
	}
	if _, ok := ParseStatus("Shipped"); ok {
		t.Error("ParseStatus accepted a label in the wrong case")
	}
}

func TestLabels(t *testing.T) {
	want := []string{"pending", "shipped", "delivered", "returned"}
	if got := Labels(); !reflect.DeepEqual(got, want) {
		t.Fatalf("Labels = %v", got)
	}
}
