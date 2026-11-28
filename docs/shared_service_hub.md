# Shared Hotel Staff Service Hub

Integration branch `work/shared-hub-integration-20261129`, composed with main `22aa020`. Original verified runtime base `bcf13b15`; final accepted image `ChatGPT 图像 2026年11月28日 23_53_42.png`. Source is **1672×941**, preserved at original resolution; no invented4K detail or new concept design. The explicit final integration request removes the cart top/side cloth. Carol is never baked into runtime partitions.

## Team entry point

- Scene: `res://scenes/work/service_hub/service_hub.tscn` (stable).
- Host adapter: `res://scenes/levels/floor_service_hub.gd` extends the existing `floor.gd`. 1F/3F/4F/5F inherit it directly; existing2F wrapper remains.
- Floor art/removal configuration, task IDs and memory bounds: `res://scenes/work/service_hub/service_hub_state.gd`. Extend `FLOORS` for a compatible floor art root; don't duplicate the room or task logic.
- B stair menu requests `await floor.change_service_area(true)`. It calls `has_equipped_staff_card()` / `can_enter_service_hub()`. Exit requests `await floor.change_service_area(false)`. Both require normal world input; no additional E area. Stair direction and `GameManager.get_stair_destinations()` remain authoritative.
- Do not use the interior scene by itself as a second task manager or player scene. Its host must bind existing `CleaningSpot` components via `hub.bind_work(work)`; original `Interactions/...` paths, task IDs and signals remain stable.

## Stable visual API and node structure

`ServiceHub/LayoutRoot` owns `FixedEnvironment/{architecture,fixed_furniture,exterior_fade}`, `TaskItems/{parcel_202,patrol_record_204,transit_form_205,registration_309,approval_file,stamp,tool_handles,tool_mop_handle,tool_bottle,exit_indicator}`, `InteractionAnchors/<original target_id>`, and `ApprovalReceipt`.

- `get_station_position(target_id)` returns the live world coordinate. Never cache old x390/548/670/805/918 values.
- `get_interaction_radius(target_id)`: work25, cart/exit38 world pixels. The dispatcher chooses the nearest visible unfinished work, including a blocked target, so blocked205 approval never silently grabs the neighboring pass.
- `configure_layout(position, uniform_scale)` adjusts visuals and projected anchors together; floor y560 stays fixed. Use this API, not independent sprite/Area moves.
- `get_item(layer_name)`, `get_layout_config()`, `refresh_visuals()`, `show_result(target_id)` provide visual access. State changes must go through existing GameManager/work components, not sprite visibility as a gameplay fact.
- All work Areas are per-instance shapes50×70. Outside the room they are hidden/inactive. Only the accepted current task has interaction feedback/highlight. Ordinary pending props are visible from every entrance floor.

## Configuration and scale

`res://assets/final/service_hub_final/manifest.json` is the accepted-art layout config. Source top218 → world190.625; source ground775 → world560; **uniform scale0.6631508079**, position(155.8003,46.0581). Camera zoom remains(1,1); viewport1280×720; original Carol visual190high, movement/collision unchanged. Entry spawn(900,560); walk bounds336..943 unchanged. Decorative extension begins beyond the right architectural post and adds no collision, anchor, floor destination or walking space. Door art is the accepted STAFF design; it is not stretched to copy a guest-room ornament.

Three static PNG partitions reconstruct without overlapping opaque task objects. Ten transparent dynamic PNGs preserve accepted-source pixels; locally repaired underlay fills removed props/person/cloth. `fixed_background.png` is a QA composite, not another runtime layer. Original accepted source and repair plate are under `art_sources/service_hub_final/` (ignored by Godot importer). Rebuild with Godot `--headless --path . --script res://tools/build_service_hub_final.gd`, then import. Do not rerun older v2 builders.

## State ownership / existing task contract

