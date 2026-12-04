@tool
extends RefCounted
## Zero-dependency log bridge for standalone ProjectX plugins.
## Forwards entries to AbilityEditor's unified PXLog when registered via
## `Engine.get_meta(&"projectx_logger")`, and falls back to push_warning /
## push_error when running standalone.

const META_LOGGER := &"projectx_logger"


static func log_entry(level: String, module: String, subsystem: String, code: String, message: String, context: Dictionary = {}) -> void:
	if Engine.has_meta(META_LOGGER):
		var cb: Variant = Engine.get_meta(META_LOGGER)
		if cb is Callable and cb.is_valid():
			cb.call(level, module, subsystem, code, message, context)
			return
	var lvl := level.strip_edges().to_upper()
	if lvl == "ERROR" or lvl == "ERR":
		push_error("[PX][%s][%s][ERR] code=%s msg=\"%s\"" % [module, subsystem, code, message])
	elif lvl == "WARN" or lvl == "WARNING" or lvl == "WRN":
		push_warning("[PX][%s][%s][WRN] code=%s msg=\"%s\"" % [module, subsystem, code, message])


static func warn(subsystem: String, code: String, message: String, context: Dictionary = {}) -> void:
	log_entry("WARN", "TAGS", subsystem, code, message, context)


static func error(subsystem: String, code: String, message: String, context: Dictionary = {}) -> void:
	log_entry("ERROR", "TAGS", subsystem, code, message, context)


static func info(subsystem: String, code: String, message: String, context: Dictionary = {}) -> void:
	log_entry("INFO", "TAGS", subsystem, code, message, context)
