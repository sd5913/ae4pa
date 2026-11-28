# 2F共享工作间 Phase 3/4 本地交接（2026-11-27）

基线 main bcf13b15dc0874d9509cf7b97d74f29f05aeddf1；独立分支 work/member-B-service-hub-2f，尚未提交、推送或合并。Phase 1/2空间及素材由用户人工验收；本次功能只有自动验证，等待完整试玩。

## 运行与接入
正式入口 scenes/main.tscn，Godot 4.7.2，Compatibility，1280×720；原Carol、190px显示高度、移动及碰撞不变。2F左楼梯左侧员工门（世界x=-100，脚底y=560）按E进入，室内(900,560)面朝左；右门E返回原位置和朝向。只增加左侧入口延伸，不移动原楼梯及右侧房间。
共享场景 scenes/work/service_hub/service_hub.tscn，2F适配 scenes/levels/floor_2_service_hub.gd。室内可行走x336–943，文件/包裹/审批锚点沿用已确认坐标。原工作节点路径保留，通过任务资格仅启用当前工作点；进出需松开E，短淡入淡出隔离走廊交互。HUD及I/Q沿用正式实现，计时不中断。进入前有未处理怪物核验时拒绝进入。

202领取、203审批、204记录、205领取及审批迁入；201与204污渍仍在走廊；必须返回原住客房门交付。原身份、双槽、顺序及世界标记保持；家具不消失，仅领取/审批图层隐藏。3F/5F不迁移。

## 存档
GameManager/MemoryService保留原证件、任务、倒计时及检查点；2F室内增加区域及返回坐标，楼层负载版本2，拒绝非法位置；旧v1走廊存档可读。失败仍走原接任务前检查点，保留前序成果。新室内存档不宣称兼容旧main。

## 实际自动验证
macOS15.3.2 Apple M1 Pro，Godot4.7.2 stable ed1daf0bf。
- foundation_smoke、task_checkpoint_smoke、memory_service_smoke：本轮PASS。
- scenes/tests/staff/service_hub_2f_smoke.gd：PASS；覆盖进出/重复E、计时、错误身份、202–205顺序及交付、序列化恢复、非法存档、超时重试与前序成果。
- scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke --capture：图形自动PASS，从正式新游戏走完原八项任务、309剧情及EXIT；使用既有定位/计时夹具及跳过序章呈现，不等于真人连续通关。
- 新流程含实际MemoryService写盘/读取，断言室内位置、证件与已领取状态。
证据见同目录 qa_evidence/b_hub_2f_20261127。最初测试发现并修复202提示所需字段缺失、截图文件名含斜杠；最终图形日志无脚本错误。headless系统证书警告不计为游戏逻辑通过证据。

## 限制与待验
等待真人确认入口辨识、镜头衔接、室内身份切换及202–205完整闭环。仅检查1280×720中文原生图形；其他窗口尺寸/英语/跨机尚未验证。Phase2全部15张PNG逐字节不变。override.cfg仅本地隔离试玩存档，禁止提交；无临时字体、调试入口或工作间自动跳关进入正式F5。
