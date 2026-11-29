# 保洁警觉角度与动画降速

2026-11-29，基于main@4fcc5279ec8027b230b8e0f608986a83d1fea87e，work/cleaner-alert-three-quarter-20261129。仅调整cleaner_art展示选帧、对应既有检查和交接文档；不修改员工业务状态、走路速度、工作停留、取证规则、碰撞、素材或其他角色。

## 展示调整

| 动作 | 之前 | 当前 |
| --- | --- | --- |
| 走路 | 每64世界单位循环8格，1F速度88时11fps | 每96单位循环8格，约7.33fps |
| 拖地、取抹布 | 8fps | 5fps |
| 持抹布 | 6fps | 4fps |
| 警觉 | 12fps，继续转到正面 | 8fps，停在每方向第4格斜侧身惊讶姿势 |
| 警觉恢复 | 从正面附近第6格反向播 | 从实际保持的第4格返回，0.5秒内完成 |
| 停步/起步 | 0.18/0.16秒 | 0.28/0.24秒 |
| 转身 | 在员工既有转身窗口内播6格 | 同一窗口选0、2、3、5四格，0.4秒窗口内约10fps |

警觉和失败后被发现均保持斜侧身。旧版approved_actions/cleaner.png仍保留，用户截图对应第4行第2格；没有把旧造型覆盖回游戏。

## 验证

Windows / Godot4.7.2.stable.official.ed1daf0bf / OpenGL3.3 Compatibility / NVIDIA RTX3070 Laptop。

- `--headless --path . res://scenes/tests/staff/cleaner_v4_smoke.tscn`：退出0，资格、前后取证、取消/完成、快照恢复、201清洁交付通过。见[cleaner_v4.log](cleaner_v4.log)。非法快照拒绝属于预期诊断。
- 设置独立APPDATA到工作区output/cleaner_pacing_20261129/runtime，并设置AE4PA_CLEANER_EVIDENCE到captures_final；运行`--fixed-fps 60 --path . --script res://scenes/tests/staff/cleaner_animation_review.gd`：退出0、PASS、50张截图，见[review.log](review.log)。包括真实1F往返巡逻、左右停步起步、拖地/持布、80格柱墙余量、中英960×540/1280×720/1920×1080状态夹具、斜侧身保持、完整恢复期间不闪正面、失败后保持、新局复位。检查使用main.tscn，任务时钟暂停以专注员工展示；工作状态截图来自注明的夹具。
- 图形检查前两次70秒限时分别在截图阶段超时，巡逻均完整到达所有预期动作。记录保留于review_attempt1.log、review_attempt2.log；独立APPDATA后消除user://缓存和日志写入诊断。50次GPU读回的总预算改为120秒后完成，没有更改业务计时或放宽动作断言。
- 目视复查中文1280×720左右警觉截图，保持斜侧身；未逐张目视全部50图，也未记录真人对降速节奏的验收。原始PNG保存在工作区output/cleaner_pacing_20261129/captures_final，没有新增运行素材。
- `git diff --check`通过。没有改项目设置、UID、导入描述、对白/输入/模态、任务计时和检查点接口。未在本地重复完整通关或导出；GitHub当前提交检查另以PR状态为准。

此前导入与旧版图集找回记录保存在工作区output/cleaner_old_animation_found_20261129。结尾CG与Carol试画跑步帧均不在此变更中。
