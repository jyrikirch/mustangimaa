extends RefCounted
## Where the focus of the keyboard and gamepad goes (NFR-003). Static functions over the controls of a menu.


static func can_focus(c: Node) -> bool:
	return (c is BaseButton or c is LineEdit) and c.focus_mode != Control.FOCUS_NONE


## Gives the focus to the first control inside a node; false when there is none.
static func first(n: Node) -> bool:
	for c in n.get_children():
		if can_focus(c):
			c.grab_focus()
			return true
		if first(c):
			return true
	return false


## Gives the focus to the control named fid (its "fid" is the same after the screen was built anew).
static func named(n: Node, fid: String) -> bool:
	for c in n.get_children():
		if c is Control and str(c.get_meta("fid", "")) == fid and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
			return true
		if named(c, fid):
			return true
	return false


## Up and down go from row to row, to the nearest control, left and right along the row. Without this Godot jumps past some
## buttons of the side panel, and they could not be reached with a gamepad.
static func link_rows(box: Node) -> void:
	var rows := []
	for c: Control in box.find_children("*", "Control", true, false).filter(func(x): return can_focus(x) and x.is_visible_in_tree()):
		var r := c.get_global_rect()
		var same: Array = rows.filter(func(q): return absf(_middle(q[0]).y - r.get_center().y) < r.size.y / 2.0)
		if same.is_empty():
			rows.append([c])
		else:
			same[0].append(c)
	for row: Array in rows:
		link_along(row)
	for i in rows.size() - 1:
		_link(rows[i], rows[i + 1], "focus_neighbor_bottom")
		_link(rows[i + 1], rows[i], "focus_neighbor_top")


## Left and right go from one control of a row to the next.
static func link_along(row: Array) -> void:
	for i in row.size() - 1:
		row[i].focus_neighbor_right = row[i].get_path_to(row[i + 1])
		row[i + 1].focus_neighbor_left = row[i + 1].get_path_to(row[i])


static func _link(from: Array, to: Array, side: String) -> void:
	for c: Control in from:
		var x := _middle(c).x
		var nearest: Control = to[0]
		for other: Control in to:
			if absf(_middle(other).x - x) < absf(_middle(nearest).x - x):
				nearest = other
		c.set(side, c.get_path_to(nearest))


static func _middle(c: Control) -> Vector2:
	return c.get_global_rect().get_center()
