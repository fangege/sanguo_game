extends RefCounted

# Evaluated once, before constructing the campaign or loading visual resources.
static var lite := OS.has_feature("lite")
const WEB_THEME = "hero"
