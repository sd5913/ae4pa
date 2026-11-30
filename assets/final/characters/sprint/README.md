# Carol 与 Terese 加速动作正式资源

3张透明PNG：1536×1024、4×2、单帧384×512。

- carol_run_right_8frames_v6.png：用户确认的最新8帧预览原样复制，SHA256为6135183b5cc788764bd52fd007b3688d12d12d2de1fee459026ed7a584624f02。左行即时镜像同图，停止回原站姿。
- terese_jog_right_8frames_v2.png、terese_jog_stop_turn_r2l_8frames_v1.png：用户原图。跑步14fps，Terese转身0.56s、停步前两帧收步。

scenes/sprint_motion.gd只处理画面。Carol固定沿用原走路475px倍率，按头部中心补偿源图格内位置，固定图集地线保留腾空；帽子按头轮廓定位。原Shift开关、体力与1.35倍速保持。Terese跟随间距90px，并以相同倍速跟上；员工区隐藏等待规则不变。主角普通走路、清扫、身份换装以及main原保洁动作分别保留。

2026-11-30 当前Carol运行资源改为carol_run_right_8frames_v7.png。用户最终附件GIF与outputs/gif_motion_match/gif2_corrected.gif八帧RGB及80ms时长逐帧一致；正式文件原样复制对应透明源gif2_corrected_source.png，1536×1024/4×2，SHA256 6b4960fc6395d6ffb7d9c12d35dfaef439ad2a52fd2bfe95120b710a58550fed。Carol为12.5fps，固定图集水平轴与全图集地线，保留原帧起伏，不锁头、不额外上下位移；继续按走路参考高度475px等比缩放。Terese仍14fps。本次未切换至被用户否定的配色修订候选。v6留作历史，不再由运行脚本引用。
