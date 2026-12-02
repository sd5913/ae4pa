# 保安开场滑步修正 · 2026-11-30

基于bfec796，本次本地未提交。开场/对话modal冻结保安画面时钟，但Staff巡逻预警计时仍可完成；原转身画面滞后于逻辑步行，解除modal后会边移动边保持转身。现由Staff._start_cleaner_walk在既有计时结束时明确提交画面朝向、结束转身，保持原巡逻、预警和抓捕时序。

Windows Godot4.7.2 Compatibility。新增回归覆盖modal中计时结束及恢复后首个移动tick；原实现复现了“逻辑起步后仍转身”的失败。首轮修正后fixture回程起点恰在终点，已将fixture放至巡逻中点，保证确有移动。最终security_render_clock、staff_core、security_motion_review均退出0，图形检查60 captures。命令由work/run-character-motion-publish-check.ps1执行，对应res://scenes/tests/core/security_render_clock_smoke.gd、res://scenes/tests/staff/staff_core_smoke.tscn、res://scenes/tests/ui/security_motion_review.gd（Graphics）。不以fixture替代真人开场验收；未复跑完整通关、导出，未推送这次追加修正。
