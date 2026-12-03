# 工作间领取提示框（2026-12-03）

基线main@4709970ceb466e817e3bd76dd7f65ba3f4138d4b，分支codex/workroom-pickup-hints-20261203。本轮用户已授权改完后push并合入main；当前范围以本次PR为准。

## 实现范围

沿用工作间已有目标映射：截图对应清洁工具组件、台面审批文件和202包裹，同一目标提示也覆盖原有巡房记录／通行单。只修改展示，不增加领取点、不显示非当前任务的无效框。新增原生Node2D绘制器：约3逻辑像素浅金亮线、仅边缘窄光晕、2.8秒慢呼吸（0.82至1.0），无位移、缩放、闪灭和深色描边，上方无竖杆V箭头。没有新生成位图或GPU后处理模糊。

Hub的Z=5、亮框／箭头局部Z=1（合计6）、文字局部Z=2（合计7），室内Player的Z=10；提示整体在人后，角色覆盖时自然遮挡。没有提升角色层级或改玩家代码。操作文字仅在当前身份、装备及距离符合现有规则时显示：工具“按E拿工具”，包裹“按E领取”，台面“按E审批”；新增两条英文键。工具提示置于小车旁下方，避免与已有证件教学面板重叠。工作完成、模态、离开范围或错误当前身份时不显示E承诺。

## 验证

Windows，Godot4.7.2.stable.official.ed1daf0bf，Compatibility，NVIDIA RTX3070 Laptop。godot简写本机可执行文件，仓库根执行；独立APPDATA在outputs/pickup_hints_20261203内profile／regression_profile／locale_profile，不更改用户存档。

| 命令 | 退出 | 观察 |
| --- | --- | --- |
| `godot --headless --path . --editor --import --quit` | 0 | 增量导入，原编辑器设置空路径诊断保留 |
| `godot --path . --fixed-fps 60 --script res://scenes/tests/staff/pickup_hint_review.gd` | 0 | 正式main，三种目标、中英960×540／1280×720／1920×1080共18幅，加3幅人物让开截图；21幅生成 |
| `godot --headless --path . --script res://scenes/tests/staff/service_hub_v2_feedback_smoke.gd` | 0 | 包裹、审批、205顺序和原工作反馈通过 |
| `godot --headless --path . --script res://scenes/tests/staff/global_service_hub_smoke.gd` | 0 | 原跨楼层共享工具／记录／审批和真实E操作通过 |
| `godot --headless --path . --script res://scenes/tests/core/localization_smoke.gd` | 0 | 本地化回归通过 |

专项夹具跳过已读的任务说明，冻结任务计时，安排先前任务完成事实及安全位置装备证件；实际进入工作间，并用真实输入E完成领取／审批。检查当前框数量、固定几何、呼吸两端、角色后层级、近／远／错误身份／模态提示和完成后隐藏。不是真人连续通关。初次夹具没有关闭201／203怪物说明，modal阻止进入导致失败，日志initial_review_failure.log保留；之后显式cancel_dialogue，只修夹具，不放宽进入条件。图形发现工具英文提示可能被证件教学挡住，已调整提示位置并重跑完整21幅。

本目录归档九张代表画面，已目视其中文1280×720人物前／后及英文960×540文本；其他12幅保留本机outputs，未逐张目视。不宣称全尺寸矩阵人工视觉验收完成。既有底部工作间提示及部分历史HUD英文混中文未在本次修复。未做全主线、干净检出、导出、Web或跨机器真人验收；发布候选的额外检查与远端CI以PR记录为准。

![工具提示](tools_zh_CN_1280x720.png)

![人物让开后包裹框](parcel_uncovered.png)

![人物让开后台面框](approval_uncovered.png)
