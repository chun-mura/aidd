package shifts

import (
	"reflect"
	"testing"
	"time"
)

var jst = time.FixedZone("JST", 9*60*60)

func at(day, hour, minute int) time.Time {
	return time.Date(2026, time.December, day, hour, minute, 0, 0, jst)
}

func TestStaff(t *testing.T) {
	punches := []Punch{{"s2", at(1, 10, 0)}, {"s1", at(1, 11, 0)}, {"s2", at(2, 10, 0)}}
	if got := Staff(punches); !reflect.DeepEqual(got, []string{"s2", "s1"}) {
		t.Fatalf("Staff = %v", got)
	}
}

func TestLatest(t *testing.T) {
	punches := []Punch{{"s1", at(2, 10, 0)}, {"s1", at(1, 18, 0)}, {"s2", at(3, 9, 0)}}
	p, ok := Latest(punches, "s1")
	if !ok || !p.At.Equal(at(2, 10, 0)) {
		t.Fatalf("Latest = %v, %v", p, ok)
	}
	if _, ok := Latest(punches, "s3"); ok {
		t.Fatal("Latest found a punch of an unknown staff")
	}
}
