# Shared hub integration candidate

Base: main22aa020ff4f8d1eff07ab96404b45d43a57af5f0. Accepted runtime merge055dae7; subsequent runtime files unchanged (only tests/docs). macOS M1Pro, Godot4.7.2.stable.ed1daf0bf Compatibility. All attached final functional logs exit0. Historical failures remain in /private/tmp/hub_merge_checks and workspace outputs/hub_main_integration_20261129.

Import: Godot --headless --path . --editor --import --quit. Headless smoke scripts are the matching named files in scenes/tests/core, scenes/tests/staff and scenes/tests/doors, per .github/workflows/godot-ci.yml. memory_cross_process_smoke runs once with -- --ui-smoke, then with -- --ui-smoke --load. Full route uses --script res://scenes/tests/core/full_mainline_escape_smoke.gd -- --ui-smoke with the real Compatibility renderer. all_stairs_hub_ui_smoke also requires graphical mode (captures frame_post_draw).

Fixtures control positions, staff facing, schedules and task time; no human continuous completion claim. User separately reported preliminary manual acceptance. permission_1280x720.png is the real Chinese menu frame inspected. Other visual sizes/locales, exported desktop launch and cross-machine behavior rely on CI or remain unverified. Existing upstream music/chapter/phone implementations are preserved. No game rules changed while updating legacy tests.
