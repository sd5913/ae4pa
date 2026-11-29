# 309警报CG发布候选 · 2026-11-29

基线 `8f95d7dc5e7998a739a759980257b185bba3aa33`（PR93合并后的main），运行提交 `f9429611241f0bbce487017f6343758e873e798b`，分支work/309-alarm-cg-20261129。Windows / Godot `4.7.2.stable.official.ed1daf0bf`。

用户本轮授权同步main、push并合入main，随后明确本地结尾CG先不合入。发布从最新main独立建立worktree；只接入309重逢后的警报／牵手双CG和11拍文案。本地终幕、立绘放大、其他候选美术均保留在原工作区，不包含于本次发布。main原有29拍结尾的数据、三张结尾CG、EscapeEndingArt接线、输入门控和记忆清理原样保留，另跑原结尾专项确认。

## 范围与审查

- 两张确认PNG原样复制，导入描述与UID均纳入。六段旁白使用无括号背景字；长鼻客两句和Carol平常半身按稿；楼下员工和最后Carol仅对白框。
- 真实309救援完成后仍由Room309Reunion→LateMainline.play_alarm触发。ALARM独立背景支持逐拍切图；握手旁白在83%–96%高度，人物CG两拍关闭暗色Tint，走廊保持原罩层。无背景任务对白沿用原当前场景。
- 历史完整清单继续作为历史稿，新alarm源稿由JSON内source_file/source_line准确指向alarm_revision_source.txt。新拍ID与原章节无冲突。
- 最新main全稿原218拍（含29拍结尾），本次增加2拍至220；旧逐句测试仍写194，按实际拍数更新且保留逐句内容／表情断言。首次逐句检查还发现main有四句既有员工工作间任务文案缺少英文；补齐这四条翻译，中文及任务流程未改。初次失败日志complete.log和最终complete_final.log均保留。
- 按项目PR风险审查检查全部13个运行／测试路径、两张素材和.import、.uid、调用者、完成信号、模态与保存限制。未发现本次改动引入的阻断问题；新主线四句英文缺失已修复。已逐项比对JSON，仅alarm节变化，其余章节与基线完全相同。未改管理器、工作点、音乐、存档数据结构或CI配置。

## 实测

工作树初始无.godot缓存，先干净导入；各检查使用独立APPDATA。以下命令均以本worktree为--path；除补齐四句英文外，运行文件测试时与运行提交字节一致，见runtime_sha256.json。

| Godot参数 | 结果 |
| --- | --- |
| `--headless --editor --import --quit` | 退出0；翻译补齐后再次导入亦0 |
| `--headless --script res://scenes/tests/core/foundation_smoke.gd` | 退出0，正式main启动／管理器／移动与失败生命周期 |
| `--headless --script res://scenes/tests/ui/complete_dialogue_smoke.gd -- --ui-smoke` | 最终退出0，220拍／23表情／英文与完成隔离 |
| `--headless --script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke` | 退出0，正常新局八真实任务、真实309→ALARM、共享工作间、两段循环音乐、实际EXIT及成功页，旧最终断言保留 |
| `--headless --script res://scenes/tests/ui/escape_ending_smoke.gd` | 退出0，原main29拍结尾、六组合、图序／输入／历史／取消与重播 |
| `--script res://scenes/tests/ui/alarm_cg_review.gd` | 退出0，ALARM_CG PASS，66幅Compatibility真实画面；中英×960×540、1280×720、1920×1080×11拍 |

图形设备NVIDIA RTX3070 Laptop GPU / OpenGL3.3 Compatibility。已查看本目录两个66状态总览与原尺寸末两拍、长英文广播：图序、立绘、下方旁白、人物CG原色、文字边界正确。完整PNG保存在本机work/alarm_publish_captures。夹具还验证真实ALARM适配器、读段禁存、切图期输入锁、单次完成、恢复HUD／世界输入、取消和重开。它是跳过序章后的展示夹具，真实309交接由完整路线覆盖。

诊断：导入保留Windows编辑器safe-save提示；完整路线尽管退出0，退出时还报告2个ObjectDB实例和1个资源未释放，原203／205测试操作也保留TASK_INACTIVE诊断。此处不把这些日志写成无错误或真人验收。未另测真人连续试玩、跨设备／macOS或本地导出；GitHub CI和最终合并状态由本次PR记录。

发布目录的文本日志只规范行末空白与结尾空行，原始进程日志继续保留本机work/alarm_publish_*.log；断言与诊断内容未删改。

## 同步 main@2eff170 后复验

PR首次CI通过后，main新增PR94的逃脱与音效。将main@2eff170合入发布分支，解决文档、翻译追加和LateMainline同位置冲突：保留新逃脱流程、全部音效、has_visible_exterior接口和play_finale_music接线，同时启用ALARM的逐拍双CG。JSON再次比较，仅alarm节与该main不同；本地结尾CG仍未纳入。runtime_sha256.json属于首轮实测，合并后的13路径指纹另见merged_runtime_sha256.json。

Windows Godot4.7.2重新导入、foundation、220拍完整对白、hotel_audio_smoke、更新后的full_mainline_escape_smoke、原29拍escape_ending_smoke和66幅Compatibility alarm_cg_review全部退出0。完整路线包含新核验、追捕、重试、领单批准、真实EXIT和The Final Word终章配乐接线；原结尾输入／历史／取消／完成测试保持通过。新日志为merge_*.log，66幅截图存本机work/alarm_merge_captures，并查看1280×720底部旁白与无遮罩人物CG。导入仍有safe-save提示；结尾专项进程退出仍报告2个ObjectDB实例和1个资源未释放。完整路线保留TASK_INACTIVE诊断，本轮退出没有额外资源释放提示。不替代人工音效试听、真人连续试玩或跨平台验收。
