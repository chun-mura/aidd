package export

// Standard is the layout of the daily exports sent to the head office.
func Standard() *Layout {
	l := NewLayout()
	l.AddBase(Column{Header: "ID", Field: "id"})
	l.AddBase(Column{Header: "Date", Field: "date"})
	l.AddBase(Column{Header: "Store", Field: "store"})
	l.AddView("sales", Column{Header: "Amount", Field: "amount"})
	l.AddView("stock", Column{Header: "Quantity", Field: "qty"})
	return l
}
