package prefs

import "testing"

func TestStoreRoundTrip(t *testing.T) {
	st := NewStore()
	want := Prefs{Email: true, Push: true, Digest: "daily"}
	if err := st.Put("u1", want); err != nil {
		t.Fatal(err)
	}
	got, err := st.Get("u1")
	if err != nil || got != want {
		t.Fatalf("Get = %+v, %v", got, err)
	}
}

func TestStoreErrors(t *testing.T) {
	st := NewStore()
	if _, err := st.Get("nobody"); err != ErrNotFound {
		t.Fatalf("Get(nobody) error = %v", err)
	}
	if _, err := st.Get("a b"); err != ErrBadID {
		t.Fatalf("Get(a b) error = %v", err)
	}
	if err := st.Put("u1", Prefs{Digest: "hourly"}); err != ErrBadDigest {
		t.Fatalf("Put(hourly) error = %v", err)
	}
}

func TestWantsDigest(t *testing.T) {
	st := NewStore()
	if err := st.Put("u1", Prefs{Email: true, Digest: "off"}); err != nil {
		t.Fatal(err)
	}
	svc := NewService(st)
	if ok, err := svc.WantsDigest("u1"); err != nil || ok {
		t.Fatalf("WantsDigest(u1) = %v, %v", ok, err)
	}
	if _, err := svc.WantsDigest(""); err == nil {
		t.Fatal("WantsDigest accepted an empty id")
	}
}
