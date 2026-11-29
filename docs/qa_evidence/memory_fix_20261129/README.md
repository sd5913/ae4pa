# 保存记忆修复 · 2026-11-29

实际项目：C:\Users\lenovo\Documents\ChatGPT\hotel\ae4pa。分支 work/member-D-caizhichun，基线 bd332bf031f24ac16b13a606fedeb70a56544c95 + 本轮未提交工作区修改；不是基线提交的绿灯记录。此前 hud.gd、edge_action.gd 的修改保留。没有复制工程、创建 worktree、提交、推送或合并。

## 根因与修复

正常读完序章及经理交谈，自由行动时保存权限允许，但 floor.scheduler.cooldown 因 door_scheduler._process 每帧减 delta 变成负数。capture 原样采集，validate 正确拒绝负数，最后仅显示笼统错误。live-probe.log 留有修复前失败链。

将运行时冷却值限定为 maxf(0, cooldown-delta)，不更改门触发条件、任务条件或计时。保留严格校验。main、GameManager、CardManager、memory_history、carol_ui、floor、scheduler、door、stamina 各校验失败出口记录字段/约束；主存档返回 diagnostic 并串起所属模块原因。存储目录、临时写入及最终提交失败也输出诊断。没有强制返回 true，没有删除校验。内存状态校验先于文件写入；文件仍按既有不可变 generation 事务保存，旧代不覆盖。

演出、CG、未完成交互及按住 E 由现有 can_save_memory 拒绝；现有 MemoryUI 按钮读取 allowed 禁用并显示 reason。本轮验证该边界，没有放宽权限。

## 环境与命令

Windows；Godot 4.7.2.stable.official.ed1daf0bf；Compatibility / OpenGL 3.3；NVIDIA RTX 3070 Laptop / 546.92。
可执行文件：C:\Users\lenovo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe。

测试 APPDATA/LOCALAPPDATA 隔离到本项目 outputs/memory-fix-user-20261129，存档分别为 user://live_capture_probe、user://final_cross_restart、user://graphical_restart。没有读取或覆盖玩家正式存档。所有测试均实例化 res://scenes/main.tscn。

命令共同使用 --path 本项目绝对路径。资源导入：--headless --editor --import --quit。
脚本检查：--headless --script res://scenes/tests/core/foundation_smoke.gd；core/memory_service_smoke.gd；ui/memory_history_smoke.gd。
真实序章自由行动采集：--headless --script res://scenes/tests/core/memory_live_capture_smoke.gd；该进程退出后，以同脚本 -- --load 启动另一个进程。
跨进程流程：--headless --script res://scenes/tests/core/memory_cross_process_smoke.gd -- --ui-smoke；退出后同脚本 -- --ui-smoke --load。
图形取证：同跨进程脚本去掉 --headless，AE4PA_MEMORY_EVIDENCE 指向本目录，保存进程退出后独立加载进程。

## 实际结果

| 检查 | 结果 |
| --- | --- |
| 资源导入、foundation、memory_service、memory_history | PASS，退出码 0 |
| 正常序章/经理对白结束后的自由行动保存 → 完全退出 → 重启读取 | PASS，退出码 0；1F、无任务、经理交谈标记恢复 |
| 注入负冷却，拒绝保存且 diagnostic 含 scheduler.cooldown | PASS |
| 拒绝异常状态后存档文件集合及每个文件内容不变 | PASS |
| 正在对白时禁止保存并返回非空原因 | PASS |
| 跨进程保存/加载 | PASS，保存/加载退出码均 0 |
| 两装备 SECURITY/CLEANER、生效 CLEANER、楼层2、位置/朝向 | PASS |
| 201 ACTIVE，remaining_time 123.25、play_time 42.5 | PASS；测试保留历史时限夹具，不代表当前新任务初始时限 |
| 201 工作已完成未交付，加载不提前结算 | PASS |
| 309 登记后救援前无同伴；完整36拍CG结束后存盘，重启只恢复一个跟随者 | PASS |
| 403 已取件未交付、501已交付并可执行真实EXIT条件 | PASS |
| 当前体力与耗尽标记、检查点体力分别恢复 | PASS |
| 损坏文档/检查点拒绝、读取失败不改世界、旧代恢复、写失败保护 | PASS；日志中的故意损坏诊断及 write_blocker 目录错误为负向用例 |
| 图形窗口跨进程加载与正式界面截图 | PASS，退出码 0；脚本操作，不冒充真人手动路线 |
| git diff --check | PASS |

原有图形脚本先等待1.25秒截图展示，再断言体力仍精确为18，实际探索会正常回血，导致首轮 graphic-load.log FAIL。将原断言（数值与耗尽要求保持不变）移至截图等待前，最终 final-graphic-load.log PASS。不是修改体力或关闭恢复来获得通过。

## 证据与限制

zh1280_saved.png：真实暂停保存UI显示“记忆已保存”。zh1280_load.png、zh1280_loaded.png：从封面读盘和恢复任务现场。zh1280_309.png：正式309演出。zh1280_loaded_309_follow.png：独立进程读盘后的3F与Terese跟随。zh1280_history.png：恢复完整剧情历史。

正式普通运行已重新启动：--path 本目录 res://scenes/main.tscn，未带 --ui-smoke；窗口 Monster Hotel (DEBUG)，响应正常。启动日志位于 outputs/memory-fix-user-20261129/main-normal.log。

自动化后段前置通过管理器接口及既有夹具准备，不代表真人从新局完成全部任务。没有做导出包、跨机器、玩家原有历史存档逐个迁移验收。本轮没有新增录屏；截图不能证明完整人工操作。生产存档未触碰。

## 修改范围

实际修复：scenes/doors/door_scheduler.gd。
诊断：scripts/memory_service.gd、scenes/main.gd、scripts/game_manager.gd、scripts/card_manager.gd、scenes/levels/floor.gd、scenes/doors/monster_door.gd、scenes/player/run_stamina.gd、scenes/ui/memory_history.gd、scenes/ui/carol_ui_flow.gd。
测试：新增 core/memory_live_capture_smoke.gd + UID；补充 core/memory_cross_process_smoke.gd 的位置/朝向核对、跟随截图，并修正截图等待与体力断言的先后顺序。

## 合并候选补充

用户后续授权合并。本轮本地修复提交4a50bec，候选仅提取该提交的41个文件，基于origin/main@22d335b生成；原分支旧WIP、素材ZIP和未提交HUD未带入。冲突保留main的floor v1/v2、共享工作间area_context/valid_player_location、全部任务规则与最新309十二拍回归断言；仅追加诊断、位置核对和跟随截图。上方36拍结果是旧基线的真实记录，不代表新版十二拍剧情已由本轮本机再次验收。候选整合结果以GitHub CI实际结果为准。当前工作区文件未切换。
