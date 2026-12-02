# 经理左右停点站姿，2026-12-02

基线 `58e3536925932657853a1b919553265695562fc9`，本地未提交差异。
Windows，Godot `4.7.2.stable.official.ed1daf0bf`，Compatibility，NVIDIA RTX 3070 Laptop，中文1280×720。

最终要求：左停点图1、右停点图2，每边固定一张。现有 `manager_walk_stop_turn_r2l_8frames_v1.png` 的第4格／第2格直接取用，保留原始素材。每个停点的待机、转身、警觉和抓获均保持该格；左右朝向业务仍由原 Staff 管理。

| 命令（Godot可执行文件简写godot） | 退出 | 结果 |
| --- | --- | --- |
| `godot --headless --path . --editor --import --quit` | 0 | 现有缓存增量导入；编辑器设置空路径诊断保留 |
| `godot --headless --path . --script res://scenes/tests/core/foundation_smoke.gd` | 0 | 底座通过；默认user://日志写入提示 |
| `godot --headless --path . res://scenes/tests/staff/staff_core_smoke.tscn` | 0 | 员工／CardManager边界通过 |
| `godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script res://scenes/tests/staff/manager_standing_review.gd` | 0 | 正式main夹具，左右停点12状态及实际巡逻六状态逐帧检查通过 |
| `godot --headless --path . --script res://scenes/tests/ui/character_art_v2_smoke.gd` | 1 | 经理及身份反馈断言通过；Carol／Terese固定画布15条断言失败，保持记录，未改其断言 |

后两项使用独立APPDATA=`outputs/manager_idle_20261202/appdata`；截图环境变量 `AE4PA_MANAGER_EVIDENCE=outputs/manager_idle_20261202/final_screenshots`（运行时使用绝对路径）。完整原始日志在同目录 `import.log`、`foundation.log`、`staff.log`、`final_review.log`、`final_character.log`；早期方案画面与日志不是最终证据。

专项从真实main启动并结束开场／经理引导；冻结任务计时，以位置夹具覆盖左右停点六种静止状态，再恢复实际巡逻18秒，检查左右停留和转身均不切另一格、无旧素材。并非真人通关。未跑全主线、干净检出、导出、跨平台、其他语言／尺寸或真实输入。

已目视以下两张最终画面；其余10张未逐张目视：

![左停点图1](left_stop.png)

![右停点图2](right_stop.png)
