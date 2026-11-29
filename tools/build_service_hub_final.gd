extends SceneTree
const OUT="res://assets/final/service_hub_final/"
const SOURCE="res://art_sources/service_hub_final/approved_source.png"
const CLEAN="res://art_sources/service_hub_final/inpaint_underlay.png"
const SHAPES={
 "parcel_202":[[213,700],[318,700],[319,764],[213,766]],
 "patrol_record_204":[[644,514],[664,516],[665,510],[678,511],[679,518],[699,521],[692,596],[636,589]],
 "transit_form_205":[[706,520],[726,519],[727,514],[737,515],[738,520],[755,521],[755,586],[706,586]],
 "registration_309":[[761,519],[780,519],[781,513],[791,513],[792,519],[812,520],[814,596],[761,596]],
 "approval_file":[[624,618],[663,618],[675,640],[675,646],[625,646]],
 "stamp":[[693,597],[709,597],[717,606],[715,617],[710,623],[710,629],[719,630],[719,638],[690,638],[690,630],[698,628],[698,622],[691,614],[690,605]],
 "tool_handles":[[823,578],[826,573],[832,571],[839,575],[841,582],[849,619],[858,654],[843,654],[829,589],[824,586],[823,578]],
 "tool_bottle":[[892,416],[917,416],[921,419],[920,425],[913,429],[912,440],[921,449],[924,461],[922,494],[890,494],[890,456],[898,442],[900,429],[893,426]],
 "tool_mop_handle":[[839,568],[840,560],[846,552],[852,553],[858,560],[858,568],[855,577],[873,654],[861,654],[847,579],[842,576]],
 "exit_indicator":[[1061,463],[1074,463],[1079,470],[1078,480],[1072,486],[1063,483],[1060,475]],
}
func _initialize():call_deferred("run")
func run():
 var src=Image.load_from_file(SOURCE);src.convert(Image.FORMAT_RGBA8)
 var clean=Image.load_from_file(CLEAN);clean.resize(src.get_width(),src.get_height(),Image.INTERPOLATE_LANCZOS);clean.convert(Image.FORMAT_RGBA8)
 var bg=src.duplicate()
 # All source pixels outside these local repair regions remain original.
 var repairs=[Rect2i(957,489,148,315),Rect2i(198,686,127,88),Rect2i(625,495,200,154),Rect2i(809,542,73,121),Rect2i(878,398,60,120),Rect2i(900,632,74,103),Rect2i(1045,445,51,57)]
 for r in repairs:
  for y in range(r.position.y,r.end.y):
   for x in range(r.position.x,r.end.x):
    var edge=min(min(x-r.position.x,r.end.x-1-x),min(y-r.position.y,r.end.y-1-y))
    var a=smoothstep(0.0,12.0,float(edge))
    bg.set_pixel(x,y,bg.get_pixel(x,y).lerp(clean.get_pixel(x,y),a))
 var scale_v=(560.0-190.625)/(775.0-218.0)
 var at=Vector2(181.0-38.0*scale_v,190.625-218.0*scale_v)
 var manifest={"version":3,"source_size":[1672,941],"source":"approved_source.png","source_origin_x":0.0,"position_world":[at.x,at.y],"uniform_scale":scale_v,"ground_y":560,"building_top_source":218,"ground_source":775,"layers":[],"fixed_layers":["architecture","fixed_furniture","exterior_fade"],"receipt_position_px":[623,601],"station_source_centers":{"PARCEL_CABINET_2F":272,"PATROL_CABINET_204":667,"TRANSIT_PICKUP_205":731,"ROOM_SERVICE_203":650,"TRANSIT_REGISTER_205":650,"REGISTER_309":650,"EXIT_REGISTER_5F":650,"HUB_CLEANING_TOOLS":882,"HUB_EXIT":1068}}
 for name in SHAPES:
  var poly=PackedVector2Array();var lo=Vector2i(1672,941);var hi=Vector2i.ZERO
  for xy in SHAPES[name]:
   var p=Vector2i(xy[0],xy[1]);poly.append(Vector2(p));lo=lo.min(p);hi=hi.max(p)
  var size=hi-lo+Vector2i.ONE
  var layer=Image.create(size.x,size.y,false,Image.FORMAT_RGBA8);layer.fill(Color.TRANSPARENT)
  for y in range(lo.y,hi.y+1):
   for x in range(lo.x,hi.x+1):
    # Supersampled alpha protects smooth original contour edges.
    var coverage=0.0
    for offset in [Vector2(0.25,0.25),Vector2(0.75,0.25),Vector2(0.25,0.75),Vector2(0.75,0.75)]:
     if Geometry2D.is_point_in_polygon(Vector2(x,y)+offset,poly):coverage+=0.25
    if coverage>0:
     var c=src.get_pixel(x,y);c.a*=coverage;layer.set_pixel(x-lo.x,y-lo.y,c)
  layer.save_png(OUT+name+".png")
  manifest.layers.append({"name":name,"file":name+".png","position_px":[lo.x,lo.y],"size_px":[size.x,size.y]})
 # Static non-overlapping source partitions: no hidden duplicated task or person pixels.
 var arch=bg.duplicate();var furniture=Image.create(1672,941,false,Image.FORMAT_RGBA8);furniture.fill(Color.TRANSPARENT)
 var exterior=Image.create(1672,941,false,Image.FORMAT_RGBA8);exterior.fill(Color.TRANSPARENT)
 var furniture_regions=[Rect2i(82,310,741,465),Rect2i(823,646,133,129)]
 for y in range(941):
  for x in range(1672):
   if x>=1230:
    exterior.set_pixel(x,y,bg.get_pixel(x,y));arch.set_pixel(x,y,Color.TRANSPARENT)
   else:
    for r in furniture_regions:
     if r.has_point(Vector2i(x,y)):
      furniture.set_pixel(x,y,bg.get_pixel(x,y));arch.set_pixel(x,y,Color.TRANSPARENT);break
 for im in [arch,furniture,exterior]:
  for y in range(941):
   for x in range(1672):
    var edge=minf(minf(x/50.0,(1671-x)/50.0),minf(y/45.0,(940-y)/45.0))
    var color=im.get_pixel(x,y);color.a*=smoothstep(0.0,1.0,edge);im.set_pixel(x,y,color)
 arch.save_png(OUT+"architecture.png");furniture.save_png(OUT+"fixed_furniture.png");exterior.save_png(OUT+"exterior_fade.png")
 # Keep repaired composite for native QA only; runtime loads the independent partitions.
 bg.save_png(OUT+"fixed_background.png")
 var file=FileAccess.open(OUT+"manifest.json",FileAccess.WRITE);file.store_string(JSON.stringify(manifest,"\t"));file.close()
 print("FINAL_LAYERS: ",manifest.layers.size()," props,3 static partitions; scale ",scale_v," at ",at," source1672x941, top190.625 floor560")
 quit()
