class_name GutTest
extends RefCounted
## YALNIZCA yerel dogrulama icin GUT API yedegi. Depoya girmez.

var failures: Array[String] = []
var checks: int = 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func _fail(msg: String, text: String) -> void:
	failures.append("%s %s" % [msg, text])


func assert_eq(got: Variant, expected: Variant, text: String = "") -> void:
	checks += 1
	if typeof(got) != typeof(expected) and not (got is Array and expected is Array):
		if not ((got is int or got is float) and (expected is int or expected is float)):
			_fail("tip farkli: %s (%s) != %s (%s)" % [got, typeof(got), expected, typeof(expected)], text)
			return
	if got != expected:
		_fail("beklenen %s, gelen %s" % [expected, got], text)


func assert_ne(got: Variant, expected: Variant, text: String = "") -> void:
	checks += 1
	if got == expected:
		_fail("esit olmamali: %s" % got, text)


func assert_true(v: Variant, text: String = "") -> void:
	checks += 1
	if v != true:
		_fail("true bekleniyordu, gelen %s" % v, text)


func assert_false(v: Variant, text: String = "") -> void:
	checks += 1
	if v != false:
		_fail("false bekleniyordu, gelen %s" % v, text)


func assert_gt(got: Variant, expected: Variant, text: String = "") -> void:
	checks += 1
	if not (got > expected):
		_fail("%s > %s olmali" % [got, expected], text)


func assert_between(got: Variant, low: Variant, high: Variant, text: String = "") -> void:
	checks += 1
	if got < low or got > high:
		_fail("%s, [%s,%s] disinda" % [got, low, high], text)


func assert_almost_eq(got: Variant, expected: Variant, error_interval: Variant, text: String = "") -> void:
	checks += 1
	if absf(float(got) - float(expected)) > float(error_interval):
		_fail("%s ~ %s (+-%s) degil" % [got, expected, error_interval], text)
