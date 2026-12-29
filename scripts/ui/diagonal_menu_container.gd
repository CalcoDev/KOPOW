@tool
extends Container
## Lays out visible controls from the upper right to the lower left.

@export_range(0, 64, 1, "suffix:px") var minimum_gap := 12:
	set(value):
		minimum_gap = value
		update_minimum_size()
		queue_sort()

var _entrance_offsets: Dictionary[Control, float] = {}


func set_entrance_offset(item: Control, distance: float) -> void:
	if is_zero_approx(distance):
		_entrance_offsets.erase(item)
	else:
		_entrance_offsets[item] = distance
	queue_sort()


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var items := _visible_items()
	if items.is_empty():
		return

	var row_size := _minimum_row_size(items)
	var travel := (size - row_size).max(Vector2.ZERO)
	var last := items.size() - 1
	for index in items.size():
		var progress := float(index) / maxi(last, 1)
		var origin := Vector2(travel.x * (1.0 - progress), travel.y * progress)
		origin.x += _entrance_offsets.get(items[index], 0.0)
		fit_child_in_rect(items[index], Rect2(origin, row_size))


func _get_minimum_size() -> Vector2:
	var items := _visible_items()
	var row_size := _minimum_row_size(items)
	return Vector2(row_size.x, row_size.y * items.size() + minimum_gap * maxi(items.size() - 1, 0))


func _visible_items() -> Array[Control]:
	var result: Array[Control] = []
	for child in get_children():
		if child is Control and child.visible and not child.top_level:
			result.append(child)
	return result


func _minimum_row_size(items: Array[Control]) -> Vector2:
	var result := Vector2.ZERO
	for item in items:
		result = result.max(item.get_combined_minimum_size())
	return result
