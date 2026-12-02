# 2026-12-03 D：完整 UI 操作路径收尾

唯一工程 C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa，分支 codex/story-notebook-polish。修改基于 2aada4a，保留此前九素材接入、全部 stash 和无关未跟踪文件。用户最新授权提交、推送、合入 main 并在完成后关机；最新已 fetch main=2869bb48c53dea959d89238884016a74adb239a0，其经理站姿、短信地址与网页试玩变更必须保留。合并复验另追加，不能以本记录代替同步后结果。

## 最终行为与根因

- HUD：无任务改为“当前目标”，读取经理交谈、当前任务目录/前置及完成记录，不能调用仅用于后段的 get_story_objective 冒称309已批准。进行中使用真实任务名、步骤和紧凑计时，待交付仍按真实状态；非进行状态不显示空状态/倒计时。360px默认便签，纸面九宫格可按长目标增加高度，不裁文字、不拉伸边角；点击保留原详情请求。去除重复任务播报和常驻泛操作说明，真实交互/错误保留。
- 装备与导航：同一顶部基准，空槽增加低对比证件轮廓和文字，生效保留标记/描边；槽区保留稳定高度，切换提示读取InputMap与现有教学状态。背包/笔记/暂停固定28px图标，52→136px标签，鼠标与真实Tab/方向/确认输入区分，普通游戏按键不重新撑开旧焦点。任务入口只留便签。
- 笔记：操作改为真实按键与动作分组；长正文使用系统中文无衬线和既有CJK回退，手写标题保留。增加操作/证件/怪物分类，纸页边界、单页码、外侧X、Esc保持。分类不显示未发现怪物名称。
- 翻页重做：旧实现截取/复制了包含封皮的整本画面。现 SubViewport 仅绘制单张04纸片、所属标题/正文/插图，正面、背面和旧静止对页独立，书脊/封皮不参与翻动。下一页右→左、反向左→右，0.6秒，纸背/阴影/遮挡随进度变化。动画不累计，关闭清理，首末页、键盘、回显、快速操作已检查。开合动画仍独立使用03封面，不用它冒充翻页。
- 档案：原全身图和字段保留，披露以 GameManager.has_met_monster 为准。历史跨局codex缓存不再覆盖当前存档的已遇见状态；缓存文件保留。实际新旧两份磁盘存档正/负向恢复在 journey-archive.log 检查，未改管理器或存档结构。
- 存读档：两列大照片，去掉常态Button框，只留照片美术与一处选中/焦点描边。原图保持比例，额外空隙透明，未给截图再加黑框；游戏本身的上下场景留白保留。编号、日期/时间、位置、时长集中两行；Unix时间按本机时区显示，旧UTC字符串回退。自动入口命名“查看自动存档”，不表现设置开关；空槽、损坏、覆盖和操作状态明确。原截图落盘、确认/取消、失败保护和恢复API不变，底部独立安全区。
- 封面：有效档案时新增主按钮“继续游戏”，仅从原服务列表选择最新有效槽、调用原load_memory；新游戏和读取次级，语言位于角落。新游戏在存在存档时确认，取消保留数据，加载失败显示错误。保留原入场动画。
- 目的地：标题“前往哪里？”，展示当前位置，只展示原API允许的楼层/工作间。需工作证的工作间提前标记禁用；目的地主要、取消次级，焦点限制在弹窗，Esc恢复原状态。已验证真实2楼与员工工作间切换，不改可达范围。
- 背包：收藏/佩戴标题分清，卡面固定区域与状态区分离，装备按钮原上移缩窄保留。新增小型卸下入口调用既有 CardManager.equip_card("NONE", index)，不删除收藏且仍受原身份调整守卫。状态立即跟随信号更新，点击/拖放/键盘保持。背包、笔记和目的地有可见控件焦点循环，不让Tab落到底层HUD。
- 暂停层次和剧情隐藏沿用原规则，存读档/历史关闭仍保留暂停，继续/Esc/返回恢复；手机/旁白/对白/309演出隐藏HUD及命中区，序章已读判定没有改变。

## 修改范围

