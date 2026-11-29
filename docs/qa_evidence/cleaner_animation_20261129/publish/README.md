# 保洁动画、避柱与Carol表情发布候选

基线main@9dc1e3763f38cefae185b0fb4d8f03ce6e8f0af6；分支work/cleaner-animation-20261129。Windows Godot4.7.2.stable.official.ed1daf0bf Compatibility，RTX3070 Laptop。用户授权push并合入main，并追加要求一并发布Carol表情。独立worktree不包含本地结尾CG变化，主线剧情JSON和原结尾脚本／资产与main一致。

运行范围：四张保洁原PNG（80格）及导入描述、测量帧位；只为cleaner启用的展示适配器；1F停点从2645／3115收至2765／3015；旧1F巡回坐标预期更新；Carol双证背包说明和任务超时自言自语全部改用已确认“气笑了”立绘。偷证、奖励、交互范围、速度88和工作停留规则保留。读取Staff公开状态／朝向选帧，不引入新的事实拥有者。所有改变路径、PNG指纹、UID／导入路径和调用分支均已按PR风险审查检查；未发现新增阻断缺陷。其他角色渲染分支、剧情、结尾、音乐和存档实现未变。

## 候选实际检查

所有测试使用隔离APPDATA；运行／测试文本在检查前统一LF，之后没有运行代码变更。指纹见runtime_sha256.json。

| 命令（均以本候选为--path） | 实际结果 |
| --- | --- |
| --headless --import | 干净缓存导入退出0；只有本机编辑器safe-save诊断，无SCRIPT ERROR |
| --headless --script res://scenes/tests/core/foundation_smoke.gd | 退出0 |
| --headless res://scenes/tests/staff/staff_core_smoke.tscn | 退出0，员工／证件边界与重置 |
| --headless res://scenes/tests/staff/cleaner_v4_smoke.tscn | 退出0，保洁资格、偷取／抓获／取消／警觉恢复与201工作 |
| --headless --script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke | 退出0，正常新局八任务、真实309、新逃脱核验／追捕／重试、实际EXIT及原结尾 |
| --script res://scenes/tests/staff/cleaner_animation_review.gd | 退出0，完整1F往返及80格避柱几何，中英三尺寸50幅真实画面 |
| 临时carol_ironic_preview.gd（同原夹具，仅输出路径更换） | 退出0，真实装备双证自动教程、TASK_TIMEOUT分发、按E完成后原失败菜单可见；中英三尺寸12幅画面 |

已查看62状态总览以及候选原尺寸Carol两段和保洁右停点截图。62幅原PNG保存在本机work/cleaner_publish_captures、work/cleaner_publish_carol_captures。该临时Carol展示夹具和动画画面夹具不等于真人通关，完整路线独立覆盖正常新局。原接入阶段旧角色UI／旧4F夹具诊断见上级README，本次没有削弱其断言，也没有把它们写成通过。

保留诊断：导入safe-save提示；保洁非法快照拒绝警告是测试覆盖项；完整路线原203／205的TASK_INACTIVE诊断仍存在且退出0。日志规范行尾空白，原始控制台日志仍保留本机work目录。未进行人工音效试听、真人完整通关、本地导出或跨机器测试；GitHub CI／最终合并状态以本PR记录为准。
