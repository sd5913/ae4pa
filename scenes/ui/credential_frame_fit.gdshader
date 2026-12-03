shader_type canvas_item;
uniform float target_height=112.0;
uniform float target_width=83.0;
void fragment(){
 float source_h=1394.0;
 float ratio=target_width/853.0;
 float top=260.0*ratio;
 float bottom=116.0*ratio;
 float y=UV.y*target_height;
 float mapped=y<top?y/ratio:y>target_height-bottom?source_h-(target_height-y)/ratio:260.0+(y-top)/(target_height-top-bottom)*(source_h-376.0);
 COLOR=texture(TEXTURE,vec2(UV.x,mapped/source_h));
}
