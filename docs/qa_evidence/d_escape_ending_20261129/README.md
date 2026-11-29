# D 逃脱结局 CG 接入验证（2026-11-29）

基线 main@f32cb81a2f8efe93391cfe6d3e2982b910358467。实测实现提交 7951aad4113d19f71d1f65f31587b1cbc4a12d15；远端提交 cd791f5faf97d49537896d5c3ef298c06b4905d7 的树与之完全相同：086e182132474b91dafb21f2fe32359d2d60eb0a。后续提交只补交接和证据。

## 行为

真实 EXIT 资格仍由 GameManager 判定。既有 game_won → LateMainline → LATE_ENDING 入口不变。终章标题后播放三张新 CG（拥抱、牵手、奔跑）和 29 条旁白／对白，中文／英文均支持；每张图只缓慢推进一次，换图叠化 0.65 秒，换图期间阻止重复输入。正常比例覆盖视口，人物不被拉伸，不重复叠加半身立绘。CG 期间隐藏会挡脸的存读档快捷栏，但仍记录已读历史。对白完成后既有通关页显示一次；中断及重新播放清空 CG 状态。

这是三关键帧推镜与叠化，不是人物骨骼动作动画，也不依赖 MP4。其他剧情段落逐项 JSON 比对相同。没有修改 GameManager、任务、计时、存档恢复、Player 或新建项目目录。

## 环境与结果

Linux，Godot 4.7.2.stable.official.ed1daf0bf。图形运行使用 gl_compatibility / Mesa llvmpipe；无音频 Dummy。

| 检查 | 结果 | 证据与前提 |
| --- | --- | --- |
| `godot --headless --path . --editor --import --quit` | 退出 0；无脚本解析错误 | [import.log](import.log) |
| `--script res://scenes/tests/ui/escape_ending_smoke.gd -- --ui-smoke` | 无窗口功能检查退出 0 | [headless_focused.log](headless_focused.log)；在隐藏主菜单的正式主场景中设 WON，非真实通关夹具 |
| 同一结局检查，Compatibility 图形窗口 | 退出 0 | [graphics.log](graphics.log)、[结果](graphics_result.json)；中英各 960×540、1280×720、1920×1080，18 张画面本地捕获，下方保留代表帧 |
| `--script res://scenes/tests/core/late_mainline_main_flow_smoke.gd -- --ui-smoke` | 退出 0 | [late_zh.log](late_zh.log)；前段任务／309 为该既有测试的夹具，实际后段任务与 EXIT 输入 |
| 上项增加 `--english` | 退出 0 | [late_en.log](late_en.log) |
| `--script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke` | 退出 0，完整路线断言 PASS | [full_route.log](full_route.log)；正常新局、八项任务、真实 309 CG、真实 EXIT、29 条结局、通关页；沿用确定位置、员工朝向和计时控制 |
| `--script res://scenes/tests/ui/story_surface_smoke.gd -- --ui-smoke` | 退出 0，STORY_SURFACES PASS | [story_surfaces.log](story_surfaces.log)；序章、手机、对话输入与返回菜单回归 |
| `git diff --check` | 通过 | 包括新增代码、数据与文档 |

鼠标使用根视口的真实 push_input 路径（局部视口坐标），交替键盘与鼠标推进；检查 29 行内容、每帧对应、双语翻译、文本边界、叠化输入锁、历史恰好记录一次、演出完成／中断／重播的清理。测试不是仅发送 pressed 信号。

## 实际画面

已目视检查三个 CG 动作和中英三尺寸的代表帧：无重复立绘、快捷栏挡脸、人物比例拉伸、文字截断。保存代表帧：

- [中文 960 奔跑](zh_CN_960_run.png)
- [中文 1280 拥抱](zh_CN_1280_embrace.png)
- [中文 1280 牵手](zh_CN_1280_take_hand.png)
- [中文 1920 拥抱](zh_CN_1920_embrace.png)
- [英文 960 拥抱](en_960_embrace.png)
- [英文 1920 牵手](en_1920_take_hand.png)

## 保留的初轮问题与限制

初轮无窗口测试的屏幕坐标没有转换为伸缩后的视口坐标，造成小窗口鼠标断言失败；[原始失败日志](initial_input_fixture.log)保留。修正为局部视口坐标后复测通过，没有弱化断言。图形检查发现旧快捷栏遮挡奔跑图的人物，[初轮画面](initial_rail_overlap.png)保留；现已在结局期间隐藏快捷栏。

完整路线保留 203／205 的 TASK_INACTIVE 诊断；退出时出现 2 个 ObjectDB 对象和 1 个资源未释放提示，未阻止其退出 0。不能仅凭这次日志确定泄漏来自本次改动，尚未定位。图形驱动保留不支持 V-Sync 更改的环境警告。结局专项图形检查及剧情表面回归没有同类退出资源错误。

尚未验证 Windows／macOS、本机 ae4pa、目标平台导出、真人完整试玩、逐帧人物动作或配音。本次是仓库分支交付，不能据此声称用户电脑已经同步或 main 已合并。
