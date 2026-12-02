# 开场短信地址替换（2026-12-02）

基线 `58e3536925932657853a1b919553265695562fc9`，分支 `codex/manager-idle-frames-20261202` 本地未提交增量；保留同分支经理站姿修改及已有未跟踪文件。

将开场短信“三楼”“309号房”合并为一条“布莱克莫尔街23号”，英文“23 Blackmoor Street”。同步正式读取的 `scenes/ui/intro_script.tsv`、剧情清单 `story_revision.json` 和 `localization/en.po`。仅删除该处一个短信拍，其余剧情区段经数据对比保持一致；总剧情219拍、序章60拍、手机段20条短信＋3条提示。既有检查的数量和后续下标同步，未删除输入、取消、衔接和完成隔离覆盖。

Windows，Godot `4.7.2.stable.official.ed1daf0bf`，Compatibility／NVIDIA RTX 3070 Laptop。以下命令均在仓库根运行，godot为本机4.7.2可执行文件简写：

| 命令 | 退出 | 结果 |
| --- | --- | --- |
| `godot --headless --path . --editor --import --quit` | 0 | 增量导入；保留编辑器设置空路径诊断 |
| `godot --headless --path . --script res://scenes/tests/ui/complete_dialogue_smoke.gd` | 0 | 219拍、完整序章、立绘／CG路由、所有英文键和完成隔离通过 |
| `godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script res://scenes/tests/ui/phone_intro_review.gd` | 0 | 中英960×540、1280×720、1920×1080，开场动画、单步输入、20条短信、后续咖啡馆衔接及取消／重启通过；60张截图 |

使用独立APPDATA：`outputs/phone_address_20261202/profile_story` 与 `profile_phone`。截图变量 `AE4PA_PHONE_EVIDENCE` 指向 `outputs/phone_address_20261202/final_screenshots`，实际运行均为绝对路径。日志见同目录 `import.log`、`final_story.log`、`final_phone.log`；初次仅改剧情JSON、未同步正式TSV时两项测试失败，保留 `story.log`、`phone.log` 和旧截图，最终以上述final文件为准。

已目视六种语言／尺寸的地址气泡：一条地址，换行完整，无截断。其余54张未逐张目视。测试为真实main和自动输入夹具，不是用户人工试玩；未重复完整主线、干净检出、跨平台或导出验收。当前已运行的旧进程需重启，已加载的旧短信不会热更新。本次未提交、推送或合并。

![中文地址](zh_CN_address.png)

![英文地址](en_address.png)