生产：scenes/ui/{hud.gd,edge_action.gd,brass_assets.gd,help.gd,help.tscn,notebook_turn.gd,notebook_page.gdshader,memory_ui.gd,main_menu.gd,main_menu.tscn,play_overlay.gd,bag.gd,bag.tscn,task_ui_text.gd}；新增 empty_credential.svg 与 ui_focus_cycle.gd（含必要导入/UID）。上轮未提交 brass_v1 九PNG、brass_manifest 与相关正式依赖一并发布，不包含压缩包、art_sources原件、outputs临时存档或.godot。

测试：ui_journey_review新增；help_refinement、notebook_polish、hud_layout、hud_edge_alignment、ui_test及core/localization_smoke增量迁移/覆盖。没有改主场景、GameManager、CardManager、关卡、任务定义、员工/怪物规则、计时/追逐平衡及数据所有权。

## 环境、命令和结果

Windows，Godot4.7.2.stable.official.ed1daf0bf，Compatibility / NVIDIA RTX3070 Laptop。逻辑画布1280×720，canvas_items。图形运行中英文960×540、1280×720、1920×1080；脚本实例化正式 scenes/main.tscn 并准备前置，不是F6/HTML，也不是人工完整新局通关。测试APPDATA/LOCALAPPDATA隔离在 outputs/ui-journey 下，不写玩家真实存档。所有命令带 --path 本工程；独立脚本 --script res://scenes/tests/...，测试前置 -- --ui-smoke，普通启动不带测试参数。

|检查|最终实际结果|
|---|---|
|--headless --editor --import --quit|退出0，import-complete.log|
|ui/ui_journey_review.gd 图形|退出0，journey-archive.log；六组合封面/保存读取/照片/背包/暂停，48次Tab不离开背包，卸下/重装，实际服务存档、确认取消、最新档继续、较旧档隐藏后续发现，真实楼层/员工工作间与返回，键盘/回显|
|ui/notebook_polish_review.gd 图形|退出0，notebook-disclosure.log；中英三尺寸全部十页边界、五怪未知/解锁、十次开合/快速/中断重开、原按钮/快捷键和装备布局|
|同上 --turn-only|退出0，frames-disclosure.log；正反方向开始/正面/背面/结束，断言封皮位置和比例不变、页片仅520×616纸页内容|
|ui/hud_layout_smoke.gd -- --ui-smoke --after 图形|退出0，hud-final.log；无任务/真实201与202前置/进行中/待交付/完成/长目标/交互准备；已隐藏的状态不参与可见相交检查，进行中仍检查不重叠|
|ui/hud_edge_alignment_review.gd 图形|退出0，edge-complete.log；六组合，图标居中、最大展开及动画不碰装备、真实键盘与鼠标、点击才开背包|
|ui/bag_slot_alignment_smoke.gd 图形|中英small/normal/large六项退出0，drag-*.log；真实点击/键盘选择/拖放保留三卡|
|ui/memory_ui_smoke.gd --english 图形|退出0，memory-ui-final.log；六手动槽、自动槽保护、历史/输入隔离/空档/新局，预期坏历史版本拒绝警告保留|
|core/localization_smoke.gd --headless|退出0，localization_smoke-final.log；紧凑时钟仍保持本地化tooltip与实时数字，暂停世界/快照不变|
|ui/help_refinement_smoke.gd --headless|退出0，help-complete.log；原真实遇怪记录、旧缓存不能向新局披露、模态释放|
|ui/pause_routes_review.gd --headless|退出0，pause_routes_review-final.log；保存/读取/历史→关闭→暂停→继续，Esc/菜单|
|--headless res://scenes/tests/ui/ui_test.tscn -- --ui-smoke|退出0，ui-final.log；任务视图、楼层、真实计时与无私有Timer、模态和失败接口|
|core/memory_cross_process_smoke.gd --headless，再独立进程 --load|退出0/0，restart-save/load.log；真实文件、截图描述、楼层/位置/任务/剩余时间/收藏佩戴生效身份/309后跟随/检查点恢复，预期坏数据警告保留|
|ui/story_chrome_cg_review.gd --english 图形，再独立进程 core/memory_cross_process_smoke.gd --headless --english --load|退出0/0，cg-save/load.log；实际309的当前12拍后结算、隐藏HUD/无命中区，重启读取跟随。非人工从新局跑到309|
|git diff --check|通过|

