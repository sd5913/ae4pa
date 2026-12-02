# 2026-12-03 D：Monster Hotel UI Assets v1 正式接入

工程唯一目录：C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa。
分支 codex/story-notebook-polish；HEAD 2aada4a5c4a5bcaa8cc1cfe567e173cacb1a7042 + 本轮未提交修改。未新建 worktree/工程，未切换分支、推送、合并、清理或修改 stash。此文对应工作区代码，不冒称已有新提交。

## 素材与实现

安全校验 ZIP 每个目标路径在 art_sources 内，无覆盖解压到 art_sources/monster_hotel_ui_assets_v1（只保留包内一层目录）。完整阅读 README、manifest、generation_specs。九张正式 PNG 复制至 assets/final/ui/brass_v1，逐张 SHA256 与包内 manifest 一致，旧素材、角色、员工证不改。导入描述均启用 fix_alpha_border，未提交 .godot。

|PNG|正式显示入口|
|---|---|
|01_pause_door_hanger|play_overlay.gd 的暂停界面；有效图670×1753等比放入268×701.2设计区域，内容位于(26,247,216,348)，避开吊孔/扇纹/底部旅馆。继续主按钮，保存/读取双列、历史、较弱返回。楼层选择继续使用原面板与请求|
|02_notebook_open|notebook_cover.gd，去透明留白后左右页片，完整书脊/角饰，1120×658设计比例；原旧背景不用，资源仍保留|
|03_notebook_cover|同一组件独立封面；0.5秒封面转开与左右页片展开，0.3秒合拢，不再缩放整本界面|
|04_turning_page|notebook_turn.gd + notebook_page.gdshader，使用裁出有效边界的真实纸片纹理与 alpha 蒙版；书脊轴正反翻动约0.6秒，正/背面截图包含所属文字，独立阴影和明暗；关闭可取消。页脚在捕获前实际隐藏，结束恢复，没有切掉页脚造成的横向接缝|
|05_memory_photo_frame|memory_ui.gd 每个存档的真实 Preview 在框下，比例不变，透明窗口按原图坐标适配；编号位于纸框底栏，时间/位置/用时独立显示在框下。保存、覆盖确认、取消、读取、旧档兼容代码不变|
|06_task_receipt|hud.gd：真实任务名/目标/状态/计时；整个便签点击发送原 task_details_requested。只按真实标题/步骤/状态变化做0.35秒轻微反馈，不因倒计时逐帧闪烁|
|07_credential_clip_frame|HUD两个证件的上层透明夹框；现有员工证用已有 fitted_art_for 去原图透明留白、等比置于内窗。亮框加“◆生效”文本，未生效降亮度；无新装备状态|
|08_navigation_tab|edge_action.gd；保留清晰 SVG，固定图标区，52→136px展开，圆弧/直边由保护边角的九宫格显示。只留背包/笔记/暂停，旧 TaskButton 在隐藏容器里保留接线，任务详情改从便签进入|
|09_button_paper_strip|笔记上下页的独立纸条按钮；等比预制小纹理后保护两端九宫格，正常/悬停/按下/禁用/焦点都有独立样式|

brass_assets.gd 缓存裁出的纹理。brass_manifest.gd 按包内 manifest 生成显式 PNG 预加载与 Rect2 边界；导出配置未包含新 JSON，因此运行不依赖 FileAccess 动态读取此 JSON，不必修改 A 的导出设置。JSON 保留供核对。实际导出包尚未验收。

笔记全部十跨页文案、原怪物解锁/磁盘数据与中英字体保留；左页固定“观察札记”及完整全身素材，右页紧凑字段、未知资料六项问号。只保留一套跨页组编号。已读序章/剧情 HUD 隐藏、背包装备按钮上移缩窄、拖放/键盘逻辑均保留。没有改任务、计时、追逐、发卡、309结算或管理器状态。

## 修改文件

- scenes/ui/brass_assets.gd、brass_manifest.gd（新增、含UID）；assets/final/ui/brass_v1/九张PNG、导入描述、manifest.json。
- scenes/ui/notebook_cover.gd、notebook_turn.gd、notebook_page.gdshader（新增shader含UID）、help.gd、help.tscn。
- scenes/ui/play_overlay.gd、hud.gd、edge_action.gd、memory_ui.gd。
- scenes/tests/ui/brass_assets_review.gd（新增含UID）、notebook_polish_review.gd、hud_edge_alignment_review.gd、hud_layout_smoke.gd。
- 本目录证据、docs/qa.md、docs/progress.md。背包原生产脚本和场景未修改。

## 环境、命令与真实结果

Windows / Godot 4.7.2.stable.official.ed1daf0bf / Compatibility / NVIDIA RTX3070 Laptop。逻辑画布1280×720、canvas_items；图形夹具分别设置实际960×540、1280×720、1920×1080窗口。每项以 --path 本工程启动，测试APPDATA/LOCALAPPDATA隔离在 outputs/brass-v1，未覆盖玩家真实存档。下列脚本均在 scenes/tests/，独立脚本加 --script res://scenes/tests/路径，测试前置 -- --ui-smoke；普通启动不带测试参数。

