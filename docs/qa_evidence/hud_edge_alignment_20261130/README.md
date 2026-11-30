# HUD最新main整合验证 2026-11-30

基于 main@0f11503（包含共享工作间、新音乐、角色跑步与保安动作），选择性接回此前本机 HUD 改动。原成果保留在 work/member-D-caizhichun@3af4b16；发布分支 codex/hud-edge-alignment-publish。没有带入旧整合WIP或素材ZIP，没有修改任务规则和角色行为。

隐藏装备上方A/B并去除其高度；按可见边框裁去透明留白，保持原始比例并与任务牌顶边对齐。右侧52/136像素收起/展开通道、28像素图标固定居中、展开不覆盖装备及切换提示。复用原四按钮请求与焦点/鼠标行为。修复button_motion在按钮重挂载时重复连接信号：已有连接只恢复追踪，不再安装第二套回调。

Windows Godot 4.7.2.ed1daf0bf / Compatibility / NVIDIA RTX3070 Laptop。导入退出0。正式 scenes/main.tscn 由独立脚本准备序章结束及装备一张保洁证的夹具；非人工完整通关。

命令：Godot --path 本项目 --script res://scenes/tests/ui/hud_edge_alignment_review.gd -- --ui-smoke，退出0，HUD_EDGE_ALIGNMENT PASS；中文/英文960×540、1280×720、1920×1080，收起/展开及过渡每帧无遮挡、图标居中、装备框对齐、键盘聚焦与鼠标悬停不执行、点击打开背包全部通过。实际截图见本目录12张PNG。英文960展开、中文1280收起另经图片目视核对。Godot --headless --path 本项目 res://scenes/tests/ui/ui_test.tscn -- --ui-smoke 退出0。最终日志未见SCRIPT ERROR。git diff --check通过。

第一次在导入尚未结束时启动的检查缺少音频缓存，停止后等待导入结束重跑；另一次发现重复信号连接，修复后重新运行，以上仅登记最终结果。原11月29日证据保留其基线，不冒充最新main验证。
