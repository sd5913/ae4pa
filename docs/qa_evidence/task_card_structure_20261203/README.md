# 2026-12-03 卡槽、原背包与任务页结构纠正

唯一工程：`C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa`。个人分支 `codex/ui-precision-fixes`，基准 HEAD `ca5f02f4df2f7088b718ef63bd0d3473f435df27`；本轮代码尚未提交、推送或合并。测试对象为该 HEAD 加工作区修改，精确文件哈希见 `tested_files.sha256`，不能称为某个新提交已通过。两份原 stash、已有修改及无关未跟踪资源保留；未创建项目副本或 worktree，未 reset/clean。

此前将卡槽取消、背包换为通用面板的中间视觉方向不合要求，已撤回。以下证据只采用恢复原框体后的实际 Godot 渲染。

## 修改、根因与验收状态

| 项目 | 本轮结果与实际实现 |
| --- | --- |
| HUD 紧凑布局 | 已修正。共同 HBox，任务与槽间隔 12、槽间隔 10 逻辑像素；长反馈原先撑大左侧容器，现移到独立反馈区。任务长目标在固定宽度内换行。保留完整任务夹子。 |
| HUD 原卡夹、上下对齐 | 已修正。卡面位于夹框下层，完整黄铜框与夹扣始终显示。按纸主体和夹框主体的源图 alpha 边界计算同一上下基线，排除突出夹子。仅适配直边长度，夹扣和角饰按统一比例保留，卡面维持约 501:692。图形测试另断言两卡夹在空槽、单卡、双卡均可见。 |
| 背包结构 | 已恢复 `inventory_case_3_plus_2.png` 原皮箱，左三收藏、右二佩戴及五个装饰槽仍在。用同一包体中的原槽装饰适配卡窗比例，不使用记忆页面绿色框。空槽也保留结构。 |
| 卡面贴合 | 已调整。共用裁去透明外画布的卡图；背包卡窗 155×214，HUD 内窗由相同卡面比例推导。装饰层和卡图独立，不以删框方式填满。三倍局部图是实际 viewport 裁片、最近邻放大，不是示意图。 |
| 装备文字清理 | 已删除可见 Equip A/B 按钮文字及卡下名称/状态占位。原按钮节点作为空文字的图形槽位点击和键盘目标保留。生效使用描边/图形，悬停可读本地化说明。 |
| 装备操作 | 已验证实际 CardManager：空槽点击装备、满槽先选择目标、不自动替换、原卡收藏保留、卸下；鼠标拖放与键盘方向键由专项检查。拖动标志防止取消拖放后的 release 被当成普通点击。 |
| 201 配套框体 | 已恢复原 staff_ui_theme 的纹理框。原黑板原因是未进入树的 Panel 查询主题时取得默认样式；现直接从指定 Theme 取纹理样式。标题、概况、编号步骤、按钮在框内，左右 56、顶部 44、底部 48 逻辑像素内容边距。主操作金色，关闭深色。 |
| 任务刷新 | 已修正。详情模式不会被 task_updated 写回旧摘要；仅当定义/状态/语言变化时重建步骤节点。语言切换刷新已打开详情；字段、编号、续行起点分区。 |
| 本地化 | 已补齐八个当前真实任务定义的整段英文步骤，以及本轮遇到的动态工作/工具提示。未改任务定义、管理器、时限和权限。不是全游戏所有动态字符串已人工审核的声明。 |
| 重复文字 | 已清理：槽下重复名称/Active 文本、工具常驻横幅、取得证件后的 already collected 标签；被注视拒绝改成短时 `!` 并保留本地化原因 tooltip。必要交互入口、任务便签和计时仍显示。只读渲染过滤不删除原状态/信号。 |
| 全游戏验收 | 未全部完成。旧 task_ui 和 interaction_feedback 仍有失败；真人完整输入路径、所有本地化边界及导出未完成，见下文。 |

## 实际画面

所有截图来自 Godot 4.7.2 Compatibility 窗口内实例化的正式 `scenes/main.tscn`，不是编辑器预览或重新绘制的图。中英三尺寸及空/单/双卡矩阵见 `screenshots/`。截图夹具通过原状态 API 准备收藏和任务视图，不表示真人从新局打通每个状态。

- `screenshots/hud_zh_CN1280_2.png`、`hud_en960_2.png`：整体紧凑组、原黄铜框、纸主体上下对齐。
- `screenshots/bag_zh_CN1280.png`、`bag_en960.png`、`bag_empty_restored.png`：原皮箱、五槽、有卡及空槽。
- `screenshots/detail_bag_zh_CN1280.png`：佩戴区三倍局部。
- `screenshots/offer_zh_CN1280_201.png`、`offer_en960_201.png`：配套框、完整中英文步骤和按钮安全区。

