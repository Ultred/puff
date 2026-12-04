class_name UiFormat
extends RefCounted
## Numbers as players read them: 12,340 (the separator is in strings.json so it can be translated).


static func whole(value: int) -> String:
	var digits: String = str(absi(value))
	var sep: String = Tuning.data.text("strings.format.thousands")
	var out: String = ""
	while digits.length() > 3:
		out = sep + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
