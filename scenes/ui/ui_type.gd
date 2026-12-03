extends RefCounted
const INK=Color("40372e")
static var cached: Font
static func body() -> Font:
 if cached==null:
  var f:=SystemFont.new()
  f.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
  f.fallbacks=[preload("res://assets/final/fonts/hotel_staff_cjk.otf")]
  cached=f
 return cached
static func label(node: Label, role: String="body") -> void:
 node.add_theme_font_override("font",body())
 node.add_theme_font_size_override("font_size",{"title":28,"body":20,"button":18,"note":16}[role])
 node.add_theme_color_override("font_color",INK)
