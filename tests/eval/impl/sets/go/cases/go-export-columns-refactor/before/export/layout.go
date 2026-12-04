package export

import "strings"

// Row is one record to export, by field name.
type Row map[string]string

// Column is one column of a CSV export.
type Column struct {
	Header string
	Field  string
}

// Layout holds the columns of each export view.
type Layout struct {
	base  []Column
	views map[string][]Column
}

func NewLayout() *Layout {
	return &Layout{views: make(map[string][]Column)}
}

// AddBase adds a column that every view added later starts with.
func (l *Layout) AddBase(c Column) {
	l.base = append(l.base, c)
}

// AddView registers the view name: the base columns, then extra.
func (l *Layout) AddView(name string, extra ...Column) {
	cols := make([]Column, 0, len(l.base)+len(extra))
	cols = append(cols, l.base...)
	cols = append(cols, extra...)
	l.views[name] = cols
}

// Header returns the header line of the view name.
func (l *Layout) Header(name string) (string, bool) {
	cols, ok := l.views[name]
	if !ok {
		return "", false
	}
	headers := make([]string, 0, len(cols))
	for _, c := range cols {
		headers = append(headers, c.Header)
	}
	return strings.Join(headers, ","), true
}

// Lines returns one CSV line per row in the columns of the view name.
// Field values never contain commas, quotes or line breaks.
func (l *Layout) Lines(name string, rows []Row) ([]string, bool) {
	cols, ok := l.views[name]
	if !ok {
		return nil, false
	}
	lines := make([]string, 0, len(rows))
	for _, r := range rows {
		values := make([]string, 0, len(cols))
		for _, c := range cols {
			values = append(values, r[c.Field])
		}
		lines = append(lines, strings.Join(values, ","))
	}
	return lines, true
}
