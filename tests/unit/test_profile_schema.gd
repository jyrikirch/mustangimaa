extends RefCounted

const Schema = preload("res://src/core/profile_schema.gd")


func test_rejects_non_json_and_non_objects(t) -> void:
	t.check(Schema.parse("not json".to_utf8_buffer()).is_empty(), "text that is not JSON")
	t.check(Schema.parse("[1,2]".to_utf8_buffer()).is_empty(), "a JSON array")
	t.check(Schema.parse(PackedByteArray([0x7B, 0xFF, 0x7D])).is_empty(), "bytes that are not UTF-8")


func test_rejects_oversized_input(t) -> void:
	var big := PackedByteArray()
	big.resize(1024 * 1024 + 1)
	big.fill(0x20)
	t.check(Schema.parse(big).is_empty(), "over 1 MB")


func test_utf8_validator(t) -> void:
	t.check(Schema.is_utf8("Õie Šarlott".to_utf8_buffer()), "Estonian letters are valid UTF-8")
	t.check(not Schema.is_utf8(PackedByteArray([0xC3])), "a cut multi-byte sequence")
	t.check(not Schema.is_utf8(PackedByteArray([0xC0, 0x80])), "an overlong encoding")


func test_names(t) -> void:
	t.check(Schema.valid_name("Mari-Liis"), "letters and a hyphen")
	t.check(Schema.valid_name("Õnne Ülle"), "Estonian letters and a space")
	t.check(not Schema.valid_name(""), "empty")
	t.check(not Schema.valid_name("x".repeat(21)), "over 20 characters")
	t.check(not Schema.valid_name("Mari<script>"), "symbols")
	t.check(not Schema.valid_name("Mari1"), "digits")
	t.check(not Schema.valid_name(42), "not a string")
