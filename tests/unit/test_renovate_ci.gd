extends RefCounted
## Static check of renovate.json against .github/workflows/ci.yml (ARCH-10, SMB-DEP-4, NFR-001): Renovate only
## automerges an update after CI passed on it, so CI must run on whatever Renovate automerges. A branch automerge
## needs a push trigger for renovate/** branches; a PR automerge needs the pull_request trigger. ignoreTests
## (automerge without CI) is never allowed.


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


## Every automergeType value anywhere in the Renovate config (top level, presets, packageRules).
func _automerge_types(node, out: Array) -> Array:
	if node is Dictionary:
		for k in node:
			if k == "automergeType":
				out.append(str(node[k]))
			_automerge_types(node[k], out)
	elif node is Array:
		for v in node:
			_automerge_types(v, out)
	return out


## The workflow's `on:` block (lines up to the next top-level key).
func _triggers(ci: String) -> String:
	var out := ""
	var inside := false
	for line in ci.split("\n"):
		if line.begins_with("on:"):
			inside = true
		elif inside and line != "" and not line.begins_with(" ") and not line.begins_with("#"):
			break
		if inside:
			out += line + "\n"
	return out


func test_renovate_updates_get_ci_before_automerge(t) -> void:
	var raw := _read("res://renovate.json")
	var cfg = JSON.parse_string(raw)
	t.check(cfg is Dictionary, "renovate.json parses")
	t.check(not raw.contains("ignoreTests"), "renovate.json must not use ignoreTests (automerge without CI)")
	var on := _triggers(_read("res://.github/workflows/ci.yml"))
	t.check(on != "", "ci.yml has an on: block")
	var types := _automerge_types(cfg, [])
	if types.has("branch"):
		t.check(on.contains("renovate/"), "automergeType branch needs a ci.yml push trigger for renovate/** branches")
	else:
		t.check(on.contains("pull_request"), "PR automerge needs the ci.yml pull_request trigger")


func test_release_only_from_main(t) -> void:
	var ci := _read("res://.github/workflows/ci.yml")
	t.check(ci.contains("if: github.event_name == 'push' && github.ref == 'refs/heads/main'"),
		"the release job runs only on a push to main")