- CardManager owns collection, A/B equipment and active identity. Any equipped employee card permits entry; task work still checks its specific active identity and original dual-card requirement.
- GameManager owns task IDs, world flags, clock/checkpoints/save. `get_parallel_work_target()` is a public read-only guidance hook. `collect_cleaning_tools()` is available in the shared room from any entry floor;201/204 stains still require their original2F corridor. Tool flags are separate task inventory, not card slots.
- 201: accepted → active CLEANER picks tools at cart → corridor stain → original door delivery.
- 202: SECURITY picks parcel →202 delivery.
- 203: MANAGER approval →203 delivery.
- 204: CLEANER+SECURITY equipped; switch identity to collect tools/record in either order in one visit; corridor CLEANER stain work; all conditions →204 delivery.
- 205: SECURITY pickup →MANAGER approval with both cards equipped →205 delivery. No parallelization.
- 302/309:shared-room MANAGER approval; existing309 rescue remains in corridor.403 remains original patrol employee theft/delivery.501:shared-room MANAGER approval → original501 delivery →EXIT. No new task or tool return.
- Indoor save remains floor memory version2 `area_context={zone:SERVICE_HUB,return_position,return_facing}`. Manifest version3 is an art version, not a save migration. Existing indoor saves remain within unchanged bounds.
- Terese uses the original follower. When Carol enters STAFF, `set_waiting_for_staff(true, position)` holds Terese at `floor.get_staff_companion_wait_position()` on the original corridor, disables follower physics and hides it from the interior. Exit resumes following automatically. `setup()` derives waiting from the restored floor area before any initial snap; no rescue flag or save-version change.

## Latest main compatibility / limits

Latest main `22aa020` is merged into the candidate with its chapter animations, looping music and restored phone intro retained. Append-only document/translation conflicts preserve both sides; runtime code merged without conflicts. Tests below record the integrated candidate separately from historical independent-build evidence.

Final local tests: foundation;201/204 cleaner tools + cancel/identity/retry/save; shared hub1–5F save/return;205 nearest-target ordering, feedback and original cleaning animation; all usable stair directions, permission + I bag; final art/scale/companion restore; actual new-game eight tasks through309CG/403/501 toEXIT. Fixtures explicitly control coordinates, staff facing and clock; not a human playthrough. Compatibility window1280×720 Chinese screenshots inspected. English, alternate sizes and Windows not fully verified in this round.


## 2026-11-29 Global task center update

Entry floor is return/camera context only, never a shared-prop permission. `Hub.WORK_SCENES` ensures every floor adapter has the same seven original logical work components, reusing existing ones where present and keeping original target IDs. `GameManager.is_work_floor_allowed(target_id)` permits these **only inside the shared hub**, independent of current floor. It does not relax corridor stain, staff theft, rescue, delivery or stair floor constraints. The definition's original work_floor remains for those operations. No new task/acceptance location was added.

202 parcel,204 record,205 pass and pending approval materials are normally present on all entry floors. The signed309 receipt still appears only after approval; the pending desk document represents approval before then. Only accepted task props receive a highlight/role/action hint; unrelated work Areas are disabled. A blocked nearest205 approval returns no interaction rather than falling through to a neighboring pass. Existing flag-driven pickup hiding prevents duplicate collection across floors/saves. Replaced obsolete floor-specific room guidance.


## 2026-11-29 Permission simplification and companion waiting

204 keeps both CLEANER+SECURITY equipped and each work-step identity check. Its `submission_cards` allows either current identity only after all work flags are satisfied; no extra switch for delivery. Other task submissions unchanged.309 requires completed302/registration, not a current CLEANER card; floor dispatcher, rescue host and guidance now agree. CG completion still owns actual rescue settlement.

The single existing Terese follower waits at the original entry while insideSTAFF. It remains on the same floor, hidden/inactive rather than teleported to the interior. Safe-return snap callbacks ignore waiting. Exit restores visible physics/following without spawning. Indoor memory stores the existing return context; new follower setup reconstructs waiting from it. Repeated entries, restored memories and501 indoor failure/retry are covered by `service_hub_final_smoke.gd`. Full mainline rescue now deliberately keeps MANAGER active, and proceeds to actualEXIT.

## Integration candidate verification

main22aa020 is composed with the accepted shared hub. Existing checkpointer, door lifecycle, localization and cross-process memory fixtures now follow the shared room/tool gates; original rollback/timeout/EXIT assertions remain. Local baseline and focused hub tests passed. See [evidence](qa_evidence/shared_hub_merge_20261129/README.md). Launch the normal project main scene; local override.cfg/profile and .godot caches are not published.