矩阵另外覆盖 201/202/203/204/205/302/403/501 的 AVAILABLE、ACTIVE、READY_TO_SUBMIT、FAILED 显示。这是只读 UI 状态准备，不将房号推断或夹具状态当作真实任务完成。独立正常新局主线回归另列。

## 命令、结果及证据分类

平台 Windows，Godot `4.7.2.stable.official.ed1daf0bf`，Compatibility / NVIDIA RTX 3070 Laptop。执行文件位于 `C:\Users\lenovo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`，所有命令 `--path .` 的 cwd 为唯一工程。APPDATA/LOCALAPPDATA 隔离在工程 outputs 下；测试不覆盖玩家正式存档。资源导入为当前工程增量导入，没有建立干净副本。

| 类别 | 命令参数 / 结果 | 日志 |
| --- | --- | --- |
| 导入 | `--headless --path . --editor --import --quit`，退出 0 | `logs/edge-final-import.log` |
| 正式 main 图形 | `--path . --script res://scenes/tests/ui/task_card_review.gd`，中英 960/1280/1920、八任务四状态、长目标便签及生效勾章，退出 0 | `logs/compact-final-review.log` |
| 中途窄范围图形 | 同上加 `-- --proof-only`，中1280/英960、201及动态刷新/装备边界，退出 0；最终画面以完整矩阵为准 | `logs/proof-current.log` |
| 图形输入 | `--path . --script res://scenes/tests/ui/bag_slot_alignment_smoke.gd -- [--english] [--small/--large]`，结果见六份 drag 日志 | `logs/drag-*.log` |
| 正常新局主线 | `--headless --path . --script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke`，最终代码退出0；201–205、309 CG、后段、实际 EXIT；不替代真人路线 | `logs/runtime-final-route.log` |
| 本地化现有检查 | `--headless --path . --script res://scenes/tests/core/localization_smoke.gd`，独立新配置，退出 0 | `logs/locale-edge-final.log` |
| 两进程存读 | `--headless --path . --script res://scenes/tests/core/memory_cross_process_smoke.gd -- --ui-smoke`，最终代码进程退出后另一进程加 `--load`，均退出 0。楼层/位置/任务/时间/证件/身份/309跟随及坏档拒绝。 | `logs/runtime-final-save.log`、`runtime-final-load.log` |

存读测试的坏档校验分支会输出预期拒绝诊断；保留这些日志，没有将其删除或强制校验成功。完整主线中原有 203/205 TASK_INACTIVE 工作点诊断也保留，最终 PASS 单独看日志尾部。

## 保留的失败与限制

- `task-ui-diagnostic.log`：旧 `task_ui_smoke` 仍失败，包括旧 HUD 字符串、笔记动画未等待/旧页结构、楼梯选择后主线没有抵达 201，后续偷卡与清洁断言级联失败。不能把这些全部归为旧断言无效，也不能宣称已解决；保留原有效断言和诊断，本轮未全面迁移此夹具。
- `feedback.log`：现有 `interaction_feedback_batch_smoke` 查找 Floor4 的 `StaffRoot/PatrolSlot/Staff` 和 Caption 不存在，随后 null 调用无法结束。针对该测试进程停止，未作为通过。没有修改员工节点或任务规则以迎合它。
- `drag-en.log`：初次期待满槽第三张仍停留 ItemList 焦点而失败。按用户新要求，第三张选择后聚焦明确替换槽，且断言装备保持原值、收藏不丢；其他点击、方向、间隔、拖放断言保留。最终六组结果另外记录。
- `route.log` / `route-fixed.log`：旧路线夹具按 “STAFF” 可见文字找入口，不匹配已本地化的工作间。修正为实际 `_staff_button` 引用，保留楼梯/工具/工作/EXIT 判断；`post-fix-route.log` 是新结果。
- 没有把任何 “删除卡框” 设为测试预期。专项反而要求所有状态卡框存在、皮箱及五个装饰槽存在、任务页纹理框存在。
- 本轮有窗口渲染和脚本派发鼠标/键盘/拖放，不冒充真人全程操作。最终正式普通启动与这些隔离夹具分开。未全面复测所有侧栏悬停、Esc 快速组合、所有剧情/笔记页、全游戏长文本、旧档每一种版本、macOS、Web 和导出包。
- 两项旧回归的失败来自本轮前段运行，最终布局/文案调整后没有将它们完整迁移并重新跑通；因此列为“未闭环”，不能称为最终代码全部相关回归通过。
- 本轮三组纠正为静态布局修复，未新增动画。前轮动画中间帧见 `../ui_precision_20261203/README.md`；没有用本轮静态画面代替动画中间帧或连续视频。

