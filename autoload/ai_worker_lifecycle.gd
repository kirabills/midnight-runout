extends Node

# Own workers beyond the lifetime of a table/coroutine. Navigation never waits
# for a live worker; only process shutdown joins outstanding work.
var workers: Array[Thread] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func track(worker: Thread) -> void:
	workers.append(worker)
	set_process(true)

func finish(worker: Thread) -> void:
	if worker.is_started():
		worker.wait_to_finish()
	workers.erase(worker)
	set_process(not workers.is_empty())

func _process(_delta: float) -> void:
	for index in range(workers.size() - 1, -1, -1):
		var worker: Thread = workers[index]
		if not worker.is_alive():
			finish(worker)

func _exit_tree() -> void:
	for worker: Thread in workers:
		if worker.is_started():
			worker.wait_to_finish()
	workers.clear()
