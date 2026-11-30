# 保安步行半侧身转向验证 · 2026-11-30

基线 main@0f11503dfbc325b3795d0c392756e2ab644ef9ff，工作分支 work/security-quarter-turn-20261130，本次本地未提交修改。

按用户新要求，走路转身只展示原对应方向图集的第3格（0-based 2），保持 Staff 原 turn_warning_time，完成后直接反向步行。原站姿、步行循环、跑步转身、185高度、移动速度和抓捕/偷取规则均保留。没有重绘或修改PNG。

Windows，Godot 4.7.2.stable.official.ed1daf0bf，Compatibility / RTX 3070 Laptop。增量 editor --headless --import --quit 导入退出0。相关日志附于本目录：

- foundation_smoke.gd -- --ui-smoke：PASS。
- staff_core_smoke.tscn：PASS，退出0。
- security_render_clock_smoke.gd：PASS，0 failures。
- security_motion_review.gd：PASS，60 captures；覆盖中英、960×540 / 1280×720 / 1920×1080。两方向完整0.4秒窗口固定同一帧，原逻辑朝向保持至计时结束，随后反向步行；原快速反向、所有走跑帧、位移时钟和楼层检查保留。

检查命令使用项目路径：--headless --path <project> --script res://scenes/tests/core/foundation_smoke.gd -- --ui-smoke；--headless --path <project> res://scenes/tests/staff/staff_core_smoke.tscn；--headless --path <project> --script res://scenes/tests/core/security_render_clock_smoke.gd；原生图形 --path <project> --script res://scenes/tests/ui/security_motion_review.gd。每项独立APPDATA，截图通过 AE4PA_SECURITY_EVIDENCE 保存。

附两张1280×720中文真实主场景fixture截图，已目视确认对应左右半侧身。截图阶段固定动画状态，业务计时在独立断言中验证；不是完整手玩路线。本次未复跑完整通关、导出、跨机器检查或GitHub推送。旧导入safe-save诊断保留在日志，不影响本次PASS结论。

2026-11-30 发布跟进：用户已授权推送GitHub。本次仅提交保安步行单帧转向、对应检查及证据，创建功能分支PR；不自动合入main。
