# Carol最终确认GIF接入v7 · 2026-11-30

本地基于bfec796，保留既有保安开场同步等未提交改动。本次授权仅替换游戏，不推送GitHub。

最终用户附件codex-clipboard-f960aa46-274b-467e-af89-81f52afdaf93.gif与本聊天gif2_corrected.gif全部8帧RGB逐字节一致，每帧80ms。对应透明源PNG gif2_corrected_source.png原样复制为正式v7，SHA256 6b4960fc6395d6ffb7d9c12d35dfaef439ad2a52fd2bfe95120b710a58550fed。使用透明源而非带浅底GIF。未使用后来被否定的调色候选。

取消CAROL_LIFT，12.5fps忠实80ms；固定整个图集轴与地线，不对各帧头或脚重对齐。保持走路475px固定倍率、左右即时镜像、停止回原站姿、Shift体力及跟随逻辑。Terese原14fps不变。

Windows Godot4.7.2 Compatibility RTX3070Laptop。现有工作区增量headless editor --import --quit退出0（旧safe-save诊断保留，不宣称全新干净导入）。foundation_smoke.gd -- --ui-smoke退出0；sprint_animation_review.gd原生图形检查退出0、43 captures，包含中英三尺寸、左右跑/切换/换装/耗尽/停止/跟随。增加80ms每帧、整图固定位置、渲染头轨迹等于源轨迹断言；保留头宽/倍率检查，将旧每帧头高6px上限改为16px用于已确认起伏，避免再次锁头。附日志与两张真实主场景fixture截图，已目视边缘透明且无棕色光晕、帽子跟随。不是真人完整通关；未测新导出/跨机器，未推送。
