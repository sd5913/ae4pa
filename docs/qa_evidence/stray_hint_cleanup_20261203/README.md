# 2026-12-03：只移除左侧竖列提示与装备教学气泡

工程：`C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa`。基线 main `57257a4150a86947d4b251c5de49cdb67f26871f`；当前个人分支 `codex/remove-stray-teaching-hints`，本轮未提交、未推送。精确测试文件见 `tested_files.sha256`。原两份 stash 和无关资源保留，不新建项目副本或 worktree。

## 两处真实来源与改动

1. **屏幕最左侧文字**：员工真实偷证成功 → `floor.gd::_on_card_collected` → `formatted_notice_requested` → `main.gd::_show_notice/_refresh_notice` → DeveloperOverlay 的 Notice 数据标签及 `HUD.show_notice/set_notice` → HUD `%Notice`。原 Feedback 是 PanelContainer 的直接 Control 子节点，位置被容器重新分配；`%Notice` 又使用 SHRINK_BEGIN、最小宽度0和换行，实测矩形 `(0,0,1,506)`，导致中英字符挤成一列。现停止这条通用 Notice 的屏幕显示，保留原信号、主流程数据标签及兼容方法；隐藏的 NoticeRow 不占布局、不接收鼠标或焦点。没有把字设透明，也没有压缩宽度遮字。
2. **装备槽下方气泡**：`InteractionOnboarding` 监听 CardManager 的 cards_changed/identity_changed、背包 visibility_changed 和 GameManager.state_changed；`_first_disguise_step == READY_FOR_BAG` 时 get_identity_hint 返回截图文字，再由 `_process` 写入 `GuidePanel`。现装备教学分支不再将整个面板接入场景树，背景、正文、阴影和占位一起消失。获取、装备、切换及教学进度的原回调和状态机保留；标准 Carol 双装备角色对白仍正常。不同用途的已学怪物回顾面板保留，仅在真实回顾显示期接入。

**生产代码仅改两个文件**：`scenes/ui/hud.gd`、`scenes/interaction_onboarding.gd`。未改 CardManager、GameManager、任务、存档服务、输入映射或角色美术。通用提示出口退休，不按某种语言或一句文本做筛选，因此同源其他提示也不会重现。

真正的工作交互进度与逃脱时限对白保留独立显示：Feedback 改为非 Container 层下的固定宽度区域，避免原容器挤压；普通 Notice 不使用它，只有实际交互或显式 ambient dialogue 时可见。任务便签、倒计时、卡槽和体力均未删除。没有增加空白输入层。

## 实际验证

Windows / Godot `4.7.2.stable.official.ed1daf0bf` / Compatibility / NVIDIA RTX3070 Laptop。夹具实例化正式 `scenes/main.tscn`，从新游戏、真实经理对白开始，实际进入201、接受、从员工背后长按E取证、离开视线、开背包装备、领取工具、长按清理、返回交付，再接受202并实际取得第二张证。截图取自正式 viewport，没有重新绘制或后期遮字。

测试只对位置、员工朝向/停留及计时作确定性准备，奖励、任务推进、装备和存读均走原入口；不冒充真人完整通关。APPDATA/LOCALAPPDATA 隔离在工程 outputs 下，不覆盖玩家存档。资源导入是当前工程增量导入，没有清缓存或新建干净副本。

末尾的显式逃脱对白和已学怪物回顾使用显示接口/界面计时夹具，以确认不同用途的呈现没有被一并移除；不将这两项记为自然到达的逃脱或三楼流程。

| 检查 | 结果 |
| --- | --- |
| 原问题复现 | `baseline.log`，真实偷证后得到截图原文，测得1像素宽 Notice，保存中英三尺寸 before 图 |
| 实际主场景专项 | `--path . --script res://scenes/tests/ui/stray_hint_review.gd -- --ui-smoke --capture`，`final-review.log`，退出0 |
| 中文和英文 × 960/1280/1920 | 首次取证安全后、第二张证后、读档后三组，共18张正常探索完整画面；两处均不显示，保留任务、计时、槽框和真实体力 |
| 数据及输入 | 语言切换不改卡/任务/时间；空白反馈区隐藏，无鼠标拦截或残留焦点；离开再返回后仍无提示 |
| 教学与剧情 | 第一张证的安全/装备状态正常推进；真实双装备触发Carol四拍标准对白，tutorial_seen正确保留；显式逃脱对白仍可读，怪物回顾独立呈现后可移除 |
| 任务 | 201真实工具领取、清理、交付通过；202真实取证通过，没有跳过或伪造奖励 |
| 保存后读取 | 当前场景通过真实 MemoryService 保存/读取后卡、任务及提示状态正确；另运行两进程存读回归，退出0 |
| 现有本地化、体力 | localization_smoke、run_stamina_smoke 退出0；体力回归的退出对象/资源告警原样保留 |
| 差异检查 | `git diff --check` 通过 |

可直接看 `screenshots/safe_after_theft_zh_CN1280.png`、`safe_after_theft_en1280.png`；`loaded_*` 为读档后的完整画面。`carol_equipment_preserved.png` 证明角色对白保留，`Stain201Slot_CleaningSpot_cleaning.png` 证明真实工作进度仍可见。

## 失败记录与限制

- 初始诊断夹具在 main ready 前读取动态 MemoryService，失败后修正测试初始化顺序；`before-fixture-error.log` 保留。
- 扩展夹具预加载 stamina_display 时早于 autoload 注册，造成编译失败；改为运行时读取已挂载脚本路径，不改生产体力逻辑，`after-v2.log` 保留。
- `after-v3.log` 一次202入口立绘可见性断言失败，其余本轮移除、装备、读档检查完成。最终开启原 helper 的帧后截图流程重跑，同一断言保留且通过；202实际画面在 `202_intro.png`，未改该区域生产代码。
- 本轮只验收上述两处提示的移除及相关数据回归；没有全局清理其他NPC文字，没有重新验收全部剧情、所有任务或导出/跨平台。未推送合并本轮修改。

## 2026-12-03 发布前复核

用户本轮授权提交、推送及合并 main。远端 main 复核仍为57257a41。审查本轮全部差异、调用/信号来源、模态输入及UID，没有发现阻断发布的新增问题；不等同独立A人工审查。

发布前补充 Feedback 对既有剧情模态 guard 的遵循，避免显式 ambient 文本在剧情期间重新打开底层反馈。使用同一正式场景专项重新运行，新增剧情隐藏及退出后恢复断言，全部通过，见 logs/publish-review.log；源文件哈希已更新。本轮生产文件仍只有HUD和InteractionOnboarding。现有失败记录、验证范围和未验证限制继续保留，远端CI与最终合并状态以PR为准。
