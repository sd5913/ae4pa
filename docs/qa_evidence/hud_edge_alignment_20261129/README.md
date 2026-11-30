# HUD edge alignment — 2026-11-29

Only project ae4pa/project.godot was edited; branch work/member-D-caizhichun, base HEAD bd332bf, local uncommitted UI changes. No new project or worktree, no fetch/reset/commit/push.

Runtime edits: scenes/ui/hud.gd and scenes/ui/edge_action.gd. Hidden slot Letter controls no longer participate in the container; empty toolbar also excluded. Visible equipment frame canvas is cropped using alpha>=0.2 (original image pixels kept, no stretching), then displayed with KEEP_ASPECT_CENTERED. The max136px drawer has its own right lane and160px group inset. Collapsed52×48, fixed28×28 image centered in the52px icon lane, symmetric style padding, separate16px text label. Text appears after the width tween settles; no text clipping/scaling. Native pressed handlers and internal slot numbers unchanged.

Godot4.7.2.stable.official.ed1daf0bf / Windows Compatibility / RTX3070. Isolated APPDATA within ae4pa/outputs/hud-review-user-20261129. Test instantiates actual scenes/main.tscn; intro/manager completed through existing fixture callbacks. One real CLEANER card is prepared through CardManager only in the test, so active and inactive frames are both shown. No production cards/data changed.

Final hud_edge_alignment_review.gd graphical run exit0: zh_CN/en at960×540,1280×720,1920×1080. Verifies no Letter visibility, top container baseline, collapsed icon center,136px expanded width, labels fitting without compression, all animation samples clear of both frame/name rectangles and switch hint; keyboard focus and real mouse hover expand without activation, real click opens the original inventory. Rendered screenshots inspected for visible-gold alignment, aspect and safe gaps. This is scripted window evidence, not human full-game acceptance.

Existing ui_test.tscn -- --ui-smoke exit0. Same-project headless editor import exit0; no script/resource errors in final log. git diff --check passed. Early checker type/indent errors and strict float comparison were corrected before final review; no game assertion was disabled. An initial image inspection exposed low-alpha canvas pixels, fixed using the visible-alpha crop.

| Locale / window | Collapsed | Maximum expansion |
| --- | --- | --- |
| Chinese960×540 | [image](collapsed_zh_CN_960.png) | [image](expanded_zh_CN_960.png) |
| Chinese1280×720 | [image](collapsed_zh_CN_1280.png) | [image](expanded_zh_CN_1280.png) |
| Chinese1920×1080 | [image](collapsed_zh_CN_1920.png) | [image](expanded_zh_CN_1920.png) |
| English960×540 | [image](collapsed_en_960.png) | [image](expanded_en_960.png) |
| English1280×720 | [image](collapsed_en_1280.png) | [image](expanded_en_1280.png) |
| English1920×1080 | [image](collapsed_en_1920.png) | [image](expanded_en_1920.png) |

All-four-expanded screenshots intentionally show the worst-case combined drawer occupancy, independently of one-pointer behavior. Existing onboarding overlays and English world notice visible in evidence belong to the unchanged base, outside this HUD-only request. No gameplay, save, camera, employee or monster rules changed.
