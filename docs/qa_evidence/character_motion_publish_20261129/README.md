# 角色动作发布验证（2026-11-29）
基底main@be4af6e903ab4e4115843fb4241ead1ef8692518；候选work/character-motion-publish-20261129。运行文件指纹见asset_sha256.json/runtime_sha256.json。用户已授权推送并同步合入main，最终远端CI与合并状态以PR记录为准。

## 最终范围
- Carol使用用户确认的v6跑步预览，PNG原样复制、SHA256为6135183b5cc788764bd52fd007b3688d12d12d2de1fee459026ed7a584624f02。实际Shift加速时播放，左向即时镜像，停止返回原站姿。统一原走路475px倍率，头宽195—196源像素、走路参考195，头顶高度差小于1游戏像素。
- Terese加速时慢跑，跟随目标90px，原员工区隐藏等待与160px出口同行判定保留。
- 保安显示185（原200缩小7.5%，Carol190），一楼走路、4—5楼追逐跑步。按物理位移推进56/140px循环，原速度下约4/10fps；渲染空隙不会插入站姿。鞋底使用固定动作基线。追逐速度175、抓捕半径24、转身预警和偷取窗口不改。
- 仅打包正式使用的10张PNG与其导入描述。原工作目录的候选、失败图和大量编辑器生成import不发布、不删除。
- character_visual.gd四处文本冲突按人物分支组合，完整保留main的保洁绘制分支及其慢节奏/斜侧警觉；保留main的1F端点2765—3015与Carol表情选择、音乐/报幕/手机/剧情。相关main文件内容无差异。

## 本机验证
Windows / Godot4.7.2.stable.official.ed1daf0bf / Compatibility / RTX3070 Laptop。新worktree从main检出，无旧.godot缓存；--headless --editor --import --quit退出0，既有Windows编辑器Safe-save诊断原样保留，无脚本解析错误。
运行器为本聊天work/run-character-motion-publish-check.ps1，每项独立APPDATA。日志保留完整信息，仅规范化行尾空白：
- foundation：res://scenes/tests/core/foundation_smoke.gd -- --ui-smoke，退出0。
- staff：res://scenes/tests/staff/staff_core_smoke.tscn，退出0。
- checkpoint：res://scenes/tests/core/task_checkpoint_smoke.gd，退出0，非法快照校验警告是负向检查。
- stamina：res://scenes/tests/core/run_stamina_smoke.gd -- --ui-smoke，退出0。
- security_clock：res://scenes/tests/core/security_render_clock_smoke.gd，退出0，每运动tick额外4个渲染tick不切站姿；调度夹具，不等同真人240Hz验收。
- ownership_fixed：res://scenes/tests/staff/staff_floor_ownership_smoke.gd，退出0。
- full_route：res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke，退出0。正常新局8任务、真实309CG、逃脱门禁/追逐/重试、批准fixture与实际EXIT；原TASK_INACTIVE诊断保留。
- sprint_graphics：res://scenes/tests/ui/sprint_animation_review.gd，Compatibility退出0，中英三尺寸42幅加同屏对照1幅。
- security_graphics：res://scenes/tests/ui/security_motion_review.gd，Compatibility退出0，中英三尺寸54幅。
- cleaner_graphics：res://scenes/tests/staff/cleaner_animation_review.gd，Compatibility退出0，50幅，覆盖真实1F巡逻/端点、清扫/整理/左右转身/警觉/抓获。
图形总147幅保存在本聊天work/character_motion_publish_captures；本目录保留有代表性的9幅。截图含显式位置/状态/卡牌/跟随者fixture；不冒充真人连续通关。已检查走跑对照、左右奔跑、帽子、一楼保安、4F跑步、5F左跑和保洁左右工作/警觉。

## 旧测试适配
main自带ownership测试仍引用已移除的4F PatrolSlot，报空节点脚本错误却打印PASS/退出0；初次日志保留为ownership_initial.log，不算通过。修订只作用于测试：实际4F断言无旧卡牌员工；原巡逻端点/往返/停留断言移到显式可复用员工组件fixture，并让空节点明确失败。原1F范围、跨层释放、卡牌不刷新的断言保留。真实4F/5F追逐由security_graphics及full_route另行覆盖。

## 审查及限制
已对照base审查所有新增运行脚本、测试、UID、PNG尺寸/透明通道、导入路径、元数据、调用和状态边界。跨模块只新增Player只读is_running、绘制方向接口及渲染选择，未引入第二套游戏状态。没有更改project.godot、CI、存档格式、任务或追逐参数。未进行导出、跨机器或本轮真人连续试玩；Linux验收以PR CI为准。
