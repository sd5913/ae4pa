# 新版保洁动画接入与柱墙避让

以下为发布前的本地接入记录。2026-11-29，main@9dc1e37基础上的本地分支work/carol-ui-ironic-20261129，未提交、推送或合入main。前一轮Carol教程／超时“气笑了”修改继续保留，本地结尾CG所在原工作区没有更动。

## 改动与对应状态

新增四张本轮生成的原PNG（共80格）及导入描述、源图指纹。character_visual.gd只为cleaner选择独立cleaner_art适配器；其余角色保留原渲染路径。cleaner_frames.gd保存预先测量的矩形、裙摆／鞋底锚点与各组统一比例，避免把伸出的抹布／拖把当成身体中心；GDScript常量随资源依赖导出，不增加裸JSON读取依赖。

CLEANING用左右拖地循环；ORGANIZING先取布，再持布循环；WALK_TO_CART／WALK_TO_CLEAN按实际移动距离选走路帧；到点收步，TURN期间经正面转向，新方向起步后继续循环。起疑和抓获播放警觉并保持，取消／新局恢复工作。展示时间沿用原角色的PLAYING状态，FAILED只允许抓获反应完成。左右原画已自带方向，绘制时抵消Artwork既有镜像。可见身高保持190单位，业务状态、方向、偷证、资格、奖励、计时和重试仍由原Staff／管理器拥有，没有另建交互规则。

用户随后指出左右端点进柱墙，因此1F CleanerSlot从x2645移至2765，往返距离从470改250，右端点从3115收至3015；速度88及工作停留时长不变。实际两根前景柱的矩形内边界约2626.875和3131.25，测试对全部80格的完整目标矩形验证至少4单位余量；按alpha≥0.5可见轮廓，最宽拖把的左右余量约22.4／15.9单位。人物、道具均保留在柱内侧。旧1F巡回坐标断言同步为2765／3015。

## 实际验证

Windows Godot4.7.2.stable.official.ed1daf0bf，Compatibility，NVIDIA RTX3070 Laptop。所有运行使用隔离APPDATA。

| Godot参数 | 观察结果 |
| --- | --- |
| --headless --editor --import --quit | 最终重导入退出0，仅保留环境safe-save诊断；新增PNG首轮扫描时的preload未导入诊断保存在首轮日志，资源导入后已清除 |
| --headless --script res://scenes/tests/core/foundation_smoke.gd | 原图接入后及端点收缩后各退出0 |
| --headless res://scenes/tests/staff/staff_core_smoke.tscn | 退出0，员工及双证边界／取消／重置 |
| --headless res://scenes/tests/staff/cleaner_v4_smoke.tscn | 退出0，保洁资格、背后偷证、前面抓获、警觉恢复与201身份检查；非法快照拒绝警告属覆盖项 |
| --headless res://scenes/tests/staff/work_items_smoke.tscn | 退出0，工作点身份及一回奖励 |
| --script res://scenes/tests/staff/cleaner_animation_review.gd | 最终退出0，CLEANER_ANIMATION_REVIEW PASS，50幅实际Compatibility画面 |
| --headless --script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke | 收缩端点后退出0，从正常新局取得保洁证、八任务、真实309、逃脱核验／追捕／重试、实际EXIT与原结尾成功页 |

新动画检查先加载真实main.tscn，跳过序章、完成经理介绍，领取并启用CLEANER仅用于防止拍摄时触发起疑。真实1F正常巡回观察到左右走路／收步／转身／起步，以及右向拿抹布、左右拖地。随后展示夹具把NPC临时放在x2860、停业务处理与计时器，在中英×960×540、1280×720、1920×1080展示左右拖地／拿布／警觉，验证全图集边界、方向和绘制镜像。该临时位置只用于截图，不写入正式场景。另验证抓获反应在FAILED完成，真实新局重新建立无警觉保洁。初轮夹具曾在仍FAILED时错误期待反应恢复，其失败日志保留；最终改为真实新局入口，没有改游戏规则。

已检查matrix.jpg和四张原尺寸端点截图。全部50幅PNG保存在本机work/cleaner_clearance_captures。截图／夹具不是人工完整通关或逐帧运动学验收，未测本地导出或跨平台。

## 额外旧检查的限制

staff_floor_ownership_smoke.gd在1F部分执行后，仍引用已由main PR94替换掉的4F StaffRoot/PatrolSlot/Staff，报告空节点脚本错误但旧脚本最后仍输出PASS／退出0，因此不将它记作通过。character_art_v2_smoke.gd的15条旧主角／Terese立绘固定画布预期失败；本轮未改这些立绘／布局，经理走路、转身、起疑、抓获及原渲染恢复等检查均通过。原日志保留，没有放宽这些断言。本次保洁方向、全帧几何和实际巡回由新专项直接验证。

完整主线保留原203／205 TASK_INACTIVE诊断，最终退出0；此处不称所有旧检查全绿。源码／图片指纹见runtime_sha256.json。尚未重启用户当前游戏进程，重新启动后载入本地修改。

## 独立发布候选

用户随后授权只发布保洁修改；候选分支work/cleaner-animation-20261129从main@9dc1e37新建，排除Carol_UI表情及本地结尾CG。此前日志为原接入阶段证据，发布目录中的补充日志记录干净候选的实际验证。

用户追加授权后，发布候选也包含Carol双证背包说明／任务超时自言自语的气笑立绘切换。本地结尾CG继续排除。
