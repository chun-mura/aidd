package retention

import "testing"

func TestLoadDefaults(t *testing.T) {
	c, err := Load([]string{"# cleaner", "", "dry_run = true"})
	if err != nil {
		t.Fatal(err)
	}
	if c.Days != 30 || !c.DryRun {
		t.Fatalf("Load = %+v", c)
	}
}

func TestLoadRejects(t *testing.T) {
	for _, lines := range [][]string{{"dry_run=yes"}, {"colour=red"}, {"dry_run"}} {
		if _, err := Load(lines); err == nil {
			t.Errorf("Load(%q) accepted", lines)
		}
	}
}