## 保留的失败与修复

- notebook-first/journey-first：新增分类循环复用了_show_page参数名，脚本解析失败；仅停止对应测试进程，修复命名并重跑，未动正式游戏和其他项目。
- notebook-next：按键HBox未设置水平扩展，动作被挤成窄竖列。修正真实容器，保留所有纸页边界断言。
- journey-next：长英文目标暴露任务纸等比贴图与动态面板高度不一致。现保护角饰的九宫格随内容扩展；同时移除误用后段目标API导致提前提309的问题。
- ui.log、localization_smoke.log：旧断言强制无任务显示“当前无任务”、计时行必须含“Time left”。按新要求改为“当前目标”及紧凑数字，仍验证当前任务名/时钟值/英文tooltip与暂停快照，未删计时断言。
- hud.log：不可见的状态Label残留旧矩形不应判作可见遮挡；现在隐藏状态另验、可见状态继续检查相交。
- edge-verified.log：上一个脚本的默认自动档触发新游戏确认，后续并未进入游戏；夹具已隔离真实服务目录，保留所有聚焦、悬停、点击断言。
- help-disclosure.log：独立帮助场景没有楼层host，capture_memory_state返回空字典；没有绕过校验。磁盘新旧存档恢复的正/负向验证移至真正main+MemoryService的journey-archive.log。独立帮助场景仍保留缓存/遇怪/新局披露检查。

## 证据与未验范围

本目录图片由Compatibility真实窗口输出，已目视检查代表中英各尺寸。hud_*.png是紧凑HUD，cover_*.png是主次入口，memory_*.png是两列照片/集中信息，bag_*.png与drag-*.png是状态/操作区，pause_*.png与destinations.png是弹窗；zh_CN_1280_page_0.png与en_960_page_0.png是按键阅读页，unlocked_*/unknown_zh.png是档案；turn_start/front/back/end.png与reverse_*为纸片开始/中间/结束。cg/en960_309.png是正式309隐藏HUD，cg/en960_save/saved.png是原存档流程。

未进行真人完整通关、连续录屏、跨机器/非Windows字体、Windows/macOS/Web导出成品验收。网页试玩工作流为团队main新增，本轮不冒称重新验收。用户关机指令覆盖先前“保持窗口打开”；发布和同步成功后才执行，不强制关闭其他应用未保存内容。

## 最新 main 合入后的复验

实际测试代码提交 b0a9aaa7b8bd2072b2f1f7fbb801c0595d95f0ab，包含 main@2869bb48c53dea959d89238884016a74adb239a0。冲突仅 docs/progress.md 与 docs/qa.md，完整保留双方记录；经理站姿、短信地址、网页工作流未覆盖。Godot 4.7.2.stable.official.ed1daf0bf，Windows Compatibility；测试使用 outputs 下独立 APPDATA，保留玩家存档和全部 stash。

- 资源导入、localization_smoke、pause_routes_review、help_refinement_smoke：均退出0，merge-import/localization/pause/help.log。
- 正式 main 的中英六窗口操作路径与新旧存档披露：退出0，merge-journey.log；正反翻页中间帧：退出0，merge-frames.log。对应 postmerge-* 图片与最终生产代码一致。
- 跨进程保存和读取：按 CI 原命令 --headless --script res://scenes/tests/core/memory_cross_process_smoke.gd -- --ui-smoke（独立第二进程再加 --load），均退出0，merge-save-correct/load-correct.log。当前 main 的309为12拍修订稿，保留该稿与完整结束后结算规则；加载恢复跟随、任务、计时、身份及检查点。
- 初次误用该自动脚本时漏传 --ui-smoke，使真实309章节卡尚未关闭而脚本预期进入第一拍，后续断言连锁失败；merge-save/load.log保留失败。未修改CG、测试断言或任务规则。改用工作流规定的完整命令后通过。正常展示不带该测试参数。
- 完整PR检查包含九张正式PNG、导入描述、helper/UID、英文翻译和历史三轮UI修改；不包含压缩包、原始素材目录、.godot、临时存档及无关导入文件。修改不进入任务/发卡管理器。
- 未完成范围仍为真人完整通关、连续视频、跨机器字体和导出成品验收；不能用本轮自动图形夹具替代。
