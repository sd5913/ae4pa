# 经理站姿与开场地址发布复验

用户2026-12-02授权push并合入main。运行候选 `0a78c9f770978ad6702229de419a8de282f10f85` 已整合远端 `main@1bd39b5a296418ba5d04f5abef1c86309c62a533`；仅追加文档有冲突，双方记录保留。对远端main的21文件差异逐项核对，运行增量仅经理绘制适配器、正式开场TSV／剧情JSON／英文词条，对应测试与文档。保留远端保安起步、Carol v7、存档UI和三人CG等更新。使用项目pr-risk-review检查资源路径、UID、员工状态、输入归属与翻译，无支持阻断此次范围的新增发现。

Windows Godot4.7.2.stable.official.ed1daf0bf，在独立无缓存worktree完成以下命令，全部退出0（godot为本机可执行文件简写）：

- `godot --headless --path <checkout> --editor --import --quit`
- `godot --headless --path <checkout> --fixed-fps 60 --script res://scenes/tests/core/foundation_smoke.gd`
- `godot --headless --path <checkout> --fixed-fps 60 --script res://scenes/tests/ui/complete_dialogue_smoke.gd`
- `godot --headless --path <checkout> --fixed-fps 60 --script res://scenes/tests/staff/manager_standing_review.gd`
- `godot --headless --path <checkout> res://scenes/tests/staff/staff_core_smoke.tscn`

checkout为 `outputs/manager_address_publish_20261202/checkout`，独立APPDATA为同目录外 `profile`，实际调用使用绝对路径。原始日志随本页归档。候选headless专项仍逐帧覆盖18秒实际经理巡逻以及左右停点的六静止状态。旧工作区的Compatibility经理两停点及中英三尺寸短信截图详见上级和地址证据目录；本候选未再次跑图形尺寸矩阵、全路线、导出或跨机器真人验收。旧character_art_v2的15条Carol／Terese固定画布失败保留为已知限制，未修改其断言。

PR：[105](https://github.com/sd5913/ae4pa/pull/105)。远端CI与最终合并以PR记录为准，本页不预报通过或合并结果。此后若仅追加发布文档，运行代码仍为以上候选相同内容。
