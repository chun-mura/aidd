package shifts

import "time"

// Punch is one clock-in recorded by the time clock at a shop.
type Punch struct {
	StaffID string
	At      time.Time
}

// Staff returns the distinct staff IDs in the order they first appear.
func Staff(punches []Punch) []string {
	seen := make(map[string]bool)
	var ids []string
	for _, p := range punches {
		if !seen[p.StaffID] {
			seen[p.StaffID] = true
			ids = append(ids, p.StaffID)
		}
	}
	return ids
}

// Latest returns the most recent punch of staffID, and false if there is none.
func Latest(punches []Punch, staffID string) (Punch, bool) {
	var latest Punch
	found := false
	for _, p := range punches {
		if p.StaffID != staffID {
			continue
		}
		if !found || p.At.After(latest.At) {
			latest = p
			found = true
		}
	}
	return latest, found
}
