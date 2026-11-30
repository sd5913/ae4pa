# D 存档与失败演出恢复交付（2026-11-30）

上次执行环境断开，临时文件随后被系统清理；原 effb980/e8e2cb8 未成功推送且无法恢复。本次从远端个人分支 12146a6 恢复代码，从已保存的生成图恢复三人 CG，并重新实现、重新验证，不沿用上轮已丢失的日志。云端当前仅有 ae4pa 一个项目目录；没有修改用户 Windows 文件。

实测代码本地 a3cd1764b945038450a0963e84ceadbc0b53e0ef，远端等价代码 ffc4cfd103321b6890f05b6e695c7f275f7f99aa，两者相同树 c510c63efdd3e020ef277b24741dadecbcbc9788。已合入团队 main@58e3536 的保洁动作更新。随后仅补证据和交接。

## 内容

- 存档页三列两行、页签与槽位两侧对齐，文字在边框内，底部按钮保留边距。
- 手动存档捕获打开菜单前的真实视口，暂停入口暂时隐藏暂停层后恢复；自动存档等待绘制结束。等比最大 480×270 PNG 与不可变代际 JSON 一起落盘，图片先提交、JSON 引用后提交；失败不覆盖旧代际。
- 无图旧存档继续可读取并显示明确提示；PNG 文件名只接受本槽位生成的相对名字。目录枚举与原子提交都使用 globalize_path 对应绝对路径。
- ESCAPE_CAUGHT 展示保安、Carol、Terese 三人 Q 版 CG，加四句中英对白，结束回原重试菜单；真实点击重试回 4F 并保留同伴。没有更改世界任务／卡片／计时／追逐数据所有权。
- 成功文案改为“Carol 和 Terese 成功逃出了旅馆。”及对应英文。此前手机、背包、卡图、外侧关闭 X 和 HUD 悬停收回等八项改动保留。

## 本次证据

Linux、Godot 4.7.2.stable.official.ed1daf0bf，Compatibility / Mesa llvmpipe，Dummy 音频，独立测试 user:// 目录。

| 检查 | 命令／结果 |
| --- | --- |
| 导入／底座 | `godot --headless --path . --editor --import --quit`；`--script res://scenes/tests/core/foundation_smoke.gd`，均退出 0。合入新 main 后再验证，见 merged_import.log、merged_foundation.log |
| 存档服务 | `--script res://scenes/tests/core/memory_service_smoke.gd -- --ui-smoke`，退出 0；保留原旧格式、原子代际、坏档恢复及预期写失败检查 |
| 跨进程完整状态 | `--script res://scenes/tests/core/memory_cross_process_smoke.gd -- --ui-smoke`，第二进程加 `--load`，均退出 0；任务、证件、计时、309 跟随、逃脱恢复等原检查 |
| 三员工偷窃 CG 回归 | `res://scenes/tests/ui/theft_failure_smoke.tscn -- --ui-smoke`，退出 0，见 theft.log |
| 原生存档截图专项 | `--script res://scenes/tests/ui/memory_thumbnail_review.gd -- --ui-smoke`，退出 0：中英 960×540、1280×720、1920×1080，真实点击保存、槽位与页签对齐、PNG 像素与打开前捕获逐字节一致、自动截图、暂停恢复、失败 CG 单次推进／防重入／重试、角色命名 |
| 原生重启读取 | 上条命令新进程加 `--load-only`，退出 0，实际读 PNG 并恢复游戏状态 |
| 原生既有记忆 UI | `--script res://scenes/tests/ui/memory_ui_smoke.gd -- --ui-smoke --english`，退出 0 |
| 此前八项 UI | `--script res://scenes/tests/ui/ui_polish_20261130_smoke.gd -- --ui-smoke`，退出 0 |

本轮图形专项使用正式 main，教学完成及逃脱失败状态是显式展示夹具；不能当作无夹具完整通关。完整流程脚本保留原来的位置、时钟控制和末段审批夹具。合入 main 后完整流程退出 0，实际结果见 merged_regression.json / merged_full_route.log。

## 实际画面

JPEG 仅由实际窗口 PNG 缩小转码，原始捕获摘要见 capture_sha256.json，原 PNG 保留执行工作区。

| 尺寸 | 中文存档 | 英文存档 |
| --- | --- | --- |
| 960×540 | [图](save_zh_CN_960.jpg) | [图](save_en_960.jpg) |
| 1280×720 | [图](save_zh_CN_1280.jpg) | [图](save_en_1280.jpg) |
| 1920×1080 | [图](save_zh_CN_1920.jpg) | [图](save_en_1920.jpg) |

[三人 CG 正式演出](caught.jpg) · [新进程读取](restarted.jpg)

## 限制与初轮问题

本次初轮目视发现英文失败对白缺翻译，已补齐 PO 并新增英文文本断言后重测；初轮日志 native_save_initial.log 保留。memory_ui_smoke 及原生重启读取检查退出有 2 个对象／1 个资源释放提示，服务预期写失败有目录错误，日志原样保留。上轮综合 task_ui 的 19 项基线对照失败日志已随临时环境清理，本轮没有重建或声称它通过。Windows 实机、导出、真人游玩未测。功能分支不代表 main 已合并或用户本机已更新。
