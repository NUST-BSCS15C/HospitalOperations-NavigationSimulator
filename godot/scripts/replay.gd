extends Node
## Plays the event log back in order. The clock counts simulation minutes and runs at `rate`
## minutes per real second. Whoever shows the events can set `frozen` to hold the clock while
## something (a bot driving to its destination) is still being drawn.

signal event_fired(event: Dictionary)
signal finished

var events: Array = []
var clock := 0.0        # simulation minutes since the start
var rate := 20.0        # simulation minutes per real second
var playing := true
var frozen := false
var end_time := 1440.0

var _next := 0
var _done := false


func setup(event_list: Array, simulation_end: float) -> void:
	events = event_list
	end_time = simulation_end
	restart()


func restart() -> void:
	clock = 0.0
	_next = 0
	_done = false
	frozen = false
	playing = true


func _process(delta: float) -> void:
	if not playing or frozen or _done:
		return
	clock += delta * rate
	while _next < events.size() and float(events[_next]["t"]) <= clock:
		var e: Dictionary = events[_next]
		_next += 1
		event_fired.emit(e)
		if frozen:
			break
	if not frozen and _next >= events.size() and clock >= end_time:
		_done = true
		playing = false
		finished.emit()