## 文件归属

运行文件：`scenes/ui/hud.gd`、`bag.gd`、`mission_board.gd`、`play_overlay.gd`、新增 `credential_frame_fit.gdshader`、`world_feedback_view.gd` 及 UID；`localization/en.po`。跨边界的 `scenes/bag_adapter.gd` 只转发 UI 点击/拖放，`scenes/interaction_onboarding.gd` 只改操作说明，未接管 CardManager 或 GameManager 真值。测试适配和新增 `task_card_review.gd` 单独保留在差异中；未删有效失败断言。

## 继续检查后的补充

- 卡框生效标记移入框内，使用 `active_credential.svg` 矢量勾章，不再占卡下高度。框和卡面主体保持上下基线，断言同时检查标记真实可见及落在框内。
- 长目标便签曾把顶部纸边拉低到标题附近。原因是 NinePatch 顶部仅保护 8px，未包含夹子和整条纸边。现顶部保护 32px、底部 16px，正文顶部内容边距 32px；卡框改随固定纸张主体上沿而非整张画布比例计算。`hud_task_*` 为八个任务长目标/计时画面。
- `task_ui_text.gd` 优先本地化 GameManager 返回的真实当前步骤，完整翻译工具领取、204并行阶段和501员工工作间审批；保留枚举到玩家用语的展示映射。不会用旧的五楼审批台提示覆盖新工作间规则。当前目标改用同一翻译表的完整变量模板，另补实际发现的楼梯入口漏译。
- 新增检查先把任务说明按箭头切成片段作为目标，202/203/205 因不是实际动态翻译键而失败，原 `dynamic-review.log` 保留。夹具改为当前 GameManager 实际返回的完整步骤及枚举，仍断言英文无中文、标签全部在纸内，不隐藏或放宽文字断言。
- `edge-final-review.log` 发现旧间距断言测的是内侧卡图，包含随卡高变化的内窗边。修为测装饰框外边缘，并将实际共同 HBox 间距从16收紧到12；现在要求11–16逻辑像素，并保留框存在、主体上下、卡面比例检查。不是删除槽框来获得通过。
- `locale-final.log` 在复用已被图形测试切到英文的配置时，fresh profile 默认中文断言失败；独立配置的 `locale-edge-final.log` 通过。原失败未删除。
- 普通正式启动后，实际点击继续读取了玩家已有201档并打开原皮箱。再次检查时原窗口已有正在进行的201进度且暂停，故保持它暂停，不覆盖磁盘槽位；最新版从同一工程另开正式窗口 `--resolution 1280x720`，日志 `normal-latest-corrected.log`。两个窗口均使用唯一工程，没有创建副本。新窗口停在封面，原运行进度保留在旧暂停窗口。
- 最终正式窗口进程9564（console父进程14456），命令明确指向唯一工程和 `res://scenes/main.tscn`，Godot4.7.2 Compatibility。普通启动日志未见脚本错误，封面已实际目视确认。该进程启动后没有继续修改生产脚本。

## 2026-12-03 发布候选与审查

用户明确授权 push 和合入 main。本轮提交 a3565e61；整合团队 main@4709970 后的运行候选 194f109d0011bde6d2adb552aacd77f521197a31 已推送，PR #112：https://github.com/sd5913/ae4pa/pull/112。main_menu 冲突保留团队缓存、ready前提、已显现按钮提前响应及不抢焦点；只保留本轮自定义确认框和存档保留文案。双方追加文档合并保留，未改管理器数据和任务规则。

本机当前工程增量导入、foundation、本地化、完整中文字体字形、团队菜单 Compatibility 真实输入/缓存计数以及本轮两尺寸图形专项均退出0；日志在 publish/。这些运行对应194f109d，后续若只有记录提交，运行代码相同；不是主张干净检出或新导出已经本机通过，远端CI结果以PR为准。原两项旧回归未闭环及真人/导出限制仍保留。

审查范围为 main@4709970..候选194f109d 的全部变更类型及此前 UI 代码提交，检查跨归属转发、模态/焦点、状态只读、字体/资源/UID和本地化。没有发现本次整合引入的阻断性问题；不等同独立A人工审查或旧回归已修复。当前GitHub显示可合并，CI进行中；最终合并状态以PR为准。无 force push、hard reset、清理、项目副本或worktree；原stash和无关未跟踪资源保留。
