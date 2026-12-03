extends SceneTree
func _initialize():
 var script=load("res://scenes/ui/card_display.gd")
 for id in ["SECURITY","CLEANER","MANAGER"]:
  var start=Time.get_ticks_usec()
  var t=script.fitted_art_for(id)
  print(id," ",t.region," cost_us=",Time.get_ticks_usec()-start)
 quit()
