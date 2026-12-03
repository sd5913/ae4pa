# 主菜单按钮出现即可响应（2026-12-03）

基线main@90b87da6f1fc6c0eee6656eb9ed63989186f7be4；分支codex/menu-early-input-20261203，本地未提交修改。

主场景加载初始化完成仍是前提。Godot在整棵场景ready完成后推进开场Tween：每个按钮开始淡入时启用自身，尚未显现者保持禁用、不可键盘聚焦。没有有效存档时继续／读取仍不可用。提前按新游戏结束剩余视觉Tween，再进入原有新局确认／启动逻辑；自然动画结束不重抓焦点，语言弹窗保持。返回主菜单重新清空显现状态，仍有单次启动防重入。

Windows，Godot4.7.2.stable.official.ed1daf0bf，Compatibility／NVIDIA RTX3070 Laptop。独立空存档APPDATA=`outputs/menu_reveal_20261203/profile`，命令在仓库根执行，可执行文件简写godot：

- `godot --headless --path . --editor --import --quit`：退出0，现有工作区增量导入；编辑器设置空路径诊断见import.log。
- `godot --path . --script res://scenes/tests/ui/menu_reveal_input_smoke.gd`：退出0，真实main，正常开场动画；原生viewport鼠标点击／Enter提前触发新局一次，序章正常打开；检查首次启用时main.is_node_ready、隐藏按钮、空档读取禁用、语言弹窗和焦点、返回菜单重新锁定、重复启动隔离。
- `git diff --check`通过；新增脚本和本页另行检查尾空格、相对链接。

图形模式自动输入夹具，不代表真人试玩。未作界面视觉调整，未执行六语言尺寸矩阵、已有存档确认／加载专项、完整主线、干净检出、导出、Web或跨平台验收。本次不提交推送、不改已确认的工作间提示预览。旧运行进程需重启后才读取修改。


## 有存档时点击延迟复现与修复

此前空档测试没有复现用户截图的存档确认路径。仅将用户存档目录的JSON副本复制到独立APPDATA `outputs/menu_latency_20261203/saved_profile`，未更改原存档；真实backend识别最新slot4。Windows4.7.2 Compatibility，修复前同进程同步处理“新游戏”约12189.54ms、确认OK约12421.668ms；弹窗下一帧约10.21ms，实际重复start_game约122.29ms。证据支持主要延迟来自菜单状态刷新反复list_memory_slots，而列表会完整校验存档并读取楼层资源。

菜单现在只在准备／重新进入和显式refresh_memory_entry时更新最新存档索引，显现、动画结束、切语言、弹出确认和确认OK禁用按钮均复用该索引；真正load_memory的backend完整校验未修改。用同一副本复测：新游戏处理4.008ms，弹窗下一帧9.938ms，确认启动146.609ms。两轮主场景准备约22.6／22.4秒，仍先加载初始化完毕才允许按钮点击，此项未宣称提速。计时为本机单次诊断，不是跨机器性能保证。

`godot --path . --script res://outputs/menu_latency_20261203/click_profile.gd` 在同一独立存档副本APPDATA前后均退出0；脚本／副本保留本地outputs，不上传用户存档。四份归档日志见本目录saved_click_before.log、saved_click_after.log、cached_review.log、localization.log。

最终 `godot --path . --script res://scenes/tests/ui/menu_reveal_input_smoke.gd` Compatibility退出0：保留原先ready、鼠标／Enter、弹窗焦点等覆盖，额外用计数provider断言确认／取消／OK不触发存档重扫、取消不启动、确认进入真实序章、显式刷新替换过期的有效存档状态。该计数provider只供UI夹具，前后计时另使用真实backend及存档副本。`godot --headless --path . --script res://scenes/tests/core/localization_smoke.gd` 在另一个独立空APPDATA退出0。git diff --check通过。未执行干净检出、Web／导出／全路线或跨平台验收；未修改存档格式、校验规则或工作间UI。当前运行的旧游戏需重启。本次仍未提交推送。
