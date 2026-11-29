# Carol两段自言自语表情替换

2026-11-29，基于main@9dc1e37，个人分支work/carol-ui-ironic-20261129，未提交的本地修改。运行代码仅改carol_ui_flow.gd的_show_beat显示调用：背包双证教程和TASK_TIMEOUT自言自语均明确使用确认立绘“气笑了”，沿用既有逐拍呈现接口。文案、输入、模态、超时状态和重试逻辑未改。

用户图2与运行素材assets/final/confirmed_characters_20261126/carol/ironic.png的SHA256完全一致：e11936af7324247e802f65cf3fdb4a9c8f3f79ad48058f47317ebb8133c0f504，因此无需复制新图或改全局Carol默认表情。

Windows / Godot4.7.2.stable.official.ed1daf0bf / OpenGL3.3 Compatibility / RTX3070 Laptop。增量编辑器导入退出0，仍报告编辑器safe-save提示。隔离APPDATA的临时画面夹具加载真实main.tscn，跳过序章并完成经理介绍，使用CardManager领取和装备两证触发真实教程；推进到背包说明，拍摄中英×960×540、1280×720、1920×1080。关闭教程后调用GameManager.fail("TASK_TIMEOUT")触发真实失败分发，拍摄超时第二句的同六组合，随后按E完成并确认原失败菜单可见。夹具在1F加速展示并暂停任务时钟，没有走真人完整任务；非真实计时到期验证。进程退出0，输出见preview.log，12幅画面总览及两张原尺寸截图已检查：立绘闭眼气笑、文字可读且无新遮挡。临时夹具和全部PNG保存在本机work/carol_ironic_preview.gd和work/carol_ironic_captures。此次是局部展示替换，未重复跑完整路线或导出。

当前用户已打开的游戏进程保留原状态，没有为检查而重启；再次启动游戏会加载此修改。
