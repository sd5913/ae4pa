# 当前项目状态

核对日期：2026-11-23（香港时间）。当前基线：GitHub [`main@cac0214`](https://github.com/sd5913/ae4pa/commit/cac0214d9845a2bae8c6dcb7a55000755e10e19c)。阶段 A 文档、阶段 B Linux／Windows CI、阶段 C 项目 Skills 已合并，见[执行清单](../PLANS.md#开发工作流升级)。此页记录当前实现、可复核的自动化结果和仍待完成的验收；历史证据保留在 [QA](qa.md) 与[进度记录](progress.md)。

## 本地工作分支附加验证（2026-11-24）

以下是独立工作分支 `work/member-A-disguise-onboarding` 对 `main@ac58302b29499a4243dd302876a8f24e84be013a` 的分支改动验证；这些修改尚未进入 GitHub `main`。成功偷取工作证现在只增加收藏；第一次装备与激活由玩家在安全位置手动完成，NPC 正在观察时会阻止 Q 换身份和背包装备。新增逐步引导及对应英文文本。如果检查点撤回首张证件，立即清除引导与背包高亮，重新取证后恢复首张证件引导。

- Godot `4.7.2.stable.official.ed1daf0bf`：`foundation_smoke`、`staff_core_smoke`、`work_items_smoke`、`known_monster_rules_smoke`、`task_door_lifecycle_smoke`、`late_mainline_main_flow_smoke -- --ui-smoke`、首次身份引导、三卡背包、身份服装、游戏操作回归、检查点回归、`v4_identity_smoke`、`checker_safe_bag_smoke`、`player_identity_outfit_smoke` 及 `full_mainline_escape_smoke` 均退出 0。完整主线本次从正式新局通过 201–205、302、309 救援、403、501 到 EXIT 成功页。
- `localization_smoke` 在当前沙箱未能完成：测试无法向 Godot `user://` 写入对白进度文件（`Unable to save completed intro state: Can't open file`），因此不能将该项标记为通过；翻译断言之后的流程未由该次运行完整验证。
- 正式主场景通过 Godot MCP 在本机以 Compatibility 渲染器启动；启动日志未见运行时脚本错误。本次没有人工操作窗口或目视评估教学提示和布局；日志仍有原项目其他脚本的整数除法、类型等警告。
- `full_mainline_escape_smoke` 在 `main@dca61f7` 上的两次 EXIT 断言失败仍是历史记录；本分支的完整路线已有新的退出 0 证据，不覆盖旧记录。先前最新 main CI 的 203／205 `TASK_INACTIVE` 诊断也保留为历史日志；本次完整路线仅出现测试预期的错误身份交互诊断。
- 真人试玩、原生画面与真实鼠标拖放、Windows／macOS 同提交验收及目标系统导出仍未在本分支验证。用户此前确认另一轮真人完整通关且未发现问题，但该轮 SHA 和平台待补录，不能记作本分支或跨平台验收。

## 已实现

| 功能 | 依据 |
| --- | --- |
| 正式菜单、序章、经理谈话及五层主线。二楼完成 201–205 五怪教学，三楼 302 登记后救援 309 的 Terese，随后是 403 巡房与 501 离店许可。五楼 EXIT 已接出口资格检查和成功页。 | [正式主场景](../scenes/main.tscn) · [八项任务定义](../scripts/task_definitions.gd) · [后段接线](../scenes/late_mainline.gd) |
| 员工取证、三证双槽、Q 切换当前身份、I 或 HUD 打开背包、任务工作与返房交付。A 管理任务、计时、检查点和楼层许可，B 维护证件及工作组件，D 显示状态并发送请求。 | [CardManager](../scripts/card_manager.gd) · [GameManager](../scripts/game_manager.gd) · [主场景接线](../scenes/main.gd) |
| 普通门违规警告并退回本层左侧楼梯，保留任务成果。任务超时或员工发现触发失败，可回到接取前的检查点。救援完成后开启同行和后段路线。 | [楼层交互](../scenes/levels/floor.gd) · [GameManager](../scripts/game_manager.gd) · [后段主线交接](late_mainline_handoff_20261121.md) |

## 最新自动化验证

基线为 `main@cac0214d9845a2bae8c6dcb7a55000755e10e19c`，Godot `4.7.2.stable.official.ed1daf0bf`。两条 GitHub Actions 工作流均通过：

- [Linux Godot CI](https://github.com/sd5913/ae4pa/actions/runs/45100701304)：干净导入及八项 smoke（foundation、task checkpoint、staff、work items、door rules、door lifecycle、localization、late mainline）通过。
- [Windows Godot build](https://github.com/sd5913/ae4pa/actions/runs/45100701293)：干净导入、本地化 smoke、Windows x64 导出与包内容检查、Windows runner 无界面启动均通过。非阻断的完整路线 smoke 从正常新局报告八项真实任务及 309 CG 路线 PASS。
- 完整路线日志还记录了 203／205 工作点请求被 `TASK_INACTIVE` 阻止；这没有导致本次 smoke 失败。`main@dca61f7` 上两次 EXIT 断言失败仍作为旧基线证据保留，详见 [QA 历史记录](qa.md#历史自动回归失败与诊断)。

这些是指定 SHA 上的自动化结果，不代表 Compatibility 画面、实际键鼠操作、真人完整通关或 Windows／macOS 同提交验收均已通过。

## 下一项与待验收

1. **补全既有真人通关信息。** 用户确认已完整通关且未发现问题；该次试玩的提交 SHA、平台和 Godot 版本仍待补录。至少两名组员按八项任务记录实际耗时与暂停时间，由 D 汇总。 [真人通关记录](qa.md#已记录的真人通关) · [游戏测试工作簿](../outputs/game-test-20261121/游戏测试.xlsx)
2. **完成同提交跨平台与目标设备验收。** Windows／macOS 实机分别检查源码运行、导出包、画面、真实输入、失败恢复和完整路线；记录系统、Godot 版本和提交 SHA。Windows CI 无界面启动不能替代此项。见 [V4-08](../PLANS.md#v4-08-平台与交付)。
3. **完成剩余交互专项。** 复核普通门双向退回、核验区 I／Q、309 同行与换层、八项任务计时及失败恢复；只记录实际覆盖的路径。见 [V4-04—07](../PLANS.md#v4-04-身份工作与五怪)。


## D 记忆 UI 审查增量（2026-11-24）

分支 work/member-D-memory-ui-review，代码3f29723已提供三页UI、封面/对白/暂停入口和会话已读记录；合入最新已核对main@ac58302。**完整磁盘存档与恢复尚未实现**，按钮保持禁用，不将UI通过视为跨进程成功。A需接入任务、卡片、剩余秒数、309/单个Terese、EXIT和B/C本地状态；[接口与剩余项](memory_ui_handoff_20261123.md) · [实际UI测试及截图](qa_evidence/d_memory_ui_20261123/README.md)。现有主线/CI/人工记录保持各自原SHA和口径。


PR #74 合并前增量（2026-11-24）：481cd5c仅修正后段独立夹具对新增教学/超时和任务牌去重的适配，中英文Windows headless后段均退出0；旧Linux失败及复测见[QA](qa.md#2026-11-24-pr-74-合并前检查)。不替代人工、导出或完整存档验收。

## C 确认人物立绘增量（2026-11-26）

原始27张确认素材已通过 PR #80 归档。接入代码 `3daaa314976eb4343e327470aa176357e407bf3d` 基于 main@230521d：Carol五表情、Terese四表情及16句咖啡馆映射、经理统一neutral已替换正式半身对白；Carol教学/任务组件同样使用新立绘，Q版动画尚为源素材。Windows Godot4.7.2四项针对性功能回归及中英三尺寸60个Compatibility立绘渲染检查通过；导入退出0但保留编辑器safe-save提示。详见[独立证据与未测范围](qa_evidence/confirmed_portraits_20261125/README.md)，不替代其他模块、真人、导出和跨平台验收。

C 合并复测：`000940b` 已整合 main@4d86f95（A教学与D角色美术更新），保留其场景Q版、头像、封面和CG；半身对白优先使用用户本次确认的Carol/Terese原图，经理全部neutral。五项功能检查及60状态Compatibility复测退出0，见同一证据页。前文“Q版尚为源素材”指本次C单独交付，不撤回D已在main接入的Q版。

C最终同步3563072已保留PR #76存档集成（main@4e6405a）；此前D记忆UI“未接入磁盘”的表述属于旧基线，最新存档范围与限制以A在进度记录和qa_evidence/a_memory_integration_20261125的交接为准。本轮C在此基线上四项功能、存档UI和60状态立绘复测退出0。

## 最终人物选择修正（2026-11-26）

按用户最新明确要求，01d9f25保留当前试玩main@4d86f95的组员Carol半身立绘（对白、表情、教学/任务均保留），仅Terese四张及经理neutral使用用户版本。此前C替换Carol的条目属于被本次要求替代的历史方案。五项针对性功能回归和66状态Compatibility检查退出0，[最终证据](qa_evidence/confirmed_portraits_20261125/README.md)。原始27张确认素材完整保留。

## 2026-11-26 用户新剧情接入（本地分支）

`work/member-C-story-revision-20261126` 在 main@4ae5577 上有未提交修改，尚未推送或合并。用户新稿的 149 拍已接入正式主线，开场改为三天前旧消息，309 后新增警报，实际 EXIT 后播放雨夜结尾再显示成功。仅四句完全相同的说话人／台词保留原立绘，其他新增或改写对白左侧留空；Carol／Terese／经理的最终人物选择保持。

本地 Windows Godot 4.7.2 完整新局至 EXIT、任务后段、逐句立绘、原人物解析、序章输入、本地化、309 与两进程存读回归退出 0；中英三尺寸 60 状态及 CG 图形检查通过。它们是独立工作区证据，不能替代 GitHub main、真人连续计时、macOS 或导出验收。详见[本次记录](qa_evidence/story_revision_20261126/README.md)。

## 2026-11-26 完整对话清单与最终确认立绘（最新本地状态）

用户最新170段完整清单已替代上节149段删节稿，恢复两段卧室、咖啡馆、旅馆外及完整经理对白。Carol13/Terese7/经理3种确认表情按句接入，五怪使用固定半身，309仅整幅CG，旁白/CG框收回左侧留白。新局至真实EXIT、存读档、逐句/输入/本地化及中英三尺寸画面复测通过。仍为 main@4ae5577 之上的未提交本地工作，未推送合并；跨平台、导出、真人连续试玩未测。[本次范围、命令、诊断及画面](qa_evidence/complete_dialogue_20261126/README.md)。

## 2026-11-26 同步 main 与发布候选复核

用户已授权提交、push及合入main。远端main与开发基线4ae5577一致，无冲突；运行时代码与确认立绘已提交至c895c0a。独立干净检出导入、逐句170段/23表情、正式序章和完整新局八项任务至实际EXIT均退出0。既有无关导入文件保留本地未提交。[审查、命令和提交指纹](qa_evidence/complete_dialogue_20261126/publish/README.md)。GitHub远端检查与最终合并状态以本次PR为准；前文未提交/未授权属于接入时历史状态。


## 2026-11-27 场景衔接与旁白增量（最新本地状态）

此前完整清单已通过PR #86合入main@67c27fd8。本轮work/story-chapter-cues-20261127在此基线上新增「序章1卧室／2咖啡馆回忆／3卧室／4旅馆外／309重逢」五处报幕，配无人背景、淡入和停留后点击/E继续。七段旁白恢复背景字；用户随后指定309开头长旁白保留底部框。170段剧情、立绘和救援/EXIT接口保留。

独立无缓存候选导入、七项功能回归（含实际新局八任务至EXIT）、中英三尺寸78幅Compatibility报幕/旁白检查均退出0。[候选指纹、命令、画面、初次失败与限制](qa_evidence/chapter_narration_20261127/README.md)。本轮仍为未提交本地增量；真人、macOS/另一设备、导出与存读专项未复测。


2026-11-27发布接力：用户现已授权本轮提交、push和合入main；同步远端后确认基线仍为67c27fd8，沿用本轮候选散列与已完成验证。最终远端CI和合并状态以本轮PR为准。


## 2026-11-28 已确认动效报幕接入（本地）

`work/animated-chapter-cards-20261128` 基于 bcf13b1，保留上一项人物尺寸增量，将原五处报幕替换为已确认的棕金纸纹动效，并在逃离 CG 前新增「终章 · 共赴长夜」。罩层实时处理下层原场景，透明文字和装饰分层播放，不使用设计预览中的生成场景图替换原背景；报幕期间隐藏跳过按钮。入场 2.8 秒、点击/E 后退场 0.85 秒，首句和原结算接口保留。

独立无缓存候选导入、F5 底座／正式开场／本地化／完整新局八任务至 EXIT 四项功能回归，以及中英三尺寸 84 幅 Compatibility 实际报幕与旁白检查均退出 0。长英文标题的菱形避让修正后重跑图形矩阵；实际工程新增资源导入亦退出 0。未提交、推送或导出；真人、跨平台与存读专项未测。见[本轮代码、命令、指纹与实际画面](qa_evidence/animated_chapters_20261128/README.md)。

## 2026-11-28 报幕罩层保色修订（本地）

按用户实机反馈，罩层改为保留原场景色相、叠加半透明暖棕纸纹，取消先灰度化后整体棕色映射；标题附近柔和压暗。唯一运行差异为chapter_paper.gdshader，文字、装饰、时间、剧情和输入未改。独立验证副本重新导入退出0，最终材质中英三尺寸84幅Compatibility报幕/旁白与门控复查退出0。未重新执行完整主线或导出；原运行中的游戏须重启加载。见[保色修订证据](qa_evidence/animated_chapters_20261128/color_revision/README.md)。未提交推送。

2026-11-28 罩层浓度追加：棕色染层由18%–26%提高到35%–45%，继续保留场景色相。仅材质参数变化，Compatibility双语三尺寸84幅复查退出0。见[最新不透明度记录](qa_evidence/animated_chapters_20261128/color_revision/README.md)。

2026-11-28 报幕发布接力：用户已授权提交、push及合入main。本次只发布报幕，人物放大8%和其他候选美术仍独立保留本地。已移除人物尺寸增量后复测确切暂存候选：四项功能及中英三尺寸84幅Compatibility检查全部退出0。[发布候选、指纹、复核范围与日志](qa_evidence/animated_chapters_20261128/publish/README.md)。最终远端CI和合并状态以本次PR为准。

## 2026-11-29 恢复序章一后的原手机聊天（本地）

按用户要求，从历史版本原样恢复 21 条聊天气泡与 3 段电话／输入状态提示，接在「序章 1 · 卧室」报幕后。复用原手机界面和摇晃动画，恢复「1 条新消息」通知，原 170 段及 A001「维斯佩拉……」保留。独立验证目录及源工程导入退出 0；194 段对白／表情、正式开场、翻译、输入组件、独立预览和六处报幕门控六项检查退出 0；中英三尺寸 Compatibility 实际开场 54 张复跑通过并已检查。首轮图形索引断言失败及复跑诊断、导入 safe-save 提示均保留，未把未定位的首轮失败说成已修复；未复测完整通关、存读迁移、导出和跨平台。见[来源、命令、指纹、画面与限制](qa_evidence/phone_intro_restore_20261129/README.md)。未提交推送；原有立绘尺寸改动保留。下次从正式新游戏「序章 1」后查看手机。

## 2026-11-29 手机聊天与 A001 发布候选

用户已授权 push 并合入 main。发布分支 `work/restore-phone-intro-20261129` 基于最新 `main@9d8a09ab585af528d5ba85b7e7b2a711481a63c7`，保留音乐 PR #85；只加入手机聊天恢复、A001 台词修订和相关测试证据，排除独立的人物放大 8% 及候选美术。上述历史工作树检查含该人物增量，不能直接记作此发布候选画面；本分支将由精确 head 的 GitHub CI 检查，合并以该结果为准。已按 pr-risk-review 核对输入门控、信号与状态归属、JSON／TSV 一致性、资源／UID 和英文键；当前差异未发现可复现的新增阻塞，首轮图形索引失败原因仍未定位，历史日志保留。独立无缓存导入与发布候选复核在本地继续进行。

## 2026-11-29 PR #90 发布复核与测试清理

发布候选已无缓存导入，正式开场、194 段对白、翻译及完整八任务到 EXIT 均退出 0；Compatibility 中英三尺寸 54 张实际手机画面通过并查看。首轮远端翻译 PASS 后仍有退出资源错误，因此测试在引擎运行时释放主场景并等待四帧，不放宽任何断言或 CI 错误规则。图形额外推进追踪到测试 helper 之外的一次输入分发，截图夹具隔离原生窗口输入后复跑通过；实际输入分发仍由正式开场检查覆盖。临时诊断未进入游戏运行代码。见[最终来源、命令、日志、指纹与画面](qa_evidence/phone_intro_restore_20261129/publish/README.md)。主线与测试当前结论以此条及 PR #90 最新 head CI 为准；历史失败保留，未新增真人／跨平台／存读迁移验收。
2026-11-29 PR #90 退出诊断：398e47a 的构建仍在翻译断言全部通过后报告两个 ObjectDB 实例及一个资源未释放，单纯释放主场景未解决远端退出检查；不得视为已修复。仅对该检查增加 --verbose 输出以定位资源路径，保留 grep 错误失败条件和全部断言。远端修订与最终结论继续记录于 PR #90。
## 2026-11-29 PR #90 音频退出残留定位

--verbose 远端日志已确认残留为 the_haunted_ballroom_1.mp3 的 AudioStreamMP3 / AudioStreamPlaybackMP3，并非对白数据或图片。释放主场景后固定四帧在高帧率 headless 环境中可能早于下一次音频混音，因此本地化测试改为使用 WeakRef 观察播放实例，在最多一秒内等待实际释放，并新增失败断言；未改音乐运行逻辑或忽略 CI 错误。本地正常模式检查退出 0，证据见[精确资源名称](qa_evidence/phone_intro_restore_20261129/publish/ci_audio_leak_excerpt.log)与[释放断言结果](qa_evidence/phone_intro_restore_20261129/publish/localization_audio_release.log)；最新 head 的远端检查待完成。

## 2026-11-27 B：2F共享工作间（未合并）

Phase 3/4已完成本地正式入口接入；202–205迁入，201/204污渍保留走廊。定向、基础/检查点/存档及完整主线图形自动测试PASS；人工功能验收待进行，不替代Phase1/2视觉验收。分支、坐标、接口、命令与限制见[b交接](b_service_hub_2f_handoff.md)。


### 2026-11-28 独立测试副本补充（不代表远端main）

共享员工工作间已复用至2F、3F、5F，沿用原任务ID及状态。B方案入口、当前保洁领工具、201–205/302审批/501审批与原交付规则已通过自动回归；403记录及309救援留在走廊。旧设施同步停用，美术冻结；尚待本轮人工验收，不提交PR或合并main。


### 2026-11-28 新版工作间独立副本补充

新版素材、8个动态分层、实际物品锚点、操作反馈及Carol拖洗表现已接入共享2F/3F/5F，建筑延伸暂停。最终主线和定向回归通过；等待从新游戏开始的统一人工试玩，非人工验收通过，未推送或合并。详见本日QA记录。


## 2026-11-28 全楼层STAFF与204并行领取（独立测试副本）

基线 bcf13b15dc0874d9509cf7b97d74f29f05aeddf1，分支 work/member-B-service-hub-2f，未提交、未推送。权限主提示和辅助提示按本轮原文更新，I仍直达背包装备。1F/4F复用共享适配器；所有可用楼梯菜单提供STAFF，方向、楼层门槛不变。204工具与巡房记录可在同一次入室中切身份领取，仍要求双证、清理及原房交付；205领取先于审批。跨楼层只显示本层有效任务高亮。清洁车顶部/侧面毛巾移除，工具层补全透明边界。1F无门调度冷却结束后可能为负，存档序列化归零，避免室内记忆校验失败。建筑延伸图仅待确认预览，未接入。

macOS Apple M1 Pro / Godot4.7.2 Compatibility：foundation_smoke、cleaning_tools_2f_smoke、shared_hub_locations_smoke、service_hub_v2_feedback_smoke、all_stairs_hub_ui_smoke均退出0。全楼梯UI使用已解锁路线、固定位置及暂停NPC的明确fixture，真实E/菜单/背包输入通过；不替代正常路线验证。完整full_mainline_escape_smoke从正常新游戏通过八任务、309CG、403、501至实际EXIT；自动位置、员工朝向及计时控制仍是测试前提，并非人工通关。204额外验证同次领取、双证/身份、清洁取消、存档恢复及失败重试。

本轮实际1280×720中文权限面板已截图检查；其他分辨率、英文及跨机器视觉未验证。headless日志含原有macOS系统字体/证书诊断；未见本轮最终图形流程脚本错误。中间fixture失败日志保留，不覆盖；右梯fixture起初被合法路线边界回夹，改用已解锁前提复核，不放松游戏限制。人工验收待进行。证据及美术预览：工作区outputs/hub_allstairs_20261128；原始记录/tmp/hub_allstairs_20261128。


## 2026-11-29 最终共享工作间接入（独立开发版）

最终确认图已接入，运行素材为service_hub_final，三层静态分区＋十层动态PNG，人物与车顶/侧面毛巾已移除并补全背景；原始Carol及动画继续由正式角色系统绘制。构图、紫调材质、外围右侧渐隐保留；源图原生1672×941，按楼层顶线190.625/地面560等比映射，CameraZoom1、Carol190、边界336..943不变。全部锚点从manifest与统一LayoutRoot投影，不再使用旧图坐标。Terese室内图层/进出同步及读取记忆后的新建同伴时序已修复。

权限双提示/I背包、任意A/B员工证入口、204并行领取/双证、205先领取再审批、1–5F所有可用楼梯及原通行限制均保留。完整主线从正常新游戏至EXIT及定向工具/双证/误触/动画/存档/重试/同伴测试均退出0；真实窗口1280×720中文图像检查。不是人工通关或跨平台验收。日志中的macOS字体/证书/编辑器偏好写权限诊断与游戏脚本错误区分记录；中间失败证据保留。

团队调用见[共享接口说明](shared_service_hub.md)：稳定场景scenes/work/service_hub/service_hub.tscn、楼层适配器floor_service_hub.gd、get_station_position/configure_layout/bind_work及GameManager状态接口。远端main9d8a09a源代码兼容核对完成：任务/角色/楼层业务模块无上游改动，main.gd三方模拟无冲突；队友音乐及章节尚未与本地改动合并，组合运行仍待合入时验证。基线bcf13b15，分支work/member-B-service-hub-2f，未提交/推送/合并。最终备份outputs/hub_final_delivery_20261129。


## 2026-11-29 全酒店共享任务中心

工作间内任务操作不再绑定入口楼层。每层适配器通过同一WORK_SCENES表补齐原有七种工作组件；已存在节点复用，不产生重复。GameManager.is_work_floor_allowed仅对室内共享目标放行，原走廊污渍、403员工、救援及客房交付保留楼层规则。入口/出口不修改current_floor或楼层解锁，仍返回原入口。工具、包裹、巡房记录、通行单与审批资料按全局任务标记显示，非当前已接受任务无高亮、无交互Area；205未解锁审批无E目标，且不回退误选邻物品。移除“本层暂无当前任务物品”和相关旧楼层引导，202交付叙述改为从员工工作间领取。

验证：foundation、全局工作间新测试、原共享区域/反馈测试退出0；全局测试覆盖1F的202领取、身份、工具/记录并行、205顺序、302审批、跨层存档、计时和原入口返回/禁止楼层绕过。正常新游戏到EXIT再次通过，特意在1F领取202后回2F交付。旧205测试曾期望未解锁审批仍是E目标，按新“无效交互不响应”规则改为断言空目标，保留原失败日志。自动测试有位置/朝向/计时fixture，不替代人工试玩。修改前后备份outputs/hub_global_delivery_20261129；未提交、推送或合并main。


## 2026-11-29 身份限制简化与Terese门外等待

204任务定义新增submission_cards，保留保洁＋保安双证及各工作步骤角色，全部完成后任一当前保洁/保安可交付；其他任务不变。309楼层路由和救援host取消保洁门禁，302完成及登记审批仍是必要条件，CG结算流程不变。同步HUD、指引、失败提示及新增文案英文键。

Terese在STAFF外原楼层入口等待，不进入室内，不跨区域snap；暂停physics并在室内隐藏，退出自动恢复。等待由现有area_context与return_position推导，新存档字段/救援事实均未增加。safe-return回调尊重等待，restore时setup先判断区域再决定跟随。

自动验证：foundation、204保洁身份真实E交付、全局跨层任务、最终场景反复进出/等待坐标/室内存档/501失败重试均退出0。完整主线实际保持经理身份进入309CG并完成救援，随后403/501/EXIT通过。截图为原生1280×720 Compatibility；测试仍控制位置、朝向及时间，不是人工通关。旧companion可见性断言按新等待规则更新；原reunion旧fixture身份预期同步，未单独重跑该旧fixture，实际CG由完整主线覆盖。未提交PR、未合并main。备份outputs/hub_permissions_wait_20261129，人工验收待进行。



## 2026-11-29 main 合并候选（暂停，尚未发布）

用户已初步人工试玩验收并授权PR及合并。独立候选 work/shared-hub-integration-20261129 已合入 origin/main@22aa020，保留音乐、章节动画及手机剧情。仅追加文档/en.po发生冲突，双方内容保留；无运行代码冲突。候选提交055dae7，干净导入退出0，foundation_smoke退出0。task_checkpoint_smoke退出1：旧夹具没有领取201清洁工具即执行清洁，随后七项断言失败。未放宽断言或绕过工具规则；按用户“运行失败暂停”指示，不推送、不开PR、不合并远端main。日志 /private/tmp/hub_merge_checks/checkpoint.log。继续前需使检查点夹具覆盖新的实际工具领取流程，并重跑CI及主线。


## 2026-11-29 共享工作间发布候选复核（替代上条暂停状态）

用户已初步人工试玩通过并再次授权直接PR/合并。候选基于最新远端main 22aa020；组员音乐、报幕及手机剧情保留。运行逻辑与已验收版一致，仅同步旧测试的工具领取及室内工作位置：检查点两轮均实际领工具；原取消、超时、抓获、重复重试、恢复与交付断言保留；门生命周期/后段主线/跨进程存读夹具改在共享工作间操作，未删除或跳过测试。辅助前置夹具改为等待真实区域切换，其调用点同步await。本地化检查要求领取工具步骤及目标；存档夹具退出时释放主场景音频，避免已知播放资源残留。

macOS Apple M1 Pro，Godot4.7.2.stable.ed1daf0bf Compatibility：干净导入、foundation、task_checkpoint、staff_core、work_items、known_monster_rules、task_door_lifecycle、localization、late_mainline、memory_storage、memory_save/load，以及清洁工具、全局共享、Terese等待/重试、全楼梯菜单均退出0。完整新游戏八任务/309CG/音乐切换/403/501/实际EXIT此前已在同一合并运行代码上退出0，本次仅测试夹具变更不重复跑。原生1280×720中文权限截图已检查；全楼梯检查须图形模式，误用headless会在frame_post_draw等待超时，该诊断保留于本地，不当作功能失败或跳过渲染。非人工连续通关、非跨平台验收；远端CI与PR状态另见发布记录。证据见[候选检查](qa_evidence/shared_hub_merge_20261129/README.md)。


## D 逃脱结局演出增量（2026-11-29）

功能分支 `work/member-D-escape-ending-cg`，基于 main@f32cb81，代码 cd791f5。终章新增拥抱→牵手→奔跑三张 CG、推镜／叠化与 29 条中英对白，沿用真实 EXIT 和原通关页。中英三尺寸图形、剧情回归与完整主线均退出 0；完整路线退出时的未释放对象／资源提示保留且尚未定位。见[证据与接入说明](qa_evidence/d_escape_ending_20261129/README.md)。尚未宣称 main 合并、用户本机同步、Windows／macOS／导出／真人验收。

## 4F／5F 新版逃脱个人分支

`work/member-A-escape-4f-5f-20261128` 已接入跨楼层逃脱计时、走廊核验、追捕、失败重试与单据逻辑。保留已合入 main 的共享员工工作间。逃脱暂沿用 5F 领单即批准，可直接试玩到结尾；正式独立审批点仍未配置。旧 403／501 段落描述较早已发布流程。


## 2026-11-29 309警报双CG发布候选

以最新main@8f95d7d建立独立分支，运行提交f942961仅接入309重逢后的11拍双CG及去罩层／底部旁白，按用户最新指示不发布本地结尾CG；main原29拍结尾与其他主线功能保留。干净导入、底座、最终220拍、完整八任务至EXIT、原29拍结尾和中英三尺寸66幅Compatibility检查退出0；四句main既有英文缺失已补齐。导入safe-save及完整通关退出资源诊断保留，未替代真人、跨平台或导出验收。详见[本次候选、日志、范围和指纹](qa_evidence/alarm_cg_20261129/publish/README.md)。用户已授权推送与合并，最终GitHub CI与合并状态以本次PR为准。

### 2026-11-29 同步PR94后的CG复验

发布分支合入main@2eff170，保留新版逃脱、音效与终章配乐，解决LateMainline和文档／翻译追加冲突。导入、底座、220拍、新完整路线、音效、原29拍结尾与66幅CG图形复验均退出0。剧情JSON仍仅alarm节区别于main，本地结尾CG未纳入。结尾专项仍有退出资源释放诊断，详见[合并后日志和指纹](qa_evidence/alarm_cg_20261129/publish/README.md#同步-main2eff170-后复验)。

## 2026-11-29 新版保洁动画发布候选

以main@9dc1e37建立独立发布分支work/cleaner-animation-20261129，仅带入保洁80格新版动画、展示适配器、190身高校准和1F左右停点2765／3015的避柱调整。速度88、工作停留、偷证／奖励／警觉业务沿用原实现；Carol气笑表情和原本地结尾CG不在本次提交范围。原本地验证及已知旧检查限制见[证据](qa_evidence/cleaner_animation_20261129/README.md)，本发布候选将重新导入及验证，远端状态以对应PR为准。

用户追加授权：本发布候选同时带入Carol双证背包说明和任务超时自言自语的“气笑了”立绘调用，复用main现有确认素材；本地结尾CG继续排除。表情实测见[独立画面记录](qa_evidence/carol_ironic_20261129/README.md)。

### 保洁与Carol发布候选复验

用户追加授权后同时包含Carol两段气笑表情。独立main@9dc1e37候选已完成干净导入、foundation、staff_core、cleaner_v4、完整新局至EXIT、保洁50幅与Carol12幅Compatibility画面检查，均退出0。源图、运行范围和排除结尾CG已逐项核对；仅保留导入safe-save、非法快照拒绝和既有TASK_INACTIVE诊断。详见[发布候选日志与指纹](qa_evidence/cleaner_animation_20261129/publish/README.md)。GitHub状态另见本次PR。

### Carol背包说明最终表情

合并前按用户最新指示，双证背包说明改为“沉思”，任务超时保留“气笑了”。确认已有pensive素材与用户图一致；候选真实main重新触发两段并完成，中英三尺寸12幅画面复查退出0。保洁及避柱运行文件与已通过完整路线的173826f一致。详见[最新表情记录](qa_evidence/cleaner_animation_20261129/publish/README.md#最终carol表情更新)。

## 2026-11-29 保洁动作节奏候选

以main@4fcc527为基线，本次用户授权的保洁展示修正降低走路/拖地/持布/警觉帧率，并保持斜侧身警觉与恢复。cleaner_v4及50幅Compatibility动画检查通过；未改员工业务、取证/停留规则或其他角色。图形检查70秒超时历史、120秒复验、目视范围和未测项见[证据](qa_evidence/cleaner_pacing_20261129/README.md)。远端合并和CI以本次PR为准，结尾CG继续排除。


## 2026-11-29 角色跑步与保安动作合并发布候选

基于main@be4af6e独立整合本聊天确认的Carol v6、Terese慢跑/90px跟随及185高度保安步行/追逐；按物理位移推进保安画面，避免渲染空隙插入站姿。共享绘制脚本保留main保洁新动作、慢节奏和斜侧警觉，表情/剧情/手机/报幕等原提交保留。全新缓存导入、底座/员工/检查点/体力/调度/修订ownership、完整新局实际EXIT均退出0；中英三尺寸147幅图形检查通过。旧ownership误引用已移除4F节点导致假PASS，已保留错误日志并按显式组件fixture保留原端点/停留覆盖。用户已授权推送合并，远端CI及merge以PR记录为准；未宣称真人、导出或跨机器验收。见[最终范围、指纹、命令、日志与画面](qa_evidence/character_motion_publish_20261129/README.md)。

## 2026-11-30 保安步行单帧转向

基于main@0f11503，按用户要求将步行完整转身改为对应方向一张半侧身（原图集0-based 2），等待原预警窗口后直接反向步行。保留跑步转身、185高度、位移时钟和员工业务。增量导入退出0；foundation/staff/clock及中英三尺寸60幅图形检查PASS，左右中文截图目视确认。仅本地分支work/security-quarter-turn-20261130，未提交推送；完整通关、导出和跨机器未复测。见[验证与截图](qa_evidence/security_quarter_turn_20261130/README.md)。

2026-11-30 发布跟进：用户已授权推送GitHub。本次仅提交保安步行单帧转向、对应检查及证据，创建功能分支PR；不自动合入main。

## 2026-11-30 保安开场动画时钟同步

本地基于bfec796修正modal期间巡逻计时与画面转身时钟不同步造成的起步滑行；Staff起步时提交已完成的转身朝向。clock/staff及60幅图形检查退出0。未提交推送，需重启游戏加载。见[证据](qa_evidence/security_startup_sync_20261130/README.md)。

## 2026-11-30 最终确认Carol跑步GIF接入v7

已接入用户最终附件对应透明源v7，80ms每帧；移除人工弹跳，固定图集轴保持源帧起伏，走路参考倍率与镜像保留。增量导入/foundation及43幅Compatibility动画检查退出0。未切换被否定的调色候选；保留已有保安开场同步修正。仅本地替换，未提交推送。详见[指纹和验证](qa_evidence/carol_run_v7_20261130/README.md)。

2026-11-30 发布跟进：用户已明确授权将保安修复及最终Carol v7推送并合入main。此前未发布的人工起伏候选不纳入；远端状态以本次PR为准。

### 2026-11-30 保洁单帧发布候选

用户已授权推送并同步main。快进到main@bc5d608后，增量导入、headless单帧/实际巡逻专项和cleaner_v4再次退出0；差异仍仅保洁展示、既有专项与文档。完整图形检查仍保留120秒超时限制，不能标为通过。日志与审查范围见[发布复验](qa_evidence/cleaner_single_pose_20261130/README.md#同步main后的发布复验)，远端CI和合并状态以对应PR为准。


## 2026-12-02 经理左右停点固定站姿（本地）

基于 main@58e3536925932657853a1b919553265695562fc9，分支 `codex/manager-idle-frames-20261202`，未提交、推送或合并。旧版残留来自经理停步转身／警觉／抓获回退 approved_actions 图集。按用户最后指示，左停点固定图1（新版转身图集第4格，从0计），右停点固定图2（第2格）；按位置选格，整个停顿保持同一格，保留原图朝向、190高度和脚底基线。沿用现有透明图集，无重新绘制；巡逻、取证、警觉业务不变。

Windows、Godot 4.7.2.stable.official.ed1daf0bf Compatibility：增量导入、foundation、独立 staff_core、正式 main 经理专项均退出0。专项覆盖左右停点各六种静止状态及18秒实际巡逻全部六状态，每帧检测无旧图和每停点单帧；12张中文1280×720截图，已目视左右停点两张。旧 character_art_v2 总测退出1：Carol／Terese共15条固定画布断言失败；经理相关断言通过，不放宽其他失败断言。导入保留编辑器设置空路径诊断；首次 foundation 有 user:// 日志写入提示。非干净检出、非全主线、非真人／跨机器／导出验收；其他语言及尺寸未测。详见[证据与命令](qa_evidence/manager_standing_20261202/README.md)。下次入口：本分支左右停点试玩，发布须另获当前授权。


## 2026-12-02 开场手机短信改为街道地址（本地）

在 `codex/manager-idle-frames-20261202`（基线 main@58e3536925932657853a1b919553265695562fc9）保留经理修改，将开场“三楼”“309号房”合并成一条“布莱克莫尔街23号”，英文“23 Blackmoor Street”；同步正式TSV、剧情JSON、翻译和旧测试计数／下标。Windows Godot4.7.2增量导入退出0（编辑器设置诊断保留），219拍剧情／英文检查及中英三尺寸真实main手机输入／衔接检查均退出0，60幅Compatibility截图，六张地址图已目视。初次漏同步正式TSV的失败日志保留，final复测已通过。不替代干净检出、完整路线、真人、导出或跨平台验收；未提交推送。下次入口：重启本机游戏检查开场新地址，旧进程短信不会热更新。[命令、日志、画面和限制](qa_evidence/phone_address_20261202/README.md)。
## D 存档截图与失败演出恢复（2026-11-30）

功能分支 ffc4cfd（树 c510c63）已恢复真实截图存档、三列对齐、三人被追上 CG 和 Carol／Terese 成功文案，保留先前八项 UI 修正；合入 main@58e3536。环境清理后已重新验证，结果、夹具、截图及未验范围见[交接](qa_evidence/d_recovered_memory_20261130/README.md)。尚未合并 main 或同步用户 Windows。


## 2026-12-02 经理站姿与地址发布候选

用户已授权push／合入main。运行候选0a78c9f整合远端main@1bd39b5，保留保安起步、Carol v7及存档界面等新交付；仅追加文档冲突，双方内容保留。独立无缓存worktree导入、foundation、219拍剧情／英文、经理18秒真实巡逻与左右停点专项、staff_core全部退出0。运行差异仍只限经理展示及短信地址；无新增阻断风险发现。原图形与旧美术总测15条尺寸失败保留各自证据；本候选未重复全路线／图形矩阵／真人／导出验收。[发布日志与审查](qa_evidence/manager_standing_20261202/publish/README.md)，[PR #105](https://github.com/sd5913/ae4pa/pull/105) 的CI与合并结果以GitHub记录为准。

## 2026-12-03 浏览器试玩候选

[PR #106](https://github.com/sd5913/ae4pa/pull/106) 增加单线程 Web 导出预设与 GitHub Pages 工作流。由有权限的组员从 `main` 手动发布，版本通过部署产物中的 `commit.txt` 识别。候选资源包和桌面自动回归已通过，[浏览器部署与验证](qa.md#2026-12-03-浏览器试玩候选)单独记录。

[浏览器试玩版](https://sd5913.github.io/ae4pa/)已部署到 GitHub Pages，版本为 `main@56874a8`。完整浏览器路线待验收，见 [QA 记录](qa.md#2026-12-03-浏览器试玩候选)。


## 2026-12-03 主菜单按钮提前响应（本地）

分支codex/menu-early-input-20261203基于main@90b87da，按用户要求保留“主场景初始化完成后才能点击”，每按钮开始显现即启用，未出现或无有效存档按钮继续禁用；提前新游戏结束视觉Tween，保留原确认／启动，结束动画不夺走弹窗焦点。Windows Godot4.7.2增量导入、Compatibility真实main原生鼠标／Enter提前点击、main ready前提、语言弹窗、返回重播及防重复专项退出0。未作完整路线、已有存档、干净检出、Web／导出／跨平台验收；未提交推送。下一入口：重启本地游戏检查实际按钮手感。[命令、日志和限制](qa_evidence/menu_reveal_20261203/README.md)。


### 2026-12-03 有存档主菜单点击延迟修复（本地）

在同一menu-early-input分支补充复现用户“新游戏弹窗、OK均很慢”：用原存档JSON副本＋真实backend，处理分别12.19秒／12.42秒，来自菜单状态刷新反复完整存档校验。改为菜单准备及显式刷新时缓存最新slot，点击／禁用／显现不重扫，实际读档仍完整校验；相同副本复测4ms／147ms。主场景准备约22秒仍保持加载完成再启用，未宣称启动提速。最终Compatibility原生输入＋有档确认／取消／无重扫及显式刷新专项、本地化均退出0；存档副本只留本地，原存档未动。未提交推送，重启后试玩。[前后计时、命令和限制](qa_evidence/menu_reveal_20261203/README.md#有存档时点击延迟复现与修复)。
