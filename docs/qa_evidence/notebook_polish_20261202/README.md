# 剧情工具栏与随身笔记 · 2026-12-02

工程唯一目录 C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa。基线1bd39b5；工作分支codex/story-notebook-polish。本轮没有新项目、worktree、stash恢复、推送或合并。原stash@{0}（0f2636a）保留。

## 实现

- 移除标准剧情组件内的MemoryRail及所有按钮，不留透明热区或焦点目标。封面读取及暂停菜单中的存读档/历史仍使用原真实后端。HUD读取现有剧情模态与实际对白可见性，隐藏Margin及EdgeActions；剧情结束恢复。309正式主场景CG已作额外断言及截图。
- 跳过按钮仅在原已读条件允许的序章显示。非序章不显示该控件，没有修改已读事实或剧情进度。
- 十个双页跨页（左右页共20纸面）使用原handbook_spread底图的真实纸张区域，无大块纯色内容面板，无滚动正文。正文各自限制在两页安全区域；页码、外侧翻页和书外矢量X。
- 开启0.48秒展开；翻页0.14+0.16秒，纸片与右页同步折动、左侧淡出入；关闭0.30秒。单一Tween、忙状态锁、关闭可打断，结束才释放help模态。中途重新打开排队并重置几何/透明度。读档/重试清空模态时取消尚未完成的关闭动画。
- Windows现有楷体（KaiTi/STKaiti）与Segoe Print用于真实手写字形；项目自带中文字体为缺字回退。没有倾斜普通字体伪装，也没有复制分发系统字体。其他系统可能使用回退，未作跨平台字体目视验收。
- 控制、三证、装备任务及五怪页面中英全文重写为玩家自然语言。角色名仍由原角色映射/本地化读取；规则核对现有怪物规则及任务管理器，没有修改条件。文案独立在notebook_content.gd，静态preload自动成为导出依赖，不需改A的导出配置。
- 档案左页使用正式半身图；未遇见的五种怪物共用同一个无身份SVG轮廓，所有六项值均为？？？，标题不透露姓名。右页姓名/种族/性格/爱好/观察记录/应对提示对齐；无依据的种族与爱好为待观察。沿用原遇怪记录、配置和GameManager.has_met_monster；原管理器线索适配到左页，不另存玩法状态。
- 装备按钮上移18逻辑像素、宽124减至100，两个槽居中；标签为“装备到 A/B”及Equip A/B。卡片绘图区底部留出8px间隔，仍等比显示；点击、拖放、键盘代码不变。

## 真实验证

Windows Godot4.7.2.stable.official.ed1daf0bf，Compatibility，RTX3070 Laptop。测试APPDATA/LOCALAPPDATA均隔离到outputs/notebook-polish-20261202子目录，没有修改玩家正式存档。界面脚本实例化正式scenes/main.tscn并通过既有入口/公开API准备测试前置；不是人工从新局完整通关。

| 检查 | 最终结果 |
|---|---|
| --headless --editor --import --quit | 退出0，无解析错误 |
| notebook_polish_review.gd 图形运行 | PASS，退出0 |
| 十跨页中英960/1280/1920窗口文字固定纸页边界 | PASS；包括长英文，不能以容器自动长高代替纸面边界 |
| 快速翻页只一页、十次开关、关闭中重新打开、HUD实际点击、Esc/H | PASS |
| 未解锁六项全隐藏、公开遇怪API解锁五怪、原文件持久化 | PASS |
| help_refinement_smoke / ui_test.tscn | PASS，退出0 |
| intro_flow / story_surface（中英，图形） | PASS，退出0；首次不可跳、已读可跳、E/鼠标/拖动/转场输入与返回菜单 |
| story_chrome_cg_review（正式main的309流程） | PASS，退出0；CG期间HUD隐藏，无剧情存档按钮 |
| reunion_dialogue_layout | PASS，退出0；原309演出布局/输入 |
| bag_slot_alignment（英文960图形，真实拖放）/ third_card_bag | PASS，退出0 |
| localization / memory_history / memory_service / memory_ui | PASS，退出0 |
| memory_cross_process save进程退出后独立load进程 | PASS，退出码均0；任务、计时、装备、生效身份、309结算/跟随和后段进度 |
| git diff --check | PASS |

命令均使用本机上述Godot与--path本工程。独立脚本用--script res://scenes/tests/...，UI/故事测试参数-- --ui-smoke；该参数仅用于脚本前置，不用于最终试玩窗口。help/intro/history/storage/localization/cross-process为headless；notebook/story_surface/memory_ui/CG/drag为图形运行。具体日志文件列在本目录。

## 测试迁移与初期失败

旧help测试强制检查HBox/内部英文ID，旧memory_ui测试点击已按本轮要求移除的MemoryRail；已更新为实际卡图资源、正式立绘资源、通用未知轮廓、原解锁/持久化/模态断言及保留历史API的输入隔离。没有删除这些覆盖。help关闭断言等待真实合拢完成。独立测试使用明确中文环境，避免上次语言偏好污染断言。

初次字体未传给子Label、英文长提示挤近页脚、关闭X图标太小，均由实际截图发现后修正。原笔记适配器追加中文线索也已放回纸页并本地化。退出回调读取已离树HUD曾报错，增加离树保护后重跑UI/存档检查。三卡脚本原来一帧后立即退出，报告背景MP3和换证WAV播放资源未释放；沿用现有localization测试做法，加入最多1秒WeakRef释放等待及新的释放断言，未修改游戏音频或放宽功能断言，最终无残留报错。

## 证据与限制

本目录包含每页布局检查日志；精选图片跟踪入仓库。其余批量页面截图保留本机本目录，不把示意图作为证据。

- zh_CN_1280_page_0.png：双页纸面与中文字体。
- en_960_page_5.png：未解锁档案；unlocked_en_9.png、unlocked_zh_CN_6.png：已解锁档案。
- 六个窗口组合的*_page_0.png及bag_*.png：笔记/装备按钮矩阵。
- story-zh/、story-en/：手机、旁白、人物对白三尺寸及封面/经理；cg/zh1280_309.png：正式主场景309。

最终普通试玩从project.godot配置的main启动，不带--ui-smoke。人工全流程通关、导出成品和非Windows字体未验证；没有把自动化或夹具前置写成真人验收。没有改任务、发卡、存档结构、角色或怪物规则。
