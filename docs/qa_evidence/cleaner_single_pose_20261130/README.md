# 保洁单帧转身与警觉

2026-11-30，本机main@0f11503dfbc325b3795d0c392756e2ab644ef9ff，分支work/cleaner-single-pose-20261130的未提交修改。当前工作区最初为空仓库，已从本机已有游戏仓库读取main文件恢复项目，未修改旧项目目录。

仅改cleaner_art展示选帧：TURN期间保持alert图集各方向第3格（索引2/10，半侧身），业务状态开始WALK后立即使用该方向步行循环；ALERT/CAUGHT立即保持第4格（索引3/11，惊讶），结束后立即使用底层状态对应的步行或工作动作。移除完整旋转、站姿起步/停步和警觉反向恢复过渡。原PNG、190身高、低步频、移动速度、端点、业务停留、取证与工作规则不改。

Windows Godot4.7.2.stable.official.ed1daf0bf。日志和画面位于项目output/cleaner_single_pose_20261130/。

- 新目录首次`--headless --path . --editor --import --quit`遇到safe-save权限错误并停滞，终止该次导入后，正常权限及独立APPDATA下重试完成，退出0（import_retry.log）；旧游戏进程保留。
- `--headless --path . res://scenes/tests/staff/cleaner_v4_smoke.tscn`退出0（cleaner_v4.log），资格、偷证、快照、201清洁与单次上报通过，非法快照诊断为预期。
- `--headless --fixed-fps 60 --path . --script res://scenes/tests/staff/cleaner_animation_review.gd`退出0、PASS（review_headless.log）。实际左右巡逻、单帧转身、移动时只使用步行帧、警觉结束立即恢复左右走路/工作、失败保持和新局复位通过。
- 同脚本Compatibility图形运行在120秒截止时超时（review.log，退出1），保留42张截图，不能记作完整图形检查通过。已目视中文1280×720左右惊讶帧与右向半侧转身，符合参考；反向巡逻截图因读回时状态已前进而显示下一段步行。未逐张检查全部截图，未完成人工连续操作、完整主线、导出和跨平台验收。
- `git diff --check`通过。没有修改其他角色、共享绘制、剧情或结尾CG。

## 同步main后的发布复验

用户于2026-11-30明确授权推送并同步main。保留以上历史记录，候选已快进到远端main@bc5d608ceb4b383e2c3eb9b0e389700cb6e4f7e2（包含HUD修复），代码范围未扩展。独立APPDATA、Windows Godot4.7.2下，增量导入退出0；相同headless动画专项与cleaner_v4再次退出0，见[巡逻与直接恢复检查](review_main.log)、[员工业务检查](cleaner_v4_main.log)。此前图形超时记录见[部分图形检查](graphical_partial.log)，不视为完整图形验收。

审查了相对bc5d608的完整差异：仅保洁展示选帧、既有专项断言及交接证据；调用仍从Staff原状态与朝向读取，不改输入、模态、计时、快照、碰撞、资源或其他角色，无新增需阻断的发现。GitHub CI与合并状态以本次PR为准。