|命令/检查|实际结果|
|---|---|
|--headless --editor --import --quit|退出0，import-last.log，无资源/脚本错误|
|ui/brass_assets_review.gd 图形|退出0，assets-last.log；九素材、透明窗口、真实服务保存、便签真实点击且任务状态不变、暂停/照片框中英三尺寸、封面展开/翻页中关闭/重新打开|
|ui/notebook_polish_review.gd 图形|退出0，notebook-last.log；十页中英三尺寸、五怪未知/解锁、纸页边界、十次开合、快速/反向/中途关闭、HUD/快捷键、原背包六组布局、暂停六组|
|同上 --turn-only 图形|退出0，frames-mapped.log；最终正/反向正面和背面中间帧|
|ui/hud_layout_smoke.gd -- --ui-smoke --after 图形|退出0，hud-serial.log；无任务/进行中/待交付/完成/长文本、交互准备与楼层、原背包/暂停；新增断言确认长文本夹具确实可见|
|ui/hud_edge_alignment_review.gd 图形|退出0，edge-serial.log；中英三尺寸，图标固定、收起/展开/运动中不遮证件、Tab聚焦不激活、真实鼠标点击才开背包|
|--headless res://scenes/tests/ui/ui_test.tscn -- --ui-smoke|退出0，ui-final.log；真实任务视图、楼层请求、模态与失败接口|
|ui/help_refinement_smoke.gd --headless|退出0，help-verified.log；十页、原遇怪解锁和持久化、模态|
|ui/pause_routes_review.gd --headless|退出0，pause-verified.log；三记忆入口、关闭保持暂停、继续/Esc/返回菜单|
|ui/memory_ui_smoke.gd 图形 --english|退出0，memory-ui.log；六手动槽、自动槽保护、空档禁读、原历史/输入隔离/新局生命周期。故意损坏历史版本的拒绝警告符合断言|
|core/localization_smoke.gd --headless|退出0，localization_smoke.log|
|core/memory_cross_process_smoke.gd --headless；再次独立进程 --load|均退出0，save.log/load.log；真实状态保存/恢复，预期损坏状态拒绝警告保留|
|ui/story_chrome_cg_review.gd 图形 --english；再由 core/memory_cross_process_smoke.gd --headless --english --load|均退出0，cg-save.log/cg-load.log；真实309演出隐藏所有HUD与命中区，完整36拍后结算；存档重启恢复跟随/任务/证件/时间/位置。夹具准备前置，不是人工完整新局通关|
|git diff --check|通过|

### 失败记录保留

- assets-first.log：首次中文960暂停内容安全区失败。原因是原 PanelContainer 的最小尺寸在重新挂载时尚未更新；现在在容器更新后重设内区，保留原安全区断言。
- hud.log：原夹具只收藏、不装备证件，也未领取现行清洁工具/进入STAFF，就尝试完成201和202，失败属真实规则拒绝。测试现在用现有 equip_card、collect_cleaning_tools、change_service_area API 准备，保留原成果、交付、交互进度断言，未改玩法。
- hud-verified.log：补充可见性断言发现旧夹具在停止HUD process前没恢复剧情显示；现先读取正常 story guard 重新同步，再停显示刷新以展示长文本，无强制显示或删断言。
- edge-verified.log：并行图形窗口时键盘聚焦断言曾失败，保留日志；同样断言串行重跑 edge-serial.log 退出0。未将该次失败改记为通过。
- ui.log：初次遗漏 --ui-smoke，场景停留交互模式，无测试结论；只终止已核实的对应测试进程，正确参数重跑 ui-final.log 退出0。
- 目视中发现浅纸白字、原员工证透明画布导致卡面过小、照片元数据贴边、页脚遮罩横向接缝，分别已修复；最终图像以本次文件为准。原 outputs 下日志/早期图片不清理。

## 实际图形证据与限制

截图全部来自真实 scenes/main.tscn 实例的脚本驱动窗口（Compatibility），不是HTML预览或F6独立素材预览。六组合PNG保留本目录；已目视查看中文1280/1920、英文960等代表画面、深底导航/证件夹、浅纸页与暂停、实际CG。

- zh_CN_1280_page_0.png、en_960_page_5.png：双页、未知资料。
- unlocked_zh_CN_6.png、unlocked_en_6.png 等：五种完整怪物/已解锁资料，未拉伸半身图。
- opening_cover.png、closing_cover.png：真实封面开合中间帧。
- turn_front.png、turn_back.png、reverse_front.png、reverse_back.png：最终真实纸片翻越书脊的正/背面，非连续录屏。
- pause_*.png、memory_*.png：暂停与原存读档真实入口，中英三尺寸。
- collapsed_*.png、expanded_*.png：新便签、证件夹和侧栏；after-active/ready/completed/long-fixture.png：真实状态/明确标注的长文本夹具。
- cg/en960_309.png：正式309演出中没有HUD；cg/en960_save/saved.png：实际原保存入口。

没有录制连续视频、人工从新局完整通关、跨机器/非Windows字体或导出包验收，不能用自动化替代这些结论。正式普通游戏最后单独从本目录 project.godot 启动（run/main_scene=scenes/main.tscn），不带 --ui-smoke；运行信息见 normal-main.log。

普通启动确认：Godot GUI 窗口标题 Monster Hotel (DEBUG)，Responding=true；命令 --path C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa --log-file ...\outputs\brass-v1\normal-main.log，无 --ui-smoke/--script。启动日志只有 Godot/Compatibility/RTX3070 信息，无脚本错误。当前窗口保持打开。测试代码/正式素材 SHA256 见 tested_files.sha256；本轮没有新提交号。
