extends SceneTree
## Behavioural tests, no renderer needed:
##   godot --headless --path . --script tests/headless_tests.gd
## Exit code 0 = all pass, 1 = failures.

const SEED := "HELIX-ALPHA-2049"
## Recorded bot hashes without case mode: [generation, state hash]. Shared by
## test_no_sprint_changes_nothing and test_bot_case_off_changes_nothing.
## The region runs were re-recorded with M2-9 (the bot walks into the precinct
## and talks instead of the retired "grant"; the saved region ledger is sorted).
## Re-recorded with M3-7: the bot uses the Hack (664, 784, 15627 and 17054 ticks);
## the pre-M3-7 hashes are BOT_HASHES_NO_HACK, which a bot without the Hack keeps.
## Re-recorded with M3-8: the bot picks perks on the region runs (the two slice
## runs never reach level 2); the pre-M3-8 hashes are BOT_HASHES_NO_PERKS.
## Re-recorded with M3-9 (region runs only): Sublevel Seven exists, so the
## beat-14 records lie at its override console and the bot goes in to find
## them. With the room left out of DowntownRegion.interiors() every old region
## hash here and in the two tables below comes back exactly (checked 2026-12-11).
## Re-recorded with M3-10 (region runs only): four roster slots are now a
## Hacker or a Stalker, and the Lantern's clues are inside at Okafor's booth.
## With the old rosters and the Lantern left out of interiors() every M3-9
## region hash here, in the two tables below and the Story canon walk came
## back exactly (checked 2026-12-12).
## Re-recorded with M3-3 (region runs only): the live quest slate is on main and
## the bot promises nothing, so every deadline breaks: trust moves, four side
## characters leave, and their unfound talk clues are records the bot walks to.
## With story/text/quests.json emptied every M3-10 region hash here and in the
## two tables below came back exactly (checked 2026-12-13).
const BOT_HASHES := {
	"HELIX-ALPHA-2049": [1, 2520760332], "BOT-3": [1, 2756931013],
	"REGION-0": [2, 3688675367], "REGION-1": [2, 3038269862],  # M3-3 (M3-10: 1613739328, 4278275687)
}

var _fails := 0
var _passes := 0
var _current := ""


func _init() -> void:
	var tests := [
		"test_iso_mapping", "test_story_determinism", "test_case_solvable_across_seeds",
		"test_roster_determinism", "test_all_content_reachable", "test_line_of_sight",
		"test_movement_never_enters_walls", "test_pulse_hits_and_rewards_once",
		"test_katana_one_hit_per_swing", "test_katana_interrupts_windup",
		"test_telegraph_before_damage", "test_dash_iframes_dodge",
		"test_aggro_needs_los", "test_passive_until_struck", "test_attack_token_cap",
		"test_damage_mult_clamped", "test_save_roundtrip_ledger",
		"test_save_rejects_wall_positions", "test_city_ticks_and_clamps",
		"test_narrative_deterministic", "test_hitstop_capped", "test_safe_opening",
		"test_every_action_on_controller", "test_dpad_moves", "test_back_saves_and_loads",
		"test_hud_hint_contexts", "test_asset_table_contract", "test_material_library",
		"test_kit_models_load", "test_kit_scale", "test_character_animations_present",
		"test_restyle_shares_materials",
		"test_replay_codec_roundtrip", "test_bot_finishes_default_seed", "test_bot_finishes_ten_seeds",
		"test_bot_is_deterministic", "test_replay_reproduces_run", "test_bot_reports_stall",
		"test_bot_reports_blocked", "test_bot_death_keeps_ledger", "test_bot_never_strikes_passive",
		"test_migrate_v1_to_v2", "test_migrate_is_idempotent", "test_v1_save_loads_with_ledger",
		"test_save_v2_roundtrip", "test_pack_preserves_unknown_keys", "test_newer_save_refused",
		"test_backup_written_on_migration", "test_generation_version_flag",
		"test_quality_presets_shape", "test_deck_preset_is_cheap", "test_quality_lookup_and_cycle",
		"test_quality_apply_sets_viewport", "test_settings_roundtrip", "test_pause_menu_navigation",
		"test_pause_menu_fits_1280x800", "test_view_light_budget",
		"test_grid_water_and_gates", "test_region_shape", "test_region_zone_lookup",
		"test_region_content_inside_zones", "test_region_connected_when_open", "test_region_gates_seal_zones",
		"test_region_beat_progression", "test_region_gate_rule_is_pure", "test_region_streaming_sets",
		"test_region_safe_opening", "test_world_for_generation_version", "test_region_story_content_reachable",
		"test_bot_finishes_region", "test_region_save_roundtrip", "test_building_kit_kinds",
		"test_region_view_streams", "test_region_view_gates_and_budget",
		"test_building_kinds_resolve", "test_kit_fit_matches_lot", "test_kit_building_splits_long_lots",
		"test_kit_building_fades_without_touching_shared_materials", "test_sign_names",
		"test_dressing_deterministic", "test_dressing_keeps_clear", "test_blocking_props_in_grid",
		"test_zone_view_dressed", "test_zone_node_budget",
		"test_all_layout_kinds_resolve", "test_helix_style", "test_tower_is_one_occluder",
		"test_overline_fades_as_one", "test_container_levels", "test_container_look_is_pure", "test_container_details_in_footprint", "test_container_details_fade", "test_low_kinds_have_no_occluder",
		"test_blocking_props_in_grid_all_zones", "test_water_dressing", "test_zone_light_budget_order",
		"test_actor_pick_player", "test_actor_pick_enemy", "test_action_fraction_monotonic",
		"test_character_table_complete", "test_character_meets_actor_contract",
		"test_view_never_writes_sim", "test_fallback_when_model_missing", "test_actor_view_poses_in_tree",
		"test_shader_set_loads", "test_shader_params_are_uniforms", "test_wet_surfaces_shared",
		"test_shader_fade_twins", "test_zone_view_wet_mist_and_shafts", "test_backdrop_under_the_map",
		"test_reduced_motion_stops_shaders", "test_shader_effects_never_touch_budgets",
		"test_difficulty_data_shape", "test_windup_scales_with_floor", "test_difficulty_scales_damage",
		"test_attack_tokens_per_difficulty", "test_windup_in_progress_keeps_frames",
		"test_health_steps_keep_fraction", "test_save_keeps_hp_fraction", "test_settings_difficulty_roundtrip",
		"test_pause_menu_difficulty_rows", "test_hud_hp_bar_width", "test_view_reads_windup_frames",
		"test_bot_finishes_each_difficulty", "test_replay_carries_tuning", "test_tuning_never_changes_the_world",
		"test_hit_signals_match_damage", "test_projectile_end_reasons", "test_signals_do_not_change_sim",
		"test_fx_pool_is_fixed", "test_fx_scale", "test_fx_definitions_complete", "test_steam_vents_on_street", "test_region_steam_vents", "test_zone_view_steam",
		"test_weather_rain_and_steam", "test_view_wires_fx", "test_katana_trail_reveal", "test_fx_reduced_motion",
		"test_zone_rosters_fit", "test_spawn_region_determinism", "test_swarm_packs",
		"test_region_enemies_reachable_and_safe", "test_region_closed_gate_blocks_aggro",
		"test_tiering_changes_nothing", "test_dormant_enemy_wakes", "test_zone_ledgers_roundtrip",
		"test_region_dev_save_downtown_key_dropped", "test_pack_region_preserves_unknown_keys",
		"test_pack_region_carries_story_flags", "test_pack_region_carries_city", "test_old_save_rebuilds_gate_facts",
		"test_slice_unchanged", "test_city_has_zone_records", "test_main_default_version",
		"test_region_bot_death_keeps_ledger", "test_combat_step_timing", "test_enemy_views_by_distance",
		"test_facade_recipes_complete", "test_facade_plan_deterministic", "test_facade_plan_bounds",
		"test_facade_plan_caps", "test_kit_shape", "test_kit_building_clutter", "test_style_variants",
		"test_zone_variety", "test_tower_windows_in_shader", "test_ground_paving_data",
		"test_occlusion_ignores_the_wall_behind", "test_occlusion_watch_targets", "test_occlusion_fades_for_hidden_enemy",
		"test_sprint_data_shape", "test_sprint_is_faster_and_drains", "test_sprint_needs_movement_and_stamina",
		"test_sprint_runs_dry_then_locks", "test_sprint_holds_regen", "test_sprint_and_actions",
		"test_sprint_shares_the_pool", "test_sprint_survives_save_shape", "test_replay_codec_sprint_bit",
		"test_sprint_replay_deterministic", "test_no_sprint_changes_nothing", "test_bot_never_sprints",
		"test_sprint_action_registered", "test_hud_stamina_color",
		"test_pickup_data_shape", "test_drop_roll_is_a_pure_function", "test_drop_salt_from_seed",
		"test_defeat_drops_by_the_table", "test_pickup_heals_on_walk_over", "test_pickup_stays_at_full_health",
		"test_pickup_rules", "test_pickups_roundtrip_slice", "test_pickups_roundtrip_region",
		"test_pickup_load_is_defensive", "test_bot_takes_a_cell_when_hurt", "test_bot_death_keeps_collected_pickup",
		"test_pickup_primitives", "test_view_streams_pickups", "test_view_plays_pickup_fx",
		"test_interior_layout_valid", "test_spaces_enter_and_leave", "test_spaces_need_reach_and_idle",
		"test_door_beat_gating", "test_enter_space_resets_combat_state", "test_interior_save_roundtrip",
		"test_save_inside_unknown_interior", "test_replay_codec_interact_bit", "test_bot_replay_through_door",
		"test_interact_on_controller", "test_interior_view_builds", "test_prompt_text",
		"test_pickups_wait_outside", "test_city_one_toast_per_turn",
		"test_beat_sheet_shape", "test_beat_sheet_matches_region", "test_case_data_tables",
		"test_canon_case", "test_canon_case_follows_the_bible", "test_case_determinism",
		"test_cases_valid_across_seeds", "test_case_fact_vocabulary", "test_case_rules_bite",
		"test_case_shape_checks_bite", "test_case_reroll_on_sub_seed", "test_case_state_progress",
		"test_case_state_accusation", "test_case_state_save", "test_case_theories_from_known_facts",
		"test_director_builds_case_for_region",
		"test_perf_preset_keys", "test_region_shadow_budget", "test_flat_pieces_cast_no_shadow",
		"test_clutter_shadows_follow_preset", "test_zone_perf_budget", "test_perf_probe_counts",
		"test_dialogue_file_check", "test_dialogue_interview_block_check", "test_dialogue_conditions",
		"test_dialogue_text_render", "test_dialogue_files_sound", "test_canon_dialogue_covers_every_clue",
		"test_canon_case_talked_through", "test_canon_case_talked_late", "test_canon_lines_stay_out_of_other_cases",
		"test_named_nodes_have_both_variants",
		"test_canon_case_frozen", "test_frozen_case_refused_when_stale", "test_canon_clue_text",
		"test_beat_text_complete", "test_epilogue_text", "test_hint_text_complete", "test_journal_pages",
		"test_case_panel_body_shows_whole", "test_canon_text_fits_the_panel",
		"test_every_combination_validates", "test_new_case_clue_text", "test_new_case_text_fits_the_panel",
		"test_new_case_reads_no_fallback", "test_new_case_dialogue_is_authored", "test_new_case_interviews_are_authored",
		"test_for_person_uses_any_held_clue", "test_new_case_journal", "test_second_theory_answers_back",
		"test_journal_names_the_second_theory", "test_new_case_epilogues",
		"test_case_world_places_every_clue", "test_case_world_points_follow_state", "test_case_world_reach",
		"test_try_find_rules", "test_is_calm", "test_case_text_fallbacks", "test_case_panel_navigation",
		"test_case_panel_fits_1280x800", "test_story_save_carries_case", "test_story_save_generation_1_unchanged",
		"test_old_region_save_loads_as_beat_1", "test_generation_2_spawns_unchanged",
		"test_replay_codec_story_list", "test_bot_case_canon_end_to_end", "test_bot_case_visits_every_required_clue",
		"test_bot_case_is_deterministic", "test_bot_case_replay_reproduces", "test_bot_case_reload_each_beat",
		"test_bot_case_new_seeds", "test_bot_case_dead_end_is_reported", "test_bot_case_uses_doors",
		"test_bot_case_waits_for_gates", "test_bot_case_fights_only_when_pressed", "test_bot_case_off_changes_nothing",
		"test_bot_line_fields", "test_bot_wrong_accusation_path", "test_grant_replay_refused", "test_bot_death_keeps_found_clues",
		"test_interact_prefers_clue_to_door", "test_view_markers_follow_case",
		"test_dialogue_session_walk", "test_dialogue_variants_by_fact", "test_dialogue_template_for_missing_file",
		"test_dialogue_template_when_file_misses_clue", "test_every_talk_clue_can_be_talked", "test_templates_complete",
		"test_people_where", "test_trust_clamped_and_saved", "test_dialogue_commands_replay",
		"test_dialogue_marks_places_moods", "test_marks_command_and_save", "test_mark_effect_through_the_screen",
		"test_side_cast_trees", "test_side_cast_meetings", "test_side_cast_reactions", "test_side_cast_routines",
		"test_dialogue_screen_shows_session", "test_dialogue_screen_fits_1280x800", "test_talk_needs_idle_and_reach",
		"test_people_view_streams", "test_npc_roles_meet_actor_contract",
		"test_interview_open_and_holdings", "test_interview_contradicting", "test_interview_judge",
		"test_present_catches_the_lie", "test_present_wrong_costs_trust_once", "test_present_needs_reach",
		"test_find_also_catches", "test_interviews_save_roundtrip", "test_present_command_replay",
		"test_interview_templates_complete", "test_every_lie_can_be_caught_by_presenting",
		"test_screen_present_row", "test_screen_caught_and_deflect", "test_evidence_list_fits_1280x800",
		"test_board_subjects_and_groups", "test_board_page_only_shows_found", "test_board_links",
		"test_theory_follows_known_facts", "test_theory_never_reads_truth", "test_board_command_and_failed_count",
		"test_board_save_roundtrip", "test_does_not_fit_needs_the_desk", "test_replay_carries_board_commands",
		"test_board_screen_flow", "test_board_opens_only_when_calm", "test_board_action_registered",
		"test_pause_menu_board_row",
		"test_case_flow_offerable", "test_case_flow_link_holds", "test_case_flow_outcomes",
		"test_pack_accusation_roundtrip", "test_director_accuse", "test_director_flags_save",
		"test_city_beat_effect", "test_city_panic_floor", "test_beat_gate_region_beat",
		"test_beat_gate_follows_the_case", "test_beat_gate_eject", "test_pending_beats_run_once",
		"test_old_save_stays_ungated", "test_gating_keeps_rosters", "test_accuse_command_replays",
		"test_accusation_screen_flow", "test_launch_args_story_gated", "test_named_answer_plays",
		"test_hud_objective_follows_the_beat", "test_beat_card",
		"test_hints_enabled_by_difficulty", "test_link_nudge_basics", "test_link_nudge_only_found_and_placed",
		"test_link_nudge_is_stable", "test_weak_pillar_waits_for_three", "test_weak_pillar_follows_known_facts",
		"test_weak_pillar_matches_deduce", "test_contradicted_lines_gate", "test_failed_checks_saved",
		"test_hints_change_nothing", "test_board_shows_hint_only_on_story", "test_interview_mark_on_story",
		"test_hint_line_fits_1280x800", "test_pause_note_on_story",
		"test_new_game_seed_roundtrip", "test_new_game_words", "test_new_game_seed_from", "test_new_game_step_wraps",
		"test_new_game_playable", "test_new_game_labels", "test_launch_args_wants_title", "test_title_rows",
		"test_title_flow_no_save", "test_title_flow_with_save", "test_title_seed_edit", "test_title_refuses_unplayable",
		"test_title_fits_1280x800", "test_pause_title_row", "test_started_case_is_the_seeds_case",
		"test_hack_data_complete", "test_hack_stuns_and_frees_token", "test_hack_target_rule",
		"test_burn_total_exact", "test_stagger_never_shortens", "test_turn_rule",
		"test_turned_attacks_enemy_never_clay", "test_turned_kill_rewards_once", "test_status_save_roundtrip",
		"test_replay_codec_hack_bit", "test_hack_replay_deterministic", "test_no_hack_changes_nothing",
		"test_bot_uses_hack", "test_hack_action_on_controller", "test_glitch_overlay_shared",
		"test_player_stats_base", "test_player_stats_clamped", "test_health_steps_compose",
		"test_perk_offer_deterministic", "test_pick_applies_and_keeps_hp_fraction", "test_level_up_signal",
		"test_pending_derived_after_load", "test_level_choices_save_roundtrip", "test_stats_drive_combat",
		"test_replay_codec_pick", "test_replay_with_choice_reproduces", "test_bot_never_stalls_on_offer",
		"test_no_perks_changes_nothing", "test_level_up_menu_navigation", "test_level_up_menu_fits_1280x800",
		"test_character_sheet_fits_1280x800", "test_character_sheet_rows", "test_pause_menu_sheet_row",
		"test_boss_data_shape", "test_boss_room_spawn_is_seed_free", "test_boss_starts_and_locks",
		"test_warden_guarded_by_pylons", "test_pylon_shields", "test_boss_pattern_is_fixed", "test_boss_attack_frames",
		"test_boss_difficulty", "test_boss_adds_release", "test_boss_immovable", "test_boss_radius",
		"test_auto_aim_skips_guarded", "test_boss_pays_once", "test_boss_resets_on_death_and_load",
		"test_boss_ledger_survives_pack", "test_boss_leaves_street_alone", "test_boss_cyberdeck",
		"test_bot_beats_warden", "test_boss_view_and_hud", "test_boss_kit_contract",
		"test_paper_lantern_layout", "test_lantern_clue_place", "test_okafor_stands_at_his_booth", "test_lantern_has_no_enemies",
		"test_hacker_shields_nearest_ally", "test_shield_soaks_then_breaks", "test_hacker_jams_when_alone",
		"test_hacker_cooldown_and_distance", "test_stalker_never_attacks_unseen", "test_stalker_flanks",
		"test_stalker_vanishes_once_per_attack", "test_new_roles_meet_actor_contract",
		"test_rosters_still_56", "test_new_roles_drop_and_save", "test_bot_fights_new_roles",
		"test_new_roles_view",
		"test_beat_parts", "test_people_routine_by_beat", "test_clue_holder_stands_at_the_clue",
		"test_frightened_people_go_home", "test_fallen_zone_empties",
		"test_city_model_two", "test_city_model_one_unchanged", "test_city_gates_and_save",
		"test_stand_cells", "test_people_rows_do_not_share_a_cell", "test_gone_people",
		"test_person_slot_and_mood", "test_city_feed_counts_rosters", "test_replay_agrees_with_city_v2",
		"test_quest_slate_check", "test_live_quest_slate_sound", "test_live_quests_shape", "test_live_quests_can_be_kept",
		"test_live_quest_offers_through_the_screen", "test_live_quests_break_without_stranding", "test_gone_holder_leaves_a_record", "test_launch_bot_quests_flag", "test_bot_quest_goals_follow_the_slate",
		"test_bot_quest_commands_need_reach", "test_bot_quest_priority", "test_bot_keeps_promises_canon",
		"test_bot_keeps_promises_new_seeds", "test_bot_quests_deterministic", "test_bot_quests_replay_reproduces",
		"test_bot_quests_off_changes_nothing", "test_bot_quest_lines",
		"test_promise_urgency", "test_people_wanted", "test_promise_notices", "test_promise_most_urgent",
		"test_promise_text_table", "test_quest_hints_checked", "test_hud_promise_line", "test_notebook_urgency",
		"test_people_view_marks", "test_promises_change_nothing", "test_promise_prompt_words", "test_quest_offered", "test_quest_start_command",
		"test_clear_targets", "test_clear_step_advances", "test_talk_step_needs_its_line", "test_fetch_step",
		"test_fact_step", "test_deadline_breaks_once", "test_fate_never_core_and_never_unset",
		"test_quests_save_roundtrip", "test_dialogue_quest_conditions", "test_quest_offer_is_a_choice",
		"test_quest_commands_replay", "test_no_quests_changes_nothing", "test_notebook_pages",
		"test_notebook_fits_1280x800", "test_pause_notebook_row", "test_outcomes_reach_city_and_combat",
		"test_city_looks_table", "test_city_line_text", "test_hud_banner",
		"test_look_groups_register", "test_set_look_moves_only_its_group", "test_neon_unrest_uniform",
		"test_zone_look_snaps_then_eases", "test_zone_perf_budget_looks", "test_look_air_follows_clays_zone",
		"test_look_group_forgotten_on_unload", "test_zone_change_shows_banner", "test_city_look_changes_no_state",
		"test_lessons_well_formed", "test_lesson_text_fits_one_line", "test_tutorial_shows_once", "test_tutorial_done_and_timeout",
		"test_tutorial_early_action_skips", "test_tutorial_waits_for_card_and_screens", "test_tutorial_off_shows_nothing",
		"test_action_labels_cover_every_action", "test_tutorial_settings_roundtrip", "test_sprint_toggle",
		"test_settings_menu_rows", "test_settings_menu_navigation", "test_settings_menu_fits_1280x800", "test_pause_menu_top_level",
		"test_hud_layout_fits_every_text_scale", "test_lessons_occur_in_canon_case", "test_tutorial_changes_no_hash",
		"test_reduced_motion_audit",
		"test_input_defaults_match_the_old_map", "test_input_tables_agree", "test_binding_tokens_roundtrip",
		"test_rebind_free_button", "test_rebind_swaps_on_conflict", "test_rebind_keeps_devices_apart",
		"test_rebind_followers", "test_bindings_cleaned", "test_settings_bindings_roundtrip", "test_move_stick_setting",
		"test_controls_screen_capture", "test_controls_screen_reset", "test_controls_screen_fits_1280x800",
		"test_prompts_follow_bindings", "test_pause_menu_controls_row",
		"test_save_slots_are_separate", "test_newest_slot",
		"test_checkpoint_due_table", "test_checkpoint_pending_waits_for_calm", "test_retry_hp_floor",
		"test_system_text_shape", "test_bot_writes_no_checkpoint", "test_downed_rows_table", "test_downed_screen_fits_1280x800",
		"test_checkpoint_roundtrip_is_a_save",
		"test_finale_stage_table", "test_finale_text_shape", "test_epilogue_waits_for_the_warden",
		"test_warden_first_then_accuse_is_unchanged", "test_finale_load_states", "test_finale_changes_nothing",
		"test_sound_tables_sound", "test_synth_is_deterministic", "test_synth_shape", "test_synth_loops_are_seamless",
		"test_sound_place", "test_voice_ledger_limits", "test_voice_ledger_swarm", "test_variation_is_hash_driven",
		"test_loop_targets", "test_director_crossfades", "test_director_wires_combat", "test_director_story_and_screens",
		"test_panels_emit_feedback", "test_settings_volume_roundtrip", "test_settings_volume_rows", "test_volume_buses",
		"test_map_text_table", "test_city_map_base_image", "test_city_map_zones_follow_the_beat", "test_city_map_look_words",
		"test_city_map_doors", "test_city_map_clay_in_a_room_is_at_the_door", "test_city_map_people_marks",
		"test_city_map_leads_only_with_hints", "test_city_map_leads_are_available_required_clues", "test_city_map_never_reads_truth",
		"test_map_screen_fits_1280x800", "test_map_labels_do_not_collide", "test_map_screen_draws_what_it_is_handed",
		"test_map_action_registered", "test_pause_map_row", "test_map_refused_under_aggro", "test_map_changes_nothing",
		"test_case_file_rows_proven", "test_case_file_wrong_names_only_the_accused", "test_case_file_never_reads_truth",
		"test_case_file_counts_lies_and_evidence", "test_case_file_promises_and_gone", "test_case_file_text_table",
		"test_case_file_streets_and_lost",
		"test_notebook_file_page_only_when_closed", "test_case_file_content_and_choices", "test_case_file_fits_1280x800",
		"test_case_file_shown_once", "test_case_file_changes_nothing",
		"test_vendors_table", "test_vendor_numbers_clamped", "test_buy_meal_heals_and_charges", "test_buy_meal_refusals",
		"test_buy_meal_clamps", "test_vendor_open_follows_the_keeper", "test_vendor_shut_when_keeper_gone",
		"test_buy_needs_reach", "test_vend_interact_choice", "test_buy_command_replays", "test_bot_never_buys",
		"test_vendors_change_nothing", "test_vendor_text_table", "test_vend_prompt_words", "test_vend_marks",
		"test_meal_budget",
	]
	# WG_TEST_FILTER=case runs only the tests with "case" in the name: a quick
	# loop while writing an item ("a|b" runs either). tools/run_tests.sh never sets it.
	var only := OS.get_environment("WG_TEST_FILTER")
	for t in tests:
		if only != "" and not Array(only.split("|")).any(func(o: String) -> bool: return String(t).contains(o)):
			continue
		_current = t
		call(t)
	if only != "":
		print("FILTERED RUN (%s): not the full suite" % only)
	print("\n%d passed, %d failed" % [_passes, _fails])
	quit(1 if _fails > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
	else:
		_fails += 1
		print("FAIL [%s] %s" % [_current, msg])


# --- helpers -----------------------------------------------------------------

func make_world(seed: String = SEED) -> Dictionary:
	var grid := WorldGrid.new()
	grid.build(DistrictData.DOWNTOWN)
	var story := StoryDirector.new()
	story.generate(seed, DistrictData.DOWNTOWN)
	var combat := CombatSystem.new()
	combat.setup(grid, Iso.cell_center(DistrictData.DOWNTOWN["player_spawn"]))
	combat.spawn_roster(story.rng, DistrictData.DOWNTOWN["enemy_candidates"])
	return {"grid": grid, "story": story, "combat": combat}


## Isolates one enemy next to the player; all others are parked dead.
func duel(role: String, offset: Vector2) -> Dictionary:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var target = null
	for e in c.enemies:
		if e["role"] == role and target == null:
			target = e
		else:
			e["alive"] = false
	c.player["pos"] = Vector2(14.5, 12.5)
	target["pos"] = c.player["pos"] + offset
	target["home"] = target["pos"]
	w["enemy"] = target
	return w


func run(c: CombatSystem, frames: int, input: Dictionary = {}) -> void:
	for i in frames:
		c.step(input)


# --- tests -------------------------------------------------------------------

func test_iso_mapping() -> void:
	var p := Vector2(3.25, 7.5)
	check(Iso.to_tile(Iso.to_world(p)) == p, "tile -> world -> tile round-trips")
	check(Iso.cell_of(Vector2(2.99, 0.01)) == Vector2i(2, 0), "cell_of floors")
	var up := Iso.screen_to_tile_dir(Vector2(0, -1))
	check(up.x < 0 and up.y < 0, "screen-up walks toward -x/-z, away from the camera")
	check(absf(up.length() - 1.0) < 0.001, "screen dir is unit length")


func test_story_determinism() -> void:
	var a := StoryDirector.new()
	var b := StoryDirector.new()
	a.generate(SEED, DistrictData.DOWNTOWN)
	b.generate(SEED, DistrictData.DOWNTOWN)
	check(a.murderer == b.murderer and a.motive == b.motive, "same seed, same truth")
	check(JSON.stringify(a.evidence) == JSON.stringify(b.evidence), "same seed, same evidence")
	var other := StoryDirector.new()
	var differs := false
	for s in ["A", "B", "C", "D", "E", "F"]:
		other.generate(s, DistrictData.DOWNTOWN)
		if JSON.stringify(other.evidence) != JSON.stringify(a.evidence):
			differs = true
	check(differs, "different seeds produce different cases")


func test_case_solvable_across_seeds() -> void:
	var s := StoryDirector.new()
	for i in 200:
		s.generate("seed-%d" % i, DistrictData.DOWNTOWN)
		if not s.is_solvable():
			check(false, "seed-%d unsolvable" % i)
			return
	check(true, "200 seeds solvable")


func test_roster_determinism() -> void:
	var a := make_world()
	var b := make_world()
	var pa: Array = []
	var pb: Array = []
	for e in a["combat"].enemies:
		pa.append([e["id"], e["pos"]])
	for e in b["combat"].enemies:
		pb.append([e["id"], e["pos"]])
	check(pa == pb, "roster placement identical for same seed")
	check(pa.size() == CombatData.ROSTER.size(), "full roster spawned")


func test_all_content_reachable() -> void:
	var w := make_world()
	var g: WorldGrid = w["grid"]
	var spawn := Iso.cell_center(DistrictData.DOWNTOWN["player_spawn"])
	for c in DistrictData.DOWNTOWN["evidence_candidates"] + DistrictData.DOWNTOWN["enemy_candidates"]:
		check(g.is_walkable(c), "candidate %s is walkable" % c)
		check(not g.find_path(spawn, Iso.cell_center(c)).is_empty() or Iso.cell_of(spawn) == c,
			"candidate %s reachable from spawn" % c)
	for cell in g.walkable_cells():
		if g.find_path(spawn, Iso.cell_center(cell)).is_empty() and Iso.cell_of(spawn) != cell:
			check(false, "walkable cell %s is an unreachable pocket" % cell)
			return
	check(true, "no unreachable pockets")


func test_line_of_sight() -> void:
	var g: WorldGrid = make_world()["grid"]
	check(g.line_of_sight(Vector2(8.5, 6.5), Vector2(14.5, 6.5)), "clear street has LOS")
	check(not g.line_of_sight(Vector2(1.5, 4.0), Vector2(8.5, 4.0)), "building A blocks LOS")


func test_movement_never_enters_walls() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var g: WorldGrid = w["grid"]
	for e in c.enemies:
		e["alive"] = false
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1).normalized()]:
		c.player["pos"] = Vector2(14.5, 12.5)
		for i in 240:
			c.step({"move": dir})
			if not g.is_walkable_point(c.player["pos"]):
				check(false, "player clipped into a wall moving %s" % dir)
				return
	check(true, "player never clips")


func test_pulse_hits_and_rewards_once() -> void:
	var w := duel("swarm", Vector2(3, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	var rewards := [0]
	c.enemy_defeated.connect(func(_id, _xp, _cr): rewards[0] += 1)
	for i in 120:
		c.step({"attack": true})
		if not e["alive"]:
			break
	check(not e["alive"], "pulse gun kills a swarm drone")
	check(rewards[0] == 1, "reward emitted exactly once")
	check(c.player["xp"] == CombatData.ROLES["swarm"]["xp"], "xp applied once")
	check(c.defeated.has(e["id"]), "kill recorded in ledger")
	e["hp"] = 0.0
	c._damage_enemy(e, 10.0)
	check(rewards[0] == 1, "damaging a corpse grants nothing")


func test_katana_one_hit_per_swing() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	c.player["weapon"] = "katana"
	c.player["facing"] = Vector2(1, 0)
	var hp0: float = e["hp"]
	c.step({"attack": true})
	run(c, 40)
	check(is_equal_approx(hp0 - e["hp"], CombatData.VERBS["katana"]["damage"]),
		"one swing deals damage once across all active frames")


func test_katana_interrupts_windup() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL
	c.step({})
	check(e["state"] == "windup", "bruiser commits to an attack in range")
	c.player["weapon"] = "katana"
	c.player["facing"] = Vector2(1, 0)
	c.step({"attack": true})
	run(c, 10)
	check(e["state"] == "stagger", "katana staggers out of windup")
	check(not e["has_token"], "interrupted enemy releases its attack token")
	check(c.player["hp"] == c.player["max_hp"], "interrupted attack never landed")


func test_telegraph_before_damage() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL
	var hurt_frame := [-1]
	c.player_hurt.connect(func(_a): if hurt_frame[0] < 0: hurt_frame[0] = c.frame)
	var start := c.frame
	run(c, 120)
	check(hurt_frame[0] > 0, "bruiser eventually lands a hit")
	check(hurt_frame[0] - start > CombatData.ROLES["bruiser"]["windup"], "no damage before the windup ends")


func test_dash_iframes_dodge() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	e["aggro"] = true
	c._set_state(e, "windup")
	e["attack_dir"] = Vector2(-1, 0)
	e["state_frame"] = CombatData.ROLES["bruiser"]["windup"] - 2
	c.step({"dash": true, "move": Vector2(0, 1)})
	run(c, 8)
	check(c.player["hp"] == c.player["max_hp"], "dash i-frames avoid a landing hit")


func test_aggro_needs_los() -> void:
	var w := duel("bruiser", Vector2.ZERO)
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	c.player["pos"] = Vector2(1.5, 4.0)  # west of building A
	e["pos"] = Vector2(7.5, 4.0)  # east of building A, within 7 tiles
	run(c, 30)
	check(e["state"] == "idle", "no x-ray aggro through a building")
	c.player["pos"] = Vector2(7.5, 7.5)
	run(c, 2)
	check(e["aggro"], "aggro once in radius with line of sight")


func test_passive_until_struck() -> void:
	var w := duel("drifter", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	run(c, 120)
	check(not e["aggro"] and c.player["hp"] == c.player["max_hp"], "drifter ignores a bystander")
	c._damage_enemy(e, 1.0)
	check(e["aggro"] and e["state"] == "pursue", "drifter retaliates once struck")


func test_attack_token_cap() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	c.player["pos"] = Vector2(14.5, 12.5)
	var ring := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7)]
	var i := 0
	for e in c.enemies:
		if e["role"] == "drifter" or i >= ring.size():
			e["alive"] = false
			continue
		e["pos"] = c.player["pos"] + ring[i] * 0.9
		e["aggro"] = true
		c._set_state(e, "pursue")
		e["state_frame"] = CombatData.MIN_DWELL
		i += 1
	c.player["hp"] = 100000.0
	c.player["max_hp"] = 100000.0
	var worst := 0
	for f in 300:
		c.step({})
		worst = maxi(worst, c.tokens_in_use())
	check(worst <= CombatData.ATTACK_TOKENS, "never more than %d committed attackers (saw %d)" % [CombatData.ATTACK_TOKENS, worst])


func test_damage_mult_clamped() -> void:
	var w := duel("bruiser", Vector2(5, 0))
	var c: CombatSystem = w["combat"]
	c.player["damage_taken_mult"] = -3.0  # stacked picks gone wrong
	var hp0: float = c.player["hp"]
	c._hurt_player(10.0)
	check(c.player["hp"] < hp0, "negative multiplier can never heal the player")
	check(is_equal_approx(hp0 - c.player["hp"], 10.0 * CombatData.DAMAGE_TAKEN_MULT_MIN), "floor applied")


func test_save_roundtrip_ledger() -> void:
	var w := duel("swarm", Vector2(3, 0))
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	var e: Dictionary = w["enemy"]
	c.enemies[0]["alive"] = true  # keep one live enemy for the snapshot
	for i in 120:
		c.step({"attack": true})
		if not e["alive"]:
			break
	story.collect("ev_1")
	var store := SaveStore.new()
	store.save_path = "user://test_save.json"
	var payload := SaveStore.pack(SEED, story.generation_version, "new", 0, SaveStore.DEFAULT_ZONE,
		c.to_save(), story.to_save(), {})
	check(store.write(payload), "save writes")
	var data := store.read()
	check(int(data.get("save_version", 0)) == SaveStore.SAVE_VERSION, "version stamped")
	var w2 := make_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_save(SaveStore.combat_view(data, SaveStore.DEFAULT_ZONE))
	w2["story"].apply_save(data["story"])
	var e2 = null
	for x in c2.enemies:
		if x["id"] == e["id"]:
			e2 = x
	check(e2 != null and not e2["alive"], "dead stays dead after reload")
	check(e2 != null and e2["rewarded"], "reloaded corpse cannot pay out again")
	check(c2.player["xp"] == c.player["xp"], "xp round-trips")
	check(w2["story"].collected_count() == 1, "collected evidence round-trips")
	check(not FileAccess.file_exists("user://test_save.json.tmp"), "temp file swapped away")
	store.delete()
	store.free()


func test_save_rejects_wall_positions() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var spawn: Vector2 = c.player["pos"]
	c.apply_save({"player": {"pos": [3.5, 3.5], "hp": 50}})  # inside building A
	check(c.player["pos"] == spawn, "corrupt position falls back to spawn")
	check(c.player["hp"] == 50.0, "other fields still load")


func test_city_ticks_and_clamps() -> void:
	var city := LivingCity.new()
	city.setup(SEED)
	city.advance(LivingCity.TURN_SECONDS * 3.0)
	check(city.turn == 3, "three turns after 90 s")
	city.advance(LivingCity.TURN_SECONDS * 200.0)
	var d: Dictionary = city.districts["downtown"]
	check(d["stability"] >= 0.0 and d["panic"] <= 100.0, "stats clamped to 0..100")
	check(d["failed"], "ignored district eventually fails")


func test_narrative_deterministic() -> void:
	var n := NarrativeProvider.new()
	var a := n.describe_evidence("digital", "Marcus Kade", "ev_1")
	check(a == n.describe_evidence("digital", "Marcus Kade", "ev_1"), "same facts, same text")
	check(a.contains("Marcus Kade"), "text names the suspect")
	n.free()


func test_hitstop_capped() -> void:
	check(CombatData.VERBS["katana"]["hitstop"] <= CombatData.HITSTOP_MAX, "katana hit-stop within cap")
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	c.player["weapon"] = "katana"
	c.player["facing"] = Vector2(1, 0)
	c.step({"attack": true})
	run(c, 6)
	check(c.hitstop <= CombatData.HITSTOP_MAX, "runtime hit-stop within cap")


func test_safe_opening() -> void:
	var spawn := Iso.cell_center(DistrictData.DOWNTOWN["player_spawn"])
	for c in DistrictData.DOWNTOWN["enemy_candidates"]:
		check(spawn.distance_to(Iso.cell_center(c)) >= 9.0, "enemy spot %s is 9+ tiles from spawn" % c)
	var w := make_world()
	var c2: CombatSystem = w["combat"]
	var hurt := [false]
	c2.player_hurt.connect(func(_a): hurt[0] = true)
	run(c2, 180)
	check(not hurt[0], "standing still at spawn is safe for the first 3 seconds")


# --- controller-first input audit (M0-7) ------------------------------------

func _pad_events(action: String) -> Array:
	var out := []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			out.append(ev)
	return out


func _has_pad_button(action: String, button: JoyButton) -> bool:
	for ev in _pad_events(action):
		if ev is InputEventJoypadButton and ev.button_index == button:
			return true
	return false


func test_every_action_on_controller() -> void:
	InputSetup.register()
	check(InputSetup.ACTIONS.size() > 0, "input setup lists its actions")
	for action in InputSetup.ACTIONS:
		check(InputMap.has_action(action), "action %s registered" % action)
		if action in InputSetup.KEYBOARD_ONLY:
			continue
		check(not _pad_events(action).is_empty(), "action %s reachable on a controller" % action)
	for action in InputSetup.KEYBOARD_ONLY:
		check(String(InputSetup.KEYBOARD_ONLY[action]) != "", "keyboard-only %s names its controller path" % action)


func test_dpad_moves() -> void:
	InputSetup.register()
	check(_has_pad_button("move_left", JOY_BUTTON_DPAD_LEFT), "d-pad left moves")
	check(_has_pad_button("move_right", JOY_BUTTON_DPAD_RIGHT), "d-pad right moves")
	check(_has_pad_button("move_up", JOY_BUTTON_DPAD_UP), "d-pad up moves")
	check(_has_pad_button("move_down", JOY_BUTTON_DPAD_DOWN), "d-pad down moves")


func test_back_saves_and_loads() -> void:
	InputSetup.register()
	check(_has_pad_button("quick_save", JOY_BUTTON_BACK), "Back saves during play")
	check(InputSetup.system_command("quick_save", false, false) == "save", "save while playing")
	check(InputSetup.system_command("restart", true, false) == "load", "Back while paused loads")
	check(InputSetup.system_command("restart", false, true) == "load", "Back while downed loads")
	check(InputSetup.system_command("quick_save", true, false) == "", "no save while paused (Back means load there)")
	check(InputSetup.system_command("quick_save", false, true) == "", "no save while downed")
	check(InputSetup.system_command("restart", false, false) == "", "R / Back does not restart mid-fight")
	check(InputSetup.system_command("quick_load", false, false) == "load", "F9 loads any time")


func test_hud_hint_contexts() -> void:
	# M4-2: replaces test_hud_hints_fit_1280x800 (its toast and promise checks stay below).
	var font := ThemeDB.fallback_font
	var room := 1280.0 - 2.0 * Hud.MARGIN
	for ctx in Hud.HINT_CONTEXTS:
		var ids: Array = Hud.HINT_CONTEXTS[ctx]
		check(ids.size() <= 3, "%s names at most three controls" % ctx)
		for id in ids:
			check(Hud.HINT_NAMES.has(id) and Hud.DEFAULT_LABELS.has(id), "%s: %s is named and labelled" % [ctx, id])
		for pad in [false, true]:
			var w := font.get_string_size(Hud.hint_text(ctx, pad), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(Hud.HINT_SIZE * 1.5)).x
			check(w <= room, "%s fits at 1.5 (pad=%s, %d)" % [ctx, pad, w])
	check(Hud.hint_context(true, false) == "fight" and Hud.hint_context(false, false) == "explore" and Hud.hint_context(true, true) == "none", "hint_context")
	check(Hud.hint_text("fight", true) == "Attack X   Dash A   Swap Y", "the fight line on a pad (%s)" % Hud.hint_text("fight", true))
	check(Hud.hint_text("explore", true) == "Sprint LT   Board R3   Pause Start", "the explore line on a pad (%s)" % Hud.hint_text("explore", true))
	check(not Hud.hint_text("explore", false, false).contains("Board"), "no case: no Board")
	check(Hud.hint_text("none", true) == "", "none is empty")
	var bottom := Hud.TOAST_TOP + 4 * font.get_height(Hud.TOAST_SIZE)
	check(bottom < 800.0 - 40.0, "four toast lines clear the hint line at 800 tall")
	var bottom15: Rect2 = Hud.layout(1.5)["toast"]
	check(bottom15.end.y < (Hud.layout(1.5)["lesson"] as Rect2).position.y, "four toast lines at 1.5 clear the lesson strip")
	# M3-14: the promise line under the objective, and the toast below it.
	var slate := Quests.load_slate()
	var last := CaseText.promise_word("last")
	var tag := CaseText.promise_word("step_tag")
	var long_text := "%s: %s %s" % [tag, last, ("word " .repeat(32)).strip_edges()]
	for scale in [1.0, 1.5]:
		check(112.0 + font.get_height(16) <= Hud.PROMISE_TOP, "the promise line starts under the objective (%.1f)" % (112.0 + font.get_height(16)))
		for q in slate["quests"]:
			for st in q["steps"]:
				var line := "%s: %s %s" % [tag, last, st["text"]]
				check(Hud.promise_fit(line, scale) == line, "%s %s fits whole at %.1f" % [q["id"], st["id"], scale])
		var cut := Hud.promise_fit(long_text, scale)
		var h := font.get_multiline_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, Hud.PROMISE_W, Hud.promise_font_size(scale)).y
		check(h <= Hud.PROMISE_LINES * font.get_height(Hud.promise_font_size(scale)) + 0.5, "the cut line wraps to two lines at most at %.1f" % scale)
		check(Hud.MARGIN + Hud.PROMISE_W <= 1280.0 - Hud.MARGIN, "the line's width fits 1280")
		check(Hud.toast_top(true, scale) + 4 * font.get_height(Hud.TOAST_SIZE) < 800.0 - 40.0, "the moved toast still clears the hint line at %.1f" % scale)
		# M4-2: with no line the toast sits where Hud.layout puts it (TOAST_TOP at scale 1).
		check(is_equal_approx(Hud.toast_top(false, scale), (Hud.layout(scale)["toast"] as Rect2).position.y), "no line: the toast stays at its layout place")
		check(Hud.toast_top(false, 1.0) == Hud.TOAST_TOP, "TOAST_TOP at scale 1")
		var pr: Rect2 = Hud.layout(scale)["promise"]
		check(Hud.toast_top(true, scale) >= pr.end.y, "the toast moves under the line's room")


# --- asset layer (M0-3) ----------------------------------------------------------

func test_asset_table_contract() -> void:
	for role in PrimitiveKit.ROLES:
		var n: Node3D = AssetTable.spawn(role)
		check(n != null, "spawn(%s) returns a Node3D" % role)
		if n == null:
			continue
		if String(role).begins_with("char."):
			check(n.get_node_or_null("Body") is Node3D, "%s has Body" % role)
			var flash = n.get_meta("flash_materials", null)
			check(flash is Array and not flash.is_empty(), "%s has flash_materials" % role)
			if flash is Array:
				for m in flash:
					check(m is StandardMaterial3D, "%s flash material is StandardMaterial3D" % role)
			if role == "char.clay":
				check(n.get_node_or_null("Body/Gun") != null, "clay has Body/Gun")
				check(n.get_node_or_null("Body/Blade") != null, "clay has Body/Blade")
			else:
				var tele := n.get_node_or_null("Telegraph")
				check(tele is MeshInstance3D and tele.material_override != null, "%s has Telegraph with own material" % role)
				check(n.get_node_or_null("Bar/Fill") != null, "%s has Bar/Fill" % role)
				check(n.get_node_or_null("Ring") != null, "%s has Ring" % role)
		n.free()
	# Two spawns of the same role never share flash materials.
	var a: Node3D = AssetTable.spawn("char.bruiser")
	var b: Node3D = AssetTable.spawn("char.bruiser")
	check(a.get_meta("flash_materials")[0] != b.get_meta("flash_materials")[0], "flash materials are per instance")
	a.free()
	b.free()
	check(AssetTable.spawn("char.nobody") == null, "unknown role spawns null")
	check(AssetTable.path("model", "char.nobody") == "", "unknown role has no path")
	check(AssetTable.roles("bogus").is_empty(), "unknown kind has no roles")
	check(not AssetTable.has("bogus", "char.clay"), "unknown kind has nothing")
	check(AssetTable.animation("char.clay", "run") == "" or AssetTable.has("animation", "char.clay"), "animation lookup is safe")


func test_material_library() -> void:
	check(MaterialLibrary.shared("facade") == MaterialLibrary.shared("facade"), "shared() is cached")
	var u1 := MaterialLibrary.unique("facade")
	var u2 := MaterialLibrary.unique("facade")
	check(u1 != u2, "unique() returns fresh copies")
	check(u1.albedo_color == u2.albedo_color and u1.albedo_color == Palette.FACADE, "unique() copies share colour")
	check(MaterialLibrary.emissive(Palette.CYAN, 2.0).emission_enabled, "emissive() enables emission")
	check(MaterialLibrary.alpha(Palette.RED, 0.3).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "alpha() is transparent")
	check(MaterialLibrary.shared("no_such_material") != null, "unknown material name still returns a material")
	check(Palette.get_color("CYAN") == Palette.CYAN, "Palette.get_color looks up by name")
	check(is_equal_approx(MaterialLibrary.shared("asphalt").roughness, 0.16), "asphalt keeps the wet roughness")


# --- kits (M0-4) -------------------------------------------------------------------

## Merged AABB of every mesh under root, in root's space (root need not be in a tree).
## Skips BoneAttachment3D subtrees: outside the tree they are not posed, so a
## held weapon would sit at the rig origin and distort the height.
func merged_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is MeshInstance3D and n.mesh != null:
			var box: AABB = xf * n.mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
		for c in n.get_children():
			if c is BoneAttachment3D:
				continue
			var cxf: Transform3D = xf * c.transform if c is Node3D else xf
			stack.append([c, cxf])
	return out


func _has_mesh(n: Node) -> bool:
	if n is MeshInstance3D:
		return true
	for c in n.get_children():
		if _has_mesh(c):
			return true
	return false


func test_kit_models_load() -> void:
	var roles := AssetTable.roles("model")
	check(roles.size() >= 88, "kit roles are in the table (%d)" % roles.size())
	for role in roles:
		var scene = load(AssetTable.path("model", role))
		check(scene is PackedScene, "%s loads as a PackedScene" % role)
		if not scene is PackedScene:
			continue
		var inst: Node = scene.instantiate()
		check(_has_mesh(inst), "%s has a MeshInstance3D" % role)
		inst.free()
		var n := AssetTable.spawn(role)
		var h := merged_aabb(n).size.y
		# 0.02, not 0.05: prop.trash_b is real litter, 7 cm across and 4 cm tall.
		check(h > 0.02 and h < 12.0, "%s height %.2f is sane" % [role, h])
		n.free()


func test_kit_scale() -> void:
	var rogue := AssetTable.spawn("char.model.rogue")
	var h := merged_aabb(rogue).size.y
	check(h >= 1.7 and h <= 1.9, "rogue is about Clay's height (%.2f)" % h)
	rogue.free()
	var block := AssetTable.spawn("building.block_a")
	var hb := merged_aabb(block).size.y
	check(hb >= 3.5 and hb <= 5.0, "block_a reads as a building (%.2f)" % hb)
	block.free()


func _find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var p := _find_player(c)
		if p:
			return p
	return null


func test_character_animations_present() -> void:
	for role in ["char.model.rogue", "char.model.rogue_hooded", "char.model.knight", "char.model.barbarian", "char.model.mage"]:
		var inst: Node = load(AssetTable.path("model", role)).instantiate()
		var ap := _find_player(inst)
		check(ap != null, "%s has an AnimationPlayer" % role)
		if ap:
			for logical in AssetTable.ANIMATIONS[role]:
				var clip := AssetTable.animation(role, logical)
				check(ap.has_animation(clip), "%s has %s (%s)" % [role, clip, logical])
		inst.free()


func _first_override(n: Node) -> Material:
	if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0:
		return n.get_surface_override_material(0)
	for c in n.get_children():
		var m := _first_override(c)
		if m:
			return m
	return null


func test_restyle_shares_materials() -> void:
	var a := AssetTable.spawn("building.block_a")
	var b := AssetTable.spawn("building.block_a")
	var d := AssetTable.spawn("prop.dumpster")
	var ma := _first_override(a)
	check(ma != null, "restyle sets a surface override")
	check(ma == _first_override(b), "two buildings share one material")
	check(ma == _first_override(d), "a dumpster shares the city material")
	check(MaterialLibrary.atlas_of(ma) != null, "restyled material keeps the atlas")
	a.free()
	b.free()
	d.free()


# --- bot player (M0-5) ---------------------------------------------------------

const BOT_SEEDS := ["BOT-0", "BOT-1", "BOT-2", "BOT-3", "BOT-4", "BOT-5", "BOT-6", "BOT-7", "BOT-8", "BOT-9"]


func _bot_line(r: Dictionary) -> String:
	return "seed=%s result=%s ticks=%d deaths=%d evidence=%d/%d defeated=%d" % [r["seed"], r["result"],
		r["ticks"], r["deaths"], r["collected"], r["evidence_total"], r["defeated"]]


func _attach_runner(w: Dictionary, source, opts: Dictionary = {}) -> BotRunner:
	var runner := BotRunner.new()
	runner.attach(SEED, DistrictData.DOWNTOWN, w["grid"], w["combat"], w["story"], source, opts)
	return runner


class _Idle:
	extends RefCounted
	func next_input() -> Dictionary:
		return {}


func test_replay_codec_roundtrip() -> void:
	var raw := {"move": Vector2(0.7071, -0.3333), "attack": true, "swap": true}
	var q := ReplayCodec.quantize(raw)
	check(ReplayCodec.quantize(q) == q, "quantize is idempotent")
	check(q["dash"] == false and q["attack"] == true, "missing keys are false, bools kept")
	check(ReplayCodec.unpack(ReplayCodec.pack(q)) == q, "unpack(pack(q)) == q")
	check(ReplayCodec.pack({}) == [0, 0, 0], "an empty input packs to zeros")
	var list: Array = []
	for i in 5:
		list.append(ReplayCodec.quantize({"move": Vector2(1, 0)}))
	list.append(q)
	list.append(q)
	list.append(ReplayCodec.quantize({}))
	check(ReplayCodec.decode(ReplayCodec.encode(list)) == list, "decode(encode(list)) == list")
	check(ReplayCodec.encode(list).size() == 3, "runs collapse to one row each")
	var flat: Array = []
	for i in 600:
		flat.append(ReplayCodec.quantize({"move": Vector2(0, -1)}))
	check(ReplayCodec.encode(flat) == [[600, 0, -127, 0]], "600 constant ticks encode to one row")
	check(ReplayCodec.load("user://no_such_replay.json").is_empty(), "missing replay loads as {}")
	var path := "user://test_replay.json"
	var rep := {"replay_version": 1, "seed": "X", "generation_version": 1, "ticks": 8, "deaths": 0,
		"result": "done", "state_hash": 1234567890, "inputs": ReplayCodec.encode(list)}
	check(ReplayCodec.save(path, rep), "replay saves")
	# M2-5: load() adds the story list ([] when the file has none).
	var want := rep.duplicate()
	want["story"] = []
	check(ReplayCodec.load(path) == want, "save then load returns the same dictionary, plus an empty story list")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_bot_finishes_default_seed() -> void:
	var r := BotRunner.run_headless(SEED)
	print("  BOT " + _bot_line(r))
	check(r["ok"], "bot finishes the default seed: " + _bot_line(r))
	check(r["collected"] == r["evidence_total"] and r["evidence_total"] == 3, "all three evidence collected")
	check(r["ticks"] < 60 * 240, "finished inside four minutes of game time (%d ticks)" % r["ticks"])


func test_bot_finishes_ten_seeds() -> void:
	var failed := 0
	for s in BOT_SEEDS:
		var r := BotRunner.run_headless(s)
		print("  BOT " + _bot_line(r))
		if not r["ok"]:
			failed += 1
			check(false, "bot failed " + _bot_line(r))
	check(failed == 0, "bot finishes all ten seeds")


func test_bot_is_deterministic() -> void:
	var a := BotRunner.run_headless("BOT-3")
	var b := BotRunner.run_headless("BOT-3")
	check(a["ticks"] == b["ticks"] and a["state_hash"] == b["state_hash"], "same seed, same run")
	check(a["replay"]["inputs"] == b["replay"]["inputs"], "same seed, same inputs")


func test_replay_reproduces_run() -> void:
	var rec := BotRunner.run_headless(SEED)
	var replay: Dictionary = rec["replay"]
	var back := BotRunner.run_headless("ignored", {"replay": replay})
	check(back["result"] == "done", "replay plays back to done (got %s)" % back["result"])
	check(back["state_hash"] == rec["state_hash"] and back["ticks"] == rec["ticks"], "replay reaches the same state")
	var inputs := ReplayCodec.decode(replay["inputs"])
	var mid := inputs.size() / 2
	var flipped: Dictionary = inputs[mid].duplicate()
	flipped["move"] = -flipped["move"] if flipped["move"] != Vector2.ZERO else Vector2(1, 0)
	inputs[mid] = flipped
	var bad := replay.duplicate()
	bad["inputs"] = ReplayCodec.encode(inputs)
	var off := BotRunner.run_headless("ignored", {"replay": bad})
	check(not off["ok"], "one flipped move does not reproduce (got %s)" % off["result"])


func test_bot_reports_stall() -> void:
	var w := make_world()
	for e in w["combat"].enemies:
		e["alive"] = false
	var runner := _attach_runner(w, _Idle.new())
	var out := ""
	for i in BotRunner.STALL_TICKS + 1:
		out = runner.tick()
		if out != "":
			break
	check(out == "stall", "an idle source stalls (got '%s' after %d ticks)" % [out, runner.ticks])
	w["story"].free()


func test_bot_reports_blocked() -> void:
	var w := make_world()
	var story: StoryDirector = w["story"]
	story.evidence[0]["cell"] = [3, 3]  # inside the first building
	check(not w["grid"].is_walkable(Vector2i(3, 3)), "the test cell is inside a building")
	var bot := BotPlayer.new(w["combat"], w["grid"], story)
	var runner := _attach_runner(w, bot)
	var out := ""
	while out == "":
		out = runner.tick()
	check(out == "blocked", "unreachable evidence gives blocked (got %s after %d ticks)" % [out, runner.ticks])
	check(runner.ticks < BotRunner.STALL_TICKS, "blocked comes from the unreachable rule, not the stall clock")
	check(bot.goal()["id"] == "ev_0", "blocked names the evidence")
	story.free()


func test_bot_death_keeps_ledger() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	var bot := BotPlayer.new(c, w["grid"], story)
	var runner := _attach_runner(w, bot)
	var victim: Dictionary = c.enemies[0]
	c._defeat(victim)
	story.collect("ev_1")
	runner.tick()  # the checkpoint picks up the kill and the pickup
	c.player["hp"] = 0.0
	runner.tick()
	var again: Dictionary = c.enemies[0]
	check(runner.deaths == 1, "one death counted")
	check(not again["alive"] and again["rewarded"], "the defeated enemy stays dead and rewarded")
	check(c.defeated.has(victim["id"]), "ledger survives the retry")
	check(c.player["hp"] == c.player["max_hp"], "Clay retries at full hp")
	check(story.to_save()["collected"].has("ev_1"), "collected evidence stays collected")
	check(not is_same(again, victim), "the world was rebuilt, not patched")
	story.free()


func test_bot_never_strikes_passive() -> void:
	var w := duel("drifter", Vector2(1.0, 0))
	var bot := BotPlayer.new(w["combat"], w["grid"], w["story"])
	check(bot.goal()["kind"] == "collect", "a passive, calm Drifter is not a fight target (got %s)" % bot.goal()["kind"])
	w["enemy"]["aggro"] = true
	w["combat"].step({})
	check(bot.goal()["kind"] == "fight", "once it turns aggro it is")
	w["story"].free()


# --- save v2 (M0-6) --------------------------------------------------------------

const V1_FIXTURE := "res://tests/fixtures/save_v1.json"


func _v1() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(V1_FIXTURE))


func _sorted_json(v) -> String:
	return JSON.stringify(v, "", true)


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_migrate_v1_to_v2() -> void:
	var v1 := _v1()
	var store := SaveStore.new()
	var v2 := store.migrate(v1.duplicate(true))
	check(int(v2.get("save_version", 0)) == 2, "migrated to version 2")
	check(v2["player"]["zone"] == "downtown", "player has a zone")
	check(v2["player"]["xp"] == v1["combat"]["player"]["xp"], "xp carried")
	check(v2["player"]["credits"] == v1["combat"]["player"]["credits"], "credits carried")
	check(v2["player"]["pos"] == v1["combat"]["player"]["pos"], "position carried")
	check(v2["player"]["level_choices"] == [], "level choices default empty")
	check(v2["zones"]["downtown"]["defeated"] == v1["combat"]["defeated"], "ledger carried, same order")
	check(v2["zones"]["downtown"]["visited"] == true, "downtown visited")
	check(v2["zones"]["downtown"]["enemies"].size() == v1["combat"]["enemies"].size(), "snapshot carried")
	check(v2["story"]["collected"] == ["ev_1"], "collected carried")
	check(int(v2["story"]["beat"]) == 0 and v2["story"]["accused"] == "", "story defaults")
	check(v2["story"]["board"] == {"links": []} and v2["story"]["facts"] == [], "board and facts defaults")
	check(v2["mode"] == "new" and int(v2["playtime_ticks"]) == 0, "mode and playtime defaults")
	check(v2["quests"] == {} and v2["city"]["characters"] == {}, "quests and city characters defaults")
	check(v2["city"]["districts"] == v1["city"]["districts"], "city districts carried")
	check(v2["seed"] == v1["seed"] and int(v2["generation_version"]) == 1, "seed and generation kept")
	check(not v2.has("combat"), "no top-level combat key remains")
	var bare := store.migrate({"save_version": 1, "seed": "S"})
	check(int(bare["save_version"]) == 2 and bare["zones"]["downtown"]["defeated"] == [], "a v1 file with no combat migrates")
	check(int(bare["generation_version"]) == 1, "missing generation version becomes 1")
	store.free()


func test_migrate_is_idempotent() -> void:
	var store := SaveStore.new()
	var once := store.migrate(_v1())
	var twice := store.migrate(once.duplicate(true))
	check(_sorted_json(once) == _sorted_json(twice), "migrating v2 again changes nothing")
	store.free()


func test_v1_save_loads_with_ledger() -> void:
	var v1 := _v1()
	var store := SaveStore.new()
	var data := store.migrate(v1.duplicate(true))
	store.free()
	var w := make_world(String(data["seed"]))
	var c: CombatSystem = w["combat"]
	c.apply_save(SaveStore.combat_view(data, SaveStore.DEFAULT_ZONE))
	w["story"].apply_save(data["story"])
	var dead := 0
	for e in c.enemies:
		if v1["combat"]["defeated"].has(e["id"]):
			check(not e["alive"] and e["rewarded"], "%s stays dead and paid" % e["id"])
			dead += 1
	check(dead == 2, "both ledgered enemies found")
	check(c.player["xp"] == int(v1["combat"]["player"]["xp"]), "xp matches the v1 save")
	check(c.player["pos"] == Vector2(17.5, 14.5), "Clay stands where the v1 save put him")
	check(w["story"].to_save()["collected"] == ["ev_1"], "collected evidence restored")


func test_save_v2_roundtrip() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	c._defeat(c.enemies[2])
	c._defeat(c.enemies[5])
	story.collect("ev_0")
	var store := SaveStore.new()
	store.save_path = "user://test_save_v2.json"
	var payload := SaveStore.pack(SEED, story.generation_version, "new", 1234, SaveStore.DEFAULT_ZONE,
		c.to_save(), story.to_save(), {"turn": 3, "accum": 1.5, "districts": {}})
	check(store.write(payload), "v2 save writes")
	var data := store.read()
	check(int(data.get("save_version", 0)) == 2 and store.last_error() == "", "reads back as v2")
	check(int(data["playtime_ticks"]) == 1234 and int(data["city"]["turn"]) == 3, "playtime and city kept")
	var w2 := make_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_save(SaveStore.combat_view(data, SaveStore.DEFAULT_ZONE))
	w2["story"].apply_save(data["story"])
	check(c2.defeated == c.defeated, "same ledger")
	check(not c2.enemies[2]["alive"] and c2.enemies[2]["rewarded"], "ledgered enemy dead and paid")
	check(c2.player["xp"] == c.player["xp"], "same xp")
	check(w2["story"].to_save()["collected"] == ["ev_0"], "same evidence")
	store.delete()
	store.free()


func test_pack_preserves_unknown_keys() -> void:
	var previous := SaveStore.empty_v2(SEED, 1, "new")
	previous["zones"]["stacks"] = {"visited": true, "defeated": ["x"], "enemies": []}
	previous["quests"]["q1"] = {"state": "open"}
	previous["future_key"] = {"kept": true}
	previous["story"]["beat"] = 4
	var w := make_world()
	var out := SaveStore.pack(SEED, 1, "new", 10, SaveStore.DEFAULT_ZONE,
		w["combat"].to_save(), w["story"].to_save(), {}, previous)
	check(out["zones"].has("stacks") and out["zones"]["stacks"]["defeated"] == ["x"], "other zone's ledger survives")
	check(out["quests"].get("q1", {}) == {"state": "open"}, "quests survive")
	check(out.get("future_key", {}) == {"kept": true}, "unknown top-level key survives")
	check(int(out["story"]["beat"]) == 4, "story keys beyond collected survive")
	check(out["zones"]["downtown"]["defeated"] == [], "current zone overwritten from the live world")
	check(not previous["zones"].has("downtown") or previous["zones"]["downtown"]["defeated"] == [], "previous not mutated into")


func test_newer_save_refused() -> void:
	var path := "user://test_save_newer.json"
	var text := '{"save_version": 99, "seed": "FUTURE", "mystery": [1, 2, 3]}'
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var store := SaveStore.new()
	store.save_path = path
	check(store.read().is_empty(), "a newer save reads as {}")
	check(store.last_error() == "newer_save", "last_error names it")
	check(FileAccess.get_file_as_string(path) == text, "the file on disk is untouched")
	check(store.migrate({"save_version": 99}).is_empty(), "migrate refuses newer data too")
	_remove(path)
	store.free()


func test_backup_written_on_migration() -> void:
	var path := "user://test_save_mig.json"
	var bak := "user://test_save_mig.v1.bak.json"
	_remove(bak)
	var text := FileAccess.get_file_as_string(V1_FIXTURE)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var store := SaveStore.new()
	store.save_path = path
	var data := store.read()
	check(int(data.get("save_version", 0)) == 2, "old file migrates on read")
	check(FileAccess.file_exists(bak), "backup written beside the save")
	check(FileAccess.get_file_as_string(bak) == text, "backup holds the original text")
	check(FileAccess.get_file_as_string(path) == text, "the save itself is only rewritten by the next save")
	_remove(path)
	_remove(bak)
	store.free()


func test_generation_version_flag() -> void:
	var a := StoryDirector.new()
	a.generate(SEED, DistrictData.DOWNTOWN)
	var manual := RandomNumberGenerator.new()
	manual.seed = hash("%s::story::v1" % SEED)
	var expect_murderer: String = StoryDirector.SUSPECTS[manual.randi_range(0, StoryDirector.SUSPECTS.size() - 1)]["id"]
	check(a.murderer == expect_murderer, "default generation still rolls on the v1 stream")
	check(a.generation_version == 1, "default generation version is 1")
	var b := StoryDirector.new()
	var c := StoryDirector.new()
	b.generate(SEED, DistrictData.DOWNTOWN, 2)
	c.generate(SEED, DistrictData.DOWNTOWN, 2)
	check(b.generation_version == 2, "version 2 recorded")
	check(b.murderer == c.murderer and JSON.stringify(b.evidence) == JSON.stringify(c.evidence), "version 2 is deterministic")
	var differs := false
	for i in 20:
		a.generate("GV-%d" % i, DistrictData.DOWNTOWN, 1)
		b.generate("GV-%d" % i, DistrictData.DOWNTOWN, 2)
		if a.murderer != b.murderer or a.motive != b.motive or JSON.stringify(a.evidence) != JSON.stringify(b.evidence):
			differs = true
	check(differs, "versions 1 and 2 use different streams")
	check(StoryDirector.is_known_version(1) and StoryDirector.is_known_version(2), "1 and 2 known")
	check(not StoryDirector.is_known_version(3), "3 unknown")
	a.free()
	b.free()
	c.free()


# --- quality presets and settings (M0-8) -------------------------------------------

func test_quality_presets_shape() -> void:
	var keys: Array = QualityPresets.PRESETS[QualityPresets.ORDER[0]].keys()
	keys.sort()
	for id in QualityPresets.PRESETS:
		var k: Array = QualityPresets.PRESETS[id].keys()
		k.sort()
		check(k == keys, "preset %s has the same keys as the others" % id)
		var p: Dictionary = QualityPresets.PRESETS[id]
		check(p["particles_scale"] >= 0.1 and p["particles_scale"] <= 1.0, "%s particles_scale in 0.1..1" % id)
		check(p["crowd_scale"] >= 0.1 and p["crowd_scale"] <= 1.0, "%s crowd_scale in 0.1..1" % id)
		check(int(p["max_dynamic_lights"]) >= 4, "%s keeps at least 4 lights" % id)
		check(not p.has("sdfgi"), "%s has no SDFGI switch" % id)
	var order: Array = QualityPresets.ORDER.duplicate()
	order.sort()
	var pk: Array = QualityPresets.PRESETS.keys()
	pk.sort()
	var lk: Array = QualityPresets.LABELS.keys()
	lk.sort()
	check(order == pk and order == lk, "ORDER, PRESETS and LABELS name the same ids")
	check(QualityPresets.ids() == QualityPresets.ORDER, "ids() is ORDER")


func test_deck_preset_is_cheap() -> void:
	var d: Dictionary = QualityPresets.PRESETS["deck"]
	for k in ["ssr", "ssao", "volumetric_fog", "omni_shadows"]:
		check(d[k] == false, "deck keeps %s off" % k)
	check(d["reflections"] == "fake", "deck uses fake reflections")


func test_quality_lookup_and_cycle() -> void:
	var fallback := QualityPresets.get_preset("nope")
	check(not fallback.is_empty() and fallback.has("msaa_3d"), "unknown id gives a valid preset")
	var pc := QualityPresets.get_preset("pc")
	pc["glow_intensity"] = 99.0
	check(QualityPresets.PRESETS["pc"]["glow_intensity"] != 99.0, "get_preset returns a copy")
	check(QualityPresets.cycle("deck", 1) == "pc", "deck -> pc")
	check(QualityPresets.cycle("pc", 1) == "deck", "pc wraps to deck")
	check(QualityPresets.cycle("deck", -1) == "pc", "deck back wraps to pc")
	check(QualityPresets.is_valid(QualityPresets.detect_default()), "detect_default is valid")
	check(QualityPresets.is_valid("deck") and not QualityPresets.is_valid(""), "is_valid")


func test_quality_apply_sets_viewport() -> void:
	var vp := SubViewport.new()
	var env := Environment.new()
	QualityPresets.apply("pc", vp, env, null)
	check(vp.msaa_3d == Viewport.MSAA_4X, "pc gives MSAA 4x")
	check(env.ssr_enabled and env.ssao_enabled, "pc turns SSR and SSAO on")
	check(vp.positional_shadow_atlas_size == 4096, "pc shadow atlas 4096")
	QualityPresets.apply("deck", vp, env, null)
	check(vp.msaa_3d == Viewport.MSAA_2X, "deck gives MSAA 2x")
	check(not env.ssr_enabled and not env.volumetric_fog_enabled, "deck turns SSR and volumetric fog off")
	var sun := DirectionalLight3D.new()
	QualityPresets.apply("deck", vp, null, sun)
	check(sun.shadow_enabled, "deck keeps the sun's shadow")
	sun.free()
	vp.free()


func test_settings_roundtrip() -> void:
	var path := "user://test_settings.json"
	_remove(path)
	var s := SettingsStore.new()
	s.path = path
	s.load_settings()
	check(s.get_value("quality") == "" and s.get_value("reduced_motion") == false, "defaults when missing")
	check(QualityPresets.is_valid(s.quality()), "auto resolves to a valid preset")
	s.set_value("quality", "pc")
	var s2 := SettingsStore.new()
	s2.path = path
	s2.load_settings()
	check(s2.get_value("quality") == "pc" and s2.quality() == "pc", "choice survives a new store")
	s2.set_value("quality", "ultra")
	check(s2.get_value("quality") == "pc", "unknown preset ignored")
	s2.set_value("text_scale", 9.0)
	check(is_equal_approx(float(s2.get_value("text_scale")), 1.5), "text_scale clamps to 1.5")
	s2.set_value("reduced_motion", "yes")
	check(s2.get_value("reduced_motion") == false, "non-bool reduced_motion ignored")
	s2.set_value("mystery", 1)
	check(not s2.values.has("mystery"), "unknown key ignored")
	check(not FileAccess.file_exists(path + ".tmp"), "no .tmp file left")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	var s3 := SettingsStore.new()
	s3.path = path
	s3.load_settings()
	check(s3.get_value("quality") == "" and is_equal_approx(float(s3.get_value("text_scale")), 1.0), "corrupt file loads defaults")
	_remove(path)
	s.free()
	s2.free()
	s3.free()


func test_pause_menu_navigation() -> void:
	check(PauseMenu.next_index(0, -1, 7) == 6, "up from the top wraps")
	check(PauseMenu.next_index(6, 1, 7) == 0, "down from the bottom wraps")
	check(PauseMenu.ITEMS.size() == 10, "ten rows (M4-2: the value rows moved to Settings; Save is new; M4-10: Map)")
	# M4-2: the quality and reduced-motion presses live on the Settings page.
	check(SettingsMenu.row_label("quality", {"quality": "pc"}).contains("PC"), "quality label names PC")
	var auto_label: String = QualityPresets.LABELS[QualityPresets.detect_default()]
	check(SettingsMenu.row_label("quality", {"quality": ""}).contains(auto_label), "auto shows the detected preset")
	check(SettingsMenu.row_label("reduced_motion", {"reduced_motion": true}).contains("On"), "reduced motion On")
	check(SettingsMenu.row_label("reduced_motion", {"reduced_motion": false}).contains("Off"), "reduced motion Off")
	var m := SettingsMenu.new()
	var got := []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.closed.connect(func(): got.append(["closed"]))
	m.open({"quality": "deck", "reduced_motion": false})
	m.select_row(SettingsMenu.ROWS.find("quality"))
	m.handle_action("right")
	check(got.size() == 1 and got[0] == ["quality", "pc"], "right on quality asks for the next preset")
	m.select_row(SettingsMenu.ROWS.find("reduced_motion"))
	m.handle_action("accept")
	check(got.size() == 2 and got[1] == ["reduced_motion", true], "accept on reduced motion toggles it")
	m.handle_action("cancel")
	check(got.size() == 3 and got[2] == ["closed"], "cancel closes the page")
	m.free()
	var pm := PauseMenu.new()
	var r := []
	pm.resume_requested.connect(func(): r.append("resume"))
	pm.open({})
	pm.handle_action("cancel")
	check(r == ["resume"], "cancel on the pause menu resumes")
	pm.free()


func test_pause_menu_fits_1280x800() -> void:
	# M4-2: the layout_size loop (test 16 holds the rest).
	var room := Vector2(1280.0 - 2.0 * PauseMenu.MARGIN, 800.0 - 2.0 * PauseMenu.MARGIN)
	for sc in [0.8, 1.0, 1.5]:
		for pad in [false, true]:
			for st in [{}, {"case_label": "New Case  YARROW-CULVERT-88", "has_case": true}]:
				var size := PauseMenu.layout_size(st, sc, pad)
				check(size.x <= room.x and size.y <= room.y, "pause menu fits at %.1f (pad=%s): %s" % [sc, pad, size])
	check(PauseMenu.footer_text(true).contains("Back") and PauseMenu.footer_text(false).contains("R"), "footer names the load button")


func test_view_light_budget() -> void:
	# Built world, no renderer needed: the budget hides sign/street lights past the cap.
	var w := make_world()
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(DistrictData.DOWNTOWN, w["combat"], w["story"], rig)
	var total: int = view.budget_lights.size()
	check(total >= 13, "sign and street lights are tracked (%d)" % total)
	view.apply_quality(QualityPresets.get_preset("deck"))
	var cap: int = QualityPresets.PRESETS["deck"]["max_dynamic_lights"]
	check(_visible_count(view.budget_lights) == mini(total, cap), "deck shows at most %d lights" % cap)
	check(view.budget_lights[0].visible and not view.budget_lights[total - 1].visible, "lights hidden from the end of build order")
	check(not view.budget_lights[0].shadow_enabled, "deck lights cast no shadow")
	view.apply_quality(QualityPresets.get_preset("pc"))
	check(_visible_count(view.budget_lights) == total, "pc shows every light")
	check(view.budget_lights[0].shadow_enabled, "pc lights cast shadows")
	check(view.env != null and view.moon != null, "view exposes env and moon")
	# M3-15: the slice street has no looks.
	var lit := _visible_count(view.budget_lights)
	var fog := view.env.fog_density
	view.set_city({"downtown": "afraid"}, ["downtown"])
	view.sync(0.016)
	check(_visible_count(view.budget_lights) == lit and view.env.fog_density == fog, "a city look changes nothing on the slice street")
	view.free()
	rig.free()
	w["story"].free()


func _visible_count(lights: Array) -> int:
	var n := 0
	for l in lights:
		if l.visible:
			n += 1
	return n


# --- region and zone streaming (M1-1, M1-2) ---------------------------------------

const STORY_ZONES := ["precinct_row", "helix_plaza", "neon_arcade", "the_stacks", "canal_edge"]
## Landmarks the story bible names (section 7); the layout must have every one.
const STORY_LANDMARKS := ["precinct", "car_pool", "morgue", "plaza_gate", "shuttle_dock",
	"examiners_bay", "sealed_lift", "seo_cart", "paper_lantern", "shuttle_stop", "feed_booth",
	"cutter_shop", "container_yard", "stacks_shelter", "ferry_stage", "mission", "tower_outflow"]


## Cells reachable from start on foot (4-way), straight off the grid.
func _flood(g: WorldGrid, start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and g.is_walkable(n):
				seen[n] = true
				queue.append(n)
	return seen


func test_grid_water_and_gates() -> void:
	var g := WorldGrid.new()
	g.build({"size": Vector2i(12, 8), "buildings": [[5, 0, 1, 3, 3.0, ""]], "water": [[0, 4, 12, 2]]})
	check(not g.is_walkable(Vector2i(3, 4)) and g.is_water(Vector2i(3, 4)), "water is not walkable")
	check(not g.blocks_sight(Vector2i(3, 4)) and g.blocks_sight(Vector2i(5, 1)), "water is see-through, walls are not")
	check(g.blocks_sight(Vector2i(-1, 0)), "outside the map blocks sight")
	check(g.line_of_sight(Vector2(3.5, 2.5), Vector2(3.5, 7.5)), "line of sight crosses water")
	check(g.find_path(Vector2(3.5, 2.5), Vector2(3.5, 7.5)).is_empty(), "no path across water")
	check(not g.line_of_sight(Vector2(2.5, 1.5), Vector2(8.5, 1.5)), "walls still block sight")
	var gap := Rect2i(5, 3, 1, 1)
	check(not g.find_path(Vector2(2.5, 1.5), Vector2(8.5, 1.5)).is_empty(), "path through the open gap")
	g.set_rect_blocked(gap, true)
	check(not g.is_walkable(Vector2i(5, 3)), "closed gate cell is a wall")
	check(g.find_path(Vector2(2.5, 1.5), Vector2(8.5, 1.5)).is_empty(), "closed gate cuts the path")
	g.set_rect_blocked(gap, false)
	check(not g.find_path(Vector2(2.5, 1.5), Vector2(8.5, 1.5)).is_empty(), "reopened gate restores the path")
	# A shot flies over water and dies in a wall.
	var c := CombatSystem.new()
	c.setup(g, Vector2(3.5, 2.5))
	c._spawn_projectile("player", Vector2(3.5, 3.0), Vector2(0, 1), 10.0, 1.0, 40, 0.2)
	run(c, 15)
	check(c.projectiles.size() == 1 and c.projectiles[0]["pos"].y > 5.0, "a shot crosses the canal")


func test_region_shape() -> void:
	var r := Region.downtown()
	check(r.size() == Vector2i(160, 120), "Downtown is 160x120 tiles")
	check(r.zone_ids() == STORY_ZONES, "the five zones, in the fixed order")
	var area := 0
	for id in r.zone_ids():
		var rect := r.zone_rect(id)
		area += rect.get_area()
		check(Rect2i(Vector2i.ZERO, r.size()).encloses(rect), "%s is inside the map" % id)
		for other in r.zone_ids():
			if other != id:
				check(not rect.intersects(r.zone_rect(other)), "%s and %s do not overlap" % [id, other])
		check(r.zone_name(id) != "" and not r.zone(id)["mood"].is_empty(), "%s has a name and a mood" % id)
		for key in ["ambient", "fog", "lamp"]:
			check(Palette.BY_NAME.has(String(r.zone(id)["mood"][key])), "%s mood %s is a palette colour" % [id, key])
		check(r.layout(id)["id"] == id, "%s layout carries its id" % id)
		check(r.sites("evidence_sites", id).size() >= 8, "%s has 8+ evidence sites" % id)
		check(r.sites("encounter_sites", id).size() >= 14, "%s has 14+ encounter sites" % id)
		check(r.sites("street_lights", id).size() >= 10, "%s has 10+ street lights" % id)
		check(r.landmark_names(id).size() >= 3, "%s has 3+ landmarks" % id)
	check(area == 160 * 120, "the zones tile the whole map")
	for name in STORY_LANDMARKS:
		check(not r.landmark(name).is_empty(), "landmark %s exists" % name)
	check(r.landmark("paper_lantern")["zone"] == "neon_arcade", "the Paper Lantern is in the Arcade")
	check(r.landmark("nowhere").is_empty(), "unknown landmark is empty")
	for id in ["clay_office", "paper_lantern", "sublevel_seven"]:
		var d := r.door(id)
		check(not d.is_empty() and r.zone_at(d["cell"]) == d["zone"], "door %s is in its zone" % id)
		check(not r.landmark(String(d["landmark"])).is_empty(), "door %s names a landmark" % id)
	check(r.gate_ids().size() == 6, "six gates")
	for gid in r.gate_ids():
		var g := r.gate(gid)
		check(r.has_zone(g["a"]) and r.has_zone(g["b"]) and g["a"] != g["b"], "gate %s joins two zones" % gid)
		check(int(g["open_from"]) >= 1 and int(g["open_from"]) <= 15, "gate %s opens on a real beat" % gid)


func test_region_zone_lookup() -> void:
	var r := Region.downtown()
	check(r.zone_at(Vector2i(22, 82)) == "precinct_row", "spawn is on Precinct Row")
	check(r.zone_at(Vector2i(54, 10)) == "helix_plaza" and r.zone_at(Vector2i(80, 86)) == "neon_arcade", "zone_at by rect")
	check(r.zone_at(Vector2i(140, 85)) == "the_stacks" and r.zone_at(Vector2i(116, 28)) == "canal_edge", "east zones")
	check(r.zone_at(Vector2i(-1, 5)) == "" and r.zone_at(Vector2i(160, 5)) == "", "outside the map is no zone")
	check(r.zone_of(Vector2(51.9, 60.0)) == "precinct_row" and r.zone_of(Vector2(52.0, 60.0)) == "neon_arcade", "zone edge is exact")
	check(r.distance_to_zone(Vector2(22.5, 82.5), "precinct_row") == 0.0, "distance inside a zone is 0")
	check(absf(r.distance_to_zone(Vector2(22.5, 82.5), "neon_arcade") - 29.5) < 0.001, "distance to the zone edge")
	check(absf(r.distance_to_zone(Vector2(49.0, 56.0), "canal_edge") - Vector2(23.0, 4.0).length()) < 0.001, "corner distance")
	check(r.player_spawn() == Vector2i(22, 82), "spawn on the precinct forecourt")


func test_region_content_inside_zones() -> void:
	var r := Region.downtown()
	var g := r.grid
	var used := {}
	var overlap := 0
	var gate_cells := {}
	for gid in r.gate_ids():
		var cells: Rect2i = r.gate(gid)["cells"]
		for x in range(cells.position.x, cells.end.x):
			for y in range(cells.position.y, cells.end.y):
				gate_cells[Vector2i(x, y)] = gid
	for id in r.zone_ids():
		var rect := r.zone_rect(id)
		var lay := r.layout(id)
		for b in lay["buildings"] + lay["water"]:
			var br := Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
			check(rect.encloses(br), "%s: %s lies inside the zone" % [id, br])
			for x in range(br.position.x, br.end.x):
				for y in range(br.position.y, br.end.y):
					var c := Vector2i(x, y)
					if used.has(c) or gate_cells.has(c):
						overlap += 1
					used[c] = true
		for b in lay["buildings"]:
			check(b.size() == 7 and float(b[4]) > 0.0 and String(b[6]) != "", "%s: building row %s is complete" % [id, b])
			check(String(b[5]) == "" or Palette.SIGNS.has(String(b[5])), "%s: sign key %s is known" % [id, b[5]])
		for kind in ["evidence_sites", "encounter_sites", "street_lights"]:
			for c in lay[kind]:
				check(rect.has_point(c) and g.is_walkable(c), "%s: %s %s is a street tile in the zone" % [id, kind, c])
		for name in lay["landmarks"].keys():
			var m: Dictionary = lay["landmarks"][name]
			check(rect.has_point(m["cell"]) and g.is_walkable(m["cell"]), "%s: you can stand at %s" % [id, name])
			check(rect.encloses(m["rect"]) and String(m["name"]) != "", "%s: landmark %s has a footprint and a name" % [id, name])
	for b in r.data["borders"]:
		for x in range(int(b[0]), int(b[0]) + int(b[2])):
			for y in range(int(b[1]), int(b[1]) + int(b[3])):
				var c := Vector2i(x, y)
				if used.has(c) or gate_cells.has(c):
					overlap += 1
				used[c] = true
	check(overlap == 0, "no building, wall, water or gate overlaps another (%d cells)" % overlap)
	for d in r.data["doors"]:
		check(g.is_walkable(d["cell"]), "door %s opens onto the street" % d["id"])
	var seen := {}
	for c in r.sites("evidence_sites") + r.sites("encounter_sites"):
		check(not seen.has(c), "site %s is listed once" % c)
		seen[c] = true


func test_region_connected_when_open() -> void:
	var r := Region.downtown()
	var reach := _flood(r.grid, r.player_spawn())
	var walkable := r.grid.walkable_cells()
	check(reach.size() == walkable.size(), "no unreachable pockets with every gate open (%d of %d)" % [reach.size(), walkable.size()])
	check(walkable.size() > 8000, "plenty of street (%d tiles)" % walkable.size())
	var spawn := Iso.cell_center(r.player_spawn())
	for name in STORY_LANDMARKS:
		var cell: Vector2i = r.landmark(name)["cell"]
		check(not r.grid.find_path(spawn, Iso.cell_center(cell)).is_empty(), "find_path reaches %s" % name)


func test_region_gates_seal_zones() -> void:
	var r := Region.downtown(0)  # before beat 1: every gate closed
	for gid in r.gate_ids():
		check(not r.is_gate_open(gid), "gate %s closed at beat 0" % gid)
	var all_cells := 0
	for id in r.zone_ids():
		var rect := r.zone_rect(id)
		var start := Vector2i(-1, -1)
		var count := 0
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				if r.grid.is_walkable(Vector2i(x, y)):
					count += 1
					if start.x < 0:
						start = Vector2i(x, y)
		var reach := _flood(r.grid, start)
		check(reach.size() == count, "%s is sealed and whole with its gates closed (%d of %d)" % [id, reach.size(), count])
		all_cells += count
	check(all_cells == r.grid.walkable_cells().size(), "closed gates are the only tiles between zones")


func test_region_beat_progression() -> void:
	var expect := {
		0: ["precinct_row"], 1: ["precinct_row"], 3: ["precinct_row"],
		4: ["precinct_row", "helix_plaza"], 5: ["precinct_row", "helix_plaza"],
		6: ["precinct_row", "helix_plaza", "neon_arcade"],
		9: ["precinct_row", "helix_plaza", "neon_arcade", "the_stacks"],
		10: ["precinct_row", "helix_plaza", "neon_arcade", "the_stacks"],
		11: ["precinct_row", "neon_arcade", "the_stacks"],
		12: ["precinct_row", "neon_arcade", "the_stacks"],
		13: ["precinct_row", "neon_arcade", "the_stacks", "canal_edge"],
		15: ["precinct_row", "neon_arcade", "the_stacks", "canal_edge"],
	}
	var first := {"precinct_row": "precinct", "helix_plaza": "plaza_gate", "neon_arcade": "paper_lantern",
		"the_stacks": "container_yard", "canal_edge": "ferry_stage"}
	for b in expect.keys():
		var r := Region.downtown(b)
		check(r.open_zones() == expect[b], "beat %d opens %s (got %s)" % [b, expect[b], r.open_zones()])
		var spawn := Iso.cell_center(r.player_spawn())
		for id in r.zone_ids():
			var goal := Iso.cell_center(r.landmark(first[id])["cell"])
			var reachable := not r.grid.find_path(spawn, goal).is_empty()
			check(reachable == expect[b].has(id), "beat %d: walking to %s is %s" % [b, id, "possible" if expect[b].has(id) else "blocked"])
	var open_all := Region.downtown()
	check(open_all.open_zones() == STORY_ZONES and open_all.is_zone_open("canal_edge"), "OPEN_ALL opens everything")
	check(Region.downtown(4).neighbors("precinct_row") == ["helix_plaza"], "neighbours follow open gates")
	check(Region.downtown(9).neighbors("neon_arcade") == ["precinct_row", "helix_plaza", "the_stacks"], "neighbours in data order")
	# The canal door to Sublevel Seven is the way into the Finale after the Plaza is sealed.
	check(Region.downtown(14).is_zone_open(String(open_all.door("sublevel_seven")["zone"])), "the Finale's door is in an open zone")
	check(not Region.downtown(14).is_zone_open("helix_plaza"), "the Plaza stays sealed after beat 11")


func test_region_gate_rule_is_pure() -> void:
	var a := Region.downtown(13)
	var changed := a.apply_beat(1)
	check(changed.size() == 4, "going back to beat 1 closes the four open gates (%s)" % [changed])
	var b := Region.downtown(1)
	var same := true
	for gid in a.gate_ids():
		var cells: Rect2i = a.gate(gid)["cells"]
		if a.is_gate_open(gid) != b.is_gate_open(gid):
			same = false
		for x in range(cells.position.x, cells.end.x):
			for y in range(cells.position.y, cells.end.y):
				if a.grid.is_walkable(Vector2i(x, y)) != b.grid.is_walkable(Vector2i(x, y)):
					same = false
	check(same, "gate state depends on the beat alone, not on history")
	check(a.apply_beat(1).is_empty(), "applying the same beat changes nothing")
	check(a.apply_beat(4) == ["row_plaza"], "beat 4 opens the Plaza gate only")
	check(a.grid.is_walkable(Vector2i(31, 50)) and not a.grid.is_walkable(Vector2i(61, 50)), "grid follows the gates")
	var g := {"open_from": 4, "closed_from": 11}
	check(not Region.gate_open_at(g, 3) and Region.gate_open_at(g, 4) and Region.gate_open_at(g, 10)
		and not Region.gate_open_at(g, 11) and Region.gate_open_at(g, Region.OPEN_ALL), "gate_open_at window")
	check(Region.gate_open_at({"open_from": 6, "closed_from": 0}, 15), "closed_from 0 never closes")


func test_region_streaming_sets() -> void:
	var r := Region.downtown()
	var spawn := Iso.cell_center(r.player_spawn())
	check(r.wanted_zones(spawn) == ["precinct_row", "helix_plaza", "neon_arcade"], "spawn draws the Row and its two near neighbours (%s)" % [r.wanted_zones(spawn)])
	check(r.active_zones(spawn) == ["precinct_row"], "only the Row is simulated at spawn")
	var sw := Vector2(5.5, 115.5)
	check(r.wanted_zones(sw) == ["precinct_row"], "deep in the Row only the Row is drawn")
	# Hysteresis: 36 tiles from the Arcade is between the two margins.
	var p := Vector2(16.0, 110.0)
	check(not r.wanted_zones(p).has("neon_arcade"), "a far zone is not loaded")
	check(r.wanted_zones(p, ["neon_arcade"]).has("neon_arcade"), "a loaded zone is kept until the unload margin")
	check(not r.wanted_zones(Vector2(10.0, 110.0), ["neon_arcade"]).has("neon_arcade"), "and dropped beyond it")
	check(Region.UNLOAD_MARGIN > Region.LOAD_MARGIN and Region.LOAD_MARGIN > Region.ACTIVE_MARGIN, "margins are ordered")
	check(Region.LOAD_MARGIN >= 31.0, "the load margin covers the camera at full zoom-out")
	check(Region.ACTIVE_MARGIN >= 11.0 + 6.0, "the active margin covers the longest aggro radius plus a chase")
	for x in range(2, 160, 9):
		for y in range(2, 120, 9):
			var q := Vector2(x + 0.5, y + 0.5)
			var want := r.wanted_zones(q)
			var act := r.active_zones(q)
			check(want.has(r.zone_of(q)) and act.has(r.zone_of(q)), "the zone Clay is in is always drawn and simulated (%s)" % q)
			for id in act:
				if not want.has(id):
					check(false, "an active zone is always a drawn zone (%s)" % q)


func test_region_safe_opening() -> void:
	var r := Region.downtown()
	var spawn := Iso.cell_center(r.player_spawn())
	for c in r.sites("encounter_sites"):
		check(spawn.distance_to(Iso.cell_center(c)) >= 12.0, "encounter site %s is 12+ tiles from the opening" % c)
		for gid in r.gate_ids():
			var cells: Rect2i = r.gate(gid)["cells"]
			var mid := Vector2(cells.position) + Vector2(cells.size) * 0.5
			check(mid.distance_to(Iso.cell_center(c)) >= 6.5, "encounter site %s keeps off gate %s" % [c, gid])
	var w := Region.world_for(2)
	var story := StoryDirector.new()
	story.generate(SEED, w["district"], 2)
	var c2 := CombatSystem.new()
	c2.setup(w["grid"], spawn)
	Region.spawn_world(w, c2, story.rng)
	var hurt := [false]
	c2.player_hurt.connect(func(_a): hurt[0] = true)
	run(c2, 180)
	check(not hurt[0], "standing at the precinct door is safe for the first 3 seconds")
	story.free()


func test_world_for_generation_version() -> void:
	var one := Region.world_for(1)
	check(one["region"] == null and one["district"]["size"] == Vector2i(32, 24), "generation 1 is the slice street")
	check(one["grid"].size == Vector2i(32, 24), "with its own grid")
	var two := Region.world_for(2)
	check(two["region"] != null and two["district"]["size"] == Vector2i(160, 120), "generation 2 is Downtown")
	check(two["grid"] == two["region"].grid, "the region owns the grid")
	var d: Dictionary = two["district"]
	check(d["id"] == "downtown" and d["evidence_candidates"].size() == 40 and d["enemy_candidates"].size() == 70, "the region reads as one district")
	check(d["player_spawn"] == Vector2i(22, 82) and not d["water"].is_empty(), "spawn and water carried")


func test_region_story_content_reachable() -> void:
	for i in 6:
		var w := Region.world_for(2)
		var story := StoryDirector.new()
		story.generate("REGION-%d" % i, w["district"], 2)
		var again := StoryDirector.new()
		again.generate("REGION-%d" % i, Region.world_for(2)["district"], 2)
		check(JSON.stringify(story.evidence) == JSON.stringify(again.evidence), "same seed, same evidence in the region")
		var spawn := Iso.cell_center(w["district"]["player_spawn"])
		for e in story.evidence:
			var c := Vector2i(int(e["cell"][0]), int(e["cell"][1]))
			check(not w["grid"].find_path(spawn, Iso.cell_center(c)).is_empty(), "evidence %s at %s is reachable" % [e["id"], c])
		story.free()
		again.free()


func test_bot_finishes_region() -> void:
	# M1-8: ten seeds on the region's 56-enemy rosters, default tick limit.
	for i in 10:
		var seed := "REGION-%d" % i
		var r := BotRunner.run_headless(seed, {"generation_version": 2})
		# M2-5: the bot walks the whole case to the open accusation at beat 14.
		check(r["result"] == "done" and int(r["beat"]) == 14 and int(r["open_clues"]) == 0,
			"bot finishes %s in the region (%s, %d ticks, %d deaths, beat %d)" % [seed, r["result"], r["ticks"], r["deaths"], r["beat"]])
		print("  BOT region seed=%s result=%s ticks=%d deaths=%d defeated=%d" % [seed, r["result"], r["ticks"], r["deaths"], r["defeated"]])
		check(int(r["replay"]["generation_version"]) == 2, "the replay records generation 2")
	var a := BotRunner.run_headless("REGION-A", {"generation_version": 2})
	var b := BotRunner.run_headless("REGION-A", {"generation_version": 2})
	check(a["state_hash"] == b["state_hash"] and a["ticks"] == b["ticks"], "region runs are deterministic")
	var rep := BotRunner.run_headless("ignored", {"replay": a["replay"]})
	check(rep["result"] == "done", "a region replay reproduces the run (%s)" % rep["result"])


func test_region_save_roundtrip() -> void:
	var w := Region.world_for(2)
	var story := StoryDirector.new()
	story.generate(SEED, w["district"], 2)
	var c := CombatSystem.new()
	c.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, c, story.rng)
	c.player["pos"] = Vector2(98.5, 23.5)  # on the west bridge, over the canal
	c.enemies[0]["alive"] = false
	c.defeated.append(c.enemies[0]["id"])
	# M1-8: region saves go through pack_region and come back per zone.
	var payload := SaveStore.pack_region(SEED, 2, "new", 10, w["region"].zone_of(c.player["pos"]),
		c.to_save()["player"], c.zones_to_save(), story.to_save(), {})
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(payload))
	var w2 := Region.world_for(int(parsed["generation_version"]))
	var story2 := StoryDirector.new()
	story2.generate(String(parsed["seed"]), w2["district"], 2)
	var c2 := CombatSystem.new()
	c2.setup(w2["grid"], Iso.cell_center(w2["district"]["player_spawn"]))
	Region.spawn_world(w2, c2, story2.rng)
	BotRunner.apply_checkpoint(c2, {"player": parsed["player"], "zones": SaveStore.region_zones(parsed)})
	check(c2.player["pos"] == Vector2(98.5, 23.5), "a save made in the region loads in the region")
	check(not c2.enemies[0]["alive"] and c2.enemies[0]["rewarded"], "cleared stays cleared across the region save")
	check(w2["region"].zone_of(c2.player["pos"]) == "canal_edge", "and Clay is where he was")
	story.free()
	story2.free()


func test_building_kit_kinds() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var plain := BuildingKit.build(root, [2, 2, 5, 4, 3.5, "magenta"], 0, lights)
	check(plain is StaticBody3D and plain.has_meta("fade_materials") and lights.size() == 1, "slice rows (six values) still build, with their sign light")
	check(plain.collision_layer == CameraRig.OCCLUDER_LAYER, "buildings are occluders")
	var box := BuildingKit.build(root, [10, 2, 6, 2, 5.2, "", "container"], 1, lights)
	check(box is StaticBody3D and box.find_child("Level1", false, false) != null and box.find_child("Level2", false, false) == null, "a 5.2 high stack is two containers")
	var fence := BuildingKit.build(root, [20, 2, 8, 2, 1.6, "", "fence"], 2, lights)
	check(not (fence is StaticBody3D), "a fence is too low to be an occluder")
	var wall := BuildingKit.build(root, [30, 2, 2, 20, 6.0, "", "overline"], 3, lights)
	check(wall is StaticBody3D and wall.has_meta("fade_materials"), "zone walls fade like buildings")
	var odd := BuildingKit.build(root, [40, 2, 4, 4, 3.0, "", "a_kind_from_the_future"], 4, lights)
	check(odd is StaticBody3D, "an unknown kind falls back to the plain facade")
	check(lights.size() == 1, "only signed buildings add lights")
	root.free()


func test_region_view_streams() -> void:
	var r := Region.downtown()
	var rv := RegionView.new()
	rv.setup(r)
	var events := [0]
	rv.zones_changed.connect(func(_l): events[0] += 1)
	var spawn := Iso.cell_center(r.player_spawn())
	rv.load_now(spawn)
	check(rv.loaded_ids() == r.wanted_zones(spawn) and rv.is_settled(), "load_now builds exactly the wanted zones")
	var row: ZoneView = rv.zones["precinct_row"]
	var borders_here := 0
	for b in r.data["borders"]:
		if r.zone_rect("precinct_row").has_point(Vector2i(int(b[0]), int(b[1]))):
			borders_here += 1
	check(row.building_count == r.layout("precinct_row")["buildings"].size() + borders_here, "every building row of the zone was built")
	check(row.budget_lights.size() >= 10, "the zone tracks its lights (%d)" % row.budget_lights.size())
	var all_borders := 0
	rv.load_now(Vector2(80.5, 60.5))
	for id in rv.loaded_ids():
		all_borders += rv.zones[id].building_count - r.layout(id)["buildings"].size()
	check(rv.loaded_ids() == STORY_ZONES and all_borders == r.data["borders"].size(), "every border wall belongs to exactly one zone")
	# Walk east: the Stacks start building a few items a frame, the Row drops out.
	rv.load_now(Vector2(5.5, 115.5))
	check(rv.loaded_ids() == ["precinct_row"], "deep in the Row the other zones are freed")
	var far := Vector2(150.5, 110.5)
	events[0] = 0
	rv.update(far)
	check(rv.zones.has("the_stacks") and not rv.zones.has("precinct_row") and not rv.zones.has("helix_plaza"), "zones follow Clay")
	var frames := 1
	while not rv.is_settled() and frames < 500:
		rv.update(far)
		frames += 1
	check(rv.is_settled() and frames > 1, "zones in view finish over several frames (%d)" % frames)
	check(events[0] >= 1, "zones_changed fires when the set changes")
	check(rv.loaded_ids() == r.wanted_zones(far, rv.loaded_ids()), "the loaded set matches the region's answer")
	# Standing still never churns.
	var before := rv.loaded_ids()
	for i in 20:
		rv.update(far)
	check(rv.loaded_ids() == before, "no load/unload churn while standing still")
	rv.free()


func test_region_view_gates_and_budget() -> void:
	var r := Region.downtown(4)
	var rv := RegionView.new()
	rv.setup(r)
	rv.apply_quality(QualityPresets.get_preset("deck"))
	rv.load_now(Iso.cell_center(r.player_spawn()))
	check(not rv.gate_views["row_plaza"].visible and rv.gate_views["row_arcade"].visible, "a barrier shows on closed gates only")
	r.apply_beat(6)
	rv.update(Iso.cell_center(r.player_spawn()))
	check(not rv.gate_views["row_arcade"].visible, "the barrier follows the gate")
	var cap: int = QualityPresets.PRESETS["deck"]["max_dynamic_lights"]
	for id in rv.loaded_ids():
		var zv: ZoneView = rv.zones[id]
		check(_visible_count(zv.budget_lights) == mini(cap, zv.budget_lights.size()), "%s keeps to the Deck light budget" % id)
	rv.apply_quality(QualityPresets.get_preset("pc"))
	var arcade: ZoneView = rv.zones["neon_arcade"]
	check(_visible_count(arcade.budget_lights) == mini(int(QualityPresets.PRESETS["pc"]["max_dynamic_lights"]), arcade.budget_lights.size()), "PC raises the per-zone budget")
	# The whole view builds a region world and follows Clay.
	var w := Region.world_for(2)
	var story := StoryDirector.new()
	story.generate(SEED, w["district"], 2)
	var c := CombatSystem.new()
	c.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, c, story.rng)
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, story, rig, w["region"])
	check(view.region_view != null and view.region_view.zones.has("precinct_row"), "the world view streams a region")
	check(view.env.ambient_light_color.is_equal_approx(Palette.MOOD_ROW_AMBIENT), "the Row's mood is applied at the start")
	c.player["pos"] = Iso.cell_center(w["region"].landmark("container_yard")["cell"])
	view.snap_streaming()
	view.sync(0.0)
	check(view.region_view.zones.has("the_stacks") and view.env.ambient_light_color.is_equal_approx(Palette.MOOD_STACKS_AMBIENT), "after a jump the zone and its mood are there")
	view.free()
	rig.free()
	rv.free()
	story.free()


# --- M1-3: kit buildings, signs and dressing -------------------------------------

const DRESSED_ZONES := ["precinct_row", "neon_arcade", "helix_plaza", "the_stacks", "canal_edge"]


func test_building_kinds_resolve() -> void:
	for kind in AssetTable.BUILDING_KINDS.keys():
		for role in AssetTable.BUILDING_KINDS[kind]:
			check(AssetTable.MODELS.has(role), "building kind %s: %s is a model" % [kind, role])
	for zone in AssetTable.PROP_SETS.keys():
		for role in AssetTable.PROP_SETS[zone]:
			check(AssetTable.MODELS.has(role), "props for %s: %s is a model" % [zone, role])
	var r := Region.downtown()
	for id in DRESSED_ZONES:
		for b in r.layout(id)["buildings"]:
			var kind := String(b[6])
			check(AssetTable.BUILDING_KINDS.has(kind) or kind in BuildingKit.CODE_KINDS, "%s: kind %s is a kit kind or code-built" % [id, kind])


func test_kit_fit_matches_lot() -> void:
	var roles: Array = []
	for kind in AssetTable.BUILDING_KINDS.keys():
		for role in AssetTable.BUILDING_KINDS[kind]:
			if not roles.has(role):
				roles.append(role)
	for role in roles:
		for lot in [Vector3(3, 2.8, 3), Vector3(6, 4.8, 4), Vector3(7, 6.6, 7)]:
			var n := BuildingKit.fit(String(role), lot.x, lot.z, lot.y)
			check(n != null, "%s fits" % role)
			if n == null:
				continue
			var box := BuildingKit.aabb_of(n, true)
			var ok := absf(box.size.x - lot.x) < 0.05 and absf(box.size.z - lot.z) < 0.05 and absf(box.size.y - lot.y) < 0.05
			ok = ok and absf(box.position.y) < 0.05 and box.get_center().distance_to(Vector3(0, lot.y * 0.5, 0)) < 0.05
			check(ok, "%s fitted to %s sits on the ground, centred (%s)" % [role, lot, box])
			n.free()
	check(BuildingKit.fit("building.no_such_block", 3, 3, 3) == null, "a role with no model gives null")


func test_kit_building_splits_long_lots() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var small := BuildingKit.build(root, [10, 10, 11, 5, 4.0, "", "shop"], 1, lights)
	check(_kit_pieces(small).size() == 2, "an 11x5 lot is 2 pieces")
	var big := BuildingKit.build(root, [15, 69, 15, 11, 5.0, "cyan", "precinct"], 2, lights)
	var pieces := _kit_pieces(big)
	check(pieces.size() == 6, "the 15x11 precinct is 3 by 2 pieces (%d)" % pieces.size())
	var inside := true
	for pc in pieces:
		var box: AABB = big.transform * BuildingKit.aabb_of(pc, true)
		inside = inside and box.position.x >= 15.0 - 0.01 and box.end.x <= 30.0 + 0.01 and box.position.z >= 69.0 - 0.01 and box.end.z <= 80.0 + 0.01
	check(inside, "every piece lies inside the lot")
	check(big.collision_layer == CameraRig.OCCLUDER_LAYER and big.has_meta("fade_meshes"), "a kit building is an occluder with fade meshes")
	root.free()


func _kit_pieces(body: Node) -> Array:
	var out: Array = []
	for c in body.get_children():
		if String(c.name).begins_with("Kit"):
			out.append(c)
	return out


func test_kit_building_fades_without_touching_shared_materials() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var a := BuildingKit.build(root, [0, 0, 5, 5, 4.0, "", "precinct"], 1, lights)
	var b := BuildingKit.build(root, [10, 0, 5, 5, 4.0, "", "precinct"], 2, lights)
	var a_meshes: Array = a.get_meta("fade_meshes")
	var b_meshes: Array = b.get_meta("fade_meshes")
	check(not a_meshes.is_empty() and not b_meshes.is_empty(), "kit buildings list their meshes")
	var shared_before: Material = b_meshes[0].get_active_material(0)
	check(a_meshes[0].get_active_material(0) == shared_before, "both use the same shared kit material")
	var rig := CameraRig.new()
	rig._set_fade(a, true)
	check(a_meshes[0].material_override != null and MaterialLibrary.is_faded(a_meshes[0].material_override), "the faded building is transparent")
	check(b_meshes[0].material_override == null and b_meshes[0].get_active_material(0) == shared_before, "the other building keeps the shared material")
	check(not MaterialLibrary.is_faded(shared_before), "the shared material itself never fades")
	check(MaterialLibrary.faded(shared_before, CameraRig.FADED_ALPHA) == a_meshes[0].material_override, "one cached twin per source material")
	var board: Array = a.get_meta("fade_materials")
	check(not board.is_empty() and MaterialLibrary.is_faded(board[0]), "the sign board fades with it")
	rig._set_fade(a, false)
	check(a_meshes[0].material_override == null and a_meshes[0].get_active_material(0) == shared_before, "restoring clears the override")
	check(not MaterialLibrary.is_faded(board[0]), "and the board comes back")
	rig.free()
	root.free()


func test_sign_names() -> void:
	for zone in DRESSED_ZONES:
		check(SignNames.pick(zone, SEED, 47, 59) == SignNames.pick(zone, SEED, 47, 59), "%s: pick is stable" % zone)
		var seen := {}
		for sd in ["A", "B", "C", "D", "E", "F"]:
			var n := SignNames.pick(zone, sd, 72, 57)
			seen[n] = true
			check(SignNames.NAMES[zone].has(n), "%s: %s is from the zone's list" % [zone, n])
		check(seen.size() >= 2, "%s: seeds reshuffle the names" % zone)
	var r := Region.downtown()
	for zone in DRESSED_ZONES:
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		while not zv.build_step(1000):
			pass
		var lm: Dictionary = r.layout(zone)["landmarks"]
		for b in r.layout(zone)["buildings"]:
			if not SignNames.FIXED.has(String(b[6])):
				continue
			var found := false
			for body in zv.get_children():
				if body is StaticBody3D and body.position.is_equal_approx(Vector3(float(b[0]) + float(b[2]) * 0.5, float(b[4]) * 0.5, float(b[1]) + float(b[3]) * 0.5)):
					found = body.find_child("Sign", false, false) != null
			check(found or String(b[6]) in BuildingKit.PROP_KINDS, "%s: the %s building has a board named Sign" % [zone, b[6]])
		check(lm.size() > 0, "%s has landmarks" % zone)
		zv.free()


func test_dressing_deterministic() -> void:
	var r := Region.downtown()
	var walk_before := r.grid.walkable_cells().size()
	for zone in DRESSED_ZONES:
		var a := ZoneDressing.plan(r, zone, SEED)
		var b := ZoneDressing.plan(r, zone, SEED)
		check(a == b, "%s: the same seed dresses the same way" % zone)
		var differ := false
		for sd in ["A", "B", "C", "D", "E", "F"]:
			if ZoneDressing.plan(r, zone, sd) != a:
				differ = true
		check(differ, "%s: seeds change the clutter" % zone)
	check(r.grid.walkable_cells().size() == walk_before, "dressing never touches the grid")


func test_dressing_keeps_clear() -> void:
	var r := Region.downtown()
	var keep := ZoneDressing.keep_clear_cells(r)
	for zone in DRESSED_ZONES:
		var counts: Array = []
		for i in 10:
			var plan := ZoneDressing.plan(r, zone, "SEED-%d" % i)
			counts.append(plan.size())
			var ok := true
			var cells: Array = []
			for p in plan:
				var cell := Vector2i(floori(p["pos"].x), floori(p["pos"].y))
				if not (r.zone_at(cell) == zone and r.grid.is_walkable(cell) and ZoneDressing.wall_side(r, cell) != Vector2i.ZERO):
					ok = false
				for k in keep:
					if Vector2(cell - k).length() < ZoneDressing.KEEP_CLEAR:
						ok = false
				for c in cells:
					if Vector2(cell - c).length() < 2.0:
						ok = false
				cells.append(cell)
				if not AssetTable.PROP_SETS[zone].has(p["role"]):
					ok = false
			check(ok, "%s seed %d: every prop is against a wall, clear of sites, gates, doors and lights, and spaced" % [zone, i])
			var low := 5 if zone == "helix_plaza" else 15  # Helix is kept clean (density 0.02)
			check(plan.size() >= low and plan.size() <= 120, "%s seed %d: %d props" % [zone, i, plan.size()])


func test_blocking_props_in_grid() -> void:
	var r := Region.downtown()
	for cell in [Vector2i(35, 74), Vector2i(36, 77), Vector2i(41, 79), Vector2i(42, 82), Vector2i(66, 86), Vector2i(60, 58)]:
		check(not r.grid.is_walkable(cell), "%s is a blocking prop" % cell)
	check(r.grid.is_walkable(r.landmark("seo_cart")["cell"]) and r.grid.is_walkable(r.landmark("car_pool")["cell"]) and r.grid.is_walkable(r.landmark("shuttle_stop")["cell"]), "you can still stand at the cart, the car pool and the stop")


func test_zone_view_dressed() -> void:
	var r := Region.downtown()
	for zone in DRESSED_ZONES:
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		while not zv.build_step(1000):
			pass
		var borders := 0
		for b in r.data["borders"]:
			if r.zone_rect(zone).has_point(Vector2i(int(b[0]), int(b[1]))):
				borders += 1
		check(zv.building_count == r.layout(zone)["buildings"].size() + borders, "%s: one building per row" % zone)
		check(zv.find_children("Sign", "", true, false).size() >= 1, "%s has signs" % zone)
		var paint := zv.find_child("Paint", false, false)
		var min_paint := 12 if zone == "the_stacks" else 20  # the Stacks are 2-tile container aisles: few wide runs
		check(paint is MultiMeshInstance3D and paint.multimesh.instance_count > min_paint, "%s: lane paint is one multimesh (%d)" % [zone, paint.multimesh.instance_count if paint is MultiMeshInstance3D else -1])
		check(zv.prop_count == ZoneDressing.plan(r, zone, SEED).size(), "%s: every planned prop is built" % zone)
		check(zv.budget_lights.size() >= r.layout(zone)["street_lights"].size(), "%s: street and sign lights are in the budget (%d)" % [zone, zv.budget_lights.size()])
		zv.free()
	var arcade := ZoneView.new()
	arcade.setup(r, "neon_arcade", SEED)
	while not arcade.build_step(1000):
		pass
	check(arcade.find_child("Bulbs", false, false) is MultiMeshInstance3D, "bulbs over Lantern Street")
	var cart_light := arcade.find_child("CartLight", true, false)
	check(cart_light is OmniLight3D and not arcade.budget_lights.has(cart_light), "the cart's warm light is outside the budget")
	arcade.free()


func test_zone_node_budget() -> void:
	var r := Region.downtown()
	var caps := {"precinct_row": 1000, "neon_arcade": 1800, "helix_plaza": 900, "the_stacks": 1200, "canal_edge": 1400}
	for zone in DRESSED_ZONES:
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		var t0 := Time.get_ticks_usec()
		while not zv.build_step(1000):
			pass
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var meshes := zv.find_children("*", "MeshInstance3D", true, false).size()
		print("  %s: %d meshes, %d props, %d lights, built in %.1f ms" % [zone, meshes, zv.prop_count, zv.budget_lights.size(), ms])
		check(meshes <= int(caps[zone]), "%s: %d meshes (cap %d)" % [zone, meshes, caps[zone]])
		zv.free()


# --- M1-4: Helix Plaza, the Stacks, Canal Edge, the Overline -----------------------

func test_all_layout_kinds_resolve() -> void:
	var r := Region.downtown()
	var rows: Array = r.data["borders"].duplicate()
	for id in r.zone_ids():
		rows.append_array(r.layout(id)["buildings"])
	for b in rows:
		var kind := String(b[6])
		check(AssetTable.BUILDING_KINDS.has(kind) or kind in BuildingKit.CODE_KINDS, "kind %s (row %s) is a kit kind or code-built" % [kind, b])
	for kind in BuildingKit.CODE_KINDS:
		check(not AssetTable.BUILDING_KINDS.has(kind), "%s is built one way only" % kind)


func _first_kit_material(body: Node) -> Material:
	var meshes: Array = body.get_meta("fade_meshes", [])
	return meshes[0].get_active_material(0) if not meshes.is_empty() else null


func test_helix_style() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var plain := BuildingKit.build(root, [0, 0, 6, 6, 5.0, "", "lab"], 1, lights)
	var white := BuildingKit.build(root, [10, 0, 6, 6, 5.0, "", "lab"], 1, lights, {"style": "helix_white"})
	var white2 := BuildingKit.build(root, [20, 0, 6, 6, 5.0, "", "lab"], 1, lights, {"style": "helix_white"})
	var a := _first_kit_material(plain)
	var b := _first_kit_material(white)
	check(a != null and b != null and a != b, "a helix_white piece has its own material")
	check(b == _first_kit_material(white2), "two helix pieces share theirs")
	check(MaterialLibrary.tint_of(b).is_equal_approx(Palette.KIT_HELIX), "the helix style is the white tint")
	root.free()


func _bodies(n: Node) -> Array:
	var out: Array = []
	if n is StaticBody3D:
		out.append(n)
	for c in n.find_children("*", "StaticBody3D", true, false):
		out.append(c)
	return out


func test_tower_is_one_occluder() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var tower := BuildingKit.build(root, [40, 2, 28, 20, 16.0, "cyan", "tower"], 1, lights)
	var bodies := _bodies(root)
	check(bodies.size() == 1 and bodies[0] == tower, "the tower is one occluder body (%d)" % bodies.size())
	var shape: CollisionShape3D = tower.get_child(0) if tower.get_child_count() > 0 else null
	check(shape != null and shape.shape is BoxShape3D and (shape.shape as BoxShape3D).size.is_equal_approx(Vector3(28, 16, 20)), "its shape covers 28x16x20")
	check(not tower.get_meta("fade_materials", []).is_empty(), "the tower fades")
	check(tower.find_child("Sign", false, false) != null, "the tower carries the HELIX board")
	root.free()


func test_overline_fades_as_one() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var line := BuildingKit.build(root, [34, 50, 26, 2, 6.0, "", "overline"], 1, lights)
	check(_bodies(root).size() == 1, "the Overline row is one occluder")
	var fade: Array = line.get_meta("fade_materials", [])
	var parts := {"Wall": false, "Pylon": false, "Deck": false}
	for m in line.find_children("*", "MeshInstance3D", true, false):
		for p in parts.keys():
			if String(m.name).begins_with(p):
				parts[p] = fade.has(m.material_override)
	for p in parts.keys():
		check(parts[p], "the Overline's %s is in its fade set" % p)
	var rig := CameraRig.new()
	rig._set_fade(line, true)
	var all_faded := true
	for m in fade:
		all_faded = all_faded and MaterialLibrary.is_faded(m)
	check(all_faded, "fading the Overline fades wall, pylons and deck together")
	rig._set_fade(line, false)
	var restored := true
	for m in fade:
		restored = restored and not MaterialLibrary.is_faded(m) and (not (m is BaseMaterial3D) or is_equal_approx(m.albedo_color.a, 1.0))
	check(restored, "and restores all of them")
	rig.free()
	root.free()


func test_container_levels() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var i := 0
	for pair in [[2.6, 1], [5.2, 2], [7.8, 3]]:
		var h: float = pair[0]
		var stack := BuildingKit.build(root, [i * 10, 0, 6, 2, h, "", "container"], i, lights)
		i += 1
		var levels := 0
		for c in stack.get_children():
			if String(c.name).begins_with("Level"):
				levels += 1
		check(stack is StaticBody3D and levels == int(pair[1]), "a %.1f high stack has %d levels (%d)" % [h, pair[1], levels])
		var box := BuildingKit.aabb_of(stack)
		# M1-19: a yard-office cabin stands on some stacks; it is the only thing above the row.
		var look := BuildingKit.container_look(i - 1, int(pair[1]))
		var top := h + (BuildingKit.CABIN_HEIGHT if look["cabin"] else 0.0)
		var ok := absf(box.size.x - 6.0) < 0.1 + 0.001 and absf(box.size.z - 2.0) < 0.1 + 0.001 and absf(box.size.y - top) < 0.1
		check(ok, "a %.1f stack fills its row (%s)" % [h, box.size])
	root.free()


## M1-19: what a stack shows (painted code, an open lit container, a yard
## office on top) is a pure function of the row key and the level count.
func test_container_look_is_pure() -> void:
	var opened := 0
	var cabins := 0
	var codes := {}
	for key in 400:
		var a := BuildingKit.container_look(key, 2)
		var b := BuildingKit.container_look(key, 2)
		check(a == b, "container_look(%d) is the same twice" % key)
		check(String(a["code"]).length() >= 8 and String(a["code"]).contains("\n"), "a painted code on two lines (%s)" % a["code"])
		codes[a["code"]] = true
		if a["open"]:
			opened += 1
		if a["cabin"]:
			cabins += 1
	check(opened >= 40 and opened <= 140, "a few containers stand open (%d of 400)" % opened)
	check(cabins >= 40 and cabins <= 140, "some stacks carry a yard office (%d of 400)" % cabins)
	check(codes.size() >= 300, "codes differ between stacks (%d distinct)" % codes.size())
	# The Stacks as laid out: at least one open container and one cabin.
	var any_open := false
	var any_cabin := false
	for row in ZoneTheStacks.LAYOUT["buildings"]:
		if row.size() > 6 and String(row[6]) == "container":
			var look := BuildingKit.container_look(int(row[0]) * 1000 + int(row[1]), maxi(1, roundi(float(row[4]) / BuildingKit.CONTAINER_LEVEL)))
			any_open = any_open or look["open"]
			any_cabin = any_cabin or look["cabin"]
	check(any_open and any_cabin, "the Stacks show an open container (%s) and a cabin (%s)" % [any_open, any_cabin])


## Every detail stays inside the stack's footprint (x and z), and lights none.
func test_container_details_in_footprint() -> void:
	var lights: Array = []
	var seen_open := false
	var seen_cabin := false
	var seen_code := false
	for key in 60:
		for dims in [[6, 2, 5.2], [2, 6, 7.8], [6, 2, 2.6]]:
			var root := Node3D.new()
			var stack := BuildingKit.build(root, [0, 0, dims[0], dims[1], dims[2], "", "container"], key, lights)
			var box := BuildingKit.aabb_of(stack)
			var w := float(dims[0])
			var d := float(dims[1])
			check(box.position.x >= -w * 0.5 - 0.001 and box.end.x <= w * 0.5 + 0.001, "key %d %s: x inside the footprint (%s)" % [key, dims, box])
			check(box.position.z >= -d * 0.5 - 0.001 and box.end.z <= d * 0.5 + 0.001, "key %d %s: z inside the footprint (%s)" % [key, dims, box])
			check(stack.find_child("DoorHardware", false, false) != null, "door hardware on every stack")
			seen_open = seen_open or stack.find_child("OpenGlow*", false, false) != null
			seen_cabin = seen_cabin or stack.find_child("Cabin", false, false) != null
			seen_code = seen_code or stack.find_child("Code*", false, false) is Label3D
			for n in stack.find_children("*", "Light3D", true, false):
				check(false, "no light in a container (%s)" % n.name)
			root.free()
	check(seen_open and seen_cabin and seen_code, "open containers, cabins and codes all appear")
	check(lights.is_empty(), "containers add nothing to the light budget")


## The new pieces fade with the stack: every mesh material is in fade_materials.
func test_container_details_fade() -> void:
	var lights: Array = []
	for key in 40:
		var root := Node3D.new()
		var stack := BuildingKit.build(root, [0, 0, 6, 2, 5.2, "", "container"], key, lights)
		var fade: Array = stack.get_meta("fade_materials")
		for n in stack.find_children("*", "GeometryInstance3D", true, false):
			if n is Label3D:
				continue
			var mat: Material = n.material_override
			if mat == null and n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				mat = (n as MeshInstance3D).mesh.surface_get_material(0)
			check(mat != null and fade.has(mat), "key %d: %s fades with the stack" % [key, n.name])
		root.free()


func test_low_kinds_have_no_occluder() -> void:
	var lights: Array = []
	for kind in ["fence", "post", "van", "truck", "shuttle", "crates", "ferry_hut", "car", "cart"]:
		var root := Node3D.new()
		BuildingKit.build(root, [0, 0, 2, 4, 1.8, "", kind], 1, lights)
		check(_bodies(root).is_empty() and root.get_child_count() > 0, "%s is drawn and is not an occluder" % kind)
		root.free()


func test_blocking_props_in_grid_all_zones() -> void:
	var r := Region.downtown()
	var g := r.grid
	var rows := [
		[24, 40, 2, 4], [63, 39, 2, 5],  # van, shuttle
		[134, 77, 2, 4], [145, 88, 2, 5], [133, 91, 3, 2],  # trucks, crates
		[114, 29, 2, 1],  # ferry hut
	]
	for b in rows:
		for x in range(int(b[0]), int(b[0]) + int(b[2])):
			for y in range(int(b[1]), int(b[1]) + int(b[3])):
				check(not g.is_walkable(Vector2i(x, y)), "prop row %s blocks %s" % [b, Vector2i(x, y)])
	for id in r.zone_ids():
		for name in r.layout(id)["landmarks"].keys():
			check(g.is_walkable(r.layout(id)["landmarks"][name]["cell"]), "you can still stand at %s" % name)
	# The Gate tears open over (139, 85): a clear 10x10 of yard around it. Rows 81 to 90,
	# because the north truck's last tile is on row 80.
	var clear := true
	for x in range(134, 144):
		for y in range(81, 91):
			clear = clear and g.is_walkable(Vector2i(x, y))
	check(clear, "the container yard keeps a clear 10x10 in the middle")


func test_water_dressing() -> void:
	var r := Region.downtown()
	var water_before := 0
	for x in r.grid.size.x:
		for y in r.grid.size.y:
			if r.grid.is_water(Vector2i(x, y)):
				water_before += 1
	var zv := ZoneView.new()
	zv.setup(r, "canal_edge", SEED)
	while not zv.build_step(1000):
		pass
	for mark in ["west_bridge", "east_bridge", "ferry_stage"]:
		var deck := zv.find_child("Deck_" + mark, false, false)
		check(deck is MeshInstance3D, "a deck on %s" % mark)
		if deck is MeshInstance3D:
			var box: AABB = deck.transform * deck.mesh.get_aabb()
			var dry := true
			for x in range(floori(box.position.x + 0.01), ceili(box.end.x - 0.01)):
				for y in range(floori(box.position.z + 0.01), ceili(box.end.z - 0.01)):
					dry = dry and not r.grid.is_water(Vector2i(x, y))
			check(dry, "the %s deck is over no water tile" % mark)
	var bollards := zv.find_child("Bollards", false, false)
	check(bollards is MultiMeshInstance3D and bollards.multimesh.instance_count > 10, "bollards along the quay")
	if bollards is MultiMeshInstance3D:
		var on_bank := true
		for i in bollards.multimesh.instance_count:
			var p: Vector3 = bollards.multimesh.get_instance_transform(i).origin
			var cell := Vector2i(floori(p.x), floori(p.z))
			on_bank = on_bank and not r.grid.is_water(cell)
		check(on_bank, "every bollard stands on a bank tile")
	check(zv.find_child("Ferry", false, false) != null, "the ferry is moored by the pier")
	var water_after := 0
	for x in r.grid.size.x:
		for y in r.grid.size.y:
			if r.grid.is_water(Vector2i(x, y)):
				water_after += 1
	check(water_after == water_before and water_before > 0, "dressing never edits the grid's water")
	zv.free()


func test_zone_light_budget_order() -> void:
	var r := Region.downtown()
	var zv := ZoneView.new()
	zv.setup(r, "the_stacks", SEED)
	while not zv.build_step(1000):
		pass
	var first_four := zv.budget_lights.size() >= 4
	for i in mini(4, zv.budget_lights.size()):
		first_four = first_four and String(zv.budget_lights[i].name).begins_with("WorkLight")
	check(first_four, "the yard's four work lights are first in the Stacks' budget")
	zv.apply_quality(QualityPresets.get_preset("deck"))
	check(zv.budget_lights[0].visible and zv.budget_lights[3].visible, "the Deck cap keeps them")
	zv.free()


# --- characters (M1-6) -------------------------------------------------------------

func _near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func test_actor_pick_player() -> void:
	var p := CombatSystem.new_player(Vector2(5, 5))
	var pk := ActorView.pick_player(p)
	check(pk["logical"] == "idle" and pk["mode"] == "loop", "standing still picks idle loop (%s)" % pk)
	pk = ActorView.pick_player(p, float(CombatData.PLAYER["speed"]))
	check(pk["logical"] == "move" and pk["mode"] == "loop" and _near(pk["speed"], 1.0), "running at full speed picks move at 1.0 (%s)" % pk)
	pk = ActorView.pick_player(p, 20.0)
	check(_near(pk["speed"], ActorView.MOVE_CLIP_MAX), "move speed clamps at MOVE_CLIP_MAX")
	check(_near(ActorView.pick_player(p, CombatData.sprint_speed())["speed"], 1.6), "sprint plays the run clip at 1.6")
	pk = ActorView.pick_player(p, 1.0)
	check(pk["logical"] == "move" and _near(pk["speed"], 0.5), "slow move clamps at 0.5")
	pk = ActorView.pick_player(p, 0.1)
	check(pk["logical"] == "idle", "drift below the threshold is idle")
	p["flash"] = 4
	pk = ActorView.pick_player(p, 5.0)
	check(pk["logical"] == "hurt" and pk["mode"] == "seek" and _near(pk["t"], 0.5), "flash picks hurt, seeked (%s)" % pk)
	p["flash"] = 8
	check(_near(ActorView.pick_player(p)["t"], 0.0), "hurt starts at 0 on the first flash frame")
	var V: Dictionary = CombatData.VERBS["pulse"]
	p["action"] = {"verb": "pulse", "frame": V["startup"], "dir": Vector2(0, 1), "hit_ids": []}
	pk = ActorView.pick_player(p, 5.0)
	check(pk["logical"] == "pulse" and pk["mode"] == "seek", "an action beats hurt and move (%s)" % pk)
	check(_near(pk["t"], ActorView.HIT_FRACTION["shoot"]), "pulse is at its hit pose on the last startup frame")
	p["action"] = {"verb": "katana", "frame": 0, "dir": Vector2(0, 1), "hit_ids": []}
	check(ActorView.pick_player(p)["logical"] == "katana", "katana action picks katana")
	p["dash_frames"] = CombatData.DASH["frames"] / 2
	pk = ActorView.pick_player(p, 18.0)
	check(pk["logical"] == "dash" and pk["mode"] == "seek" and _near(pk["t"], 0.5), "a dash beats an action (%s)" % pk)
	p["hp"] = 0.0
	pk = ActorView.pick_player(p, 18.0)
	check(pk["logical"] == "down" and pk["mode"] == "hold", "a dead Clay holds down above everything (%s)" % pk)


func _enemy_dict(role: String, state: String, frame: int) -> Dictionary:
	return {"role": role, "alive": state != "defeated", "state": state, "state_frame": frame,
		"stagger_frames": 20, "hp": 10.0, "max_hp": 10.0}


func test_actor_pick_enemy() -> void:
	var pk := ActorView.pick_enemy(_enemy_dict("bruiser", "idle", 3))
	check(pk["logical"] == "idle" and pk["mode"] == "loop", "idle picks idle")
	for s in ["pursue", "return"]:
		pk = ActorView.pick_enemy(_enemy_dict("bruiser", s, 3))
		check(pk["logical"] == "move" and pk["mode"] == "loop" and pk["speed"] >= 0.5 and pk["speed"] <= 1.5, "%s picks move (%s)" % [s, pk])
	pk = ActorView.pick_enemy(_enemy_dict("bruiser", "defeated", 0))
	check(pk["logical"] == "down" and pk["mode"] == "hold", "dead picks down hold")
	pk = ActorView.pick_enemy(_enemy_dict("swarm", "stagger", 10))
	check(pk["logical"] == "stagger" and pk["mode"] == "seek" and _near(pk["t"], 0.5), "stagger seeks by its frames (%s)" % pk)
	for role in CombatData.ROLES:
		if CombatData.is_boss_role(role):
			continue  # M3-9: no clips; pick_enemy gives them idle (checked in test_boss_kit_contract)
		var R: Dictionary = CombatData.ROLES[role]
		var wclip := ActorView.clip_for("char." + role, "windup")
		pk = ActorView.pick_enemy(_enemy_dict(role, "windup", R["windup"]))
		check(pk["logical"] == "windup" and _near(pk["t"], ActorView.hit_fraction(wclip)),
			"%s windup ends exactly on the %s hit pose (%s)" % [role, wclip, pk])
		var aclip := ActorView.clip_for("char." + role, "attack")
		pk = ActorView.pick_enemy(_enemy_dict(role, "attack", 0))
		check(pk["logical"] == "attack" and _near(pk["t"], ActorView.hit_fraction(aclip)), "%s attack starts on its hit pose" % role)
		pk = ActorView.pick_enemy(_enemy_dict(role, "recover", R["recover"]))
		check(pk["logical"] == "attack" and _near(pk["t"], 1.0), "%s recover ends the attack clip" % role)
		var inside := true
		var last_attack := -1.0
		var first_recover := -1.0
		for s in ["windup", "attack", "recover", "stagger"]:
			var n: int = {"windup": R["windup"], "attack": R["active"], "recover": R["recover"], "stagger": 20}[s]
			for f in n + 1:
				var t: float = ActorView.pick_enemy(_enemy_dict(role, s, f))["t"]
				inside = inside and t >= 0.0 and t <= 1.0
				if s == "attack" and f == n:
					last_attack = t
				if s == "recover" and f == 0:
					first_recover = t
		check(inside, "%s: t stays in 0..1 for every frame of every state" % role)
		check(_near(last_attack, first_recover), "%s: recover continues where attack ended" % role)


func test_action_fraction_monotonic() -> void:
	for verb in CombatData.VERBS:
		var V: Dictionary = CombatData.VERBS[verb]
		var h := ActorView.hit_fraction(ActorView.clip_for("char.clay", verb))
		var total: int = V["startup"] + V["active"] + V["recovery"]
		var prev := -1.0
		var mono := true
		for f in total + 1:
			var t := ActorView.action_fraction(f, V["startup"], V["active"], V["recovery"], h)
			mono = mono and t >= prev and t >= 0.0 and t <= 1.0
			prev = t
		check(mono, "%s: t never goes backwards" % verb)
		check(_near(ActorView.action_fraction(V["startup"], V["startup"], V["active"], V["recovery"], h), h), "%s: hit pose on the last startup frame" % verb)
		check(_near(ActorView.action_fraction(total, V["startup"], V["active"], V["recovery"], h), 1.0), "%s: clip ends on the last frame" % verb)
	check(_near(ActorView.action_fraction(0, 0, 2, 4, 0.3), 0.3), "zero startup starts on the hit pose")


func test_character_table_complete() -> void:
	for role in CombatData.ROLES:
		# M3-9: the Warden and the pylons are built by BossKit (test_boss_kit_contract).
		if role != "drifter" and not CombatData.is_boss_role(role):
			check(AssetTable.CHARACTERS.has("char." + role), "char.%s has a CHARACTERS entry" % role)
	check(AssetTable.CHARACTERS.has("char.clay"), "Clay has a CHARACTERS entry")
	for role in AssetTable.CHARACTERS:
		var C: Dictionary = AssetTable.CHARACTERS[role]
		var model := String(C["model"])
		check(AssetTable.MODELS.has(model), "%s: model %s is in MODELS" % [role, model])
		if not AssetTable.MODELS.has(model):
			continue
		var inst: Node = load(AssetTable.path("model", model)).instantiate()
		var ap := _find_player(inst)
		var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		for key in C["anims"]:
			var clip := AssetTable.animation(model, String(C["anims"][key]))
			check(clip != "" and ap != null and ap.has_animation(clip), "%s: %s -> %s exists" % [role, key, clip])
		for acc in C["accessories"]:
			check(CharacterKit.ACCESSORIES.has(acc), "%s: accessory %s is known" % [role, acc])
			if CharacterKit.ACCESSORIES.has(acc):
				var bone := String(CharacterKit.ACCESSORIES[acc]["bone"])
				check(sk.find_bone(bone) >= 0, "%s: bone %s exists in %s" % [role, bone, model])
		# People (M2-4) have no ring: "" there, a palette name everywhere else.
		var ring_ok := String(C["ring"]) == "" if CharacterKit.is_person(role) else Palette.BY_NAME.has(String(C["ring"]))
		check(Palette.BY_NAME.has(String(C["tint"])) and ring_ok, "%s: tint and ring are palette names" % role)
		inst.free()
	for acc in CharacterKit.ACCESSORIES:
		var n := CharacterKit.build_accessory(acc)
		check(n != null and _has_mesh(n), "accessory %s builds meshes" % acc)
		if n:
			n.free()


func test_character_meets_actor_contract() -> void:
	for role in ["char.clay", "char.bruiser", "char.sniper", "char.swarm", "char.hacker", "char.stalker"]:
		var v := ActorView.create(role)
		check(v != null and v.anim != null, "%s is rigged (%s)" % [role, v])
		if v == null:
			continue
		check(v.get_node_or_null("Body") is Node3D, "%s has Body" % role)
		var flash = v.get_meta("flash_materials", null)
		check(flash is Array and not flash.is_empty() and flash[0] is StandardMaterial3D, "%s has flash_materials" % role)
		check(v.get_node_or_null("Ring") != null, "%s has Ring" % role)
		if role == "char.clay":
			check(v.get_node_or_null("Body/Gun") != null and v.get_node_or_null("Body/Blade") != null, "clay keeps Body/Gun and Body/Blade")
			v.show_weapon(true)
			check(not v.weapon_visible("pulse") and v.weapon_visible("katana"), "katana shows, gun hides")
			v.show_weapon(false)
			check(v.weapon_visible("pulse") and not v.weapon_visible("katana"), "gun shows, katana hides")
		else:
			var tele := v.get_node_or_null("Telegraph")
			check(tele is MeshInstance3D and tele.material_override != null, "%s has Telegraph with own material" % role)
			check(v.get_node_or_null("Bar/Fill") != null, "%s has Bar/Fill" % role)
		var hidden_kit := true
		for ba in v.find_children("*", "BoneAttachment3D", true, false):
			if not String(ba.name).begins_with("Acc_"):
				for m in ba.get_children():
					if m is MeshInstance3D:
						hidden_kit = hidden_kit and not m.visible
		check(hidden_kit, "%s: the kit's fantasy weapons are hidden" % role)
		var w := ActorView.create(role)
		check(w.get_meta("flash_materials")[0] != flash[0], "%s: two instances never share a flash material" % role)
		w.free()
		v.free()
	var big := ActorView.create("char.bruiser")
	var small := ActorView.create("char.swarm")
	check(merged_aabb(big.get_node("Body")).size.y > merged_aabb(small.get_node("Body")).size.y * 1.5, "bruiser stands well over the swarm")
	big.free()
	small.free()


func test_view_never_writes_sim() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	c.enemies[0]["state"] = "windup"
	c.enemies[1]["alive"] = false
	c.player["action"] = {"verb": "katana", "frame": 3, "dir": Vector2(1, 0), "hit_ids": []}
	var before := JSON.stringify(c.to_save())
	var p_before := var_to_str(c.player)
	ActorView.pick_player(c.player, 3.0)
	for e in c.enemies:
		ActorView.pick_enemy(e)
	check(JSON.stringify(c.to_save()) == before and var_to_str(c.player) == p_before, "picking never changes the simulation")
	w["story"].free()


func test_fallback_when_model_missing() -> void:
	var v := ActorView.create("char.drifter")
	check(v != null and v.anim == null, "the Drifter stays a primitive with no AnimationPlayer")
	check(v.get_node_or_null("Body") != null and v.get_node_or_null("Telegraph") != null, "fallback keeps the contract")
	v.apply({"logical": "idle", "mode": "loop", "t": 0.0, "speed": 1.0}, 0.016)
	v.apply(ActorView.pick_enemy(_enemy_dict("drifter", "windup", 5)), 0.016)
	check(true, "apply on a fallback view does not error")
	v.free()
	check(ActorView.create("char.nobody") == null, "an unknown role gives null")


## apply() really drives the AnimationPlayer: a seek is exact and does not advance,
## a hold sits on the last frame, a loop runs on its own clock and wraps.
func test_actor_view_poses_in_tree() -> void:
	var v := ActorView.create("char.bruiser")
	get_root().add_child(v)
	v.apply({"logical": "windup", "mode": "seek", "t": 0.5, "speed": 1.0}, 0.016)
	var clip := AssetTable.animation("char.model.barbarian", "smash")
	check(v.anim.assigned_animation == clip, "windup plays the smash clip (%s)" % v.anim.assigned_animation)
	var len := v.anim.get_animation(clip).length
	check(_near(v.anim.current_animation_position, 0.5 * len, 0.01), "seek lands at t * length")
	v.apply({"logical": "windup", "mode": "seek", "t": 0.5, "speed": 1.0}, 0.5)
	check(_near(v.anim.current_animation_position, 0.5 * len, 0.01), "a seeked clip does not advance on its own")
	v.apply({"logical": "down", "mode": "hold", "t": 0.0, "speed": 1.0}, 0.016)
	var die := AssetTable.animation("char.model.barbarian", "die")
	check(v.anim.assigned_animation == die and _near(v.anim.current_animation_position, v.anim.get_animation(die).length, 0.01), "down holds the last frame")
	v.apply({"logical": "idle", "mode": "loop", "t": 0.0, "speed": 1.0}, 0.016)
	check(v.anim.assigned_animation == AssetTable.animation("char.model.barbarian", "idle"), "idle loops")
	var start := v.anim.current_animation_position
	v.apply({"logical": "idle", "mode": "loop", "t": 0.0, "speed": 1.0}, 0.3)
	check(not _near(v.anim.current_animation_position, start, 0.01), "a loop advances by itself")
	v.apply({"logical": "idle", "mode": "loop", "t": 0.0, "speed": 1.0}, 2.0)
	check(v.anim.current_animation_position < v.anim.get_animation(v.anim.assigned_animation).length, "a loop wraps")
	v.queue_free()


# --- shader set (M1-5) ---------------------------------------------------------------

func _shader_source(name: String) -> String:
	var text := FileAccess.get_file_as_string(MaterialLibrary.SHADER_DIR + name + ".gdshader")
	var inc := RegEx.new()
	inc.compile('#include "(res://[^"]+)"')
	var out := text
	var seen := {}
	var queue: Array = [text]
	while not queue.is_empty():
		var src: String = queue.pop_back()
		for m in inc.search_all(src):
			var path := m.get_string(1)
			if seen.has(path):
				continue
			seen[path] = true
			var more := FileAccess.get_file_as_string(path)
			out += "\n" + more
			queue.append(more)
	return out


func _shader_materials() -> Array:
	var out: Array = []
	for name in MaterialLibrary.SURFACES:
		out.append(MaterialLibrary.surface(name, Palette.LAMP_LIGHT))
	out.append(MaterialLibrary.neon(Palette.CYAN, 2.2))
	out.append(MaterialLibrary.grimy(Palette.CONTAINER_RUST, 0.7))
	out.append(MaterialLibrary.grimy(Palette.FACADE, 0.8, 0.5, "brick", {"mode": "grid", "glow": 1.0, "lit": 0.3, "size": Vector2(1.0, 0.9), "warm": "MOOD_HELIX_LAMP"}, 0.4))
	var patterned := AssetTable.spawn("building.block_c")
	MaterialLibrary.restyle(patterned, "city_night", 1)
	out.append(_first_override(patterned))
	patterned.free()
	out.append(MaterialLibrary.fog_card(Palette.LAMP_LIGHT, 0.2))
	out.append(MaterialLibrary.light_shaft(Palette.LAMP_LIGHT, "cards", 3.4))
	out.append(MaterialLibrary.backdrop())
	out.append(MaterialLibrary.glitch_overlay("CYAN", false))  # M3-7
	var kit := AssetTable.spawn("building.block_a")
	out.append(_first_override(kit))
	kit.free()
	return out


func test_shader_set_loads() -> void:
	for name in MaterialLibrary.SHADERS:
		var sh := MaterialLibrary.shader(name)
		check(sh != null and sh.code.contains("shader_type spatial"), "shader %s loads" % name)
		check(sh == MaterialLibrary.shader(name), "shader %s is loaded once" % name)
		if name.ends_with("_fade"):
			check(MaterialLibrary.SHADERS.has(name.trim_suffix("_fade")), "%s has its opaque twin" % name)
			check(_shader_source(name).contains("#define FADE"), "%s writes alpha" % name)
	var files := MaterialLibrary.shader_files()
	check(files.size() == MaterialLibrary.SHADERS.size() + MaterialLibrary.SHADER_INCLUDES.size(), "shader_files lists shaders and includes")
	for path in files:
		check(FileAccess.file_exists(path), "%s exists" % path)
	var inc := RegEx.new()
	inc.compile('#include "res://assets/materials/shaders/(\\w+)\\.gdshaderinc"')
	for name in MaterialLibrary.SHADERS:
		for m in inc.search_all(_shader_source(name)):
			check(MaterialLibrary.SHADER_INCLUDES.has(m.get_string(1)), "%s: include %s is listed in SHADER_INCLUDES" % [name, m.get_string(1)])
	check(MaterialLibrary.shader("no_such_shader") == null, "an unknown shader is null, not a crash")
	check(MaterialLibrary.shader_material("fog_card", {"density": 0.5}).get_shader_parameter("density") == 0.5, "shader_material sets parameters")


func test_shader_params_are_uniforms() -> void:
	# The headless renderer compiles nothing, so a misspelt parameter would be
	# silently ignored on a real GPU. Every name the library sets must be declared.
	var seen := {}
	for mat in _shader_materials():
		check(mat is ShaderMaterial, "library material is a ShaderMaterial")
		if not (mat is ShaderMaterial):
			continue
		var name := String(mat.get_meta("wg_shader", ""))
		seen[name] = true
		var src := _shader_source(name)
		var keys: Array = mat.get_meta("wg_params", [])
		check(not keys.is_empty(), "%s material sets parameters" % name)
		for k in keys:
			var re := RegEx.new()
			re.compile("uniform\\s+\\w+\\s+%s\\b" % k)
			check(re.search(src) != null, "%s declares uniform %s" % [name, k])
	for name in MaterialLibrary.SHADERS:
		if not name.ends_with("_fade"):
			check(seen.has(name), "shader %s is used by a library builder" % name)
	for name in MaterialLibrary.SURFACES:
		check(Palette.BY_NAME.has(String(MaterialLibrary.SURFACES[name]["base"])), "surface %s names a palette colour" % name)
	for mode in ["cards", "volumetric"]:
		check(MaterialLibrary.SHAFT_STRENGTH.has(mode), "shaft strength for light_shafts = %s" % mode)
	for id in QualityPresets.PRESETS:
		check(MaterialLibrary.SHAFT_STRENGTH.has(String(QualityPresets.PRESETS[id]["light_shafts"])), "%s light_shafts mode is known" % id)


func test_wet_surfaces_shared() -> void:
	var a := MaterialLibrary.surface("street", Palette.MOOD_ROW_LAMP)
	check(a == MaterialLibrary.surface("street", Palette.MOOD_ROW_LAMP), "one street material per lamp colour")
	check(a != MaterialLibrary.surface("street", Palette.MOOD_ARCADE_LAMP), "another zone's lamp is another material")
	check(a != MaterialLibrary.surface("water", Palette.MOOD_ROW_LAMP), "water is its own material")
	check((a.get_shader_parameter("reflect_color") as Color).is_equal_approx(Palette.MOOD_ROW_LAMP), "puddles pick up the zone's lamp colour")
	check(float(MaterialLibrary.surface("water", Palette.CYAN).get_shader_parameter("puddle_amount")) == 1.0, "water is all puddle")
	check(float(a.get_shader_parameter("rough_wet")) < float(a.get_shader_parameter("rough_dry")), "puddles are smoother than dry road")
	var dir: Vector2 = a.get_shader_parameter("streak_dir")
	var away := Iso.screen_to_tile_dir(Vector2(0, -1))
	check(dir.normalized().dot(away) > 0.99, "streaks run away from the camera")
	check(MaterialLibrary.fog_card(Palette.CYAN, 0.2) == MaterialLibrary.fog_card(Palette.CYAN, 0.2), "mist sheets share a material")
	check(MaterialLibrary.neon(Palette.CYAN, 2.2) != MaterialLibrary.neon(Palette.CYAN, 2.2), "sign lights are fresh copies (they fade)")


func test_shader_fade_twins() -> void:
	for mat in [MaterialLibrary.neon(Palette.MAGENTA, 2.2), MaterialLibrary.grimy(Palette.CONTAINER_TEAL, 0.7)]:
		var base := String(mat.get_meta("wg_shader"))
		check(not MaterialLibrary.is_faded(mat), "%s starts opaque" % base)
		MaterialLibrary.set_fade(mat, true, 0.25)
		check(MaterialLibrary.is_faded(mat) and mat.shader == MaterialLibrary.shader(base + "_fade"), "%s fades on its twin shader" % base)
		check(is_equal_approx(float(mat.get_shader_parameter("fade_alpha")), 0.25), "%s takes the alpha" % base)
		MaterialLibrary.set_fade(mat, true, 0.25)
		check(mat.shader == MaterialLibrary.shader(base + "_fade"), "%s: fading twice is the same as once" % base)
		MaterialLibrary.set_fade(mat, false, 0.25)
		check(not MaterialLibrary.is_faded(mat) and mat.shader == MaterialLibrary.shader(base), "%s comes back opaque" % base)
	var std := MaterialLibrary.unique("facade")
	MaterialLibrary.set_fade(std, true, 0.25)
	check(MaterialLibrary.is_faded(std) and is_equal_approx(std.albedo_color.a, 0.25), "standard materials still fade")
	MaterialLibrary.set_fade(std, false, 0.25)
	check(not MaterialLibrary.is_faded(std) and is_equal_approx(std.albedo_color.a, 1.0), "and come back")
	# A shared kit material is never faded itself: the camera gets a cached twin.
	var kit := AssetTable.spawn("building.block_a")
	var shared := _first_override(kit)
	var twin := MaterialLibrary.faded(shared, 0.25)
	check(twin != shared and MaterialLibrary.is_faded(twin) and not MaterialLibrary.is_faded(shared), "the twin fades, the shared kit material does not")
	check(MaterialLibrary.atlas_of(twin) == MaterialLibrary.atlas_of(shared) and MaterialLibrary.atlas_of(shared) != null, "the twin keeps the atlas")
	check(float(shared.get_shader_parameter("grime_amount")) > 0.0, "city kit pieces are grimy")
	kit.free()
	var ground := MaterialLibrary.surface("street", Palette.CYAN)
	MaterialLibrary.set_fade(ground, true, 0.25)
	check(not MaterialLibrary.is_faded(ground), "a shader with no twin is left alone")


func test_zone_view_wet_mist_and_shafts() -> void:
	var r := Region.downtown()
	var deck := QualityPresets.get_preset("deck")
	var pc := QualityPresets.get_preset("pc")
	for zone in r.zone_ids():
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		while not zv.build_step(1000):
			pass
		var lay := r.layout(zone)
		var want := MaterialLibrary.surface(String(ZoneView.ZONE_SURFACE.get(zone, "street")), zv.lamp_color())
		var ground := zv.find_children("Ground*", "MeshInstance3D", false, false)
		var all_wet := not ground.is_empty()
		for g in ground:
			all_wet = all_wet and g.material_override == want
		check(all_wet, "%s: every ground plane is the zone's wet surface (%d)" % [zone, ground.size()])
		for w in zv.find_children("Water*", "MeshInstance3D", false, false):
			check(w.material_override == MaterialLibrary.surface("water", zv.lamp_color()), "%s: canal water uses the water surface" % zone)
		var lamps: int = lay.get("street_lights", []).size()
		var extra := 4 if zone == "the_stacks" else 0  # the yard's work lights
		check(zv.shafts.size() == lamps + extra, "%s: one shaft per lamp (%d)" % [zone, zv.shafts.size()])
		var water_cards := 0
		for c in zv.fog_cards:
			if is_equal_approx(c.position.y, ZoneView.MIST_WATER_Y):
				water_cards += 1
		check(zv.fog_cards.size() == water_cards + (lamps + 1) / 2, "%s: a mist sheet under every second lamp (%d)" % [zone, zv.fog_cards.size()])
		if not lay.get("water", []).is_empty():
			check(water_cards >= lay["water"].size() and is_equal_approx(zv.fog_cards[0].position.y, ZoneView.MIST_WATER_Y), "%s: canal mist comes first, so the cap keeps it" % zone)
		zv.apply_quality(deck)
		var shown := 0
		for c in zv.fog_cards:
			shown += 1 if c.visible else 0
		check(shown == mini(int(deck["fog_cards"]), zv.fog_cards.size()), "%s: Deck caps mist sheets (%d shown)" % [zone, shown])
		var s0: MeshInstance3D = zv.shafts[0]
		var deck_mat := s0.material_override
		check(deck_mat == MaterialLibrary.light_shaft(s0.get_meta("shaft_color"), "cards", float(s0.get_meta("shaft_height"))), "%s: Deck shafts are the cards kind" % zone)
		check((s0.get_meta("shaft_color") as Color).is_equal_approx(zv.lamp_color()), "%s: shafts take the lamp colour" % zone)
		zv.apply_quality(pc)
		check(s0.material_override != deck_mat and float(s0.material_override.get_shader_parameter("strength")) < float(deck_mat.get_shader_parameter("strength")), "%s: PC shafts are fainter (volumetric fog does the work)" % zone)
		zv.free()
	check(int(deck["fog_cards"]) < int(pc["fog_cards"]), "Deck draws fewer mist sheets than PC")


func test_backdrop_under_the_map() -> void:
	var r := Region.downtown()
	var rv := RegionView.new()
	rv.setup(r)
	var deep := rv.find_child("Backdrop", false, false) as MeshInstance3D
	check(deep != null and deep.material_override == MaterialLibrary.backdrop(), "the region has one backdrop on the backdrop shader")
	var plane := deep.mesh as PlaneMesh
	var size := Vector2(r.size())
	check(plane.size.x >= size.x + 2.0 * RegionView.BACKDROP_MARGIN and plane.size.y >= size.y + 2.0 * RegionView.BACKDROP_MARGIN, "it reaches well past every edge")
	check(deep.position.y < ZoneView.WATER_Y and is_equal_approx(deep.position.x, size.x * 0.5), "it lies under the canal bed, centred on the map")
	rv.free()
	var w := make_world()
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(DistrictData.DOWNTOWN, w["combat"], w["story"], rig)
	check(view.find_child("Backdrop", false, false) != null, "the slice street has the backdrop too")
	view.apply_quality(QualityPresets.get_preset("pc"))
	check(int(MaterialLibrary.backdrop().get_shader_parameter("layers")) == int(QualityPresets.PRESETS["pc"]["backdrop_layers"]), "PC draws its backdrop layers")
	view.apply_quality(QualityPresets.get_preset("deck"))
	check(int(MaterialLibrary.backdrop().get_shader_parameter("layers")) == int(QualityPresets.PRESETS["deck"]["backdrop_layers"]), "Deck draws fewer")
	MaterialLibrary.set_backdrop_layers(99)
	check(int(MaterialLibrary.backdrop().get_shader_parameter("layers")) == 4, "layers clamp to what the shader loops over")
	MaterialLibrary.set_backdrop_layers(2)
	view.free()
	rig.free()


func test_reduced_motion_stops_shaders() -> void:
	MaterialLibrary.set_motion(false)
	check(MaterialLibrary.motion == 0.0, "reduced motion zeroes the motion global")
	MaterialLibrary.set_motion(true)
	check(MaterialLibrary.motion == 1.0, "and normal motion restores it")
	MaterialLibrary.set_wet(7.0)
	check(MaterialLibrary.wet == 1.0, "wetness clamps to 1")
	MaterialLibrary.set_wet(0.0)
	check(MaterialLibrary.wet == 0.0, "and can be dry")
	MaterialLibrary.set_wet(1.0)
	check(_shader_source("wet_street").contains("global uniform float wg_wet"), "the street reads the wetness global")
	# Every animated shader must scale its clock by the global, or the setting lies.
	for name in MaterialLibrary.SHADERS:
		var src := _shader_source(name)
		if src.contains("TIME"):
			check(src.contains("global uniform float wg_motion"), "%s animates, so it reads wg_motion" % name)


func test_shader_effects_never_touch_budgets() -> void:
	# Mist and shafts are not lights and not occluders: they may not enter the
	# light budget or carry a collider the camera ray could hit.
	var r := Region.downtown()
	var zv := ZoneView.new()
	zv.setup(r, "neon_arcade", SEED)
	while not zv.build_step(1000):
		pass
	var pictures: Array = []
	pictures.append_array(zv.fog_cards)
	pictures.append_array(zv.shafts)
	for n: MeshInstance3D in pictures:
		check(n.get_child_count() == 0 and n.find_children("*", "CollisionShape3D", true, false).is_empty() and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s is only a picture" % n.name)
	for l in zv.budget_lights:
		check(not pictures.has(l.get_parent()), "no light hangs off a mist sheet or a shaft")
	var before := zv.budget_lights.size()
	zv.apply_quality(QualityPresets.get_preset("deck"))
	check(zv.budget_lights.size() == before, "applying quality never changes the light list")
	zv.free()


# --- difficulty and Clay's health (M1-13) -------------------------------------------

func test_difficulty_data_shape() -> void:
	var ids: Array = CombatData.DIFFICULTY.keys()
	ids.sort()
	var order: Array = CombatData.DIFFICULTY_ORDER.duplicate()
	order.sort()
	var labels: Array = CombatData.DIFFICULTY_LABELS.keys()
	labels.sort()
	check(ids == ["hard", "normal", "story"] and order == ids and labels == ids, "the three tables hold the same three ids")
	check(CombatData.DIFFICULTY_ORDER == ["story", "normal", "hard"], "menu order is story, normal, hard")
	check(CombatData.is_difficulty(CombatData.DIFFICULTY_DEFAULT) and CombatData.DIFFICULTY_DEFAULT == "normal", "default is normal")
	for id in CombatData.DIFFICULTY:
		var row: Dictionary = CombatData.DIFFICULTY[id]
		var keys: Array = row.keys()
		keys.sort()
		check(keys == ["attack_tokens", "damage_taken_mult", "hints", "windup_mult"], "%s has exactly the four keys (%s)" % [id, keys])
		check(row["damage_taken_mult"] >= CombatData.DAMAGE_TAKEN_MULT_MIN and row["damage_taken_mult"] <= CombatData.DAMAGE_TAKEN_MULT_MAX, "%s damage mult inside the clamp" % id)
		check(int(row["attack_tokens"]) >= 1, "%s allows at least one attacker" % id)
	var n: Dictionary = CombatData.DIFFICULTY["normal"]
	check(n["damage_taken_mult"] == 1.0 and n["attack_tokens"] == CombatData.ATTACK_TOKENS and n["windup_mult"] == 1.0, "normal is the untuned game")
	check(CombatData.difficulty("nope") == n, "unknown id reads the normal row")
	check(CombatData.is_difficulty("hard") and not CombatData.is_difficulty("brutal"), "is_difficulty")
	check(CombatData.cycle_difficulty("hard", 1) == "story" and CombatData.cycle_difficulty("story", -1) == "hard", "cycle wraps both ways")
	check(CombatData.cycle_difficulty("normal", 1) == "hard" and CombatData.cycle_difficulty("nope", 1) == "hard", "cycle steps, unknown starts from the default")
	var hps: Array = []
	for st in 5:
		hps.append(CombatData.max_hp_for(st))
	check(hps == [100.0, 150.0, 200.0, 250.0, 300.0], "max hp per step (%s)" % [hps])
	check(CombatData.max_hp_for(-1) == 100.0 and CombatData.max_hp_for(9) == 300.0, "steps clamp")


func test_windup_scales_with_floor() -> void:
	for role in CombatData.ROLES:
		if CombatData.is_boss_role(role):
			continue  # M3-9: the Warden's telegraphs are boss_windup's (test_boss_data_shape); a pylon never attacks
		var s := CombatData.windup_for(role, "story")
		var nm := CombatData.windup_for(role, "normal")
		var h := CombatData.windup_for(role, "hard")
		check(s > nm and nm > h and h >= CombatData.WINDUP_FLOOR, "%s windup %d > %d > %d >= floor" % [role, s, nm, h])
		check(nm == int(CombatData.ROLES[role]["windup"]), "%s normal windup is the role's number" % role)
	check(CombatData.windup_for("bruiser", "story") == 45 and CombatData.windup_for("bruiser", "hard") == 31, "bruiser 45 / 36 / 31")
	check(CombatData.windup_for("swarm", "story") == 23 and CombatData.windup_for("swarm", "hard") == 15, "swarm 23 / 18 / 15")


func test_difficulty_scales_damage() -> void:
	var losses: Array = []
	for id in ["story", "normal", "hard"]:
		var w := make_world()
		var c: CombatSystem = w["combat"]
		c.set_tuning(id, 0)
		var hp0: float = c.player["hp"]
		c._hurt_player(20.0)
		losses.append(snappedf(hp0 - c.player["hp"], 0.001))
		if id == "hard":
			c.player["hp"] = 100.0
			c.player["iframes"] = 0
			c.player["damage_taken_mult"] = 2.0
			c._hurt_player(20.0)
			check(is_equal_approx(100.0 - c.player["hp"], 40.0), "hard x 2.0 clamps to 2.0 (lost %s)" % (100.0 - c.player["hp"]))
		if id == "story":
			c.player["hp"] = 100.0
			c.player["damage_taken_mult"] = 0.25
			c._hurt_player(20.0)
			check(is_equal_approx(100.0 - c.player["hp"], 5.0), "story x 0.25 clamps to 0.25 (lost %s)" % (100.0 - c.player["hp"]))
		w["story"].free()
	check(losses == [12.0, 20.0, 28.0], "20 damage costs 12 / 20 / 28 (%s)" % [losses])


func test_attack_tokens_per_difficulty() -> void:
	for id in CombatData.DIFFICULTY_ORDER:
		var w := make_world()
		var c: CombatSystem = w["combat"]
		c.set_tuning(id, 0)
		c.player["pos"] = Vector2(14.5, 12.5)
		var ring := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7)]
		var i := 0
		for e in c.enemies:
			if e["role"] == "drifter" or i >= ring.size():
				e["alive"] = false
				continue
			e["pos"] = c.player["pos"] + ring[i] * 0.9
			e["aggro"] = true
			c._set_state(e, "pursue")
			e["state_frame"] = CombatData.MIN_DWELL
			i += 1
		c.player["hp"] = 100000.0
		c.player["max_hp"] = 100000.0
		var worst := 0
		for f in 300:
			c.step({})
			worst = maxi(worst, c.tokens_in_use())
		var cap: int = CombatData.DIFFICULTY[id]["attack_tokens"]
		check(c.attack_tokens() == cap, "%s reports %d tokens" % [id, cap])
		check(worst <= cap, "%s: never more than %d committed attackers (saw %d)" % [id, cap, worst])
		if id == "hard":
			check(worst == 3, "hard reaches three attackers (saw %d)" % worst)
		w["story"].free()


func test_windup_in_progress_keeps_frames() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	c.player["hp"] = 100000.0
	c.player["max_hp"] = 100000.0
	check(e.has("windup_frames"), "a spawned enemy carries windup_frames")
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL
	var guard := 0
	while e["state"] != "windup" and guard < 200:
		c.step({})
		guard += 1
	check(e["state"] == "windup" and e["windup_frames"] == 36, "normal windup is 36 frames (%s)" % e.get("windup_frames"))
	c.set_tuning("hard", 0)
	var n := 0
	while e["state"] == "windup" and n < 200:
		c.step({})
		n += 1
	check(e["state"] == "attack" and n == 36, "a running windup keeps the frames it started with (%d)" % n)
	guard = 0
	while e["state"] != "windup" and guard < 400:
		c.step({})
		guard += 1
	check(e["state"] == "windup" and e["windup_frames"] == 31, "the next windup is hard's 31 (%s)" % e.get("windup_frames"))
	w["story"].free()


func test_health_steps_keep_fraction() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	c.player["hp"] = 50.0
	c.set_tuning("normal", 2)
	check(c.player["max_hp"] == 200.0 and is_equal_approx(c.player["hp"], 100.0), "+100%% keeps half (%s of %s)" % [c.player["hp"], c.player["max_hp"]])
	c.set_tuning("normal", 0)
	check(c.player["max_hp"] == 100.0 and is_equal_approx(c.player["hp"], 50.0), "back to standard keeps half")
	c.player["hp"] = 0.4
	c.set_tuning("normal", 4)
	c.set_tuning("normal", 0)
	check(c.player["hp"] >= 1.0, "a change never leaves Clay under 1 hp (%s)" % c.player["hp"])
	c.player["hp"] = 0.0
	c.set_tuning("normal", 3)
	check(c.player["hp"] == 0.0, "a dead Clay stays down through a change")
	c.set_tuning("story", 3)
	c.setup(w["grid"], Vector2(14.5, 12.5))
	check(c.player["max_hp"] == 250.0 and c.player["hp"] == 250.0, "setup starts at the tuned max (%s)" % c.player["max_hp"])
	check(c.difficulty == "story" and c.health_steps == 3, "setup keeps the tuning")
	c.set_tuning("brutal", 9)
	check(c.difficulty == CombatData.DIFFICULTY_DEFAULT and c.health_steps == CombatData.HEALTH_STEPS_MAX, "unknown id -> default, steps clamp")
	var lone := CombatSystem.new()
	lone.set_tuning("hard", 1)
	check(lone.player.is_empty() and lone.difficulty == "hard", "tuning before setup only stores")
	w["story"].free()


func test_save_keeps_hp_fraction() -> void:
	var a := make_world()
	var ca: CombatSystem = a["combat"]
	ca.set_tuning("normal", 4)
	ca.player["hp"] = 150.0
	var data := ca.to_save()
	check(is_equal_approx(float(data["player"]["hp_frac"]), 0.5), "the save carries the fraction")
	var b := make_world()
	var cb: CombatSystem = b["combat"]
	cb.apply_save(data)
	check(is_equal_approx(cb.player["hp"], 50.0), "loaded at standard health: 50 of 100 (%s)" % cb.player["hp"])
	var old := data.duplicate(true)
	old["player"].erase("hp_frac")
	old["player"]["hp"] = 70.0
	var c := make_world()
	c["combat"].apply_save(old)
	check(is_equal_approx(c["combat"].player["hp"], 70.0), "a save without hp_frac loads by absolute hp")
	var text := JSON.stringify(data)
	check(not text.contains("difficulty") and not text.contains("health_steps"), "the save holds no tuning")
	for x in [a, b, c]:
		x["story"].free()


func test_settings_difficulty_roundtrip() -> void:
	var path := "user://test_settings.json"
	_remove(path)
	var s := SettingsStore.new()
	s.path = path
	s.load_settings()
	check(s.get_value("difficulty") == "normal" and s.get_value("health_steps") == 0, "defaults normal / 0")
	s.set_value("difficulty", "hard")
	s.set_value("health_steps", 3)
	var s2 := SettingsStore.new()
	s2.path = path
	s2.load_settings()
	check(s2.get_value("difficulty") == "hard" and s2.get_value("health_steps") == 3, "both survive a new store")
	s2.set_value("difficulty", "brutal")
	check(s2.get_value("difficulty") == "hard", "unknown difficulty ignored")
	s2.set_value("health_steps", 9)
	check(s2.get_value("health_steps") == 4, "9 clamps to 4")
	s2.set_value("health_steps", 3.0)
	check(typeof(s2.get_value("health_steps")) == TYPE_INT and s2.get_value("health_steps") == 3, "3.0 reads back as int 3")
	s2.set_value("health_steps", 2.5)
	check(s2.get_value("health_steps") == 3, "a fractional step is ignored")
	var s3 := SettingsStore.new()
	s3.path = path
	s3.load_settings()
	check(typeof(s3.get_value("health_steps")) == TYPE_INT and s3.get_value("health_steps") == 3, "JSON float comes back an int")
	_remove(path)
	s.free()
	s2.free()
	s3.free()


func test_pause_menu_difficulty_rows() -> void:
	# M4-2: the same presses, on the Settings page.
	for id in CombatData.DIFFICULTY_ORDER:
		check(SettingsMenu.row_label("difficulty", {"difficulty": id}).contains(CombatData.DIFFICULTY_LABELS[id]), "difficulty label names %s" % id)
	check(SettingsMenu.row_label("health", {"health_steps": 1}).contains("+50%"), "health label shows +50%")
	check(SettingsMenu.health_label(0) == "Standard" and SettingsMenu.health_label(2) == "+100%", "health_label")
	var m := SettingsMenu.new()
	var got := []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.open({"difficulty": "normal", "health_steps": 0, "quality": "deck", "reduced_motion": false})
	m.handle_action("right")
	check(got.size() == 1 and got[0] == ["difficulty", "hard"], "right on difficulty asks for hard (%s)" % [got])
	m.handle_action("down")
	m.handle_action("right")
	check(got.size() == 2 and got[1] == ["health_steps", 1], "right on health asks for step 1 (%s)" % [got])
	m.free()
	var m2 := SettingsMenu.new()
	var got2 := []
	m2.setting_changed.connect(func(k, v): got2.append([k, v]))
	m2.open({"difficulty": "normal", "health_steps": 0}, 1.0, "health")
	m2.handle_action("left")
	check(got2.size() == 1 and got2[0] == ["health_steps", 4], "left from Standard wraps to +200%% (%s)" % [got2])
	m2.free()


func test_hud_hp_bar_width() -> void:
	check(is_equal_approx(Hud.hp_bar_width(100.0), 260.0), "260 px at 100 hp")
	check(is_equal_approx(Hud.hp_bar_width(300.0), 390.0), "390 px at 300 hp")
	var last := 0.0
	var mono := true
	for st in 5:
		var wv := Hud.hp_bar_width(CombatData.max_hp_for(st))
		mono = mono and wv > last
		last = wv
	check(mono, "bar grows with every step")


func test_view_reads_windup_frames() -> void:
	var wclip := ActorView.clip_for("char.bruiser", "windup")
	var hit := ActorView.hit_fraction(wclip)
	var inside := true
	for f in 46:
		var e := _enemy_dict("bruiser", "windup", f)
		e["windup_frames"] = 45
		var t: float = ActorView.pick_enemy(e)["t"]
		inside = inside and t >= 0.0 and t <= 1.0
		if f == 45:
			check(_near(t, hit), "a 45-frame windup ends on the hit pose (%s vs %s)" % [t, hit])
		if f == 36:
			check(t < hit, "frame 36 of 45 is not yet the hit pose")
	check(inside, "t stays in 0..1 for a long windup")
	check(CombatSystem.windup_frames_of({"role": "sniper"}) == 45 and CombatSystem.windup_frames_of({"role": "sniper", "windup_frames": 38}) == 38, "windup_frames_of falls back to the role")


func test_bot_finishes_each_difficulty() -> void:
	for id in CombatData.DIFFICULTY_ORDER:
		for seed in [SEED, "BOT-3"]:
			var r := BotRunner.run_headless(seed, {"difficulty": id})
			print("  BOT difficulty=%s %s" % [id, _bot_line(r)])
			check(r["result"] == "done", "bot finishes %s on %s (%s)" % [seed, id, _bot_line(r)])
			check(r["difficulty"] == id and r["replay"]["difficulty"] == id, "result names the level")
	# The plain sweep rarely takes a hit; a clear-all run does, so the level must show in its state.
	# M3-7: with the Hack the clear-all bot is no longer hit on this seed, so this
	# check runs it without the Hack (it is about the runner passing the level on).
	var hashes := {}
	for id in ["story", "hard"]:
		var r := BotRunner.run_headless(SEED, {"difficulty": id, "clear_all": true, "use_hack": false})
		print("  BOT clear difficulty=%s %s" % [id, _bot_line(r)])
		check(r["result"] == "done", "clear-all bot finishes on %s (%s)" % [id, r["result"]])
		hashes[id] = r["state_hash"]
	check(hashes["story"] != hashes["hard"], "the level reaches the simulation through the runner")


func test_replay_carries_tuning() -> void:
	var rec := BotRunner.run_headless(SEED, {"difficulty": "hard", "health_steps": 2})
	var rep: Dictionary = rec["replay"]
	check(rep.get("difficulty") == "hard" and int(rep.get("health_steps", -1)) == 2, "replay header carries both (%s, %s)" % [rep.get("difficulty"), rep.get("health_steps")])
	var back := BotRunner.run_headless("ignored", {"replay": rep})
	check(back["result"] == "done" and back["state_hash"] == rec["state_hash"], "the replay reproduces a hard run (%s)" % back["result"])
	check(back["difficulty"] == "hard" and back["health_steps"] == 2, "the replay's tuning wins over options")
	var bare := rep.duplicate()
	bare.erase("difficulty")
	bare.erase("health_steps")
	var plain := BotRunner.run_headless("ignored", {"replay": bare})
	check(plain["result"] != "" and plain["difficulty"] == "normal" and plain["health_steps"] == 0, "a replay without the keys plays as normal / 0 (%s)" % plain["result"])


func _tuned_world(id: String, steps: int) -> Dictionary:
	var grid := WorldGrid.new()
	grid.build(DistrictData.DOWNTOWN)
	var story := StoryDirector.new()
	story.generate(SEED, DistrictData.DOWNTOWN)
	var combat := CombatSystem.new()
	combat.set_tuning(id, steps)
	combat.setup(grid, Iso.cell_center(DistrictData.DOWNTOWN["player_spawn"]))
	combat.spawn_roster(story.rng, DistrictData.DOWNTOWN["enemy_candidates"])
	var enemies: Array = []
	for e in combat.enemies:
		enemies.append([e["id"], e["role"], e["home"], e["hp"]])
	var ev: Array = []
	for e in story.evidence:
		ev.append([e["id"], e["cell"]])
	var drops: Array = []
	for e in combat.enemies:
		drops.append([e["id"], CombatData.drop_for(combat.drop_salt, e["id"], e["role"])])
	story.free()
	return {"enemies": enemies, "evidence": ev, "drops": drops}


func test_tuning_never_changes_the_world() -> void:
	var base := _tuned_world("normal", 0)
	for t in [["story", 0], ["hard", 0], ["normal", 4], ["story", 4]]:
		var w := _tuned_world(t[0], t[1])
		check(w["enemies"] == base["enemies"], "%s / %d: same enemies, homes and hp" % t)
		check(w["evidence"] == base["evidence"], "%s / %d: same evidence cells" % t)
		check(w["drops"] == base["drops"], "%s / %d: same drops" % t)


# --- particles and feedback (M1-7) ----------------------------------------------------

func _collect_hits(c: CombatSystem) -> Array:
	var hits: Array = []
	c.hit_landed.connect(func(pos, dir, kind, lethal): hits.append({"pos": pos, "dir": dir, "kind": kind, "lethal": lethal}))
	return hits


func test_hit_signals_match_damage() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	var hits := _collect_hits(c)
	c.player["weapon"] = "katana"
	c.player["facing"] = Vector2(1, 0)
	var at: Vector2 = e["pos"]
	c.step({"attack": true})
	run(c, 40)
	check(hits.size() == 1, "a connecting katana swing emits hit_landed once (%d)" % hits.size())
	if hits.size() == 1:
		check(hits[0]["kind"] == "katana" and not hits[0]["lethal"], "kind katana, not lethal (%s)" % hits[0])
		check(hits[0]["pos"].distance_to(at) < 0.01, "pos is the enemy's position at the hit")
		check(hits[0]["dir"].distance_to(Vector2(1, 0)) < 0.01, "dir is the swing direction")
	w["story"].free()

	w = duel("swarm", Vector2(3, 0))
	c = w["combat"]
	e = w["enemy"]
	e["hp"] = 1.0
	hits = _collect_hits(c)
	for i in 60:
		c.step({"attack": true})
		if not e["alive"]:
			break
	check(not e["alive"], "the pulse kills the weakened drone")
	check(hits.size() == 1 and hits[0]["kind"] == "pulse" and hits[0]["lethal"], "one lethal pulse hit (%s)" % [hits])
	w["story"].free()

	w = duel("bruiser", Vector2(1.0, 0))
	c = w["combat"]
	e = w["enemy"]
	hits = _collect_hits(c)
	e["aggro"] = true
	c._set_state(e, "windup")
	e["attack_dir"] = Vector2(-1, 0)
	e["state_frame"] = CombatData.ROLES["bruiser"]["windup"] - 2
	c.step({"dash": true, "move": Vector2(0, 1)})
	run(c, 8)
	check(c.player["hp"] == c.player["max_hp"] and hits.is_empty(), "a hit absorbed by i-frames emits nothing (%d)" % hits.size())
	w["story"].free()

	w = duel("bruiser", Vector2(1.0, 0))
	c = w["combat"]
	e = w["enemy"]
	hits = _collect_hits(c)
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL
	var hurt := [0]
	c.player_hurt.connect(func(_a): hurt[0] += 1)
	run(c, 120)
	var melee := hits.filter(func(h): return h["kind"] == "enemy_melee")
	check(hurt[0] > 0 and melee.size() == hurt[0], "one enemy_melee per landed blow (%d / %d)" % [melee.size(), hurt[0]])
	if not melee.is_empty():
		check(melee[0]["pos"].distance_to(c.player["pos"]) < 1.0, "enemy hits are placed on Clay")
	w["story"].free()


func _shoot_reasons(pos: Vector2, facing: Vector2, enemy_at: Variant) -> Array:
	var w := duel("swarm", Vector2(3, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	if enemy_at == null:
		e["alive"] = false
	else:
		e["pos"] = enemy_at
	c.player["pos"] = pos
	c.player["facing"] = facing
	var out: Array = []
	c.projectile_ended.connect(func(p, d, reason): out.append([reason, p, d]))
	c.step({"attack": true})
	run(c, 80)
	w["story"].free()
	return out


func test_projectile_end_reasons() -> void:
	var r := _shoot_reasons(Vector2(12.5, 12.5), Vector2(0, -1), null)  # building F is two tiles north
	check(r.size() == 1 and r[0][0] == "wall", "a shot into a building ends on wall (%s)" % [r])
	r = _shoot_reasons(Vector2(1.5, 14.5), Vector2(1, 0), null)  # row 14 is open for 30 tiles
	check(r.size() == 1 and r[0][0] == "expired", "a free shot ends on expired (%s)" % [r])
	if r.size() == 1:
		var reach: float = CombatData.VERBS["pulse"]["projectile_speed"] * CombatData.VERBS["pulse"]["projectile_frames"] / CombatData.FPS
		check(absf(r[0][1].x - (1.5 + 0.4 + reach)) < 0.5, "it expires at the end of its range (%.2f)" % r[0][1].x)
	r = _shoot_reasons(Vector2(14.5, 12.5), Vector2(1, 0), Vector2(17.5, 12.5))
	check(r.size() == 1 and r[0][0] == "hit", "a shot that hits ends on hit (%s)" % [r])


## A fixed 600-tick fight: walk at the pack, swing, shoot, dash.
func _scripted_fight(listen: bool, with_audio := false) -> String:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var log: Array = []
	var audio: AudioDirector = null
	if with_audio:  # M4-3: a director bound and synced every tick changes nothing
		audio = AudioDirector.new()
		audio.setup(true)
		audio.bind(c)
	if listen:
		c.hit_landed.connect(func(a, b, k, l): log.append([a, b, k, l]))
		c.projectile_ended.connect(func(a, b, r): log.append([a, b, r]))
		c.shot_fired.connect(func(o): log.append(o))
		c.impact.connect(func(s): log.append(s))
		c.player_hurt.connect(func(a): log.append(a))
		c.enemy_defeated.connect(func(i, x, cr): log.append(i))
		c.player_died.connect(func(): log.append("died"))
	c.player["pos"] = Vector2(22.5, 14.5)
	for e in c.enemies:
		if e["role"] != "drifter":
			e["pos"] = c.player["pos"] + Vector2(2.5, 0).rotated(e["index"] * 0.8)
			if not w["grid"].is_walkable_point(e["pos"]):
				e["pos"] = e["home"]
	for t in 600:
		var inp := {"move": Vector2(cos(t * 0.05), sin(t * 0.07)).normalized()}
		inp["attack"] = t % 17 == 0
		inp["dash"] = t % 97 == 50
		inp["swap"] = t % 150 == 75
		c.step(inp)
		if audio != null:
			audio.sync(1.0 / 60.0, {"listener": c.player["pos"], "yaw": Iso.YAW_DEG, "zone": "", "inside": false,
				"wet": 1.0, "katana": c.player["weapon"] == "katana", "screen": "", "drones": []})
	if listen:
		check(log.size() > 10, "the scripted fight emits signals (%d)" % log.size())
	if audio != null:
		check(not audio.log.is_empty(), "the director heard the fight (%s)" % audio.report())
		audio.free()
	var out := JSON.stringify(c.to_save())
	w["story"].free()
	return out


func test_signals_do_not_change_sim() -> void:
	check(_scripted_fight(true) == _scripted_fight(false), "listening to every signal changes nothing")
	check(_scripted_fight(false, true) == _scripted_fight(false), "an AudioDirector bound and synced changes nothing (M4-3)")
	# M4-3: a director that makes players plays on the headless Dummy driver without an error.
	var loud := AudioDirector.new()
	root.add_child(loud)
	loud.setup(false)
	check(loud.play("ui.accept") >= 0 and loud.play_at("hit.pulse", Vector2.ZERO) >= 0, "a real director plays on the Dummy driver")
	loud.free()
	# Hashes recorded with M1-15 (to_save() gained "pickups"; the tick counts did not move).
	var r := BotRunner.run_headless(SEED)
	# Re-recorded with M3-7 (the bot hacks): 635 -> 664 and 776 -> 784 ticks.
	check(r["state_hash"] == 2520760332 and r["ticks"] == 664, "the default bot run is unchanged (%d, %d)" % [r["state_hash"], r["ticks"]])
	r = BotRunner.run_headless("BOT-3")
	check(r["state_hash"] == 2756931013 and r["ticks"] == 784, "BOT-3 is unchanged (%d, %d)" % [r["state_hash"], r["ticks"]])


func test_fx_pool_is_fixed() -> void:
	var pool := FxPool.new()
	pool.setup(1.0, false)
	var expected := 0
	for k in FxLibrary.EFFECTS:
		expected += int(FxLibrary.EFFECTS[k]["pool"])
	check(expected == 68, "the table adds up to 68 emitters (%d)" % expected)  # 51 + spark_hack 4 + burn_tick 8 (M3-7) + nova_burst 2 + pylon_break 3 (M3-9)
	check(pool.total_nodes() == expected, "setup builds every emitter (%d)" % pool.total_nodes())
	var names: Array = FxLibrary.EFFECTS.keys()
	for i in 1000:
		pool.play(names[i % names.size()], Vector3(i % 7, 0, i % 5), Vector3.UP, Palette.RED)
	check(pool.total_nodes() == expected, "1000 plays allocate nothing (%d)" % pool.total_nodes())
	var size := pool.pool_size("spark_katana")
	var start := pool.next_index("spark_katana")
	for i in size:
		pool.play("spark_katana", Vector3.ZERO)
	check(pool.next_index("spark_katana") == start, "the index wraps after pool_size plays")
	pool.play("no_such_effect", Vector3.ZERO)
	check(pool.total_nodes() == expected, "an unknown effect is ignored")
	var flashes := 0
	for n in pool.find_children("Flash", "OmniLight3D", true, false):
		flashes += 1
	var low := FxPool.new()
	low.setup(0.5, true)
	var low_flashes := low.find_children("Flash", "OmniLight3D", true, false).size()
	check(low_flashes < flashes and low_flashes == 12, "the Deck budget keeps flashes on muzzle_pulse and spark_katana only (%d)" % low_flashes)
	pool.free()
	low.free()


func test_fx_scale() -> void:
	var a: CPUParticles3D = FxLibrary.build("spark_pulse", 0.5)
	check(a.amount == 5, "half scale halves the amount (%d)" % a.amount)
	var b: CPUParticles3D = FxLibrary.build("spark_pulse", 0.01)
	check(b.amount == 1, "never fewer than one particle (%d)" % b.amount)
	check(a.one_shot and is_equal_approx(a.explosiveness, 1.0) and not a.local_coords and not a.emitting, "one-shot burst in world space, idle until played")
	check(a.get_node_or_null("Flash") is OmniLight3D, "a lit effect carries its Flash light")
	var c: CPUParticles3D = FxLibrary.build("spark_wall", 1.0)
	check(c.get_node_or_null("Flash") == null, "an unlit effect has none")
	c.free()
	a.free()
	b.free()


func test_fx_definitions_complete() -> void:
	var keys: Array = FxLibrary.EFFECTS["spark_pulse"].keys()
	keys.sort()
	for name in FxLibrary.EFFECTS:
		var d: Dictionary = FxLibrary.EFFECTS[name]
		var k: Array = d.keys()
		k.sort()
		check(k == keys, "%s has the shared key set" % name)
		check(d["color"] == "ROLE" or Palette.BY_NAME.has(d["color"]), "%s colour %s is a palette name" % [name, d["color"]])
		check(int(d["pool"]) >= 1 and int(d["pool"]) <= 16, "%s pool size 1..16" % name)
	check(Palette.BY_NAME.has("RAIN") and Palette.BY_NAME.has("STEAM"), "rain and steam colours are named")


func test_steam_vents_on_street() -> void:
	var grid := WorldGrid.new()
	grid.build(DistrictData.DOWNTOWN)
	var vents: Array = DistrictData.DOWNTOWN["steam_vents"]
	check(vents.size() == 6, "six vents on the slice street")
	for v in vents:
		var blocked := 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not grid.is_walkable(v + d):
				blocked += 1
		check(grid.is_walkable(v) and blocked >= 1, "vent %s is street against a building" % v)


## M1-17: every zone has a few vents, each a street tile with exactly one wall,
## on its north or west side (a south or east face, the faces the camera sees),
## clear of sites, landmarks, doors, gates and lights, inside the particle budget.
func test_region_steam_vents() -> void:
	var r := Region.downtown()
	var keep := {}  # cell -> how many keep-clear entries name it; a vent names itself once
	for c in ZoneDressing.keep_clear_cells(r):
		keep[c] = int(keep.get(c, 0)) + 1
	var total := 0
	for id in r.zone_ids():
		var vents: Array = r.layout(id).get("steam_vents", [])
		check(vents.size() >= 1 and vents.size() <= ZoneView.MAX_VENTS, "%s: 1 to %d vents (%d)" % [id, ZoneView.MAX_VENTS, vents.size()])
		total += vents.size()
		var seen := {}
		for v in vents:
			check(r.zone_rect(id).has_point(v) and r.zone_at(v) == id, "%s: vent %s is in the zone" % [id, v])
			var side := ZoneDressing.wall_side(r, v)
			check(side == Vector2i(0, -1) or side == Vector2i(-1, 0), "%s: vent %s is street against a south or east face (%s)" % [id, v, side])
			check(int(keep.get(v, 0)) == 1, "%s: vent %s is not on a site, landmark, door, gate or lamp" % [id, v])
			check(not seen.has(v), "%s: vent %s listed once" % [id, v])
			seen[v] = true
	check(total <= ZoneView.MAX_VENTS * r.zone_ids().size(), "region vents inside the budget (%d)" % total)
	check(r.as_district().get("steam_vents", []).is_empty(), "the region's vents live with their zones, not in the whole-map weather")
	# Props keep clear of vents (ZoneDressing).
	var clear := ZoneDressing.keep_clear_cells(r)
	for v in r.layout("neon_arcade")["steam_vents"]:
		check(clear.has(v), "props keep clear of vent %s" % v)


func test_zone_view_steam() -> void:
	var r := Region.downtown()
	var zv := ZoneView.new()
	zv.setup(r, "neon_arcade", SEED)
	while not zv.build_step(1000):
		pass
	var vents: Array = r.layout("neon_arcade")["steam_vents"]
	check(zv.steam.size() == vents.size(), "one steam column per vent (%d)" % zv.steam.size())
	var where := {}
	for s in zv.steam:
		where[Iso.cell_of(Iso.to_tile(s.position))] = true
		check(s.get_parent() == zv, "the column belongs to the zone, so it is freed with it")
		check(s.emitting and not s.one_shot, "steam is continuous")
	for v in vents:
		check(where.has(v), "a column stands on vent %s" % v)
	zv.apply_quality({"particles_scale": 0.5})
	check(zv.steam[0].amount == FxLibrary.scaled_amount(int(FxLibrary.STEAM["amount"]), 0.5), "Deck scale halves the steam (%d)" % zv.steam[0].amount)
	zv.apply_quality({"particles_scale": 1.0})
	check(zv.steam[0].amount == int(FxLibrary.STEAM["amount"]), "PC scale (%d)" % zv.steam[0].amount)
	zv.free()


func test_weather_rain_and_steam() -> void:
	MaterialLibrary.set_wet(0.0)
	var wx := Weather.new()
	wx.setup(DistrictData.DOWNTOWN, 0.5)
	check(wx.rain.amount == 450, "rain is 900 x scale (%d)" % wx.rain.amount)
	check(wx.rain.emitting and not wx.rain.one_shot and not wx.rain.local_coords, "rain is continuous, world space")
	check(wx.rain.preprocess >= 1.0, "rain is already falling on the first frame")
	check(wx.steam.size() == DistrictData.DOWNTOWN["steam_vents"].size(), "one steam column per vent")
	check(wx.steam[0].amount == 7, "steam is 14 x scale (%d)" % wx.steam[0].amount)
	check(is_equal_approx(MaterialLibrary.wet, 1.0), "weather makes the street wet")
	wx.follow(Vector3(10, 0, 20))
	check(wx.rain.position.is_equal_approx(Vector3(10, 12, 20)), "the rain box sits 12 units over the focus")
	wx.set_reduced_motion(true)
	check(wx.rain.amount == 225, "reduced motion halves the rain (%d)" % wx.rain.amount)
	wx.set_reduced_motion(false)
	check(wx.rain.amount == 450, "and restores it")
	wx.free()
	var region_wx := Weather.new()
	region_wx.setup({}, 1.0)
	check(region_wx.rain.amount == 900 and region_wx.steam.is_empty(), "a map without vents still rains")
	region_wx.free()


func _fx_view() -> Dictionary:
	var w := make_world()
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(DistrictData.DOWNTOWN, w["combat"], w["story"], rig)
	w["view"] = view
	w["rig"] = rig
	return w


func _free_view(w: Dictionary) -> void:
	w["view"].free()
	w["rig"].free()
	w["story"].free()


func test_view_wires_fx() -> void:
	var w := _fx_view()
	var view: WorldView3D = w["view"]
	var c: CombatSystem = w["combat"]
	check(view.fx != null and view.fx.total_nodes() == 68, "the view owns a full pool")  # 51 + 12 (M3-7) + 5 (M3-9)
	check(view.weather != null and view.weather.steam.size() == 6, "the view owns the weather")
	var before := {}
	for k in FxLibrary.EFFECTS:
		before[k] = view.fx.plays(k)
	var e: Dictionary = c.enemies[0]
	c.hit_landed.emit(e["pos"], Vector2(1, 0), "katana", false)
	c.hit_landed.emit(e["pos"], Vector2(1, 0), "pulse", false)
	c.hit_landed.emit(c.player["pos"], Vector2(-1, 0), "enemy_melee", false)
	c.projectile_ended.emit(Vector2(3, 3), Vector2(1, 0), "wall")
	c.projectile_ended.emit(Vector2(3, 3), Vector2(1, 0), "expired")
	c.enemy_defeated.emit(e["id"], 0, 0)
	for k in ["spark_katana", "spark_pulse", "hurt_burst", "spark_wall", "defeat_burst"]:
		check(view.fx.plays(k) == before[k] + 1, "%s played once" % k)
	var ev: ActorView = view.enemy_views[e["id"]]
	check(ev.get_meta("lean", 0.0) > 0.9, "a katana hit starts the lean")
	var save := JSON.stringify(c.to_save())
	c.player["dash_frames"] = 0
	view.sync(0.016)
	c.player["dash_frames"] = 5
	c.player["dash_dir"] = Vector2(1, 0)
	view.sync(0.016)
	view.sync(0.016)
	check(view.fx.plays("dash_trail") == before["dash_trail"] + 1, "a dash start plays the trail once")
	c.player["dash_frames"] = 0
	check(JSON.stringify(c.to_save()) == save, "handlers and sync leave the simulation alone")
	# A real shot: the muzzle flash sits at the new projectile.
	var mp := view.fx.plays("muzzle_pulse")
	c._spawn_projectile("player", c.player["pos"], Vector2(1, 0), 10.0, 1.0, 10, 0.2)
	check(view.fx.plays("muzzle_pulse") == mp + 1, "a player shot flashes the muzzle")
	var me := view.fx.plays("muzzle_enemy")
	c._spawn_projectile("enemy", e["pos"], Vector2(1, 0), 10.0, 1.0, 10, 0.2)
	check(view.fx.plays("muzzle_enemy") == me + 1, "an enemy shot flashes its muzzle")
	_free_view(w)


func test_katana_trail_reveal() -> void:
	var V: Dictionary = CombatData.VERBS["katana"]
	var s: int = V["startup"]
	var act: int = V["active"]
	check(WorldView3D.trail_segments(s, s, act) == 0, "nothing before the first active frame")
	check(WorldView3D.trail_segments(s + 1, s, act) == int(ceil(8.0 / act)), "the first active frame reveals ceil(8/active)")
	check(WorldView3D.trail_segments(s + act, s, act) == 8, "the last active frame shows the whole fan")
	check(WorldView3D.trail_segments(s + act + 3, s, act) == 8, "the fan stays whole as it fades")
	var w := _fx_view()
	var view: WorldView3D = w["view"]
	var c: CombatSystem = w["combat"]
	c.player["action"] = {"verb": "katana", "frame": s + act, "dir": Vector2(1, 0), "hit_ids": []}
	view.sync(0.016)
	check(view.katana_trail.visible, "the trail shows on an active frame")
	c.player["action"] = {}
	for i in 4:
		view.sync(0.016)
		check(view.katana_trail.visible, "the trail lingers for 4 frames (%d)" % i)
	view.sync(0.016)
	check(not view.katana_trail.visible, "then it is gone")
	_free_view(w)


func test_fx_reduced_motion() -> void:
	var w := _fx_view()
	var view: WorldView3D = w["view"]
	var c: CombatSystem = w["combat"]
	var e: Dictionary = c.enemies[0]
	var ev: ActorView = view.enemy_views[e["id"]]
	e["flash"] = 6
	view.sync(0.0)
	var body: Node3D = ev.get_node("Body")
	check(_near(body.scale.x, 1.12, 0.01), "a fresh hit punches the body to 1.12 (%.3f)" % body.scale.x)
	c.hit_landed.emit(e["pos"], Vector2(1, 0), "katana", false)
	view.sync(0.0)
	var tilt := body.transform.basis.y.angle_to(Vector3.UP)
	check(_near(tilt, 0.35, 0.02), "a fresh katana hit leans the body 0.35 rad (%.3f)" % tilt)
	check(body.transform.basis.y.x > 0.0, "the lean is away from the hit (+x)")
	view.sync(0.1)
	check(_near(body.transform.basis.y.angle_to(Vector3.UP), 0.35 * 0.5, 0.02), "the lean decays at 5 per second")
	view.set_reduced_motion(true)
	c.hit_landed.emit(e["pos"], Vector2(1, 0), "katana", false)
	view.sync(0.0)
	check(_near(body.scale.x, 1.0, 0.001), "reduced motion: no punch")
	check(_near(body.transform.basis.y.angle_to(Vector3.UP), 0.0, 0.001), "reduced motion: no lean")
	check(not view.fx.flashes_enabled, "reduced motion: no flash lights")
	check(view.weather.rain.amount == int(round(900 * view.weather.particles_scale * 0.5)), "reduced motion: half the rain")
	_free_view(w)


# --- M1-8: encounters across the region ------------------------------------------

## A generation-2 world built the way main.gd and the bot build one.
func make_region_world(seed: String = SEED, beat: int = Region.OPEN_ALL) -> Dictionary:
	var w := Region.world_for(2)
	if beat != Region.OPEN_ALL:
		w["region"].apply_beat(beat)
	var story := StoryDirector.new()
	story.generate(seed, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	w["story"] = story
	w["combat"] = combat
	return w


func _roster_signature(c: CombatSystem) -> String:
	var out: Array = []
	for e in c.enemies:
		out.append([e["id"], e["home"].x, e["home"].y])
	return JSON.stringify(out)


func test_zone_rosters_fit() -> void:
	var r := Region.downtown()
	var total := 0
	check(CombatData.ZONE_ROSTERS.size() == r.zone_ids().size(), "one roster per zone, no more")
	for id in r.zone_ids():
		check(CombatData.ZONE_ROSTERS.has(id), "%s has a roster" % id)
		var roster: Array = CombatData.ZONE_ROSTERS.get(id, [])
		check(roster.size() <= r.sites("encounter_sites", id).size(), "%s uses at most its %d sites" % [id, r.sites("encounter_sites", id).size()])
		var drifters := 0
		for tok in roster:
			check(CombatData.ROLES.has(tok) or tok == "swarm_pack", "%s: %s is a role or a pack" % [id, tok])
			if tok == "drifter":
				drifters += 1
			total += CombatData.SWARM_PACK_OFFSETS.size() if tok == "swarm_pack" else 1
		check(drifters == 1, "%s has exactly one Drifter" % id)
	check(total == 56, "56 enemies in the region (%d)" % total)
	check(CombatData.SWARM_PACK_OFFSETS.size() == 3, "a pack is three Swarm")


func test_spawn_region_determinism() -> void:
	var a := make_region_world("SPAWN-A")
	var b := make_region_world("SPAWN-A")
	var ca: CombatSystem = a["combat"]
	check(_roster_signature(ca) == _roster_signature(b["combat"]), "same seed, same ids, homes and order")
	var differs := false
	for i in 6:
		var o := make_region_world("SPAWN-%d" % i)
		if _roster_signature(o["combat"]) != _roster_signature(ca):
			differs = true
		o["story"].free()
	check(differs, "other seeds move the rosters")
	# M3-9: the 56 street enemies, then the boss room's eight (in their own grid).
	check(ca.enemies.size() == 56 + 8, "56 street enemies and the boss room's 8 spawned (%d)" % ca.enemies.size())
	check(ca.region == a["region"], "the combat system knows its region")
	var seen := {}
	var r: Region = a["region"]
	for i in ca.enemies.size():
		var e: Dictionary = ca.enemies[i]
		check(not seen.has(e["id"]), "id %s is unique" % e["id"])
		seen[e["id"]] = true
		check(String(e["id"]).begins_with(String(e["zone"]) + "/e"), "id %s starts with its zone" % e["id"])
		check(CombatSystem.is_room_enemy(e) == (i >= 56), "%s: the room's enemies come last" % e["id"])
		if not CombatSystem.is_room_enemy(e):
			check(e["zone"] == r.zone_of(e["home"]), "%s lives in its home zone" % e["id"])
		check(int(e["index"]) == i, "%s keeps its index" % e["id"])
		check(int(e["windup_frames"]) == int(CombatData.ROLES[e["role"]]["windup"]), "%s starts with the role's telegraph" % e["id"])
	check(ca.enemies[0]["id"] == "precinct_row/e00_drifter", "ids read zone/eNN_role (%s)" % ca.enemies[0]["id"])
	a["story"].free()
	b["story"].free()


func test_swarm_packs() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var r: Region = w["region"]
	var swarm := 0
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e):
			continue  # M3-9: the boss room's enemies are on its own grid (test_boss_data_shape)
		check(w["grid"].is_walkable_point(e["home"], CombatData.ENEMY_RADIUS), "%s stands on a walkable point" % e["id"])
		for o in c.enemies:
			if not is_same(o, e) and not CombatSystem.is_room_enemy(o):
				check(o["home"] != e["home"], "%s and %s do not share a spot" % [e["id"], o["id"]])
		if e["role"] != "swarm":
			continue
		swarm += 1
		var near := INF
		for cell in r.sites("encounter_sites", e["zone"]):
			near = minf(near, e["home"].distance_to(Iso.cell_center(cell)))
		check(near <= 1.0, "%s is within a tile of its site (%.2f)" % [e["id"], near])
	var packs := 0
	for id in CombatData.ZONE_ROSTERS:
		packs += CombatData.ZONE_ROSTERS[id].count("swarm_pack")
	check(swarm == packs * 3, "every pack is three Swarm (%d)" % swarm)
	w["story"].free()


func test_region_enemies_reachable_and_safe() -> void:
	for i in 10:
		var w := make_region_world("SAFE-%d" % i)
		var c: CombatSystem = w["combat"]
		var spawn: Vector2 = c.player["pos"]
		for e in c.enemies:
			if CombatSystem.is_room_enemy(e):
				continue  # M3-9: on the boss room's own grid (test_boss_data_shape checks those points)
			check(spawn.distance_to(e["home"]) >= 12.0, "%s starts 12+ tiles from the spawn" % e["id"])
			check(w["grid"].is_walkable_point(e["home"], CombatData.ENEMY_RADIUS), "%s starts on a walkable point" % e["id"])
			check(not w["grid"].find_path(spawn, e["home"]).is_empty(), "%s is reachable with every gate open" % e["id"])
		var hurt := [false]
		c.player_hurt.connect(func(_a): hurt[0] = true)
		run(c, 600)
		check(not hurt[0], "standing at the spawn for 10 s is safe (SAFE-%d)" % i)
		w["story"].free()


func test_region_closed_gate_blocks_aggro() -> void:
	for beat in [1, Region.OPEN_ALL]:
		var w := make_region_world(SEED, beat)
		var c: CombatSystem = w["combat"]
		var sniper = null
		for e in c.enemies:
			if e["role"] == "sniper" and sniper == null:
				sniper = e
			else:
				e["alive"] = false
		c.player["pos"] = Vector2(50.5, 85.5)  # Row side of row_arcade (x 52..53)
		sniper["pos"] = Vector2(54.5, 85.5)  # Arcade side, 4 tiles away
		sniper["home"] = sniper["pos"]
		check(w["grid"].is_walkable_point(c.player["pos"]) and w["grid"].is_walkable_point(sniper["pos"], CombatData.ENEMY_RADIUS), "both stand on the street")
		var ever := false
		for t in 300:
			c.step({})
			ever = ever or sniper["aggro"]
		if beat == 1:
			check(w["region"].is_gate_open("row_arcade") == false and not ever, "a closed gate hides Clay from a Sniper 4 tiles away")
		else:
			check(ever, "with the gate open the same Sniper aggroes (the check bites)")
		w["story"].free()


func test_tiering_changes_nothing() -> void:
	for seed in ["TIER-0", "TIER-1", "TIER-2"]:
		var a := make_region_world(seed)
		var ca: CombatSystem = a["combat"]
		check(ca.tiering, "tiering is on by default")
		ca.step({})
		check(ca.last_stepped < 56 and ca.last_stepped > 0, "tick 1 at spawn steps fewer than 56 enemies (%d)" % ca.last_stepped)
		a["story"].free()
		a = make_region_world(seed)
		ca = a["combat"]
		var bot := BotPlayer.new(ca, a["grid"], a["story"], {"clear_all": true})
		var ra := BotRunner.new()
		ra.attach(seed, a["district"], a["grid"], ca, a["story"], bot, {"clear_all": true, "max_ticks": 6000})
		var hashes: Array = []
		while ra.tick() == "":
			if ra.ticks % 600 == 0:
				hashes.append(ra.state_hash())
		hashes.append(ra.state_hash())
		var b := make_region_world(seed)
		var cb: CombatSystem = b["combat"]
		cb.tiering = false
		var rb := BotRunner.new()
		rb.attach(seed, b["district"], b["grid"], cb, b["story"], BotRunner.ReplaySource.new(ra._inputs), {"max_ticks": 6000})
		var hb: Array = []
		while rb.tick() == "":
			if rb.ticks % 600 == 0:
				hb.append(rb.state_hash())
		hb.append(rb.state_hash())
		check(hashes == hb, "%s: same inputs, same state every 600 ticks with tiering on and off (%d samples, %d ticks)" % [seed, hashes.size(), ra.ticks])
		check(ra.ticks == rb.ticks and ra.ticks > 600, "%s: both ran the same %d ticks" % [seed, ra.ticks])
		a["story"].free()
		b["story"].free()


func test_dormant_enemy_wakes() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var r: Region = w["region"]
	var target = null
	for e in c.enemies:
		if target == null and e["zone"] == "neon_arcade" and e["role"] == "bruiser":
			target = e
		else:
			e["alive"] = false
	c.player["hp"] = 1000.0
	c.player["max_hp"] = 1000.0
	c.step({})
	check(c.is_dormant(target), "an Arcade enemy is dormant while Clay is at the precinct")
	var was_dormant_far := true
	var aggro_at := -1.0
	for t in 60 * 60:
		if target["aggro"]:
			break
		var d: float = c.player["pos"].distance_to(target["pos"])
		if c.is_dormant(target) and r.active_zones(c.player["pos"]).has("neon_arcade"):
			was_dormant_far = false
		var path: Array = w["grid"].find_path(c.player["pos"], target["pos"])
		var move := Vector2.ZERO
		if path.size() > 1:
			move = (path[1] - c.player["pos"]).normalized()
		elif not path.is_empty():
			move = (path[0] - c.player["pos"]).normalized()
		c.step({"move": move})
		if target["aggro"]:
			aggro_at = d
	check(was_dormant_far, "never dormant once its zone is active")
	check(target["aggro"], "it wakes when Clay comes")
	check(aggro_at >= 0.0 and aggro_at <= float(CombatData.ROLES["bruiser"]["aggro"]) + 0.5, "inside its aggro radius (%.2f)" % aggro_at)
	check(not c.is_dormant(target), "an aggro enemy is never dormant")
	w["story"].free()


func test_zone_ledgers_roundtrip() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var r: Region = w["region"]
	var row: Dictionary = c.enemies[0]
	var stacks = null
	var arcade = null
	for e in c.enemies:
		if e["zone"] == "the_stacks" and stacks == null:
			stacks = e
		elif e["zone"] == "neon_arcade" and arcade == null:
			arcade = e
	c._defeat(row)
	c._defeat(stacks)
	arcade["hp"] = 20.0
	c.player["pos"] = Vector2(98.5, 23.5)  # the west bridge, Canal Edge
	var here := r.zone_of(c.player["pos"])
	var payload := SaveStore.pack_region(SEED, 2, "new", 10, here, c.to_save()["player"], c.zones_to_save(),
		w["story"].to_save(), {})
	var data: Dictionary = JSON.parse_string(JSON.stringify(payload))
	check(data["zones"].keys().size() == 5 and not data["zones"].has("downtown"), "five zone keys and no downtown (%s)" % [data["zones"].keys()])
	for id in r.zone_ids():
		check(data["zones"].has(id), "zone %s written" % id)
	check(data["player"]["zone"] == "canal_edge", "player.zone is where Clay stood")
	check(data["zones"]["canal_edge"]["visited"] == true, "the zone Clay stands in is visited")
	check(data["zones"]["the_stacks"]["defeated"] == [stacks["id"]], "the Stacks' ledger holds only its own id")
	var w2 := make_region_world(String(data["seed"]))
	var c2: CombatSystem = w2["combat"]
	BotRunner.apply_checkpoint(c2, {"player": data["player"], "zones": SaveStore.region_zones(data)})
	var by_id := {}
	for e in c2.enemies:
		by_id[e["id"]] = e
	for id in [row["id"], stacks["id"]]:
		check(not by_id[id]["alive"] and by_id[id]["rewarded"], "%s stays dead and rewarded" % id)
		check(c2.defeated.has(id), "%s is in the ledger" % id)
	check(is_equal_approx(by_id[arcade["id"]]["hp"], 20.0), "the hurt Arcade enemy keeps its hp")
	check(c2.player["pos"] == Vector2(98.5, 23.5), "Clay is where he was")
	check(c2.zones_to_save() == c.zones_to_save(), "the ledgers come back as they left")
	w["story"].free()
	w2["story"].free()


func test_region_dev_save_downtown_key_dropped() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var first: Dictionary = c.enemies[0]
	var data := SaveStore.empty_v2(SEED, 2, "new")
	data["zones"]["downtown"] = {"visited": true, "defeated": [first["id"]],
		"enemies": [{"id": c.enemies[1]["id"], "pos": [1.0, 1.0], "hp": 1.0, "aggro": true}]}
	check(not SaveStore.region_zones(data).has("downtown"), "region_zones drops the development key")
	c.apply_zones(SaveStore.region_zones(data))
	var calm := true
	for e in c.enemies:
		if not e["alive"] or e["hp"] != e["max_hp"] or e["aggro"] or e["pos"] != e["home"]:
			calm = false
	check(calm and c.defeated.is_empty(), "a generation-2 dev save touches no enemy")
	var gen1 := SaveStore.empty_v2(SEED, 1, "new")
	check(SaveStore.region_zones(gen1).has("downtown"), "generation 1 keeps its downtown zone")
	w["story"].free()


func test_pack_region_preserves_unknown_keys() -> void:
	var previous := SaveStore.empty_v2(SEED, 2, "new")
	previous.erase("zones")
	previous["zones"] = {
		"the_stacks": {"visited": true, "defeated": [], "enemies": [], "future_zone_key": 7},
		"clay_office": {"visited": true, "defeated": ["x"], "enemies": []},
	}
	previous["quests"]["q1"] = {"state": "open"}
	previous["future_key"] = {"kept": true}
	previous["story"]["flags"] = {"seen_rain": true}  # the beat is Story's since M2-5; flags are not yet
	previous["player"]["level_choices"] = ["grit"]
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var out := SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row", c.to_save()["player"],
		c.zones_to_save(), w["story"].to_save(), {}, previous)
	check(out["zones"]["the_stacks"].get("future_zone_key", 0) == 7, "an unknown key inside a zone survives")
	check(out["zones"]["the_stacks"]["visited"] == true, "a visited zone stays visited")
	check(out["zones"]["helix_plaza"]["visited"] == false, "an unvisited zone is written unvisited")
	check(out["zones"]["precinct_row"]["visited"] == true, "Clay's zone is visited")
	check(out["zones"].has("clay_office") and out["zones"]["clay_office"]["defeated"] == ["x"], "an interior's ledger survives")
	check(out["quests"].get("q1", {}) == {"state": "open"}, "quests survive")
	check(out.get("future_key", {}) == {"kept": true}, "unknown top-level key survives")
	# M2-4: flags.quests_started is Story's now; every other flag is kept.
	check(out["story"]["flags"].get("seen_rain") == true and out["story"]["flags"].get("quests_started") == [], "story keys Story does not write survive (%s)" % [out["story"]["flags"]])
	check(out["player"]["level_choices"] == ["grit"] and out["player"]["zone"] == "precinct_row", "player keys survive and zone is set")
	check(not previous["zones"].has("precinct_row"), "previous not mutated into")
	w["story"].free()


## M4-22: a real save file carries every flag the director writes. Until
## 2026-12-21 pack_region wrote quests_started alone, so a load forgot the
## promises, the marks, who was gone, the accusation's record and the gates.
func test_pack_region_carries_story_flags() -> void:
	var story := _quest_story()
	story.flags = {"beats_applied": 9, "gates": ["gate:the_stacks:open"], "varga_out": false, "epilogue_seen": true,
		"accusation": {"suspect": "kade", "correct": false, "supported": false, "outcome": "wrong",
			"links": {"means": "", "opportunity": "", "motive": ""}}}
	story.marks = ["want_amparo"]
	story.quests_started = ["q_test_alley"]
	story.quests = {"q_test_alley": {"state": "active", "step": 0,
		"targets": ["neon_arcade/e01_bruiser", "neon_arcade/e02_swarm"], "at": "s_clear"}}
	story.fates = {"amparo": "gone"}
	var saved := story.to_save()
	var packed: Dictionary = JSON.parse_string(JSON.stringify(SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row",
		{}, {}, saved, {}, {"save_version": 2, "story": {"flags": {"seen_rain": true, "marks": ["old"]}}})))
	var got: Dictionary = packed["story"]["flags"]
	for k in saved["flags"].keys():
		check(got.has(k) and _json_same(got[k], saved["flags"][k]), "the file carries flag %s" % k)
	check(got.get("seen_rain") == true, "a flag only the previous payload has survives")
	check(got.get("marks") == ["want_amparo"], "the director's marks win over the previous payload's")
	var back := _quest_story()
	back.apply_save(packed["story"])
	back.flags.erase("seen_rain")  # the previous payload's own flag, kept above
	check(_json_same(back.to_save(), saved), "a director loaded from the file saves the same again (%s / %s)" % [JSON.stringify(back.to_save().get("flags")), JSON.stringify(saved.get("flags"))])
	var bare := _quest_story()
	var plain := SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row", {}, {}, bare.to_save(), {}, {})
	check(plain["story"]["flags"] == {"quests_started": []}, "a director with no flags packs quests_started alone (%s)" % [plain["story"]["flags"]])
	story.free()
	back.free()
	bare.free()


## Equal as a save file holds them: JSON reads every number as a float.
func _json_same(a, b) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a))) == JSON.stringify(JSON.parse_string(JSON.stringify(b)))


func test_pack_region_carries_city() -> void:
	var zones: Array = Region.downtown().zone_ids()
	var a := LivingCity.new()
	a.setup(SEED, zones, {}, 2)
	a.raise_panic_floor(15.0)
	a.set_gate("helix_plaza", "sealed")
	a.advance(31.0)
	var packed: Dictionary = JSON.parse_string(JSON.stringify(SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row",
		{}, {}, {}, a.to_save(), {"save_version": 2, "city": {"characters": {"x": 1}}})))
	var b := LivingCity.new()
	b.setup(SEED, zones, {}, 2)
	b.apply_save(packed["city"])
	check(_json_same(b.to_save(), a.to_save()), "a city loaded from the file saves the same again")
	check(float(packed["city"].get("panic_floor", 0.0)) == a.panic_floor and a.panic_floor > 0.0, "the panic floor is in the file")
	check(packed["city"].get("gates", {}).get("helix_plaza", "") == "sealed", "the city's gates are in the file")
	check(int(packed["city"].get("characters", {}).get("x", 0)) == 1, "a city key only the previous payload has survives")
	a.free()
	b.free()


## A file written before M4-22 has no gate facts; the beats reached say which.
func test_old_save_rebuilds_gate_facts() -> void:
	var a := _bound_story()
	a.apply_save({"beat": 12, "collected": [], "facts": []})
	BeatGate.after_load(a, {"beat": 12})
	var b := _bound_story()
	b.state.beat = 12
	BeatGate.run_pending(b, null)
	check(not a.flags.get("gates", []).is_empty() and a.flags.get("gates", []) == b.flags.get("gates", []),
		"an old save gets the gate facts its beats set (%s / %s)" % [a.flags.get("gates", []), b.flags.get("gates", [])])
	check(a.flags.get("varga_out", false) == b.flags.get("varga_out", false) and a.flags.get("varga_out", false) == true, "and Varga is out after beat 11")
	check(int(a.flags["beats_applied"]) == 12, "every beat reached counts as run")
	var c := _bound_story()
	c.apply_save({"beat": 12, "collected": [], "facts": [], "flags": {"beats_applied": 12}})
	BeatGate.after_load(c, {"beat": 12, "flags": {"beats_applied": 12}})
	check(not c.flags.has("gates"), "a save that carries its own record is not touched")
	a.free()
	b.free()
	c.free()


func test_slice_unchanged() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	check(c.region == null, "the slice has no region")
	check(c.enemies.size() == 8 and c.enemies[0]["id"] == "e00_bruiser", "eight slice enemies, old ids (%s)" % c.enemies[0]["id"])
	check(not c.to_save().has("zones"), "a slice save has no zones key")
	c.step({})
	check(c.last_stepped == 8, "every slice enemy is stepped")


func test_city_has_zone_records() -> void:
	var city := LivingCity.new()
	var r := Region.downtown()
	city.setup(SEED, r.zone_ids())
	check(city.districts.size() == 5, "five zone records")
	var before: float = city.districts["precinct_row"]["threat"]
	city.on_enemy_cleared("neon_arcade")
	check(city.districts["neon_arcade"]["threat"] < before, "the Arcade's threat drops")
	check(city.districts["precinct_row"]["threat"] == before, "the Row's does not")
	var slice := LivingCity.new()
	slice.setup(SEED)
	check(slice.districts.keys() == ["downtown"], "the slice keeps one record")
	city.free()
	slice.free()


func test_main_default_version() -> void:
	check(LaunchArgs.default_version({}) == 2 and LaunchArgs.NEW_GAME_VERSION == 2, "a plain launch plays the region")
	check(LaunchArgs.default_version({"fixture": "at:arcade_court"}) == 2, "region fixtures stay on the region")
	for f in ["combat", "evidence", "lowhp", "occlusion", "demo", "pause", "kits", "kits:building", "fx", "cast", "cast:primitives"]:
		check(LaunchArgs.default_version({"fixture": f}) == 1, "--fixture=%s pins the slice" % f)
	check(LaunchArgs.default_version({"capture": "/tmp/x"}) == 1, "--capture pins the slice")
	check(LaunchArgs.version_for({"gen": "1"}) == 1 and LaunchArgs.version_for({"gen": "2", "fixture": "combat"}) == 2, "--gen wins")


func test_region_bot_death_keeps_ledger() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	# M2-5: a bound case gives the bot clues to wait for; unbound it would be done at once.
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var bot := BotPlayer.new(c, w["grid"], story)
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], c, story, bot)
	var victim: Dictionary = c.enemies[20]
	c._defeat(victim)
	runner.tick()
	c.player["hp"] = 0.0
	runner.tick()
	var again: Dictionary = c.enemies[20]
	check(runner.deaths == 1, "one death counted")
	check(not is_same(again, victim) and again["id"] == victim["id"], "the region was rebuilt, not patched")
	check(not again["alive"] and again["rewarded"] and c.defeated.has(victim["id"]), "the kill survives the retry")
	check(c.region != null and c.enemies.size() == 56 + 8, "the retry respawns the region's rosters and the boss room")
	story.free()


func test_combat_step_timing() -> void:
	for tier in [true, false]:
		var w := make_region_world()
		var c: CombatSystem = w["combat"]
		c.tiering = tier
		var t0 := Time.get_ticks_usec()
		run(c, 3600)
		var ms := float(Time.get_ticks_usec() - t0) / 3600.0 / 1000.0
		print("  TIMING combat.step at spawn, tiering %s: %.4f ms/tick" % ["on" if tier else "off", ms])
		check(ms > 0.0, "timing measured")
		w["story"].free()


func test_enemy_views_by_distance() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, w["story"], rig, w["region"])
	var ok := true
	for e in c.enemies:
		var d: float = c.player["pos"].distance_to(e["pos"])
		if (d <= Region.LOAD_MARGIN) != view.enemy_views.has(e["id"]):
			ok = false
	check(ok, "at the spawn exactly the enemies within the load margin have a view")
	check(view.enemy_views.size() < c.enemies.size(), "not all 56 are drawn at the spawn (%d)" % view.enemy_views.size())
	var row_ids: Array = view.enemy_views.keys()
	c.player["pos"] = Iso.cell_center(w["region"].landmark("container_yard")["cell"])
	view.snap_streaming()
	view.sync(0.016)
	var far_dropped := true
	for id in row_ids:
		for e in c.enemies:
			if e["id"] == id and c.player["pos"].distance_to(e["pos"]) > Region.UNLOAD_MARGIN and view.enemy_views.has(id):
				far_dropped = false
	check(far_dropped, "views beyond the unload margin are freed")
	var near_made := true
	for e in c.enemies:
		if c.player["pos"].distance_to(e["pos"]) <= Region.LOAD_MARGIN and not view.enemy_views.has(e["id"]):
			near_made = false
	check(near_made, "views within the load margin are made after a jump")
	var save := JSON.stringify(c.to_save())
	view.sync(0.016)
	check(JSON.stringify(c.to_save()) == save, "streaming views leaves the simulation alone")
	view.free()
	rig.free()
	w["story"].free()


# --- M1-16: building look pass --------------------------------------------------------

func _box_aabb(xf: Transform3D) -> AABB:
	return xf * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)


func _sample_masses(south := true, east := true) -> Array:
	return [{"rect": Rect2(-2.6, -1.8, 5.2, 3.6), "top": 5.0, "south": south, "east": east}]


func test_facade_recipes_complete() -> void:
	var r := Region.downtown()
	var rates := ["ledge", "pipe", "ac", "balcony", "blade", "awning", "door_lamp", "conduit",
		"parapet", "unit", "vent", "skylight", "solar", "bulkhead", "mast", "roof_pipe", "billboard"]
	for zone in r.zone_ids():
		check(FacadeKit.RECIPES.has(zone), "zone %s has a facade recipe" % zone)
		check(ZoneView.ZONE_VARIANTS.has(zone), "zone %s has wall looks" % zone)
	for id in FacadeKit.RECIPES:
		var rec: Dictionary = FacadeKit.RECIPES[id]
		for k in rates:
			check(rec.has(k) and float(rec[k]) >= 0.0 and float(rec[k]) <= 1.0, "%s: rate %s is in 0..1" % [id, k])
		check(float(rec["unit"]) + float(rec["vent"]) + float(rec["skylight"]) + float(rec["solar"]) <= 1.0, "%s: roof cell rates sum to at most 1" % id)
		check(float(rec["ac"]) + float(rec["balcony"]) + float(rec["blade"]) <= 1.0, "%s: wall slot rates sum to at most 1" % id)
		for list in ["awnings", "metal"]:
			check(not (rec[list] as Array).is_empty(), "%s: %s is not empty" % [id, list])
			for name in rec[list]:
				check(Palette.BY_NAME.has(name), "%s: colour %s is in the palette" % [id, name])
		check(not (rec["neon"] as Array).is_empty(), "%s: neon is not empty" % id)
		for name in rec["neon"]:
			check(Palette.SIGNS.has(name), "%s: neon %s is a sign colour" % [id, name])


func test_facade_plan_deterministic() -> void:
	var a := FacadeKit.plan(_sample_masses(), 72074, "neon_arcade")
	var b := FacadeKit.plan(_sample_masses(), 72074, "neon_arcade")
	check(var_to_str(a) == var_to_str(b), "the same building plans the same clutter twice")
	check(not (a["detail"] as Array).is_empty(), "an Arcade building has clutter (%d boxes)" % a["detail"].size())
	var c := FacadeKit.plan(_sample_masses(), 72075, "neon_arcade")
	check(var_to_str(a) != var_to_str(c), "another building plans different clutter")
	var d := FacadeKit.plan(_sample_masses(), 72074, "helix_plaza")
	check(var_to_str(a) != var_to_str(d), "another zone plans different clutter")
	var none := FacadeKit.plan(_sample_masses(), 72074, "no_such_zone")
	check(none["detail"].is_empty() and none["lit"].is_empty(), "an unknown recipe plans nothing")
	check(FacadeKit.plan([{"rect": Rect2(-0.4, -0.4, 0.8, 0.8), "top": 3.0, "south": true, "east": true}], 5, "neon_arcade")["detail"].is_empty(), "a mass too small for clutter gets none")
	var r1 := FacadeKit.roll(9, "x")
	check(r1 >= 0.0 and r1 < 1.0 and r1 == FacadeKit.roll(9, "x"), "roll is a pure 0..1 value")


func test_facade_plan_bounds() -> void:
	var worst_low := 0.0
	var worst_high := 0.0
	var ok_y := true
	var closed_ok := true
	var lit_seen := 0
	for id in FacadeKit.RECIPES:
		for key in 60:
			for top in [2.4, 3.4, 5.0, 6.6]:
				var masses := [{"rect": Rect2(-2.6, -1.8, 5.2, 3.6), "top": top, "south": true, "east": true}]
				var rect: Rect2 = masses[0]["rect"]
				var planned := FacadeKit.plan(masses, key * 977 + 13, id)
				lit_seen += planned["lit"].size()
				for part in ["detail", "lit"]:
					for item in planned[part]:
						var box := _box_aabb(item[0])
						if box.position.y < -0.001 or box.end.y > top + FacadeKit.ROOF_MAX + 0.001:
							ok_y = false
						var reach := maxf(maxf(rect.position.x - box.position.x, box.end.x - rect.end.x), maxf(rect.position.y - box.position.z, box.end.z - rect.end.y))
						if box.position.y < FacadeKit.HEAD_CLEAR:
							worst_low = maxf(worst_low, reach)
						worst_high = maxf(worst_high, reach)
				var shut := FacadeKit.plan([{"rect": rect, "top": top, "south": false, "east": false}], key * 977 + 13, id)
				for part in ["detail", "lit"]:
					for item in shut[part]:
						var box2 := _box_aabb(item[0])
						if box2.position.x < rect.position.x - 0.01 or box2.end.x > rect.end.x + 0.01 or box2.position.z < rect.position.y - 0.01 or box2.end.z > rect.end.y + 0.01:
							closed_ok = false
	check(ok_y, "clutter stands between the street and ROOF_MAX above the roof")
	check(worst_low <= FacadeKit.LOW_REACH + 0.001, "below head height clutter reaches at most %.2f from the wall (%.3f)" % [FacadeKit.LOW_REACH, worst_low])
	check(worst_high <= FacadeKit.HIGH_REACH + 0.001, "clutter reaches at most %.2f from the wall (%.3f)" % [FacadeKit.HIGH_REACH, worst_high])
	check(closed_ok, "a building with no street-facing wall keeps its clutter on the roof")
	check(lit_seen > 0, "some clutter is lit")


func test_facade_plan_caps() -> void:
	var big := [{"rect": Rect2(-15, -15, 30, 30), "top": 9.0, "south": true, "east": true}]
	for id in FacadeKit.RECIPES:
		var planned := FacadeKit.plan(big, 4242, id)
		check(planned["detail"].size() <= FacadeKit.MAX_DETAIL and planned["lit"].size() <= FacadeKit.MAX_LIT, "%s: a huge lot stays inside the box caps" % id)


func test_kit_shape() -> void:
	for kind in AssetTable.BUILDING_KINDS:
		for role in AssetTable.BUILDING_KINDS[kind]:
			var s := BuildingKit.kit_shape(String(role))
			var wall: Rect2 = s["wall"]
			check(wall.position.x >= -0.001 and wall.position.y >= -0.001 and wall.end.x <= 1.001 and wall.end.y <= 1.001, "%s: walls lie inside the model's box" % role)
			check(wall.size.x > 0.2 and wall.size.y > 0.2, "%s: walls have a real footprint" % role)
			check(float(s["roof"]) >= 0.5 and float(s["roof"]) <= 1.0, "%s: the roof is in the top half (%.2f)" % [role, s["roof"]])
	var c := BuildingKit.kit_shape("building.block_c")
	check(float(c["roof"]) < 0.95, "block_c's roof is below its water tank (%.2f)" % c["roof"])
	check((c["wall"] as Rect2).size.x < 0.95, "block_c's walls are inside its base slab (%.2f)" % (c["wall"] as Rect2).size.x)
	check(BuildingKit.kit_shape("building.block_c") == c, "shapes are cached")
	var none := BuildingKit.kit_shape("building.no_such_role")
	check((none["wall"] as Rect2) == Rect2(0, 0, 1, 1) and float(none["roof"]) == 1.0, "an unknown role falls back to the whole box")


func test_kit_building_clutter() -> void:
	var root := Node3D.new()
	var lights: Array = []
	var plain := BuildingKit.build(root, [0, 0, 6, 5, 5.0, "", "shop"], 7, lights)
	check(plain.find_child("FacadeDetail", false, false) == null, "no clutter without a recipe (tests and the slice are unchanged)")
	var row := [20, 10, 6, 5, 5.0, "magenta", "shop"]
	var opts := {"detail": "neon_arcade", "variant": 1, "open_south": true, "open_east": true, "sign_text": "TEST"}
	var body := BuildingKit.build(root, row, 20010, lights, opts)
	var detail := body.find_child("FacadeDetail", false, false)
	check(detail is MultiMeshInstance3D and detail.multimesh.instance_count > 8, "an Arcade shop has shaded clutter in one multimesh")
	var lit := body.find_child("FacadeLit", false, false)
	check(lit == null or (lit is MultiMeshInstance3D and lit.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "lit clutter casts no shadow")
	var fade: Array = body.get_meta("fade_materials")
	check(detail is MultiMeshInstance3D and fade.has(detail.material_override), "the clutter's material is in the fade set")
	var masses: Array = body.get_meta("facade_masses", [])
	check(not masses.is_empty(), "the building records the masses its clutter was planned on")
	var planned := FacadeKit.plan(masses, 20010, "neon_arcade")
	check(detail is MultiMeshInstance3D and detail.multimesh.instance_count == planned["detail"].size(), "the multimesh holds exactly the planned boxes")
	# The headless renderer keeps no instance transforms, so bounds are checked on the plan (lot space).
	var inside := true
	for part in ["detail", "lit"]:
		for item in planned[part]:
			var box := _box_aabb(item[0])
			if box.position.x < -3.0 - 0.01 or box.position.z < -2.5 - 0.01 or box.end.x > 3.0 + FacadeKit.HIGH_REACH or box.end.z > 2.5 + FacadeKit.HIGH_REACH or box.position.y < -0.01:
				inside = false
	check(inside, "clutter stays on its lot (and at most HIGH_REACH over the street it faces)")
	if detail is MultiMeshInstance3D:
		check(is_equal_approx(detail.position.y, -2.5), "the clutter node stands on the street under the body's centre")
		var rig := CameraRig.new()
		rig._set_fade(body, true)
		check(MaterialLibrary.is_faded(detail.material_override), "clutter fades with its building")
		rig._set_fade(body, false)
		check(not MaterialLibrary.is_faded(detail.material_override), "and comes back")
		rig.free()
	var again := BuildingKit.build(root, [40, 10, 6, 5, 5.0, "magenta", "shop"], 20010, lights, opts)
	var d2 := again.find_child("FacadeDetail", false, false)
	var same: bool = detail is MultiMeshInstance3D and d2 is MultiMeshInstance3D and detail.multimesh.instance_count == d2.multimesh.instance_count
	same = same and var_to_str(again.get_meta("facade_masses", [])) == var_to_str(masses)
	var lab := BuildingKit.build(root, [60, 10, 6, 6, 5.0, "", "lab"], 5, lights, {"detail": "helix_plaza", "variant": 0, "style": "helix_white"})
	var lab_masses: Array = lab.get_meta("facade_masses", [])
	check(not lab_masses.is_empty() and bool(lab_masses[0].get("roof_only", false)) and not bool(lab_masses[0]["south"]), "an octagonal industrial piece gets roof clutter only")
	check(same, "the same key builds the same clutter")
	root.free()


func test_style_variants() -> void:
	for style in MaterialLibrary.STYLES:
		var d: Dictionary = MaterialLibrary.STYLES[style]
		for look in d.get("variants", []):
			check(Palette.BY_NAME.has(String(look["tint"])), "%s: variant tint %s is in the palette" % [style, look["tint"]])
			check(MaterialLibrary.WALL_PATTERNS.has(String(look["pattern"])), "%s: pattern %s exists" % [style, look["pattern"]])
		if d.has("variants"):
			check(String(d["variants"][0]["tint"]) == String(d["tint"]), "%s: variant 0 keeps the style's own tint" % style)
			check(float(d.get("grime", 0.0)) > 0.0, "%s: only shader styles have variants" % style)
	check(MaterialLibrary.variant_count("city_night") >= 5 and MaterialLibrary.variant_count("interior") == 1, "variant_count")
	var mats: Array = []
	for v in [-1, 0, 1, 2]:
		var kit := AssetTable.spawn("building.block_a")
		MaterialLibrary.restyle(kit, "city_night", v)
		mats.append(_first_override(kit))
		kit.free()
	check(mats[0] != mats[1] and mats[1] != mats[2] and mats[2] != mats[3], "each wall look is its own material")
	check(int((mats[0] as ShaderMaterial).get_shader_parameter("pattern") if (mats[0] as ShaderMaterial).get_shader_parameter("pattern") != null else 0) == 0, "the plain style (props, vehicles) has no wall pattern")
	check(int((mats[2] as ShaderMaterial).get_shader_parameter("pattern")) == 1 and int((mats[2] as ShaderMaterial).get_shader_parameter("window_mode")) == 1, "a city wall look has a pattern and lit kit windows")
	check(MaterialLibrary.tint_of(mats[1]).is_equal_approx(Palette.KIT_CITY) and MaterialLibrary.tint_of(mats[2]).is_equal_approx(Palette.WALL_RUST), "variant tints")
	var kit2 := AssetTable.spawn("building.block_a")
	MaterialLibrary.restyle(kit2, "city_night", 1 + MaterialLibrary.variant_count("city_night"))
	check(_first_override(kit2) == mats[2], "a wall look is shared, and the index wraps")
	kit2.free()
	var car := AssetTable.spawn("vehicle.sedan")
	var car_mat := _first_override(car)
	check(car_mat is ShaderMaterial and (car_mat.get_shader_parameter("window_mode") == null or int(car_mat.get_shader_parameter("window_mode")) == 0), "a car keeps the plain style")
	car.free()


func test_zone_variety() -> void:
	var r := Region.downtown()
	for zone in DRESSED_ZONES:
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		while not zv.build_step(1000):
			pass
		var looks := {}
		var kits := 0
		var clutter := 0
		var boxes := 0
		for body in zv.get_children():
			if body.has_meta("kit"):
				kits += 1
				var m := _first_kit_material(body)
				if m != null:
					looks[m] = true
				for part in ["FacadeDetail", "FacadeLit"]:
					var mmi := body.find_child(part, false, false)
					if mmi is MultiMeshInstance3D:
						clutter += 1
						boxes += mmi.multimesh.instance_count
		print("  %s: %d kit buildings, %d wall looks, %d clutter multimeshes, %d boxes" % [zone, kits, looks.size(), clutter, boxes])
		var want := 3
		if zone == "helix_plaza":
			want = 2  # white on purpose: two looks
		elif zone == "the_stacks":
			want = 1  # two kit buildings; the Stacks' variety is its containers
		check(looks.size() >= want, "%s: kit buildings come in %d+ wall looks (%d)" % [zone, want, looks.size()])
		check(kits == 0 or clutter >= kits, "%s: every kit building has clutter (%d for %d)" % [zone, clutter, kits])
		check(clutter <= kits * 2, "%s: at most two clutter draw calls per building" % zone)
		zv.free()
	# The same seed and zone always dress the same way: looks come from where a building stands.
	var a := ZoneView.new()
	a.setup(r, "neon_arcade", SEED)
	var b := ZoneView.new()
	b.setup(r, "neon_arcade", "ANOTHER-SEED")
	var row: Array = r.layout("neon_arcade")["buildings"][4]
	check(a._sign_opts(row)["variant"] == b._sign_opts(row)["variant"], "a building's wall look does not depend on the seed (the map is learnable)")
	check(a._sign_opts(r.layout("neon_arcade")["buildings"][0])["variant"] == ZoneView.KIND_VARIANT["paper_lantern"], "the Paper Lantern keeps its own look")
	a.free()
	b.free()


func test_tower_windows_in_shader() -> void:
	var glass := BuildingKit.tower_glass(true)
	check(int(glass.get_shader_parameter("window_mode")) == 2 and int(glass.get_shader_parameter("pattern")) == 5, "tower glass draws its own panes")
	check(BuildingKit.tower_glass(false).get_shader_parameter("window_mode") == null, "the canal-side wall has mullions but no lit panes")
	var root := Node3D.new()
	var lights: Array = []
	var tower := BuildingKit.build(root, [40, 2, 28, 20, 16.0, "cyan", "tower"], 1, lights)
	var meshes := tower.find_children("*", "MeshInstance3D", true, false).size()
	check(meshes <= 16, "the tower is a handful of meshes now, not a band per floor (%d)" % meshes)
	var rig := CameraRig.new()
	rig._set_fade(tower, true)
	var all_faded := true
	for m in tower.get_meta("fade_materials"):
		all_faded = all_faded and MaterialLibrary.is_faded(m)
	check(all_faded, "every tower material fades")
	rig.free()
	root.free()


func test_ground_paving_data() -> void:
	check((MaterialLibrary.SURFACES["plaza"]["params"]["pave_size"] as Vector2).x > 0.0, "the plaza is paved in slabs")
	check((MaterialLibrary.SURFACES["street"]["params"]["pave_size"] as Vector2).x == 0.0 and float(MaterialLibrary.SURFACES["street"]["params"]["crack_amount"]) > 0.0, "the street is cracked asphalt")
	check(not (MaterialLibrary.SURFACES["water"]["params"] as Dictionary).has("pave_size"), "water has no paving")


func test_occlusion_ignores_the_wall_behind() -> void:
	# Clay at the Paper Lantern's door (76.5, 84.5); the lot's south face is z = 84.
	# The right-hand probe ends 0.28 inside that face; the camera ray reaches it
	# from the south-east and above, so it meets the face just short of the probe.
	var yaw := deg_to_rad(45.0)
	var pitch := deg_to_rad(35.264)
	var dir := Vector3(-sin(yaw) * cos(pitch), -sin(pitch), -cos(yaw) * cos(pitch))  # the fixed isometric view direction
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var clay := Vector3(76.5, 0.0, 84.5)
	var side: Vector2 = CameraRig.OCCLUSION_PROBES[4]
	var aim := clay + right * side.x + Vector3.UP * side.y
	check(aim.z < 84.0 and aim.z > 83.0, "the side probe ends inside the building behind Clay (z %.2f)" % aim.z)
	var t_face := (84.0 - aim.z) / dir.z  # negative: the face is on the camera side of the aim
	var hit := aim + dir * t_face
	check(is_equal_approx(hit.z, 84.0) and hit.y > 0.0 and hit.y < 4.6, "the ray enters through the south face")
	check(not CameraRig.is_occluding(hit, aim), "that wall is not in front of Clay: it must not fade (%.2f from the aim)" % hit.distance_to(aim))
	# Even hugging the wall the probe is at most its own offset deep.
	var deep := Vector3(aim.x, aim.y, 84.0 - absf(side.x) * sin(yaw))
	var hit_deep := deep + dir * ((84.0 - deep.z) / dir.z)
	check(hit_deep.distance_to(deep) < CameraRig.PROBE_INSIDE + 0.45, "hugging the wall stays near the threshold (%.2f)" % hit_deep.distance_to(deep))
	# A real occluder: the thinnest occluders are 2 tiles thick; a ray through one enters over 2 units before the aim.
	var r := Region.downtown()
	var thinnest := 99.0
	var rows: Array = r.data["borders"].duplicate()
	for id in r.zone_ids():
		rows.append_array(r.layout(id)["buildings"])
	for b in rows:
		var kind := String(b[6]) if b.size() > 6 else ""
		if kind in BuildingKit.LOW_KINDS or kind in BuildingKit.PROP_KINDS:
			continue
		thinnest = minf(thinnest, minf(float(b[2]), float(b[3])))
	check(thinnest >= 2.0, "every occluder is at least 2 tiles thick (%.1f)" % thinnest)
	var through := thinnest / maxf(absf(dir.x), absf(dir.z))
	check(through > CameraRig.PROBE_INSIDE * 2.0, "a ray through the thinnest occluder runs %.2f, well over PROBE_INSIDE" % through)
	check(CameraRig.is_occluding(aim - dir * through, aim), "a building in front of Clay still fades")


# --- occlusion for enemies (M1-12) ----------------------------------------------

func test_occlusion_watch_targets() -> void:
	var clay := Vector2(50.5, 50.5)
	var idle := CombatSystem._new_enemy("z/e00_bruiser", "bruiser", 0, clay + Vector2(3, 0), "z")
	var aggro := CombatSystem._new_enemy("z/e01_bruiser", "bruiser", 1, clay + Vector2(5, 0), "z")
	aggro["aggro"] = true
	var far := CombatSystem._new_enemy("z/e02_sniper", "sniper", 2, clay + Vector2(14.5, 0), "z")
	far["aggro"] = true
	var edge := CombatSystem._new_enemy("z/e03_sniper", "sniper", 3, clay + Vector2(0, CameraRig.WATCH_RADIUS), "z")
	edge["aggro"] = true
	var tele := CombatSystem._new_enemy("z/e04_drifter", "drifter", 4, clay + Vector2(-2, 0), "z")
	tele["state"] = "windup"  # a telegraph counts even before the aggro flag (fixtures, loads)
	var dead := CombatSystem._new_enemy("z/e05_bruiser", "bruiser", 5, clay + Vector2(1, 0), "z")
	dead["aggro"] = true
	dead["alive"] = false
	var inside := CombatSystem._new_enemy("z/e06_bruiser", "bruiser", 6, clay + Vector2(1, 1), "z")
	inside["aggro"] = true
	inside["space"] = "clay_office"
	var got := CameraRig.watch_targets(clay, [idle, aggro, far, edge, tele, dead, inside], "")
	check(got == [tele["pos"], aggro["pos"], edge["pos"]], "aggro or telegraphing, alive, on the street, within 14 tiles, nearest first: %s" % [got])
	# The cap: at most WATCH_MAX rays a frame, the nearest ones.
	var many: Array = []
	for i in 10:
		var e := CombatSystem._new_enemy("z/e%02d_swarm" % i, "swarm", i, clay + Vector2(10 - i, 0), "z")
		e["aggro"] = true
		many.append(e)
	got = CameraRig.watch_targets(clay, many, "")
	check(got.size() == CameraRig.WATCH_MAX and CameraRig.WATCH_MAX == 6, "six rays at most (%d)" % got.size())
	check(got[0] == clay + Vector2(1, 0) and got[5] == clay + Vector2(6, 0), "the nearest six")
	check(CameraRig.watch_targets(clay, [inside], "clay_office") == [inside["pos"]], "inside, the room's enemies are watched")
	check(CameraRig.watch_targets(clay, [aggro], "clay_office").is_empty(), "and the street's are not")
	check(CameraRig.watch_targets(clay, [], "").is_empty(), "no enemies, no rays")


## A fake ray cast over boxes standing on the ground: first box the segment
## enters, skipping excluded ones. Same result shape as intersect_ray.
func _box_caster(boxes: Dictionary) -> Callable:
	return func(from: Vector3, to: Vector3, exclude: Array) -> Dictionary:
		var best := {}
		var best_t := INF
		for rid in boxes.keys():
			if rid in exclude:
				continue
			var aabb: AABB = boxes[rid]
			var hit = aabb.intersects_segment(from, to)
			if hit == null:
				continue
			var t: float = from.distance_to(hit)
			if t < best_t:
				best_t = t
				best = {"position": hit, "collider": rid, "rid": rid}
		return best


func test_occlusion_fades_for_hidden_enemy() -> void:
	var yaw := deg_to_rad(45.0)
	var pitch := deg_to_rad(35.264)
	var dir := Vector3(-sin(yaw) * cos(pitch), -sin(pitch), -cos(yaw) * cos(pitch))
	var back := -dir * 60.0
	# A 6 m block; a Bruiser in the alley on its far (north-west) side; Clay in
	# the open south of it. The camera looks from the south-east.
	var block := AABB(Vector3(82, 0, 64), Vector3(8, 6.6, 8))
	var wall_behind := AABB(Vector3(70, 0, 50), Vector3(9, 5, 9))  # far from both: never on a ray
	var cast := _box_caster({"block": block, "other": wall_behind})
	var bruiser := Vector3(80.5, 0.0, 66.5)
	var clay := Vector3(86.5, 0.0, 74.5)
	var aims := CameraRig.enemy_aims([Iso.to_tile(bruiser)])
	check(aims.size() == 1 and is_equal_approx(aims[0].y, CameraRig.ENEMY_AIM_UP), "one aim per watched enemy, at its middle")
	var hits := CameraRig.occluders_for(aims, back, cast)
	check(hits.has("block") and hits.size() == 1, "the block hiding the Bruiser fades: %s" % [hits.keys()])
	check(CameraRig.occluders_for([clay + Vector3.UP * 0.9], back, cast).is_empty(), "nothing hides Clay in the open")
	# An enemy pressed into a wall's camera-side face: the ray meets the face
	# just short of the aim, which is_occluding rejects (the wall is behind it).
	var pressed := Vector3(85.0, CameraRig.ENEMY_AIM_UP, 71.7)
	check(CameraRig.occluders_for([pressed], back, cast).is_empty(), "a ray that ends inside a wall does not fade it")
	check(CameraRig.occluders_for([], back, cast).is_empty(), "no aims, nothing fades")


# --- sprint (M1-14) -------------------------------------------------------------

## An empty walkable street, no enemies: Clay at the west end facing east.
func _sprint_world() -> CombatSystem:
	var g := WorldGrid.new()
	g.build({"size": Vector2i(120, 12), "buildings": []})
	var c := CombatSystem.new()
	c.setup(g, Vector2(4.5, 6.5))
	return c


const _EAST := Vector2(1, 0)


func test_sprint_data_shape() -> void:
	var S := CombatData.SPRINT
	check(S.size() == 4 and S.has("speed_mult") and S.has("drain") and S.has("min_start") and S.has("regen_delay"),
		"SPRINT has exactly the four keys (%s)" % [S.keys()])
	check(_near(CombatData.sprint_mult(), 1.6), "sprint_mult() is 1.6 (%f)" % CombatData.sprint_mult())
	check(CombatData.sprint_mult() >= CombatData.SPRINT_MULT_MIN and CombatData.sprint_mult() <= CombatData.SPRINT_MULT_MAX,
		"sprint_mult() inside its clamp")
	check(_near(CombatData.sprint_speed(), 10.0), "sprint_speed() is 10 tiles/s (%f)" % CombatData.sprint_speed())
	var drain := CombatData.sprint_drain()
	check(drain >= CombatData.SPRINT_DRAIN_MIN and drain <= CombatData.SPRINT_DRAIN_MAX, "sprint_drain() inside its clamp")
	check(S["min_start"] < CombatData.DASH["cost"] and S["min_start"] < CombatData.VERBS["katana"]["cost"],
		"starting a sprint never needs more stamina than a dash or a katana swing")
	check(S["min_start"] > drain / CombatData.FPS * 10.0, "a start buys at least 10 ticks of sprint")
	var full_secs: float = CombatData.PLAYER["max_stamina"] / drain
	check(full_secs >= 3.0 and full_secs <= 8.0, "a full bar lasts 3 to 8 s (%.1f)" % full_secs)


func test_sprint_is_faster_and_drains() -> void:
	var run_c := _sprint_world()
	var walk_c := _sprint_world()
	var start: Vector2 = run_c.player["pos"]
	var all_sprint := true
	var any_walk := false
	for i in 120:
		run_c.step({"move": _EAST, "sprint": true})
		walk_c.step({"move": _EAST})
		all_sprint = all_sprint and run_c.is_sprinting()
		any_walk = any_walk or walk_c.is_sprinting()
	var ratio: float = (run_c.player["pos"] - start).length() / (walk_c.player["pos"] - start).length()
	check(absf(ratio - 1.6) < 0.016, "sprint covers 1.6x the walk (%.4f)" % ratio)
	check(_near(run_c.player["stamina"], 60.0, 0.01), "two seconds of sprint cost 40 stamina (%.3f)" % run_c.player["stamina"])
	check(_near(walk_c.player["stamina"], 100.0), "walking costs nothing")
	check(all_sprint, "is_sprinting() on every sprint tick")
	check(not any_walk, "the walker never sprints")


func test_sprint_needs_movement_and_stamina() -> void:
	var c := _sprint_world()
	var any := false
	for i in 60:
		c.step({"move": Vector2.ZERO, "sprint": true})
		any = any or c.is_sprinting()
	check(not any and _near(c.player["stamina"], 100.0), "standing still with sprint held costs nothing")
	c = _sprint_world()
	c.player["stamina"] = 10.0
	check(not c.can_sprint(), "can_sprint() is false below min_start")
	var last := 10.0
	var rose := true
	for i in 10:  # 10 + 10 ticks of regen = 14.2, still under min_start
		c.step({"move": _EAST, "sprint": true})
		any = any or c.is_sprinting()
		rose = rose and c.player["stamina"] > last
		last = c.player["stamina"]
	check(not any, "below min_start Clay walks")
	check(rose, "below min_start stamina only rises")
	c = _sprint_world()
	c.player["stamina"] = 15.0
	check(c.can_sprint(), "can_sprint() at min_start")
	c.step({"move": _EAST, "sprint": true})
	check(c.is_sprinting(), "at min_start Clay sprints")


func test_sprint_runs_dry_then_locks() -> void:
	var c := _sprint_world()
	c.player["stamina"] = 5.0
	c.player["sprinting"] = true
	var n := 0
	while not c.player["sprint_lock"] and n < 20:
		c.step({"move": _EAST, "sprint": true})
		n += 1
	check(n <= 16 and c.player["stamina"] == 0.0 and c.player["sprint_lock"],
		"5 stamina runs dry in about 15 ticks and locks (%d ticks, %.4f)" % [n, c.player["stamina"]])
	var again := false
	var low := 0.0
	low = c.player["stamina"]
	for i in 200:
		c.step({"move": _EAST, "sprint": true})
		again = again or c.is_sprinting()
		low = minf(low, c.player["stamina"])
	check(not again, "holding the button never sprints again while locked")
	check(c.player["stamina"] >= CombatData.SPRINT["min_start"], "stamina refilled past min_start (%.1f)" % c.player["stamina"])
	check(low >= 0.0, "stamina never below 0")
	check(not c.can_sprint(), "can_sprint() false while locked")
	c.step({"move": _EAST})
	check(not c.player["sprint_lock"], "releasing the button clears the lock")
	c.step({"move": _EAST, "sprint": true})
	check(c.is_sprinting(), "press again: sprints")


func test_sprint_holds_regen() -> void:
	var c := _sprint_world()
	for i in 60:
		c.step({"move": _EAST, "sprint": true})
	check(_near(c.player["stamina"], 80.0, 0.01), "60 ticks of sprint leave 80 (%.3f)" % c.player["stamina"])
	var s80: float = c.player["stamina"]
	for i in 29:
		c.step({"move": _EAST})
	check(c.player["stamina"] == s80, "no refill for 29 ticks after a sprint")
	for i in 2:
		c.step({"move": _EAST})
	check(c.player["stamina"] > s80, "refill again by tick 31")
	var k := _sprint_world()
	k.player["weapon"] = "katana"
	k.step({"attack": true})
	var after_swing: float = k.player["stamina"]
	k.step({})
	check(k.player["stamina"] > after_swing, "without sprint, stamina refills on the tick after a swing (no delay)")


func test_sprint_and_actions() -> void:
	var c := _sprint_world()
	c.player["weapon"] = "katana"
	for i in 10:
		c.step({"move": _EAST, "sprint": true})
	check(c.is_sprinting(), "sprinting before the swing")
	var before: float = c.player["stamina"]
	var in_action_sprint := false
	var speed_ok := true
	var action_ticks := 0
	var pos: Vector2 = c.player["pos"]
	c.step({"move": _EAST, "sprint": true, "attack": true})
	check(not c.player["action"].is_empty(), "the katana swing started")
	check(_near(c.player["stamina"], before - CombatData.VERBS["katana"]["cost"], 0.0001),
		"stamina fell by exactly the katana cost (%.3f -> %.3f)" % [before, c.player["stamina"]])
	var want: float = CombatData.PLAYER["speed"] * CombatData.PLAYER["action_move_factor"] / CombatData.FPS
	speed_ok = _near((c.player["pos"] - pos).length(), want, 0.0001)
	in_action_sprint = c.is_sprinting()
	var held_stamina: float = c.player["stamina"]
	var held := true
	while not c.player["action"].is_empty() and action_ticks < 60:
		pos = c.player["pos"]
		c.step({"move": _EAST, "sprint": true})
		action_ticks += 1
		in_action_sprint = in_action_sprint or (c.is_sprinting() and not c.player["action"].is_empty())
		if not c.player["action"].is_empty():
			speed_ok = speed_ok and _near((c.player["pos"] - pos).length(), want, 0.0001)
			held = held and c.player["stamina"] == held_stamina
	check(not in_action_sprint, "no sprint on the action's ticks")
	check(speed_ok, "an action keeps its movement factor while sprint is held")
	check(held, "no drain and no refill during the swing (regen_delay)")
	for i in 3:
		c.step({"move": _EAST, "sprint": true})
	check(c.is_sprinting(), "sprint resumes by itself after the swing while the button is held")
	# Dash out of a sprint: costs 25, no drain during the dash, same distance as from a walk.
	var a := _sprint_world()
	var b := _sprint_world()
	a.step({"move": _EAST, "sprint": true})
	b.step({"move": _EAST})
	a.player["stamina"] = 100.0
	b.player["stamina"] = 100.0
	var pa: Vector2 = a.player["pos"]
	var pb: Vector2 = b.player["pos"]
	a.step({"move": _EAST, "sprint": true, "dash": true})
	b.step({"move": _EAST, "dash": true})
	var stam_ok := _near(a.player["stamina"], 75.0, 0.0001)
	for i in CombatData.DASH["frames"]:
		a.step({"move": _EAST, "sprint": true})
		b.step({"move": _EAST})
		stam_ok = stam_ok and _near(a.player["stamina"], 75.0, 0.0001)
	check(stam_ok, "a dash out of a sprint costs 25 and nothing drains over its frames (%.3f)" % a.player["stamina"])
	check(_near((a.player["pos"] - pa).length(), (b.player["pos"] - pb).length(), 0.0001),
		"dash distance is the same from a sprint as from a walk")


func test_sprint_shares_the_pool() -> void:
	var c := _sprint_world()
	c.step({"move": _EAST, "sprint": true})
	c.player["stamina"] = 18.0
	c.player["weapon"] = "katana"
	check(not c._start_action("katana"), "a katana swing (20) is refused at 18")
	check(_near(c.player["stamina"], 18.0), "a refused swing costs nothing")
	c.step({"move": _EAST, "sprint": true, "dash": true})
	check(c.player["dash_frames"] == 0, "a dash (25) does nothing at 18")


func test_sprint_survives_save_shape() -> void:
	var c := _sprint_world()
	for i in 10:
		c.step({"move": _EAST, "sprint": true})
	c.player["sprint_lock"] = true
	c.player["sprint_wait"] = 12
	var text := JSON.stringify(c.to_save())
	for key in ["sprinting", "sprint_wait", "sprint_lock"]:
		check(not text.contains(key), "%s is not saved" % key)
	var fresh := _sprint_world()
	fresh.apply_save(JSON.parse_string(text))
	check(fresh.player["sprinting"] == false and fresh.player["sprint_wait"] == 0 and fresh.player["sprint_lock"] == false,
		"a load leaves sprint at its defaults")
	c.apply_save(JSON.parse_string(text))
	check(c.player["sprinting"] == false and c.player["sprint_wait"] == 0 and c.player["sprint_lock"] == false,
		"a load over a sprinting system starts from not sprinting")


func test_replay_codec_sprint_bit() -> void:
	check(ReplayCodec.unpack(ReplayCodec.pack({"sprint": true}))["sprint"] == true, "sprint survives pack/unpack")
	var clear := true
	for bits in 64:
		clear = clear and ReplayCodec.unpack([0, 0, bits])["sprint"] == false
	check(clear, "bits 0..63 unpack with sprint false")
	check(ReplayCodec.pack({"sprint": true, "attack": true, "dash": true, "swap": true})[2] == 71, "sprint is bit 64")
	check(ReplayCodec.quantize({})["sprint"] == false, "a missing sprint quantizes to false")


func _sprint_script(t: int, sprint_on: bool) -> Dictionary:
	var dirs := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(0.7071, 0.7071), Vector2(-0.7071, 0.7071)]
	return ReplayCodec.quantize({
		"move": dirs[(t / 50) % dirs.size()],
		"sprint": sprint_on and t % 240 < 150,
		"dash": t % 97 == 50,
		"attack": t % 61 == 0,
	})


func _sprint_scripted_run(inputs: Array) -> String:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	for input in inputs:
		c.step(input)
	var out := JSON.stringify(c.to_save())
	w["story"].free()
	return out


func test_sprint_replay_deterministic() -> void:
	var inputs: Array = []
	var plain: Array = []
	for t in 900:
		inputs.append(_sprint_script(t, true))
		plain.append(_sprint_script(t, false))
	var a := _sprint_scripted_run(inputs)
	var b := _sprint_scripted_run(inputs)
	var r := _sprint_scripted_run(ReplayCodec.decode(ReplayCodec.encode(inputs)))
	check(a == b, "the same sprint script gives the same state")
	check(a == r, "a sprint script through the replay codec gives the same state")
	check(a != _sprint_scripted_run(plain), "sprint reaches the simulation")


func test_no_sprint_changes_nothing() -> void:
	# Recorded on main 12b3985 before M1-14, re-recorded with M1-15 (to_save()
	# gained "pickups"; the four runs keep their tick counts: 635, 776, 3164, 2174).
	# The two region runs re-recorded with M2-5: the bot walks the whole case
	# now, not three pickups (run log 2026-12-08 Build A). The slice runs did not move.
	# Re-recorded again with M2-6: the saved board gained "failed" and a full theory
	# (ticks unchanged: 11708 and 11481; run log 2026-12-09 Build A).
	# Re-recorded with M2-9: the region runs walk into the precinct and talk
	# (15536 and 17058 ticks; run log 2026-12-10 Build A). The slice runs did not move.
	# An item that changes the save shape on purpose re-records them and says so
	# in the run log.
	var want := BOT_HASHES
	for s in want:
		var gen: int = want[s][0]
		var r := BotRunner.run_headless(s, {"generation_version": 2} if gen == 2 else {})
		check(int(r["state_hash"]) == int(want[s][1]), "%s hash unchanged by sprint (%d, want %d)" % [s, r["state_hash"], want[s][1]])


func test_bot_never_sprints() -> void:
	var r := BotRunner.run_headless(SEED)
	var clear := true
	for row in r["replay"]["inputs"]:
		clear = clear and (int(row[3]) & 64) == 0
	check(clear, "no recorded bot input has the sprint bit")


func test_sprint_action_registered() -> void:
	InputSetup.register()
	check("sprint" in InputSetup.ACTIONS, "sprint is a listed action")
	var has_lt := false
	var has_ctrl := false
	for ev in InputMap.action_get_events("sprint"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_TRIGGER_LEFT:
			has_lt = true
		if ev is InputEventKey and ev.physical_keycode == KEY_CTRL:
			has_ctrl = true
	check(has_lt, "sprint is on LT")
	check(has_ctrl, "sprint is on Ctrl")
	check(_near(InputMap.action_get_deadzone("sprint"), InputSetup.TRIGGER_DEADZONE), "sprint uses the trigger deadzone")
	var clash := []
	for action in InputSetup.ACTIONS:
		if action == "sprint":
			continue
		for ev in InputMap.action_get_events(action):
			if (ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_TRIGGER_LEFT) \
					or (ev is InputEventKey and ev.physical_keycode == KEY_CTRL):
				clash.append(action)
	check(clash.is_empty(), "no other action uses LT or Ctrl (%s)" % [clash])


func test_hud_stamina_color() -> void:
	var p := CombatSystem.new_player(Vector2(5, 5))
	check(Hud.stamina_color(p) == Palette.CYAN, "a fresh player draws cyan")
	p["sprinting"] = true
	check(Hud.stamina_color(p) == Palette.YELLOW, "sprinting draws yellow")
	p["sprint_lock"] = true
	check(_near(Hud.stamina_color(p).a, Hud.STAMINA_SPENT_ALPHA), "locked draws dim")
	check(Hud.stamina_color({"stamina": 50.0}) == Palette.CYAN, "a dictionary without sprint keys draws cyan")
	check(Hud.hint_text("explore", true).contains("Sprint LT"), "pad hint names Sprint LT")
	check(Hud.hint_text("explore", false).contains("Sprint Ctrl"), "keyboard hint names Sprint Ctrl")


# --- M1-15: pickups from defeated enemies ---------------------------------------------

func test_pickup_data_shape() -> void:
	for role in CombatData.DROPS:
		check(CombatData.ROLES.has(role), "drop row %s is a role" % role)
	for role in CombatData.ROLES:
		check(CombatData.DROPS.has(role), "role %s has a drop row" % role)
	check(CombatData.DROP_CHANCE_MAX < 1.0, "the chance cap is below 1")
	for role in CombatData.DROPS:
		var row: Dictionary = CombatData.DROPS[role]
		check(CombatData.PICKUPS.has(row["kind"]), "%s drops a known kind" % role)
		check(float(row["chance"]) >= 0.0 and float(row["chance"]) <= CombatData.DROP_CHANCE_MAX, "%s chance in range" % role)
	check(float(CombatData.DROPS["drifter"]["chance"]) == 0.0, "the Drifter drops nothing")
	for kind in CombatData.PICKUPS:
		var row: Dictionary = CombatData.PICKUPS[kind]
		check(row.size() == 2 and row.has("effect") and row.has("amount"), "%s has exactly effect and amount" % kind)
		check(float(row["amount"]) >= CombatData.PICKUP_HEAL_MIN and float(row["amount"]) <= CombatData.PICKUP_HEAL_MAX, "%s amount inside the clamp" % kind)
	check(CombatData.heal_amount("health_small", 100.0) == 20.0, "small heals 20 of 100")
	check(CombatData.heal_amount("health_large", 300.0) == 120.0, "large heals 120 of 300")
	check(CombatData.heal_amount("nope", 100.0) == 0.0, "unknown kind heals nothing")
	check(CombatData.drop_chance("nope") == 0.0, "unknown role never drops")


func test_drop_roll_is_a_pure_function() -> void:
	var a := CombatData.drop_roll(12345, "e03_swarm")
	check(a >= 0.0 and a < 1.0, "roll in [0, 1) (%f)" % a)
	check(a == CombatData.drop_roll(12345, "e03_swarm"), "same inputs, same roll")
	var diff_salt := 0
	var diff_id := 0
	for i in 100:
		var id := "z/e%02d_bruiser" % i
		if CombatData.drop_roll(i, id) != CombatData.drop_roll(i + 1, id):
			diff_salt += 1
		if CombatData.drop_roll(777, id) != CombatData.drop_roll(777, id + "x"):
			diff_id += 1
	check(diff_salt >= 95 and diff_id >= 95, "salt and id both move the roll (%d, %d)" % [diff_salt, diff_id])
	for role in CombatData.DROPS:
		var n := 0
		for i in 4000:
			if CombatData.drop_for(12345, "z/e%04d_%s" % [i, role], role) != "":
				n += 1
		var share := n / 4000.0
		check(absf(share - CombatData.drop_chance(role)) <= 0.04, "%s drops at its chance (%.3f vs %.2f)" % [role, share, CombatData.drop_chance(role)])
		if role == "drifter":
			check(n == 0, "the Drifter never drops")


func test_drop_salt_from_seed() -> void:
	var a := make_world()
	var b := make_world()
	var o := make_world("OTHER")
	var ca: CombatSystem = a["combat"]
	check(ca.drop_salt != 0 and ca.drop_salt == b["combat"].drop_salt, "same seed, same salt, not 0 (%d)" % ca.drop_salt)
	check(o["combat"].drop_salt != ca.drop_salt, "another seed, another salt")
	var sb := StoryDirector.new()
	sb.generate(SEED, DistrictData.DOWNTOWN)
	var cells := CombatSystem._shuffled(sb.rng, DistrictData.DOWNTOWN["enemy_candidates"])
	check(int(sb.rng.randi()) == ca.drop_salt, "the salt is the draw right after the shuffle")
	var homes_ok := true
	for i in ca.enemies.size():
		if ca.enemies[i]["home"] != Iso.cell_center(cells[i % cells.size()]):
			homes_ok = false
	check(homes_ok, "the homes are the cells the plain shuffle gives")
	var r1 := make_region_world()
	var r2 := make_region_world()
	check(r1["combat"].drop_salt != 0 and r1["combat"].drop_salt == r2["combat"].drop_salt, "the region's salt repeats too")
	for w in [a, b, o, r1, r2]:
		w["story"].free()
	sb.free()


func test_defeat_drops_by_the_table() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var fired: Array = []
	c.pickup_dropped.connect(func(id, kind, pos): fired.append(id))
	var expect := {}
	for e in c.enemies:
		var k := CombatData.drop_for(c.drop_salt, e["id"], e["role"])
		if k != "":
			expect[e["id"]] = [k, e["pos"]]
	for e in c.enemies:
		c._defeat(e)
	var got := {}
	for pk in c.pickups:
		got[pk["id"]] = [pk["kind"], pk["pos"]]
	check(got == expect, "the cells are exactly the table's (%s vs %s)" % [got, expect])
	check(fired.size() == c.pickups.size(), "pickup_dropped once per cell (%d)" % fired.size())
	var n := c.pickups.size()
	c._defeat(c.enemies[0])
	check(c.pickups.size() == n, "a second _defeat adds nothing")
	var w2 := make_world()
	var c2: CombatSystem = w2["combat"]
	for i in range(c2.enemies.size() - 1, -1, -1):
		c2._defeat(c2.enemies[i])
	var set1: Array = []
	for pk in c.pickups:
		set1.append([pk["id"], pk["kind"]])
	var set2: Array = []
	for pk in c2.pickups:
		set2.append([pk["id"], pk["kind"]])
	set1.sort()
	set2.sort()
	check(set1 == set2, "kill order does not change who drops")
	w["story"].free()
	w2["story"].free()


func _heal_case(hp: float, steps: int = 0) -> Dictionary:
	var w := duel("bruiser", Vector2(3, 0))
	var c: CombatSystem = w["combat"]
	if steps > 0:
		c.set_tuning("normal", steps)
	c.player["hp"] = hp
	var got: Array = []
	c.pickup_collected.connect(func(id, kind, pos, healed): got.append(healed))
	c.drop_pickup("t/a", "health_small", c.player["pos"] + Vector2(2, 0))
	var ticks := 0
	while not c.pickups.is_empty() and ticks < 60:
		c.step({"move": Vector2(1, 0)})
		ticks += 1
	w["got"] = got
	w["ticks"] = ticks
	return w


func test_pickup_heals_on_walk_over() -> void:
	var w := _heal_case(50.0)
	var c: CombatSystem = w["combat"]
	check(c.pickups.is_empty() and w["ticks"] < 60, "collected by walking over it (%d ticks)" % w["ticks"])
	check(is_equal_approx(c.player["hp"], 70.0), "hp 50 -> 70 (%f)" % c.player["hp"])
	check(w["got"].size() == 1 and is_equal_approx(w["got"][0], 20.0), "pickup_collected once with 20 (%s)" % [w["got"]])
	w["story"].free()
	w = _heal_case(95.0)
	c = w["combat"]
	check(is_equal_approx(c.player["hp"], 100.0) and w["got"].size() == 1 and is_equal_approx(w["got"][0], 5.0), "hp 95 gains 5 (%s)" % [w["got"]])
	w["story"].free()
	w = _heal_case(150.0, 4)
	c = w["combat"]
	check(is_equal_approx(c.player["max_hp"], 300.0) and w["got"].size() == 1 and is_equal_approx(w["got"][0], 60.0), "at 300 max a small cell gives 60 (%s)" % [w["got"]])
	w["story"].free()


func _pickup_still_world() -> Dictionary:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	for e in c.enemies:
		e["alive"] = false
	c.player["pos"] = Vector2(14.5, 22.5)
	return w


func test_pickup_stays_at_full_health() -> void:
	var w := _pickup_still_world()
	var c: CombatSystem = w["combat"]
	var got: Array = []
	c.pickup_collected.connect(func(id, kind, pos, healed): got.append(id))
	c.drop_pickup("t/full", "health_large", c.player["pos"])
	run(c, 120)
	check(c.pickups.size() == 1 and got.is_empty(), "at full hp the cell stays and nothing fires")
	c.player["hp"] -= 1.0
	c.step({})
	check(c.pickups.is_empty() and got.size() == 1, "hurt by 1, it is taken on the next step")
	check(is_equal_approx(c.player["hp"], c.player["max_hp"]), "and clamps to max hp")
	w["story"].free()


func test_pickup_rules() -> void:
	var w := _pickup_still_world()
	var c: CombatSystem = w["combat"]
	var at: Vector2 = c.player["pos"]
	check(not c.drop_pickup("t/x", "nope", at), "an unknown kind is refused")
	check(c.drop_pickup("t/a", "health_small", at), "a known kind is placed")
	check(not c.drop_pickup("t/a", "health_large", at + Vector2(1, 0)), "a duplicate id is refused")
	check(c.pickups.size() == 1, "one cell lies")
	c.player["hp"] = 50.0
	c.hitstop = 3
	c.step({})
	check(c.pickups.size() == 1, "nothing is collected during hit-stop")
	c.hitstop = 0
	c.player["hp"] = 0.0
	c.step({})
	check(c.pickups.size() == 1, "nothing is collected while Clay is down")
	c.pickups = []
	c.player["hp"] = 50.0
	c.drop_pickup("t/far", "health_small", at + Vector2(0.9, 0))
	c.step({})
	check(c.pickups.size() == 1, "0.9 tiles away is out of reach")
	c.drop_pickup("t/near", "health_small", at + Vector2(-0.7, 0))
	c.step({})
	check(c.pickups.size() == 1 and c.pickups[0]["id"] == "t/far", "0.7 tiles away is taken")
	w["story"].free()


func _pickup_signature(c: CombatSystem) -> Array:
	var out: Array = []
	for pk in c.pickups:
		out.append([pk["id"], pk["kind"], snappedf(pk["pos"].x, 0.0001), snappedf(pk["pos"].y, 0.0001)])
	out.sort()
	return out


func test_pickups_roundtrip_slice() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	for e in c.enemies:
		c._defeat(e)
	for e in c.enemies:
		if c.pickups.size() >= 2:
			break
		if c.pickup_by_id(e["id"]) == null:
			c.drop_pickup(e["id"], "health_small", e["home"])
	check(c.pickups.size() >= 2, "at least two cells lie (%d)" % c.pickups.size())
	var taken: Dictionary = c.pickups[0]
	c.player["hp"] = 40.0
	c.player["pos"] = taken["pos"]
	c.step({})
	check(c.pickup_by_id(taken["id"]) == null, "one was collected")
	c.player["pos"] = Iso.cell_center(DistrictData.DOWNTOWN["player_spawn"])
	c.player["hp"] = c.player["max_hp"]
	var zone := String(DistrictData.DOWNTOWN["id"])
	var payload := SaveStore.pack(SEED, 1, "new", 10, zone, c.to_save(), w["story"].to_save(), {})
	var data: Dictionary = JSON.parse_string(JSON.stringify(payload))
	var w2 := make_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_save(SaveStore.combat_view(data, zone))
	check(_pickup_signature(c2) == _pickup_signature(c), "the same cells come back (%s)" % [_pickup_signature(c2)])
	check(c2.pickup_by_id(taken["id"]) == null, "the collected one stays gone")
	var before := c2.pickups.size()
	run(c2, 600)
	check(c2.pickups.size() == before, "600 idle ticks add none")
	w["story"].free()
	w2["story"].free()


func test_pickups_roundtrip_region() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var stacks = null
	var arcade = null
	for e in c.enemies:
		if e["zone"] == "the_stacks" and stacks == null:
			stacks = e
		elif e["zone"] == "neon_arcade" and arcade == null:
			arcade = e
	c._defeat(stacks)
	c._defeat(arcade)
	c.pickups = []
	c.drop_pickup(stacks["id"], "health_large", arcade["home"])  # dropped inside the Arcade
	c.drop_pickup(arcade["id"], "health_small", arcade["home"] + Vector2(0.5, 0))
	var here: String = w["region"].zone_of(c.player["pos"])
	var payload := SaveStore.pack_region(SEED, 2, "new", 10, here, c.to_save()["player"], c.zones_to_save(),
		w["story"].to_save(), {})
	var data: Dictionary = JSON.parse_string(JSON.stringify(payload))
	var stack_ids: Array = []
	for pk in data["zones"]["the_stacks"]["pickups"]:
		stack_ids.append(pk["id"])
	check(stack_ids == [stacks["id"]], "the cell is saved under its id's zone (%s)" % [stack_ids])
	check(data["zones"]["neon_arcade"]["pickups"].size() == 1, "the Arcade keeps only its own cell")
	check(data["zones"]["canal_edge"]["pickups"] == [], "a zone with none has an empty list")
	var w2 := make_region_world()
	var c2: CombatSystem = w2["combat"]
	BotRunner.apply_checkpoint(c2, {"player": data["player"], "zones": SaveStore.region_zones(data)})
	check(_pickup_signature(c2) == _pickup_signature(c), "the region's cells come back (%s)" % [_pickup_signature(c2)])
	check(c2.pickup_by_id(stacks["id"])["zone"] == "the_stacks", "the zone is the id's zone")
	w["story"].free()
	w2["story"].free()


func test_pickup_load_is_defensive() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var g: WorldGrid = w["grid"]
	var e0: Dictionary = c.enemies[0]
	var e1: Dictionary = c.enemies[1]
	var e2: Dictionary = c.enemies[2]
	var wall := Vector2(3.5, 3.5)
	check(not g.is_walkable_point(wall), "the test point is inside a building")
	var ok_pos := [e0["home"].x, e0["home"].y]
	var data := {
		"defeated": [e0["id"], e1["id"], e2["id"]],
		"pickups": [
			42,
			{"id": e0["id"], "kind": "nope", "pos": ok_pos},
			{"id": "e99_bruiser", "kind": "health_small", "pos": ok_pos},
			{"id": e0["id"], "kind": "health_small", "pos": ok_pos},
			{"id": e0["id"], "kind": "health_large", "pos": ok_pos},
			{"id": e1["id"], "kind": "health_small", "pos": [1.0]},
			{"id": e2["id"], "kind": "health_large", "pos": [wall.x, wall.y]},
		],
	}
	c.apply_save(data)
	check(c.pickups.size() == 2, "only the valid entry and the fallback survive (%d)" % c.pickups.size())
	var a = c.pickup_by_id(e0["id"])
	check(a != null and a["kind"] == "health_small" and a["pos"] == e0["home"], "the valid one, first kind kept")
	var b = c.pickup_by_id(e2["id"])
	check(b != null and b["pos"] == e2["home"], "a cell in a wall falls back to the enemy's home")
	c.apply_save({"defeated": [e0["id"]], "pickups": "not a list"})
	check(c.pickups.is_empty(), "a non-array is ignored")
	c.apply_save({"defeated": [e0["id"], e1["id"]]})
	check(c.pickups.is_empty() and not c.enemies[0]["alive"] and not c.enemies[1]["alive"], "an old save: dead, no cells")
	w["story"].free()
	var rw := make_region_world()
	var rc: CombatSystem = rw["combat"]
	var arcade = null
	var stacks = null
	for e in rc.enemies:
		if e["zone"] == "neon_arcade" and arcade == null:
			arcade = e
		elif e["zone"] == "the_stacks" and stacks == null:
			stacks = e
	var pos := [arcade["home"].x, arcade["home"].y]
	rc.apply_zones({
		"the_stacks": {"defeated": [stacks["id"]]},
		"neon_arcade": {"defeated": [arcade["id"]], "pickups": [
			{"id": stacks["id"], "kind": "health_small", "pos": pos},
			{"id": arcade["id"], "kind": "health_small", "pos": pos},
		]},
	})
	check(rc.pickups.size() == 1 and rc.pickups[0]["id"] == arcade["id"], "another zone's id is refused in a zone entry")
	rw["story"].free()


## Every enemy dead, every evidence collected but the farthest from Clay.
func _bot_heal_world() -> Dictionary:
	var w := _pickup_still_world()
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	var far = null
	for ev in story.evidence:
		var at := Iso.cell_center(Vector2i(int(ev["cell"][0]), int(ev["cell"][1])))
		if far == null or at.distance_to(c.player["pos"]) > far[1].distance_to(c.player["pos"]):
			far = [ev["id"], at]
	for ev in story.evidence:
		if ev["id"] != far[0]:
			story.collect(ev["id"])
	w["ev_at"] = far[1]
	# A cell 5 tiles from Clay, the walkable compass point pointing most away from the evidence.
	var away: Vector2 = (c.player["pos"] - far[1]).normalized()
	var best = null
	for d in BotPlayer.COMPASS:
		var p: Vector2 = c.player["pos"] + d.normalized() * 5.0
		if not w["grid"].is_walkable_point(p) or w["grid"].find_path(c.player["pos"], p).is_empty():
			continue
		if best == null or d.normalized().dot(away) > best[1]:
			best = [p, d.normalized().dot(away)]
	w["cell_at"] = best[0]
	return w


func test_bot_takes_a_cell_when_hurt() -> void:
	var w := _bot_heal_world()
	var c: CombatSystem = w["combat"]
	var bot := BotPlayer.new(c, w["grid"], w["story"])
	var runner := _attach_runner(w, bot)
	c.drop_pickup("t/heal", "health_small", w["cell_at"])
	c.player["hp"] = 40.0
	check(bot.goal()["kind"] == "heal" and bot.goal()["id"] == "t/heal", "a hurt bot heads for the cell (%s)" % bot.goal()["kind"])
	var t := 0
	while not c.pickups.is_empty() and t < 300:
		runner.tick()
		t += 1
	check(c.pickups.is_empty() and is_equal_approx(c.player["hp"], 60.0), "collected within 300 ticks (%d, hp %f)" % [t, c.player["hp"]])
	runner.tick()
	check(bot.goal()["kind"] == "collect", "then back to the evidence (%s)" % bot.goal()["kind"])
	w["story"].free()
	w = _bot_heal_world()
	c = w["combat"]
	bot = BotPlayer.new(c, w["grid"], w["story"])
	runner = _attach_runner(w, bot)
	c.drop_pickup("t/heal", "health_small", w["cell_at"])
	c.player["hp"] = 80.0
	var healed := false
	for i in 60:
		if bot.goal()["kind"] == "heal":
			healed = true
		runner.tick()
	check(not healed, "at 80 hp the bot never detours for a cell")
	w["story"].free()
	w = _bot_heal_world()
	c = w["combat"]
	var g: WorldGrid = w["grid"]
	bot = BotPlayer.new(c, g, w["story"])
	runner = _attach_runner(w, bot)
	var cell := Iso.cell_of(w["cell_at"])
	g.set_rect_blocked(Rect2i(cell - Vector2i(1, 1), Vector2i(3, 3)), true)
	g.set_rect_blocked(Rect2i(cell, Vector2i(1, 1)), false)
	c.drop_pickup("t/walled", "health_small", Iso.cell_center(cell))
	c.player["hp"] = 40.0
	var sought := false
	var out := ""
	for i in 120:
		if bot.goal()["kind"] == "heal":
			sought = true
		out = runner.tick()
		if out != "":
			break
	check(not sought, "a walled-in cell is ignored")
	check(out != "blocked", "and it never makes the run blocked (%s)" % out)
	w["story"].free()


func test_bot_death_keeps_collected_pickup() -> void:
	for collect in [true, false]:
		var w := make_world()
		var c: CombatSystem = w["combat"]
		var story: StoryDirector = w["story"]
		var runner := _attach_runner(w, _Idle.new())
		var victim: Dictionary = c.enemies[0]
		var near: Vector2 = c.player["pos"] + (Vector2(0.4, 0) if collect else Vector2(5, 0))
		victim["pos"] = near
		c._defeat(victim)
		if c.pickup_by_id(victim["id"]) == null:
			c.drop_pickup(victim["id"], "health_small", near)
		c.player["hp"] = 50.0
		var t := 0
		while t < 5:
			runner.tick()
			t += 1
		check((c.pickup_by_id(victim["id"]) == null) == collect, "collected only when next to Clay (%s)" % collect)
		c.player["hp"] = 0.0
		runner.tick()
		check(runner.deaths == 1, "one death")
		check(c.defeated.has(victim["id"]), "the enemy stays defeated")
		if collect:
			check(c.pickups.is_empty(), "a collected cell does not come back after a retry")
		else:
			check(c.pickup_by_id(victim["id"]) != null, "a cell not yet collected is still there after a retry")
		story.free()


func test_pickup_primitives() -> void:
	var sizes := {}
	for kind in ["health_small", "health_large"]:
		var n := AssetTable.spawn("prop.pickup_" + kind)
		check(n != null, "%s builds" % kind)
		if n == null:
			continue
		var cell := n.get_node_or_null("Cell")
		check(cell != null, "%s has a Cell" % kind)
		check(n.find_children("*", "OmniLight3D", true, false).is_empty(), "%s has no light" % kind)
		check(n.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s has no collider" % kind)
		var longest := 0.0
		for m in cell.get_children():
			if m is MeshInstance3D and m.mesh is BoxMesh:
				longest = maxf(longest, maxf(m.mesh.size.x, m.mesh.size.y))
		sizes[kind] = longest
		n.free()
	check(sizes.get("health_large", 0.0) > sizes.get("health_small", 0.0), "the large cell's bars are longer (%s)" % [sizes])


func test_view_streams_pickups() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, w["story"], rig, w["region"])
	var g: WorldGrid = w["grid"]
	var near_at := Vector2.INF
	var far_at := Vector2.INF
	var p0: Vector2 = c.player["pos"]
	for y in g.size.y:
		for x in g.size.x:
			var pt := Iso.cell_center(Vector2i(x, y))
			if not g.is_walkable_point(pt):
				continue
			var d := pt.distance_to(p0)
			if near_at == Vector2.INF and absf(d - 10.0) < 0.5:
				near_at = pt
			if far_at == Vector2.INF and absf(d - 45.0) < 0.5:
				far_at = pt
	c.drop_pickup("t/near", "health_small", near_at)
	c.drop_pickup("t/far", "health_large", far_at)
	view.sync(0.016)
	check(view.pickup_views.has("t/near"), "a cell 10 tiles away has a view")
	check(not view.pickup_views.has("t/far"), "a cell 45 tiles away has none")
	c.player["pos"] = far_at + Vector2(1.5, 0) if g.is_walkable_point(far_at + Vector2(1.5, 0)) else far_at
	view.sync(0.016)
	check(view.pickup_views.has("t/far"), "moving near it makes its view")
	c.player["pos"] = p0
	c.player["hp"] = 10.0
	c.pickups = [c.pickup_by_id("t/near")]
	view.sync(0.016)
	check(not view.pickup_views.has("t/far"), "a cell gone from the simulation loses its view")
	c.apply_save({"defeated": []})
	view.sync(0.016)
	check(view.pickup_views.is_empty(), "a load with no cells leaves none")
	view.free()
	rig.free()
	w["story"].free()
	# Slice: every cell has a view; reduced motion holds still.
	var s := _fx_view()
	var sc: CombatSystem = s["combat"]
	var sv: WorldView3D = s["view"]
	sc.drop_pickup("t/a", "health_small", Vector2(14.5, 22.5))
	sc.drop_pickup("t/b", "health_large", Vector2(2.5, 14.5))
	sv.sync(0.016)
	check(sv.pickup_views.size() == 2, "on the slice every cell has a view")
	var before := JSON.stringify(sc.to_save())
	sv.set_reduced_motion(true)
	sv.sync(0.5)
	var cell: Node3D = sv.pickup_views["t/a"].get_node("Cell")
	var y0 := cell.position.y
	var r0 := cell.rotation.y
	sv.sync(1.0)
	check(cell.position.y == y0 and cell.rotation.y == r0, "reduced motion: the cell stands still")
	sv.set_reduced_motion(false)
	sv.sync(0.3)
	check(cell.rotation.y != r0, "without it the cell turns")
	check(JSON.stringify(sc.to_save()) == before, "syncing pickups leaves the simulation alone")
	_free_view(s)


func test_view_plays_pickup_fx() -> void:
	var w := _fx_view()
	var view: WorldView3D = w["view"]
	var c: CombatSystem = w["combat"]
	var n := view.fx.plays("pickup_heal")
	c.drop_pickup("t/a", "health_small", c.player["pos"])
	check(view.fx.plays("pickup_heal") == n, "a drop plays nothing")
	c.player["hp"] = 30.0
	c.step({})
	check(c.pickups.is_empty(), "the cell was taken")
	check(view.fx.plays("pickup_heal") == n + 1, "collecting plays pickup_heal once")
	_free_view(w)


# --- interiors (M1-9) ----------------------------------------------------------------

const PRECINCT_DOOR := Vector2i(22, 80)


## A region world with its WorldSpaces (the precinct registered).
func _spaces_world(beat: int = Region.OPEN_ALL) -> Dictionary:
	var w := make_region_world(SEED, beat)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	w["spaces"] = sp
	return w


func test_interior_layout_valid() -> void:
	var rooms := DowntownRegion.interiors()
	check(not rooms.is_empty(), "the region has interiors")
	var door_ids: Array = []
	for d in DowntownRegion.REGION["doors"]:
		door_ids.append(d["id"])
	var cast = JSON.parse_string(FileAccess.get_file_as_string("res://story/data/cast.json"))
	for id in rooms.keys():
		var L: Dictionary = rooms[id]
		check(L["id"] == id, "%s: id matches its key" % id)
		check(door_ids.has(id), "%s has a street door" % id)
		check(cast["interiors"].has(id), "%s is in cast.json interiors" % id)
		var size: Vector2i = L["size"]
		var cells := {}
		var overlap := false
		for b in L["buildings"]:
			var r := Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
			check(Rect2i(Vector2i.ZERO, size).encloses(r), "%s: row %s inside the room" % [id, b])
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					if cells.has(Vector2i(x, y)):
						overlap = true
					cells[Vector2i(x, y)] = true
		check(not overlap, "%s: no rows overlap" % id)
		var room := Interior.new()
		room.build(L)
		var g := room.grid
		check(g.is_walkable(room.spawn()), "%s: spawn walkable" % id)
		for e in room.exits():
			check(g.is_walkable(e), "%s: exit %s walkable" % [id, e])
		var reach := _flood(g, room.exits()[0])
		check(reach.size() == g.walkable_cells().size(), "%s: one walkable piece (%d of %d)" % [id, reach.size(), g.walkable_cells().size()])
		for name in L["landmarks"].keys():
			var cell: Vector2i = L["landmarks"][name]["cell"]
			check(reach.has(cell), "%s: landmark %s reachable from the exit" % [id, name])
		for c in L.get("evidence_sites", []) + L.get("street_lights", []):
			check(g.is_walkable(c), "%s: site %s walkable" % [id, c])
	var office: Dictionary = rooms["clay_office"]
	var g2 := WorldGrid.new()
	g2.build(office)
	check(g2.walkable_cells().size() == 334, "the precinct has 334 walkable tiles (%d)" % g2.walkable_cells().size())


func test_spaces_enter_and_leave() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	check(sp.step(c, {}) == "-", "no interact: no change")
	check(sp.step(c, {"interact": true}) == "clay_office", "interact at the precinct door enters it")
	var room: Interior = sp.interior("clay_office")
	check(c.grid == room.grid and sp.grid() == room.grid, "the combat grid is the interior's")
	check(c.space == "clay_office", "combat simulates the interior")
	check(c.player["pos"] == Iso.cell_center(room.exits()[0]) + Vector2(0, -1), "Clay one tile inside the first exit")
	check(c.player["facing"] == Vector2(0, -1), "facing north")
	var path := sp.grid().find_path(c.player["pos"], Iso.cell_center(room.landmark("clay_desk")["cell"]))
	check(not path.is_empty(), "a path to Clay's desk")
	check(sp.step(c, {"interact": true}) == "", "interact by the exit leaves")
	check(c.player["pos"] == Vector2(22.5, 80.5), "Clay back at the precinct door")
	check(c.grid == w["region"].grid and c.space == "" and sp.current == "", "back on the region grid")
	w["story"].free()


func test_spaces_need_reach_and_idle() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR) + Vector2(0, 3)
	check(sp.step(c, {"interact": true}) == "-", "3 tiles from the door: nothing")
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	c.player["dash_frames"] = 3
	check(sp.step(c, {"interact": true}) == "-", "mid-dash: nothing")
	c.player["dash_frames"] = 0
	c.player["action"] = {"verb": "katana", "frame": 2, "dir": Vector2(0, 1), "hit_ids": []}
	check(sp.step(c, {"interact": true}) == "-", "mid-attack: nothing")
	c.player["action"] = {}
	check(sp.step(c, {"interact": true}) == "clay_office", "idle at the door: in")
	c.player["pos"] = Iso.cell_center(sp.interior("clay_office").spawn())
	check(sp.step(c, {"interact": true}) == "-", "inside, far from an exit: nothing")
	w["story"].free()


func test_door_beat_gating() -> void:
	var r := Region.downtown(1)
	var sp := WorldSpaces.new()
	# M3-10 built the Lantern: the shut-door rule is checked with its layout left out.
	var without := DowntownRegion.interiors()
	without.erase("paper_lantern")
	sp.setup(r, without)
	check(sp.is_door_open(r.door("clay_office")), "the precinct is open at beat 1")
	for b in [1, 6, 15, Region.OPEN_ALL]:
		r.apply_beat(b)
		check(not sp.is_door_open(r.door("paper_lantern")), "no Lantern interior: shut at beat %d" % b)
	check(sp.door_in_reach(Iso.cell_center(r.door("paper_lantern")["cell"])).is_empty(), "a shut door is not in reach")
	var stub := {"id": "paper_lantern", "name": "the Paper Lantern", "size": Vector2i(6, 6), "spawn": Vector2i(2, 2),
		"exits": [Vector2i(2, 5)], "buildings": [], "water": [], "landmarks": {}}
	var rooms := DowntownRegion.interiors()
	rooms["paper_lantern"] = stub
	sp.setup(r, rooms)
	r.apply_beat(5)
	check(not sp.is_door_open(r.door("paper_lantern")), "with a stub: shut at beat 5")
	r.apply_beat(6)
	check(sp.is_door_open(r.door("paper_lantern")), "with a stub: open at beat 6")


func test_enter_space_resets_combat_state() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	var brute = null
	for e in c.enemies:
		if e["role"] == "bruiser" and brute == null:
			brute = e
	var near: Vector2 = c.player["pos"] + Vector2(3, 0)
	brute["pos"] = near if c.grid.is_walkable_point(near, CombatData.ENEMY_RADIUS) else c.player["pos"] + Vector2(-3, 0)
	brute["aggro"] = true
	brute["has_token"] = true
	brute["state"] = "windup"
	c._spawn_projectile("enemy", c.player["pos"] + Vector2(2, 0), Vector2(-1, 0), 8.0, 10.0, 60, 0.25)
	check(c.projectiles.size() == 1, "a shot in flight")
	sp.enter(c, "clay_office")
	check(c.projectiles.is_empty(), "entering clears projectiles")
	check(brute["state"] == "idle" and not brute["aggro"] and not brute["has_token"], "the Bruiser drops the chase and its token")
	check(brute["pos"] == brute["home"], "and is back home")
	var hp: float = c.player["hp"]
	var at: Vector2 = brute["pos"]
	for i in 300:
		c.step({})
		sp.step(c, {})
	check(c.player["hp"] == hp, "300 ticks inside: no damage")
	check(brute["pos"] == at, "the Bruiser has not moved")
	check(c.nearest_visible_enemy(1000.0) == null, "no street enemy is a target inside")
	w["story"].free()


func _save_payload(w: Dictionary, zone: String) -> Dictionary:
	var c: CombatSystem = w["combat"]
	var player: Dictionary = c.to_save()["player"]
	player.merge(w["spaces"].to_save(), true)
	var payload := SaveStore.pack_region(SEED, 2, "new", 10, zone, player, c.zones_to_save(), w["story"].to_save(), {})
	return JSON.parse_string(JSON.stringify(payload))


func _load_payload(parsed: Dictionary) -> Dictionary:
	var w := _spaces_world()
	BotRunner.apply_checkpoint(w["combat"], {"player": parsed["player"], "zones": SaveStore.region_zones(parsed)})
	BotRunner.apply_spaces(w["spaces"], w["combat"], parsed["player"])
	return w


func test_interior_save_roundtrip() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	sp.step(c, {"interact": true})
	var at: Vector2 = Iso.cell_center(sp.interior("clay_office").landmark("varga_desk")["cell"])
	c.player["pos"] = at
	var parsed := _save_payload(w, sp.current)
	check(parsed["player"]["zone"] == "clay_office", "player.zone is the interior id")
	check(parsed["player"]["space"] == "clay_office", "player.space saved")
	check(parsed["zones"].has("clay_office"), "the interior has its own zone entry")
	var w2 := _load_payload(parsed)
	var c2: CombatSystem = w2["combat"]
	var sp2: WorldSpaces = w2["spaces"]
	check(sp2.current == "clay_office" and c2.space == "clay_office", "loads inside")
	check(c2.player["pos"] == at, "at the same spot (%s)" % c2.player["pos"])
	check(c2.grid == sp2.interior("clay_office").grid, "on the interior grid")
	sp2.leave(c2)
	check(c2.player["pos"] == Vector2(22.5, 80.5), "leaving after a load: at the precinct door")
	# A street save still loads on the street.
	var w3 := _spaces_world()
	w3["combat"].player["pos"] = Vector2(30.5, 82.5)
	var p3 := _save_payload(w3, "precinct_row")
	var w4 := _load_payload(p3)
	check(w4["spaces"].current == "" and w4["combat"].player["pos"] == Vector2(30.5, 82.5), "a street save stays on the street")
	for x in [w, w2, w3, w4]:
		x["story"].free()


func test_save_inside_unknown_interior() -> void:
	var w := _spaces_world()
	var parsed := _save_payload(w, "precinct_row")
	parsed["player"]["space"] = "nowhere"
	parsed["player"]["entered_from"] = [22, 80]
	parsed["player"]["pos"] = [3.5, 3.5]
	var w2 := _load_payload(parsed)
	check(w2["spaces"].current == "" and w2["combat"].space == "", "an unknown interior loads on the street")
	check(w2["combat"].player["pos"] == Vector2(22.5, 80.5), "at entered_from")
	parsed["player"]["entered_from"] = [0, 0]
	var w3 := _load_payload(parsed)
	check(w3["combat"].player["pos"] == Iso.cell_center(w3["region"].player_spawn()), "a bad entered_from falls back to the spawn")
	for x in [w, w2, w3]:
		x["story"].free()


func test_replay_codec_interact_bit() -> void:
	var q := ReplayCodec.quantize({"interact": true, "move": Vector2(0, -1)})
	check(q["interact"] == true, "quantize keeps interact")
	check(ReplayCodec.pack(q)[2] == 8, "interact is bit 8")
	check(ReplayCodec.unpack(ReplayCodec.pack(q)) == q, "pack/unpack keeps interact")
	check(ReplayCodec.quantize({})["interact"] == false, "a missing key is false")
	check(ReplayCodec.REPLAY_VERSION >= 3, "replay version 3 or later (M2-5: story commands; 4 since M3-8)")
	var path := "user://test_replay_v1.json"
	var rep := {"replay_version": 1, "seed": "X", "generation_version": 1, "ticks": 2, "deaths": 0,
		"result": "done", "state_hash": 5, "inputs": [[2, 0, 0, 1]]}
	ReplayCodec.save(path, rep)
	var back := ReplayCodec.load(path)
	var want := rep.duplicate()
	want["story"] = []  # M2-5: load() adds the story list
	check(back == want, "a version 1 replay still loads")
	check(ReplayCodec.decode(back["inputs"])[0]["interact"] == false, "and its inputs never interact")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Spawn to the precinct door, in, 60 ticks inside, out, a few steps.
func _door_inputs() -> Array:
	var out: Array = []
	for i in 18:
		out.append({"move": Vector2(0, -1)})
	out.append({"interact": true})
	for i in 60:
		out.append({})
	out.append({"interact": true})
	for i in 10:
		out.append({"move": Vector2(0, 1)})
	return out


func _run_door_replay() -> Dictionary:
	var w := _spaces_world()
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], w["combat"], w["story"],
		BotRunner.ReplaySource.new(_door_inputs()), {"replay": {"state_hash": -1}}, w["spaces"])
	var seen := {}
	while runner.tick() == "":
		seen[w["spaces"].current] = true
	var out := {"hash": runner.state_hash(), "seen": seen, "pos": w["combat"].player["pos"], "inputs": runner._inputs}
	w["story"].free()
	return out


func test_bot_replay_through_door() -> void:
	var a := _run_door_replay()
	var b := _run_door_replay()
	check(a["seen"].has("clay_office"), "the run passes through the precinct")
	check(a["hash"] == b["hash"], "same inputs, same state hash")
	check(a["pos"].distance_to(Vector2(22.5, 80.5)) < 1.5, "and ends back on the street by the door (%s)" % a["pos"])
	var rec: Array = ReplayCodec.decode(ReplayCodec.encode(a["inputs"]))
	check(rec == a["inputs"], "the recording keeps the interact presses")


func test_interact_on_controller() -> void:
	InputSetup.register()
	check("interact" in InputSetup.ACTIONS, "interact is a listed action")
	check(_has_pad_button("interact", JOY_BUTTON_B), "interact is on B")
	var has_e := false
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventKey and ev.physical_keycode == KEY_E:
			has_e = true
	check(has_e, "interact is on E")
	for other in InputSetup.ACTIONS:
		if other != "interact":
			check(not _has_pad_button(other, JOY_BUTTON_B), "B is not also %s" % other)


func test_interior_view_builds() -> void:
	var room := Interior.new()
	room.build(InteriorClayOffice.LAYOUT)
	var iv := InteriorView.new()
	iv.setup(room)
	check(iv.rows == InteriorClayOffice.LAYOUT["buildings"].size(), "one node per layout row")
	check(iv.budget_lights.size() == InteriorClayOffice.LAYOUT["street_lights"].size(), "every ceiling lamp is in the budget")
	var walls := 0
	for n in iv.get_children():
		if n is StaticBody3D and n.collision_layer == CameraRig.OCCLUDER_LAYER and n.has_meta("fade_materials"):
			walls += 1
	check(walls >= 7, "walls (and tall shelves) are occluders that fade (%d)" % walls)
	check(iv.find_child("Window", true, false) != null, "the office window is in the north wall")
	iv.apply_quality({"max_dynamic_lights": 2})
	check(iv.budget_lights[1].visible and not iv.budget_lights[2].visible, "the light budget hides from the end")
	iv.free()
	# WorldView3D follows the space.
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, w["story"], rig, w["region"], sp)
	var before := JSON.stringify(c.to_save())
	view.sync(0.016)
	check(view.region_view.visible and view.interior_views.is_empty(), "on the street: region shown, no room built")
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	sp.enter(c, "clay_office")
	view.sync(0.016)
	var room_view: InteriorView = view.interior_view("clay_office")
	check(room_view != null and room_view.visible, "inside: the room is shown")
	check(not view.region_view.visible and view.region_view.process_mode == Node.PROCESS_MODE_DISABLED, "inside: the region is hidden and out of physics")
	check(not view.weather.visible, "no rain indoors")
	var shown := 0
	for id in view.enemy_views.keys():
		if view.enemy_views[id].visible:
			shown += 1
	check(shown == 0, "no street enemy is drawn inside")
	for id in view.evidence_views.keys():
		check(not view.evidence_views[id].visible, "street evidence hidden inside")
	sp.leave(c)
	view.sync(0.016)
	check(view.region_view.visible and not room_view.visible, "outside again: the reverse")
	check(view.weather.visible, "rain again")
	check(view.interior_view("clay_office") == room_view, "the room is kept, not rebuilt")
	sp.leave(c)
	var after_c := c.to_save()
	check(after_c["player"]["pos"] == [22.5, 80.5], "the view never moved Clay")
	view.free()
	rig.free()
	w["story"].free()
	check(before != "", "simulation snapshot taken")


func test_prompt_text() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	check(sp.prompt(Iso.cell_center(PRECINCT_DOOR)) == "enter the precinct", "at the door")
	check(sp.prompt(Iso.cell_center(PRECINCT_DOOR) + Vector2(0, 4)) == "", "away from it")
	var without := DowntownRegion.interiors()
	without.erase("paper_lantern")
	var sp2 := WorldSpaces.new()
	sp2.setup(w["region"], without)
	check(sp2.prompt(Iso.cell_center(w["region"].door("paper_lantern")["cell"])) == "", "a shut door has no prompt")
	check(sp.prompt(Iso.cell_center(w["region"].door("paper_lantern")["cell"])) == "enter the Paper Lantern", "the built Lantern has one (M3-10)")
	sp.enter(c, "clay_office")
	check(sp.prompt(c.player["pos"]) == "leave", "by the exit")
	check(sp.prompt(Iso.cell_center(sp.interior("clay_office").spawn())) == "", "elsewhere inside")
	check(Hud.prompt_text("enter the precinct", false) == "E: enter the precinct", "keyboard wording")
	check(Hud.prompt_text("leave", true) == "B: leave", "pad wording")
	check(Hud.prompt_text("", true) == "", "no action, no prompt")
	w["story"].free()


## M1-15 test 17: cells lie on the street and wait there while Clay is inside.
func test_pickups_wait_outside() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	sp.enter(c, "clay_office")
	c.drop_pickup("t/door", "health_small", Iso.cell_center(PRECINCT_DOOR))
	var room: Interior = sp.interior("clay_office")
	# A street cell whose coordinates coincide with a spot inside the room.
	c.drop_pickup("t/overlap", "health_small", Iso.cell_center(room.spawn()))
	c.player["hp"] = 20.0
	for cell in [Vector2i(22, 13), room.spawn(), Vector2i(11, 14)]:
		c.player["pos"] = Iso.cell_center(cell)
		for i in 20:
			c.step({})
	check(c.pickup_by_id("t/door") != null and c.pickup_by_id("t/overlap") != null, "60 ticks inside, even on the street cell's coordinates: not collected")
	check(c.player["hp"] == 20.0, "and no heal")
	c.player["pos"] = Iso.cell_center(room.exits()[0])
	sp.leave(c)
	c.step({})
	check(c.pickup_by_id("t/door") == null and c.player["hp"] > 20.0, "leave: collected")
	w["story"].free()


# --- city toasts in the region (M1-18) ------------------------------------------------

func test_city_one_toast_per_turn() -> void:
	var r := Region.downtown()
	var names := {}
	for id in r.zone_ids():
		names[id] = r.zone_name(id)
	var city := LivingCity.new()
	city.setup(SEED, r.zone_ids(), names)
	var heard: Array = []
	city.city_event.connect(func(t): heard.append(t))
	for id in city.districts.keys():
		city.districts[id]["stability"] = 30.0
	city.districts["the_stacks"]["stability"] = 20.0
	city.advance(LivingCity.TURN_SECONDS)
	check(heard.size() == 1, "five records at low stability: one toast a turn (%d)" % heard.size())
	check(heard.size() > 0 and heard[0] == "Civilian losses reported in The Stacks.", "about the worst zone, by its region name: %s" % [heard])
	heard.clear()
	city.districts["canal_edge"]["stability"] = 1.0
	city.advance(LivingCity.TURN_SECONDS)
	check(heard == ["Canal Edge has fallen to the Gates."], "a zone falling outranks losses: %s" % [heard])
	heard.clear()
	for id in city.districts.keys():
		city.districts[id]["stability"] = 30.0
		city.districts[id]["failed"] = false
	city.advance(LivingCity.TURN_SECONDS)
	check(heard == ["Civilian losses reported in Precinct Row."], "a tie goes to record order: %s" % [heard])
	for id in city.districts.keys():
		check(_near(city.districts[id]["stability"], 28.5), "every record still moves (%s)" % id)
	heard.clear()
	for id in city.districts.keys():
		city.districts[id]["stability"] = 80.0
	city.advance(LivingCity.TURN_SECONDS)
	check(heard.is_empty(), "a calm city says nothing")
	city.free()
	var slice := LivingCity.new()
	slice.setup(SEED)
	var said: Array = []
	slice.city_event.connect(func(t): said.append(t))
	slice.districts["downtown"]["stability"] = 30.0
	slice.advance(LivingCity.TURN_SECONDS)
	check(said == ["Civilian losses reported in Downtown."], "the slice keeps its one record and wording: %s" % [said])
	slice.free()


# --- M2-1: beat sheet, case generator, case validator ------------------------

func _cast() -> Dictionary:
	return StoryDirector.load_cast()


func _site_counts() -> Dictionary:
	return Region.downtown().as_district()["site_counts"]


func _case(seed: String = SEED, opts: Dictionary = {}) -> Dictionary:
	return CaseGenerator.generate(seed, _cast(), _site_counts(), opts)


## Plays a case eagerly and stops once it has done everything beat `until` allows.
func _case_played_to(case: Dictionary, until: int) -> CaseState:
	var state := CaseState.new()
	var moved := true
	while moved:
		moved = false
		for c in state.available(case):
			if state.find(case, c["id"]):
				moved = true
		if state.beat < until and state.advance(case):
			moved = true
	return state


func _rule_errors(case: Dictionary, rule: String) -> int:
	var n := 0
	for e in CaseValidator.validate(case, _cast())["errors"]:
		if String(e).begins_with(rule):
			n += 1
	return n


func _case_clue(case: Dictionary, id: String) -> Dictionary:
	return CaseState.clue(case, id)


func test_beat_sheet_shape() -> void:
	check(BeatSheet.BEATS.size() == 15 and BeatSheet.COUNT == 15, "fifteen beats")
	var ids := {}
	var zones := {}
	for z in _cast()["zones"] + _cast()["interiors"]:
		zones[z] = true
	for i in BeatSheet.BEATS.size():
		var b: Dictionary = BeatSheet.BEATS[i]
		check(int(b["n"]) == i + 1, "beat %d is numbered in order" % (i + 1))
		ids[b["id"]] = true
		for key in ["name", "unlock", "opens", "closes", "meets", "loses", "quests", "city"]:
			check(b.has(key), "beat %d has %s" % [i + 1, key])
		for z in b["opens"] + b["closes"]:
			check(zones.has(z), "beat %d opens or closes a known place (%s)" % [i + 1, z])
		for t in b["unlock"]:
			var rest := String(t)
			for slot in BeatSheet.SLOTS:
				rest = rest.replace("{%s}" % slot, "x")
			check(not rest.contains("{") and not rest.contains("}"), "beat %d unlock uses known slots only (%s)" % [i + 1, t])
	check(ids.size() == 15, "beat ids are unique")
	check(BeatSheet.BEATS[0]["unlock"].is_empty(), "the Opening Image needs nothing")
	check(BeatSheet.BEATS[8]["id"] == "midpoint" and CaseData.BEAT_MIDPOINT == 9, "beat 9 is the Midpoint")
	check(BeatSheet.BEATS[10]["id"] == "all_is_lost" and CaseData.BEAT_ALL_IS_LOST == 11, "beat 11 is All Is Lost")
	check(BeatSheet.BEATS[13]["id"] == "finale" and CaseData.BEAT_FINALE == 14, "beat 14 is the Finale")
	check(BeatSheet.BEATS[10]["loses"].get("ally", "") == "varga", "All Is Lost costs Varga")
	var cast := BeatSheet.cast(CaseGenerator.canon_truth(_cast()))
	for b in cast:
		for u in b["unlock"]:
			check(not String(u).contains("{"), "cast unlock is filled (%s)" % u)
	check(cast[13]["unlock"].has("alibi_true:lin:shuttle_0210"), "canon Finale waits for Lin's 02:10 shuttle: %s" % [cast[13]["unlock"]])
	check(BeatSheet.BEATS[13]["unlock"].has("alibi_true:{culprit}:{gap}"), "casting never edits the sheet itself")


func test_beat_sheet_matches_region() -> void:
	var zone_ids: Array = _cast()["zones"]
	for n in range(1, 16):
		var region := Region.downtown(n)
		var want: Array = []
		for z in region.open_zones():
			want.append(z)
		want.sort()
		var got: Array = []
		for z in BeatSheet.open_at(n):
			if zone_ids.has(z):
				got.append(z)
		got.sort()
		check(got == want, "beat %d: sheet opens %s, region gates give %s" % [n, got, want])
	for d in DowntownRegion.REGION["doors"]:
		var id := String(d["id"])
		var from := int(d["open_from"])
		check(BeatSheet.is_open(id, from) and (from == 1 or not BeatSheet.is_open(id, from - 1)),
			"door %s opens at beat %d on the sheet too" % [id, from])
	check(not BeatSheet.is_open("helix_plaza", 11) and BeatSheet.is_open("helix_plaza", 10), "the Plaza closes at beat 11")
	check(not BeatSheet.is_open("helix_plaza", 15), "and stays closed")


func test_case_data_tables() -> void:
	var cast := _cast()
	var region := Region.downtown()
	var marks := {}
	for name in region.landmark_names():
		marks[name] = String(region.landmark(name)["zone"])
	for name in InteriorClayOffice.LAYOUT["landmarks"].keys():
		marks[name] = "clay_office"
	for place in CaseData.PLACES:
		check(marks.get(place, "") == CaseData.PLACES[place], "place %s is a landmark of %s" % [place, CaseData.PLACES[place]])
	for name in marks:
		check(CaseData.PLACES.has(name), "landmark %s is in CaseData.PLACES" % name)
	var by_id := {}
	for c in cast["core"]:
		by_id[c["id"]] = c
	var capable: Array = []
	for c in cast["core"]:
		if c["culprit_capable"]:
			capable.append(c["id"])
	capable.sort()
	var suspects: Array = CaseData.SUSPECTS.duplicate()
	suspects.sort()
	check(capable == suspects, "CaseData.SUSPECTS are the culprit-capable core cast")
	check(CaseData.EVIDENCE_KINDS == cast["evidence_kinds"], "evidence kinds match the cast file")
	for m in cast["methods"]:
		check(CaseData.METHODS.has(m), "method %s has a table row" % m)
	for s in CaseData.SUSPECTS:
		check(CaseData.PEOPLE.has(s), "%s has a people row" % s)
		check(by_id[s]["motives"].has(CaseData.PEOPLE[s]["motive"]), "%s's theory motive is one of theirs" % s)
		for m in by_id[s]["methods"]:
			check(CaseData.METHODS[m]["access"].has(s), "%s has means for %s" % [s, m])
		for key in ["clear", "gap_clue"]:
			var row: Dictionary = CaseData.PEOPLE[s][key]
			var zone := CaseData.zone_of_place(row["place"])
			check(zone != "" and zone != "helix_plaza", "%s %s is somewhere that never closes (%s)" % [s, key, row["place"]])
		var keys := CaseData.keystones_for(s, by_id[s]["methods"])
		check(not keys.is_empty(), "%s can be shielded by some keystone" % s)
		for k in keys:
			check(not CaseData.theory_pairs(s, k).is_empty() and not CaseData.methods_for(k, by_id[s]["methods"]).is_empty(),
				"%s with %s has theories and a method" % [s, k])
	for k in cast["keystones"]:
		check(CaseData.KEYSTONES.has(k), "keystone %s has a table row" % k)
		check(by_id[CaseData.KEYSTONES[k]["holder"]]["keystone"] == k, "keystone %s is held by who the cast file says" % k)
		for pair in CaseData.theory_pairs("lin", k) + CaseData.theory_pairs("kade", k):
			check(pair[0] != pair[1] and pair[0] != CaseData.KEYSTONES[k]["holder"], "first theory is never the holder (%s)" % [pair])
	for f in CaseData.FIRST_THEORIES:
		check(CaseData.SUSPECTS.has(f), "first theory %s is a suspect" % f)
		check(CaseData.FIRST_THEORIES[f]["kind"] != CaseData.PEOPLE[f]["clear"]["kind"], "%s: herring and clearing kinds differ" % f)
	check(CaseData.zone_of_place("nowhere") == "" and CaseData.source_person("talk:seo") == "seo"
		and CaseData.source_person("site") == "" and CaseData.source_kind("interview:kade") == "interview", "lookups")


func test_canon_case() -> void:
	var cast := _cast()
	var case := _case()
	check(bool(case["ok"]), "the Canon Case validates: %s" % [case["errors"]])
	check(case["mode"] == "canon" and int(case["attempt"]) == 0 and int(case["version"]) == 2, "canon, first attempt, version 2")
	var t: Dictionary = case["truth"]
	for key in ["culprit", "motive", "method", "tod_true", "tod_reported", "accomplice", "keystone", "first_theory", "second_theory"]:
		check(t[key] == cast["canon"][key], "canon %s is %s" % [key, cast["canon"][key]])
	check(t["keystone_holder"] == "castellan", "Castellan holds the canon keystone")
	check(_case("SOME-OTHER-SEED", {"mode": "canon"})["truth"] == t, "mode canon forces the canon truth on any seed")
	check(_case("SOME-OTHER-SEED")["mode"] == "new", "any other seed is a New Case")
	var text := JSON.stringify(case)
	var thawed: Dictionary = JSON.parse_string(text)  # numbers come back as floats
	check(CaseValidator.validate(thawed, cast)["ok"], "a case read back from JSON still validates (it can be frozen as canon_case.json): %s" % [CaseValidator.validate(thawed, cast)["errors"]])
	var thawed_end: CaseState = CaseValidator.walk(thawed)["state"]
	var fresh_end: CaseState = CaseValidator.walk(case)["state"]
	check(JSON.stringify(thawed_end.to_save()) == JSON.stringify(fresh_end.to_save()), "and plays to the same end")
	check(not text.contains("Vector") and not text.contains("("), "no vectors in a case")
	var kinds := {}
	for c in case["clues"]:
		kinds[c["kind"]] = true
	check(kinds.size() == 5, "the Canon Case uses all five evidence kinds (%s)" % [kinds.keys()])
	check(case["truth_facts"].has("truth:culprit:lin") and not case["facts"].has("truth:culprit:lin"), "truth facts are kept apart from what clues reveal")
	check(CaseGenerator.accusation_facts(case).size() == 9, "five pillar facts and four clearing facts: %s" % [CaseGenerator.accusation_facts(case)])


func test_canon_case_follows_the_bible() -> void:
	var case := _case()
	var w := CaseValidator.walk(case)
	var learned: Dictionary = w["learned"]
	var state: CaseState = w["state"]
	check(state.beat == 15 and state.accused == "lin", "the eager walk ends at the Final Image with Lin accused (beat %d, %s)" % [state.beat, state.accused])
	var expect := {
		"standing:call_logged": 1, "tod_reported:0220_0240": 3, "lie:castellan": 3,
		"trace:purge_lock:frost_burn": 4, "lie:kade": 4, "lie:lin": 4, "lie:rhee": 4,
		"standing:courier_meeting": 5, "seen:okafor:shuttle_stop:around_0200": 6, "lie:okafor": 7,
		"herring:okafor:courier_case": 8, "caught:okafor": 8, "secret:okafor": 8,
		"clears:okafor:lantern_camera": 9, "herring_explained:okafor": 9, "motive_doc:buried_test_data:lin": 9,
		"herring:kade:badge_0205": 9, "gate:the_stacks:open": 9,
		"secret:varga": 11, "standing:does_not_fit": 12,
		"keystone_doc:tod_shift:probe_note": 13, "caught:castellan": 13, "tod_true:0150_0200": 13,
		"clears:kade:gate_camera": 13, "alibi_true:lin:shuttle_0210": 13,
		"trace:purge_lock:console_override": 14, "access:lin:lattice_key": 14, "accused:lin": 14,
		"standing:routing_code": 15,
	}
	for f in expect:
		check(int(learned.get(f, 0)) == expect[f], "%s is learned at beat %d (got %d)" % [f, expect[f], learned.get(f, 0)])
	check(not state.knows("accomplice"), "the Canon Case has no accomplice")
	check(_case_clue(case, "c_lie_okafor")["zone"] == "paper_lantern", "Okafor lies in his booth at the Lantern")
	check(_case_clue(case, "c_decisive_trace")["zone"] == "sublevel_seven", "the override record is in Sublevel Seven")
	check(case["beats"][10]["closes"] == ["helix_plaza"], "All Is Lost closes the Plaza")


func test_case_determinism() -> void:
	var a := JSON.stringify(_case("WG-CASE-7"))
	check(a == JSON.stringify(_case("WG-CASE-7")), "same seed, same case")
	var truths := {}
	var sites := {}
	for i in 24:
		var c := _case("WG-DET-%d" % i)
		truths[JSON.stringify(c["truth"])] = true
		sites[JSON.stringify([_case_clue(c, "c_gate_residue")["site"], _case_clue(c, "c_mid_trace")["site"]])] = true
	check(truths.size() >= 12, "24 seeds give many different truths (%d)" % truths.size())
	check(sites.size() >= 6, "evidence sites move with the seed (%d)" % sites.size())
	var canon_a := _case()
	var canon_b := _case("X", {"mode": "canon"})
	check(JSON.stringify(canon_a["clues"]) != "" and canon_a["truth"] == canon_b["truth"], "canon truth does not depend on the seed text")


func test_cases_valid_across_seeds() -> void:
	var cast := _cast()
	var counts := {"culprit": {}, "motive": {}, "method": {}, "keystone": {}, "first_theory": {}, "second_theory": {}, "tod_true": {}}
	var with_helper := 0
	var bad := 0
	var rerolled := 0
	var total := 500  # M3-1: was 300
	for i in total:
		var c := _case("WG-SWEEP-%d" % i)
		if not bool(c["ok"]):
			bad += 1
			if bad <= 3:
				print("  WG-SWEEP-%d: %s" % [i, c["errors"]])
			continue
		if int(c["attempt"]) > 0:
			rerolled += 1
		for key in counts:
			counts[key][c["truth"][key]] = int(counts[key].get(c["truth"][key], 0)) + 1
		if c["truth"]["accomplice"] != "":
			with_helper += 1
			check(c["truth"]["accomplice"] != c["truth"]["culprit"] and c["truth"]["accomplice"] != "varga", "accomplice is someone else, never Varga")
		var lazy: CaseState = CaseValidator.lazy_walk(c)["state"]
		check(lazy.knows_all(CaseGenerator.accusation_facts(c)), "WG-SWEEP-%d: the lazy player can still finish" % i)
	check(bad == 0, "%d of %d seeds give a valid case" % [total - bad, total])
	check(rerolled == 0, "a rolled truth is valid by construction: no re-rolls (%d)" % rerolled)
	check(counts["culprit"].size() == 5, "every suspect is the culprit somewhere: %s" % [counts["culprit"]])
	check(counts["motive"].size() == cast["motives"].size(), "every motive appears: %s" % [counts["motive"]])
	check(counts["method"].size() == cast["methods"].size(), "every method appears: %s" % [counts["method"]])
	check(counts["keystone"].size() == cast["keystones"].size(), "every keystone appears: %s" % [counts["keystone"]])
	check(counts["first_theory"].size() == CaseData.FIRST_THEORIES.size(), "every first theory appears: %s" % [counts["first_theory"]])
	check(counts["tod_true"].size() == CaseData.TOD_WINDOWS.size(), "every time-of-death window appears")
	for s in counts["culprit"]:
		check(int(counts["culprit"][s]) >= total / 10, "%s is the culprit often enough (%d)" % [s, counts["culprit"][s]])
	check(with_helper > total / 4 and with_helper < total * 3 / 4, "about half the cases have an accomplice (%d)" % with_helper)


func test_case_fact_vocabulary() -> void:
	var seen_kinds := {}
	for i in 40:
		var c := _case("WG-VOCAB-%d" % i)
		for f in c["facts"]:
			var kind := String(f).split(":")[0]
			seen_kinds[kind] = true
			check(CaseData.FACT_KINDS.has(kind), "fact %s uses a kind from the bible's vocabulary" % f)
			if kind == "standing":
				check(CaseData.STANDING.has(String(f).split(":")[1]), "standing fact %s is listed" % f)
			check(String(f) == String(f).to_lower() and not String(f).contains(" "), "fact ids are lower case with no spaces (%s)" % f)
		for clue in c["clues"]:
			for r in clue["requires"]:
				check(c["facts"].has(r) or r == "standing:accusation_made", "%s requires a fact some clue reveals (%s)" % [clue["id"], r])
	for kind in ["standing", "secret", "lie", "caught", "alibi_claim", "alibi_true", "seen", "access", "trace",
			"tod_reported", "tod_true", "motive_doc", "clears", "herring", "herring_explained", "gate", "keystone_doc", "accomplice"]:
		check(seen_kinds.has(kind), "cases use fact kind %s" % kind)


## Each rule must be able to fail: break a valid case one way and look for that rule.
func test_case_rules_bite() -> void:
	var good := _case()
	check(CaseValidator.validate(good, _cast())["ok"], "the unbroken case passes")
	var c := good.duplicate(true)
	for clue in c["clues"]:
		if CaseData.source_person(clue["source"]) == "lin":
			clue["source"] = "record"
	check(_rule_errors(c, "R1") == 1, "R1: a culprit never met is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_opportunity")["required"] = false
	check(_rule_errors(c, "R2") > 0, "R2: an accusation fact behind an optional clue is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_first_sighting")["fallback"] = ""
	check(_rule_errors(c, "R2") == 1, "R2: a required clue that needs a side character with no fallback is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_clear_first")["reveals"].erase("herring_explained:okafor")
	check(_rule_errors(c, "R3") == 1, "R3: an unexplained herring is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_clear_first")["kind"] = "forensic"
	check(_rule_errors(c, "R3") == 1, "R3: clearing by the kind of evidence that accused is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_clear_first")["beat"] = 10
	check(_rule_errors(c, "R4") == 1, "R4: a first theory not cleared at the Midpoint is reported")
	c = good.duplicate(true)
	c["beats"][10]["loses"] = {}
	check(_rule_errors(c, "R5") == 1, "R5: an All Is Lost that takes nothing is reported")
	c = good.duplicate(true)
	var moved := _case_clue(c, "c_clear_rhee")
	moved["zone"] = "helix_plaza"
	moved["place"] = "plaza_gate"
	check(_rule_errors(c, "R5") > 0, "R5: a required clue left in the zone that closes is reported")
	check(_rule_errors(c, "R2") == 0, "and only R5 sees it: the eager route still works")
	c = good.duplicate(true)
	_case_clue(c, "c_does_not_fit")["beat"] = 10
	check(_rule_errors(c, "R6") > 0, "R6: a beat that can be unlocked early is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_story_printed")["reveals"] = ["standing:camera_wiped"]
	check(_rule_errors(c, "R6") > 0, "R6: an unlock fact nothing reveals is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_varga_report")["reveals"].append("clears:lin:terminal_session")
	c["facts"].append("clears:lin:terminal_session")
	check(_rule_errors(c, "R7") > 0, "R7: a fact that clears the culprit is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_clear_castellan")["reveals"] = ["standing:camera_wiped"]
	c["facts"].erase("clears:castellan:morgue_intake")
	check(_rule_errors(c, "R7") > 0, "R7: an innocent nothing clears is reported")


func test_case_shape_checks_bite() -> void:
	var cast := _cast()
	var good := _case("WG-SHAPE-1")
	check(bool(good["ok"]), "a valid case to start from")
	var c := good.duplicate(true)
	c["clues"][3]["reveals"].append("truth:culprit:%s" % c["truth"]["culprit"])
	check(_rule_errors(c, "shape") > 0, "a clue may never reveal a truth fact")
	c = good.duplicate(true)
	_case_clue(c, "c_gate_residue")["site"] = -1
	check(_rule_errors(c, "shape") > 0, "a seeded clue without a site is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_gate_residue")["reveals"] = ["standing:aperture_open"]
	check(_rule_errors(c, "shape") > 0, "a dimensional clue must say something about the aperture")
	c = good.duplicate(true)
	_case_clue(c, "c_scene_trace")["beat"] = 3
	check(_rule_errors(c, "shape") > 0, "a clue in a zone that is not open yet is reported")
	c = good.duplicate(true)
	_case_clue(c, "c_calendar")["place"] = "seo_cart"
	check(_rule_errors(c, "shape") > 0, "a place outside the clue's zone is reported")
	c = good.duplicate(true)
	c["clues"].append(c["clues"][0].duplicate(true))
	check(_rule_errors(c, "shape") > 0, "duplicate clue ids are reported")
	for bad in [{"culprit": "varga"}, {"motive": "board_coup", "culprit": "lin"}, {"keystone": "nonsense"},
			{"second_theory": "okafor", "first_theory": "okafor"}, {"accomplice": "varga"}, {"tod_true": "0300_0310"}]:
		var truth := CaseGenerator.canon_truth(cast)
		for key in bad:
			truth[key] = bad[key]
		var verdict := CaseValidator.validate({"version": 2, "seed": "x", "mode": "new", "truth": truth, "beats": [],
			"clues": [], "facts": [], "accusation": {}}, cast)
		check(not verdict["ok"], "truth %s is refused" % [bad])
	var holder_is_culprit := CaseGenerator.canon_truth(cast)
	holder_is_culprit["culprit"] = "castellan"
	holder_is_culprit["motive"] = "blackmail_ledger"
	check(not _case("x", {"truth": holder_is_culprit})["ok"], "a culprit who holds the keystone is refused")
	check(not CaseValidator.validate({}, cast)["ok"], "an empty case is refused, not crashed on")
	check(_case("x", {"truth": CaseGenerator.canon_truth(cast)})["ok"], "a given valid truth builds")
	check(not _case("x", {"mode": "new"}).is_empty() and not CaseGenerator.generate("x", cast, {})["ok"],
		"without evidence sites the generator reports failure instead of inventing them")


func test_case_reroll_on_sub_seed() -> void:
	var cast := _cast()
	var calls := [0]
	var picky := func(case: Dictionary) -> Dictionary:
		calls[0] += 1
		if int(case["attempt"]) < 2:
			return {"ok": false, "errors": ["test: refused"]}
		return CaseValidator.validate(case, cast)
	var a := _case("WG-REROLL", {"check": picky})
	var b := _case("WG-REROLL", {"check": picky})
	check(bool(a["ok"]) and int(a["attempt"]) == 2 and calls[0] == 6, "a refused case is rolled again on the next sub-seed (attempt %d)" % a["attempt"])
	check(JSON.stringify(a) == JSON.stringify(b), "the re-roll is deterministic")
	var plain := _case("WG-REROLL")
	check(int(plain["attempt"]) == 0, "without the refusal the first attempt stands")
	var differs := false
	for i in 12:
		var x := _case("WG-REROLL-%d" % i)
		var y := _case("WG-REROLL-%d" % i, {"check": picky})
		if JSON.stringify(x["truth"]) != JSON.stringify(y["truth"]) or JSON.stringify(x["clues"]) != JSON.stringify(y["clues"]):
			differs = true
	check(differs, "a sub-seed is a different stream")
	var never := func(_case_arg: Dictionary) -> Dictionary:
		return {"ok": false, "errors": ["test: never"]}
	var failed := _case("WG-REROLL", {"check": never})
	check(not bool(failed["ok"]) and failed["errors"] == ["test: never"] and int(failed["attempt"]) == CaseData.MAX_ATTEMPTS - 1,
		"after MAX_ATTEMPTS the generator reports failure")


func test_case_state_progress() -> void:
	var case := _case()
	var state := CaseState.new()
	var beats: Array = []
	var facts: Array = []
	state.beat_changed.connect(func(b): beats.append(b))
	state.fact_revealed.connect(func(f): facts.append(f))
	check(state.beat == 1 and not state.can_advance(case), "starts at beat 1 and cannot advance on nothing")
	check(not state.find(case, "c_scene_trace"), "a clue in a closed zone cannot be found")
	check(not state.find(case, "c_nope"), "an unknown clue cannot be found")
	var open: Array = []
	for c in state.available(case):
		open.append(c["id"])
	check(open == ["c_call"], "beat 1 offers the phone call only: %s" % [open])
	check(state.find(case, "c_call") and not state.find(case, "c_call"), "a clue is found once")
	check(facts == ["standing:call_logged"], "finding it reveals its facts")
	check(state.advance(case) and state.beat == 2 and beats == [2], "then the beat advances, once")
	check(not state.advance(case), "and not twice")
	state.known["clears:kade:gate_camera"] = true
	check(state.knows("clears:kade") and state.knows("clears:kade:gate_camera") and not state.knows("clears:kad")
		and not state.knows("clears:lin"), "a requirement is met by the fact or by a fact below it, on whole segments")
	state = _case_played_to(case, 8)
	check(state.beat == 8 and not state.found.has("c_catch_castellan"), "play stops where asked")
	check(not state.find(case, "c_clear_first"), "beat 9 clues wait for beat 9")
	check(_case_clue(case, "c_catch_first")["requires"] == ["herring:okafor:courier_case"], "the interview needs the evidence that contradicts the lie")
	state = _case_played_to(case, 11)
	var gone: Array = []
	for c in case["clues"]:
		if c["zone"] == "helix_plaza" and not state.found.has(c["id"]):
			gone.append(c["id"])
	check(gone.is_empty(), "the eager player left nothing in the Plaza")
	var lazy := CaseState.new()
	for id in ["c_call"]:
		lazy.find(case, id)
	lazy.beat = 11
	check(not lazy.find(case, "c_scene_trace"), "after beat 11 nothing in the Plaza can be found")


func test_case_state_accusation() -> void:
	var case := _case()
	var state := _case_played_to(case, 13)
	check(not state.can_accuse(case) and state.accuse(case, "lin").is_empty(), "no accusation before the Finale")
	state = _case_played_to(case, 14)
	check(state.beat == 14 and state.can_accuse(case), "the accusation opens in the Finale once the decisive trace is found")
	check(state.accuse(case, "varga").is_empty() and state.accused == "", "only a suspect can be accused")
	var wrong := state.accuse(case, "kade")
	check(wrong == {"suspect": "kade", "correct": false, "supported": false}, "a wrong accusation is recorded as wrong and unsupported: %s" % [wrong])
	check(state.accuse(case, "lin").is_empty() and state.accused == "kade", "an accusation is permanent")
	check(state.knows("accused:kade") and state.advance(case) and state.beat == 15, "the case still reaches the Final Image")
	var right := _case_played_to(case, 14)
	check(right.accuse(case, "lin") == {"suspect": "lin", "correct": true, "supported": true}, "the right name with all three pillars")
	var early := _case_played_to(case, 13)
	early.beat = 14
	early.known["trace:purge_lock:console_override"] = true
	var thin := early.accuse(case, "lin")
	check(thin.get("correct", false) and not thin.get("supported", true), "right name, missing a pillar: correct but unsupported")


func test_case_state_save() -> void:
	var case := _case()
	var state := _case_played_to(case, 9)
	var data := state.to_save()
	check(not JSON.stringify(data).contains("(") and JSON.parse_string(JSON.stringify(data)) is Dictionary, "progress is plain JSON")
	check(data["beat"] == 9 and data["facts"].has("clears:okafor:lantern_camera") and data["found"].has("c_courier_case") and data["accused"] == "", "shape: beat, facts, found, accused")
	var back := CaseState.new()
	back.apply_save(case, JSON.parse_string(JSON.stringify(data)))
	check(JSON.stringify(back.to_save()) == JSON.stringify(data), "round trip")
	var a: Array = []
	var b: Array = []
	for c in state.available(case):
		a.append(c["id"])
	for c in back.available(case):
		b.append(c["id"])
	check(a == b and back.can_advance(case) == state.can_advance(case), "a loaded state offers the same clues")
	var odd := CaseState.new()
	odd.apply_save(case, {"beat": 99, "found": ["c_call", "c_from_another_build"], "accused": "nobody", "facts": ["standing:call_logged"]})
	check(odd.beat == 15 and odd.found.keys() == ["c_call"] and odd.accused == "", "a strange save is clamped, not trusted")
	var empty := CaseState.new()
	empty.apply_save(case, {})
	check(empty.beat == 1 and empty.known.is_empty(), "an empty save is a fresh case")
	var done := _case_played_to(case, 14)
	done.accuse(case, "rhee")
	var again := CaseState.new()
	again.apply_save(case, done.to_save())
	check(again.accused == "rhee" and not again.can_accuse(case), "an accusation survives a load: it cannot be taken back")


func test_case_theories_from_known_facts() -> void:
	var case := _case()
	var s8 := _case_played_to(case, 8)
	check(s8.deduce(case)["okafor"]["opportunity"] and s8.deduce(case)["okafor"]["motive"], "beat 8: Okafor looks placed and motivated")
	var s9 := _case_played_to(case, 9)
	check(not s9.deduce(case)["okafor"]["opportunity"] and s9.deduce(case)["okafor"]["cleared"], "the Midpoint clears him")
	var s10 := _case_played_to(case, 10)
	check(s10.viable(case) == ["kade"], "beat 10, under the reported time of death: only Kade fits (%s)" % [s10.viable(case)])
	var s13 := _case_played_to(case, 13)
	check(s13.viable(case).is_empty(), "beat 13: Kade is cleared and the means against Lin are still in the sublevel (%s)" % [s13.viable(case)])
	check(s13.deduce(case)["lin"]["opportunity"] and s13.deduce(case)["lin"]["motive"] and not s13.deduce(case)["lin"]["means"], "Lin has opportunity and motive, not yet means")
	var s14 := _case_played_to(case, 14)
	check(s14.viable(case) == ["lin"], "the Finale leaves one name (%s)" % [s14.viable(case)])
	for i in 30:
		var c := _case("WG-THEORY-%d" % i)
		var end := _case_played_to(c, 14)
		check(end.viable(c) == [c["truth"]["culprit"]], "WG-THEORY-%d: the finished board supports only the culprit" % i)
		var mid := _case_played_to(c, 8)
		check(not mid.viable(c).has(c["truth"]["culprit"]), "WG-THEORY-%d: the culprit cannot be proved by beat 8" % i)


func test_director_builds_case_for_region() -> void:
	var district := Region.downtown().as_district()
	check(district["site_counts"].size() == 5 and int(district["site_counts"]["the_stacks"]) == 8, "the region reports evidence sites per zone")
	var a := StoryDirector.new()
	a.generate(SEED, district, 2)
	check(bool(a.case.get("ok", false)) and a.case["truth"]["culprit"] == "lin", "generation 2 on the region builds the Canon Case for the canon seed")
	check(a.state != null and a.state.beat == 1, "with fresh progress")
	var b := StoryDirector.new()
	b.generate(SEED, district, 1)
	check(b.case.is_empty() and b.state == null, "generation 1 has no case")
	b.generate(SEED, DistrictData.DOWNTOWN, 2)
	check(b.case.is_empty(), "the slice street has no case even on generation 2")
	var plain := StoryDirector.new()
	plain.generate("WG-DIR-1", district, 2)
	var manual := RandomNumberGenerator.new()
	manual.seed = hash("WG-DIR-1::story::v2")
	check(plain.murderer == StoryDirector.SUSPECTS[manual.randi_range(0, 3)]["id"], "the case never draws from the story stream (spawns do not move)")
	check(plain.case["mode"] == "new" and bool(plain.case["ok"]), "another seed is a valid New Case")
	check(StoryDirector.load_cast("user://no_such_cast.json").is_empty(), "a missing cast file is {} and no crash")
	var heard := {"clues": [], "facts": [], "beats": []}
	a.clue_found.connect(func(id): heard["clues"].append(id))
	a.fact_revealed.connect(func(f): heard["facts"].append(f))
	a.beat_changed.connect(func(n): heard["beats"].append(n))
	check(not a.find_clue("c_scene_trace") and heard["clues"].is_empty(), "find_clue refuses a clue that cannot be found yet")
	check(a.find_clue("c_call") and not a.find_clue("c_call"), "find_clue finds a clue once")
	check(heard["clues"] == ["c_call"] and heard["facts"] == ["standing:call_logged"] and heard["beats"] == [2] and a.state.beat == 2,
		"it announces the clue and its facts, and the beat moves on by itself: %s" % [heard])
	check(not b.find_clue("c_call"), "no case, no clue")
	var steps := 0
	while a.state.beat < 14 and steps < 200:
		steps += 1
		for c in a.state.available(a.case):
			a.find_clue(c["id"])
	check(a.state.beat == 14 and heard["beats"] == [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], "finding clues walks the director through every beat in order: %s" % [heard["beats"]])
	a.free()
	b.free()
	plain.free()


# --- M1-10: performance pass ---------------------------------------------------------

func test_perf_preset_keys() -> void:
	var d: Dictionary = QualityPresets.PRESETS["deck"]
	var p: Dictionary = QualityPresets.PRESETS["pc"]
	check(int(d["max_shadowed_lights"]) == 0, "the Deck casts no omni shadows")
	check(int(p["max_shadowed_lights"]) >= 1 and int(p["max_shadowed_lights"]) <= RegionView.SHADOWED_LIGHTS_MAX,
		"PC shadows a few lights, at most %d" % RegionView.SHADOWED_LIGHTS_MAX)
	check(d["clutter_shadows"] == false and p["clutter_shadows"] == true, "facade clutter casts shadows on PC only")


func test_region_shadow_budget() -> void:
	check(RegionView.nearest([Vector2(5, 0), Vector2(1, 0), Vector2(3, 0), Vector2(1, 0)], Vector2.ZERO, 2) == [1, 3],
		"nearest two, ties in index order")
	check(RegionView.nearest([Vector2(1, 0)], Vector2.ZERO, 0).is_empty(), "n 0 picks none")
	check(RegionView.nearest([Vector2(1, 0), Vector2(2, 0)], Vector2.ZERO, 5) == [0, 1], "n past the count picks all")
	var r := Region.downtown()
	var rv := RegionView.new()
	rv.setup(r)
	rv.apply_quality(QualityPresets.get_preset("pc"))
	var n := int(QualityPresets.PRESETS["pc"]["max_shadowed_lights"])
	for mark in ["container_yard", "paper_lantern"]:
		var pos := Iso.cell_center(r.landmark(mark)["cell"])
		rv.load_now(pos)
		rv.update(pos)
		var lit := rv.shadowed_lights()
		check(lit.size() == n, "PC at %s: exactly %d lights cast shadows across %d loaded zones (%d)" % [mark, n, rv.loaded_ids().size(), lit.size()])
		var far := 0.0
		for l in lit:
			check(l.visible, "a shadowed light is a visible one")
			far = maxf(far, rv.light_tile(l).distance_to(pos))
		var nearest_ok := true
		for l in rv.budget_lights():
			if l.visible and not l.shadow_enabled and rv.light_tile(l).distance_to(pos) < far - 0.001:
				nearest_ok = false
		check(nearest_ok, "at %s they are the visible lights nearest Clay (farthest %.1f tiles)" % [mark, far])
	rv.apply_quality(QualityPresets.get_preset("deck"))
	check(rv.shadowed_lights().is_empty(), "the Deck shadows none")
	rv.free()


func test_flat_pieces_cast_no_shadow() -> void:
	var r := Region.downtown()
	for zone in ["the_stacks", "canal_edge"]:
		var zv := ZoneView.new()
		zv.setup(r, zone, SEED)
		while not zv.build_step(1000):
			pass
		var bad := []
		for m in zv.find_children("*", "GeometryInstance3D", true, false):
			var nm := String(m.name)
			if (nm.begins_with("Ground") or nm.begins_with("Kerb") or nm == "Paint") and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				bad.append(nm)
		check(bad.is_empty(), "%s: ground, kerbs and lane paint cast no shadow (%d do)" % [zone, bad.size()])
		check(not zv.find_children("Ground*", "MeshInstance3D", true, false).is_empty(), "%s: the ground pieces are named" % zone)
		zv.free()


func test_clutter_shadows_follow_preset() -> void:
	var r := Region.downtown()
	var zv := ZoneView.new()
	zv.setup(r, "neon_arcade", SEED)
	while not zv.build_step(1000):
		pass
	var detail := zv.find_children("FacadeDetail", "MultiMeshInstance3D", true, false)
	var lit := zv.find_children("FacadeLit", "MultiMeshInstance3D", true, false)
	check(detail.size() > 20, "the Arcade has facade clutter (%d)" % detail.size())
	for id in ["pc", "deck", "pc"]:
		zv.apply_quality(QualityPresets.get_preset(id))
		var want: bool = QualityPresets.PRESETS[id]["clutter_shadows"]
		var ok := true
		for m in detail:
			ok = ok and ((m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) == want)
		for m in lit:
			ok = ok and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		check(ok, "%s: clutter shadows %s, lit clutter never" % [id, "on" if want else "off"])
	zv.free()


func test_zone_perf_budget() -> void:
	var r := Region.downtown()
	for zone in DRESSED_ZONES:
		var rep := PerfProbe.zone_report(r, zone, SEED, QualityPresets.get_preset("deck"))
		var cap: Dictionary = PerfProbe.ZONE_BUDGET[zone]
		print("  PERF %s: %s" % [zone, rep])
		for k in cap.keys():
			check(int(rep[k]) <= int(cap[k]), "%s: %s %d within its budget %d" % [zone, k, int(rep[k]), int(cap[k])])
		var unbudgeted := int(rep["lights"]) - int(rep["budget_lights"])  # Mama Seo's cart light, on purpose
		check(int(rep["lights_visible"]) <= int(QualityPresets.PRESETS["deck"]["max_dynamic_lights"]) + unbudgeted, "%s: Deck light cap holds" % zone)
		check(unbudgeted <= 1, "%s: at most the cart's one light sits outside the budget (%d)" % [zone, unbudgeted])
		check(int(rep["build_frames"]) <= 120, "%s: streams in within two seconds of frames (%d)" % [zone, int(rep["build_frames"])])


func test_perf_probe_counts() -> void:
	var root := Node3D.new()
	PrimitiveKit.box(Vector3.ZERO, Vector3.ONE, MaterialLibrary.shared("curb"), root)
	var flat := PrimitiveKit.box(Vector3.ZERO, Vector3.ONE, MaterialLibrary.shared("curb"), root)
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mmi := MultiMeshInstance3D.new()
	root.add_child(mmi)
	var on := OmniLight3D.new()
	on.shadow_enabled = true
	root.add_child(on)
	var off := OmniLight3D.new()
	off.visible = false
	root.add_child(off)
	var c := PerfProbe.count(root)
	check(c["draw_items"] == 3 and c["shadow_casters"] == 2, "two boxes and a multimesh are three draw items, two cast (%s)" % c)
	check(c["lights"] == 2 and c["lights_visible"] == 1 and c["lights_shadowed"] == 1, "lights counted by state (%s)" % c)
	root.free()
	var r := Region.downtown()
	var zones := {}
	for spot in PerfProbe.SPOTS:
		var mark := r.landmark(String(spot))
		check(not mark.is_empty(), "perf spot %s is a landmark" % spot)
		if not mark.is_empty():
			zones[r.zone_of(Iso.cell_center(mark["cell"]))] = true
	check(zones.size() == r.zone_ids().size(), "the perf spots stand in every zone (%s)" % [zones.keys()])
	check(LaunchArgs.parse(PackedStringArray(["--perf=/tmp/x.json"])).get("perf", "") == "/tmp/x.json", "--perf=PATH parses")


# --- M2-2: dialogue files and the Canon Case dialogue -------------------------

const CORE_SUSPECTS := ["kade", "lin", "okafor", "rhee", "castellan"]


func _dialogue_people() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(Dialogue.DIR):
		if String(f).ends_with(".json"):
			out.append(String(f).get_basename())
	out.sort()
	return out


func _find_and_advance(case: Dictionary, state: CaseState, clue_id: String) -> bool:
	if not state.find(case, clue_id):
		return false
	while state.advance(case):
		pass
	return true


## Talks to the person the way `for_person` will: the clue they hold must be
## given on the forced path of the authored file. Applies every forced find.
func _talk(case: Dictionary, state: CaseState, clue: Dictionary, label: String) -> bool:
	var person := String(clue["source"]).substr(5)
	var file := Dialogue.load_file(person)
	var ctx := Dialogue.context(case, state, person, Dialogue.TRUST_MIN)
	var gives := not file.is_empty() and Dialogue.gives(file, ctx, String(clue["id"]))
	check(gives, "%s: %s gives %s at beat %d without a choice (entry '%s')" % [label, person, clue["id"], state.beat, Dialogue.entry_node(file, ctx) if not file.is_empty() else "no file"])
	if not gives:
		return _find_and_advance(case, state, String(clue["id"]))
	for effect in Dialogue.forced_effects(file, ctx):
		if String(effect).begins_with("find:"):
			_find_and_advance(case, state, String(effect).substr(5))
	return state.found.has(clue["id"])


## Plays a case to the end. Talk clues go through the dialogue files; the rest
## through the state. `late`: optional talk clues wait until the Finale.
func _talk_through(case: Dictionary, label: String, late: bool) -> CaseState:
	var state := CaseState.new()
	var guard := 0
	var moved := true
	while moved and guard < 400:
		moved = false
		guard += 1
		for c in state.available(case):
			if late and not bool(c["required"]) and state.beat < CaseData.BEAT_FINALE:
				continue
			if String(c["source"]).begins_with("talk:"):
				moved = _talk(case, state, c, label) or moved
			else:
				moved = _find_and_advance(case, state, String(c["id"])) or moved
			if moved:
				break
		if not moved and state.can_accuse(case):
			state.accuse(case, String(case["truth"]["culprit"]))
			while state.advance(case):
				pass
			moved = true
	return state


func test_dialogue_file_check() -> void:
	var cast := _cast()
	var varga := Dialogue.load_file("varga")
	check(not varga.is_empty() and Dialogue.check(varga, cast).is_empty(), "varga.json loads and is sound (%s)" % [Dialogue.check(varga, cast)])
	check(Dialogue.load_file("nobody").is_empty(), "a missing file is {}")
	var breaks := {
		"a goto to a missing node": func(f): f["nodes"]["the_call"]["choices"][0]["goto"] = "nowhere",
		"an entry to a missing node": func(f): f["entries"][0]["node"] = "nowhere",
		"a condition on the truth": func(f): f["entries"][0]["when"] = ["fact:truth:culprit:lin"],
		"a clue condition on the truth": func(f): f["entries"][0]["when"] = ["clue:c_call:truth:culprit"],
		"an unknown condition": func(f): f["entries"][0]["when"] = ["mood:angry"],
		"a bare condition with an argument": func(f): f["entries"][0]["when"] = ["guilty:lin"],
		"a beat out of range": func(f): f["entries"][0]["when"] = ["after:16"],
		"an unknown effect": func(f): f["nodes"]["the_call"]["effects"] = ["reveal:x"],
		"a trust step too large": func(f): f["nodes"]["the_call"]["effects"] = ["trust:+4"],
		"a slot in text": func(f): f["nodes"]["the_call"]["lines"][0]["text"] = "It was {culprit}.",
		"an unknown name": func(f): f["nodes"]["the_call"]["lines"][0]["text"] = "Ask {name:nobody}.",
		"a truth fact in text": func(f): f["nodes"]["the_call"]["lines"][0]["text"] = "truth:culprit:lin",
		"an empty line": func(f): f["nodes"]["the_call"]["lines"][0]["text"] = " ",
		"a 241-character line": func(f): f["nodes"]["the_call"]["lines"][0]["text"] = "x".repeat(241),
		"an unknown speaker": func(f): f["nodes"]["the_call"]["lines"][0]["who"] = "narrator",
		"five choices": func(f):
			for i in 3:
				f["nodes"]["the_call"]["choices"].append({"text": "More.", "goto": ""}),
		"a goto loop with no choice": func(f):
			f["nodes"]["who_called"]["goto"] = "brandt"
			f["nodes"]["brandt"]["goto"] = "who_called",
		"the wrong person": func(f): f["person"] = "clay",
		"the wrong version": func(f): f["version"] = 2,
		"an unknown key": func(f): f["facts"] = [],
		"a node without lines": func(f): f["nodes"]["brandt"].erase("lines"),
	}
	for name in breaks:
		var broken: Dictionary = varga.duplicate(true)
		breaks[name].call(broken)
		check(Dialogue.check(broken, cast).size() >= 1, "check refuses %s" % name)
	var long_ok: Dictionary = varga.duplicate(true)
	long_ok["nodes"]["the_call"]["lines"][0]["text"] = "x".repeat(240)
	check(Dialogue.check(long_ok, cast).is_empty(), "240 characters is allowed")
	check(Dialogue.clues_covered(varga) == ["c_call"], "varga's file covers the call and nothing else")


func test_dialogue_interview_block_check() -> void:
	var cast := _cast()
	var okafor := Dialogue.load_file("okafor")
	check(Dialogue.check(okafor, cast).is_empty(), "okafor.json with its interview block is sound")
	var breaks := {
		"an unknown interview key": func(f): f["interview"]["c_lie_okafor"] = f["interview"]["c_catch_first"],
		"a caught node that is missing": func(f): f["interview"]["c_catch_first"]["caught"] = "nowhere",
		"a find in the caught node": func(f): f["nodes"]["caught_courier"]["effects"] = ["find:c_catch_first"],
		"no deflect lines": func(f): f["interview"]["c_catch_first"]["deflect"] = [],
		"seven deflect lines": func(f): f["interview"]["c_catch_first"]["deflect"] = ["a", "b", "c", "d", "e", "f", "g"],
		"a slot in a deflect line": func(f): f["interview"]["c_catch_first"]["deflect"][0] = "Ask {culprit}.",
		"an empty prompt": func(f): f["interview"]["c_catch_first"]["prompt"] = "",
	}
	for name in breaks:
		var broken: Dictionary = okafor.duplicate(true)
		breaks[name].call(broken)
		check(Dialogue.check(broken, cast).size() >= 1, "check refuses %s" % name)


func test_dialogue_conditions() -> void:
	var case := _case()
	var state := CaseState.new()
	var lin := Dialogue.context(case, state, "lin", 0)
	var kade := Dialogue.context(case, state, "kade", 9)
	check(lin["guilty"] and Dialogue.holds("guilty", lin) and not Dialogue.holds("innocent", lin), "Lin is guilty in the Canon Case")
	check(not kade["guilty"] and Dialogue.holds("innocent", kade) and Dialogue.holds("!guilty", kade), "Kade is not")
	check(int(kade["trust"]) == Dialogue.TRUST_MAX, "trust in a context is clamped")
	check(Dialogue.holds("trust:3", kade) and not Dialogue.holds("trust:1", lin) and Dialogue.holds("trust:0", lin) and Dialogue.holds("trust:-3", lin), "trust:<n> is at least n")
	check(Dialogue.holds("can_find:c_call", lin) and not Dialogue.holds("found:c_call", lin) and not Dialogue.holds("can_find:c_lie_lin", lin), "can_find and found before the call")
	check(not Dialogue.holds("can_find:c_no_such_clue", lin), "an unknown clue cannot be found")
	check(Dialogue.holds("before:2", lin) and Dialogue.holds("after:1", lin) and not Dialogue.holds("after:2", lin), "before and after read the beat")
	_find_and_advance(case, state, "c_call")
	check(Dialogue.holds("found:c_call", lin) and not Dialogue.holds("can_find:c_call", lin) and Dialogue.holds("after:2", lin), "after the call")
	check(Dialogue.holds("fact:standing:call_logged", lin) and Dialogue.holds("fact:standing", lin) and not Dialogue.holds("fact:lie:lin", lin), "fact uses the prefix rule")
	check(not Dialogue.holds("fact:truth:culprit:lin", lin) and not Dialogue.holds("fact:truth", lin), "a truth fact never holds")
	check(not Dialogue.holds("accused", lin) and not Dialogue.holds("caught", lin), "nobody accused or caught yet")
	check(Dialogue.holds("clue:c_first_sighting:seen:okafor", lin) and Dialogue.holds("clue:c_first_sighting:seen:okafor:shuttle_stop:around_0200", lin), "clue: reads what the clue reveals, with the prefix rule")
	check(not Dialogue.holds("clue:c_first_sighting:seen:lin", lin) and not Dialogue.holds("clue:c_no_such:seen", lin) and not Dialogue.holds("clue:c_first_sighting:seen:oka", lin), "and fails on another fact, an unknown clue or half an id")
	check(not Dialogue.clue_reveals(case, "c_call", "truth:culprit"), "clue_reveals never answers about the truth")
	var end := _case_played_to(case, 14)
	var okafor := Dialogue.context(case, end, "okafor", 0)
	check(Dialogue.holds("caught", okafor) and Dialogue.holds("fact:clears:okafor", okafor) and not Dialogue.holds("caught", Dialogue.context(case, end, "kade", 0)), "caught is about the file's own person")
	end.accuse(case, "lin")
	check(Dialogue.holds("accused", okafor), "accused once someone is named")
	check(Dialogue.all_hold([], lin) and Dialogue.all_hold(["after:1", "!before:1"], lin) and not Dialogue.all_hold(["after:1", "before:1"], lin), "all_hold needs every condition")


func test_dialogue_text_render() -> void:
	var cast := _cast()
	check(Dialogue.render("Found at {time:0236}.", cast) == "Found at 02:36.", "{time:hhmm} shows as hh:mm")
	check(Dialogue.render("{name:kade} and {name:varga}, {time:0140} to {time:0210}", cast) == "Marcus Kade and Detective Ines Varga, 01:40 to 02:10", "names and several slots in one line")
	check(Dialogue.render("No slots here.", cast) == "No slots here.", "plain text is unchanged")
	check(Dialogue.person_name(cast, "clay") == "Clay Mercer" and Dialogue.person_name(cast, "seo") == "Mama Jun Seo" and Dialogue.person_name(cast, "voss") == "Dr. Elara Voss", "person_name covers player, side cast and victim")


func test_dialogue_files_sound() -> void:
	var cast := _cast()
	var people := _dialogue_people()
	check(people.size() >= 16, "sixteen dialogue files or more (%d)" % people.size())
	var seen_lines := {}
	for person in people:
		var file := Dialogue.load_file(person)
		check(not file.is_empty(), "%s.json parses" % person)
		check(String(file.get("person", "")) == person, "%s.json is about %s" % [person, person])
		var errors := Dialogue.check(file, cast)
		check(errors.is_empty(), "%s.json is sound (%s)" % [person, errors])
		check(not (file.get("idle", []) as Array).is_empty() and (file["idle"].back()["when"] as Array).is_empty(), "%s always has something to say (a last idle line with no condition)" % person)
		var reachable := {}
		for e in file.get("entries", []):
			reachable[e["node"]] = true
		for block in (file.get("interview", {}) as Dictionary).values():
			reachable[block["caught"]] = true
		var todo: Array = reachable.keys()
		while not todo.is_empty():
			var node: Dictionary = file["nodes"][todo.pop_back()]
			var nexts: Array = [node.get("goto", "")]
			for choice in node.get("choices", []):
				nexts.append(choice.get("goto", ""))
			for n in nexts:
				if n != "" and not reachable.has(n):
					reachable[n] = true
					todo.append(n)
		for id in file["nodes"]:
			check(reachable.has(id) or id == "named", "%s.json: node %s can be reached" % [person, id])
			var node: Dictionary = file["nodes"][id]
			var choices: Array = node.get("choices", [])
			if not choices.is_empty():
				var has_exit := false
				for choice in choices:
					if (choice.get("when", []) as Array).is_empty():
						has_exit = true
				check(has_exit, "%s.json: node %s always lists at least one choice" % [person, id])
			for line in node["lines"]:
				if String(line["who"]) != "clay" and String(line["who"]) != "note" and String(line["text"]).length() > 40:
					var key := String(line["text"])
					check(not seen_lines.has(key) or seen_lines[key] == person, "voices do not blur: a line of %s is not also said by %s" % [person, seen_lines.get(key, "")])
					seen_lines[key] = person


func test_canon_dialogue_covers_every_clue() -> void:
	var case := _case()
	var talk := 0
	for c in case["clues"]:
		var source := String(c["source"])
		if source.begins_with("talk:"):
			talk += 1
			var file := Dialogue.load_file(source.substr(5))
			check(Dialogue.clues_covered(file).has(c["id"]), "%s has authored nodes for %s" % [source.substr(5), c["id"]])
		elif source.begins_with("interview:"):
			var file := Dialogue.load_file(source.substr(10))
			var block: Dictionary = (file.get("interview", {}) as Dictionary).get(c["id"], {})
			check(not block.is_empty() and file["nodes"].has(block.get("caught", "")), "%s has an authored interview for %s" % [source.substr(10), c["id"]])
			check((block.get("deflect", []) as Array).size() >= 3, "with three deflections or more")
	check(talk >= 20, "the Canon Case has twenty talk clues or more (%d)" % talk)
	for person in ["kade", "lin", "okafor", "rhee", "castellan", "varga"]:
		check(not Dialogue.load_file(person).is_empty(), "core cast: %s has a file" % person)


func test_canon_case_talked_through() -> void:
	var case := _case()
	var state := _talk_through(case, "canon", false)
	check(state.beat == 15, "talking gets the Canon Case to beat 15 (beat %d)" % state.beat)
	for c in case["clues"]:
		if String(c["source"]).begins_with("talk:"):
			check(state.found.has(c["id"]), "%s was found by talking" % c["id"])


func test_canon_case_talked_late() -> void:
	var case := _case()
	var state := _talk_through(case, "canon late", true)
	check(state.beat == 15, "a player who leaves optional talk until the Finale still ends the case (beat %d)" % state.beat)
	# Every beat band of every file starts somewhere: no person in the case is
	# ever left with nothing to say, at any beat, found or not.
	for beat in range(1, 16):
		var at := _case_played_to(case, beat)
		for person in _dialogue_people():
			var file := Dialogue.load_file(person)
			var ctx := Dialogue.context(case, at, person, 0)
			check(Dialogue.entry_node(file, ctx) != "" or Dialogue.idle_line(file, ctx) != "", "%s has an entry or an idle line at beat %d" % [person, beat])


## Clue id -> the node the Canon Case hears that talk clue from.
func _canon_talk_nodes() -> Dictionary:
	var canon := _case()
	var canon_nodes := {}
	var walk := CaseState.new()
	var going := true
	while going:
		going = false
		for c in walk.available(canon):
			var source := String(c["source"])
			if source.begins_with("talk:"):
				var file := Dialogue.load_file(source.substr(5))
				var ctx := Dialogue.context(canon, walk, source.substr(5), 0)
				if Dialogue.gives(file, ctx, String(c["id"])):
					canon_nodes[c["id"]] = Dialogue.entry_node(file, ctx)
			going = _find_and_advance(canon, walk, String(c["id"]))
			if going:
				break
		if not going and walk.can_accuse(canon):
			walk.accuse(canon, String(canon["truth"]["culprit"]))
			while walk.advance(canon):
				pass
			going = true
	return canon_nodes


## An authored line written for the Canon casting of a clue must not play in a
## case where that clue says something else: there another entry, written for
## that casting, takes over (M3-1b; until then a template did). And since M3-1b
## no talk clue of a New Case is left to a template.
func test_canon_lines_stay_out_of_other_cases() -> void:
	var canon := _case()
	var cast := _cast()
	var canon_reveals := {}
	for c in canon["clues"]:
		canon_reveals[c["id"]] = c["reveals"]
	var canon_nodes := _canon_talk_nodes()
	check(canon_nodes.size() >= 20, "the Canon Case hears twenty talk clues or more from authored nodes (%d)" % canon_nodes.size())
	var authored := 0
	var templated := 0
	var canon_node_plays := 0
	for i in 60:
		var case := _case("WG-TALK-%d" % i, {"mode": "new"})
		var state := CaseState.new()
		var guard := 0
		var moved := true
		while moved and guard < 400:
			moved = false
			guard += 1
			for c in state.available(case):
				var source := String(c["source"])
				if source.begins_with("talk:"):
					var person := source.substr(5)
					var file := Dialogue.for_person(case, state, person, cast)
					var ctx := Dialogue.context(case, state, person, 0)
					if not DialogueTemplates.is_template(file):
						authored += 1
						var node := Dialogue.entry_node(file, ctx)
						for effect in Dialogue.forced_effects(file, ctx):
							if not String(effect).begins_with("find:"):
								continue
							var id := String(effect).substr(5)
							if String(canon_nodes.get(id, "")) == node:
								canon_node_plays += 1
								var said: Array = _case_clue(case, id)["reveals"]
								check(said == canon_reveals[id], "seed %d: the Canon node %s for %s plays only when the clue reveals what it was written for (%s)" % [i, node, id, said])
							moved = _find_and_advance(case, state, id) or moved
						if moved:
							break
					else:
						templated += 1
				moved = _find_and_advance(case, state, String(c["id"])) or moved
				if moved:
					break
	print("  DIALOGUE 60 New Cases: %d talk clues authored (%d from a node the Canon Case also plays), %d templated" % [authored, canon_node_plays, templated])
	check(authored > 600 and canon_node_plays > 300 and templated == 0, "across 60 New Cases every talk clue is authored (%d) and none is a template (%d)" % [authored, templated])


# --- M3-2: marks, places and moods; the side cast --------------------------------

func test_dialogue_marks_places_moods() -> void:
	check(Dialogue.cond_error("mark:met_seo") == "" and Dialogue.cond_error("!mark:want_tam") == "", "mark:<id> is a condition")
	for bad in ["mark:", "mark:Met", "mark:met seo", "mark:" + "x".repeat(41), "at:roof", "at:", "mood:angry", "mood:"]:
		check(Dialogue.cond_error(bad) != "", "refused as a condition: %s" % bad)
	for ok in ["at:home", "at:work", "at:haunt", "mood:afraid", "mood:hopeful", "!mood:afraid", "mark:" + "x".repeat(40)]:
		check(Dialogue.cond_error(ok) == "", "accepted as a condition: %s" % ok)
	check(Dialogue.effect_error("mark:met_seo") == "" and Dialogue.effect_error("mark:") != "" and Dialogue.effect_error("mark:No") != "", "mark:<id> is an effect")
	var case := _case()
	var state := CaseState.new()
	var plain := Dialogue.context(case, state, "seo", 0)
	check(not Dialogue.holds("mark:met_seo", plain) and Dialogue.holds("!mark:met_seo", plain), "no marks by default")
	check(not Dialogue.holds("at:work", plain) and not Dialogue.holds("mood:afraid", plain) and not Dialogue.holds("mood:hopeful", plain), "no slot and a steady mood by default")
	var marks: Array = []
	var ctx := Dialogue.context(case, state, "seo", 0, {"marks": marks, "at": "haunt", "mood": "afraid"})
	check(Dialogue.holds("at:haunt", ctx) and not Dialogue.holds("at:work", ctx) and Dialogue.holds("mood:afraid", ctx) and not Dialogue.holds("mood:hopeful", ctx), "at and mood read the context")
	marks.append("met_seo")
	check(Dialogue.holds("mark:met_seo", ctx) and not Dialogue.holds("mark:met_tam", ctx), "the marks list is read live")
	var odd := Dialogue.context(case, state, "seo", 0, {"marks": "x", "at": "roof", "mood": "angry"})
	check((odd["marks"] as Array).is_empty() and odd["at"] == "" and odd["mood"] == "", "a context drops what it does not know")
	check(bool(Dialogue.context(case, state, "lin", 0, {"guilty": false, "person": "kade"})["guilty"]), "the extra context cannot say who is guilty or who is speaking")


func test_marks_command_and_save() -> void:
	var story := _bound_story()
	var before := JSON.stringify(story.to_save())
	check(story.marks.is_empty() and not story.to_save().has("flags"), "no marks, no key: older hashes stand")
	check(story.apply_command("mark", "met_seo") and not story.apply_command("mark", "met_seo"), "a mark is set once")
	check(not story.apply_command("mark", "") and not story.apply_command("mark", "Bad Id"), "a malformed mark is refused")
	check(story.apply_command("mark", "want_seo") and story.marks == ["met_seo", "want_seo"], "marks keep their order (%s)" % [story.marks])
	var saved := story.to_save()
	check(saved["flags"]["marks"] == ["met_seo", "want_seo"], "the save carries them (%s)" % [saved.get("flags")])
	var other := _bound_story()
	var thawed: Dictionary = JSON.parse_string(JSON.stringify(saved))
	thawed["flags"]["marks"].append("met_seo")
	thawed["flags"]["marks"].append("Not A Mark")
	other.apply_save(thawed)
	check(other.marks == ["met_seo", "want_seo"], "a round trip keeps them, once each, and drops what is not a mark id (%s)" % [other.marks])
	check(not other.flags.has("marks") and JSON.stringify(other.to_save()) == JSON.stringify(saved), "and saves the same again")
	other.generate(SEED, Region.world_for(2)["district"], 2)
	check(other.marks.is_empty() and JSON.stringify(other.to_save()) == before, "generate clears them")
	story.free()
	other.free()


## The screen sends a node's `mark:` effects as story commands, and the same
## conversation sees them at once (the context holds the director's own list).
func test_mark_effect_through_the_screen() -> void:
	var game := StubGame.new()
	game.story = _bound_story()
	var case: Dictionary = game.story.case
	while game.story.state.beat < 6:
		var moved := false
		for c in game.story.state.available(case):
			if int(c["beat"]) < 6 and game.story.find_clue(String(c["id"])):
				moved = true
		if not moved:
			break
	var seo_clue := ""
	for c in game.story.state.available(case):
		if String(c["source"]) == "talk:seo":
			seo_clue = String(c["id"])
	check(game.story.state.beat == 6 and seo_clue != "", "the Canon Case is at beat 6 and Mama Seo holds a clue (beat %d)" % game.story.state.beat)
	var screen := DialogueScreen.new()
	check(screen.open("seo", game), "the conversation opens")
	var guard := 0
	while screen.is_open() and guard < 60:
		guard += 1
		if not screen.shown()["choices"].is_empty():
			screen.index = screen.shown()["choices"].size() - 1  # the leaving choice
		screen.handle_action("ui_accept")
	check(game.story.state.found.has(seo_clue) and game.story.marks.has("met_seo"), "the clue was found and the meeting marked (%s)" % [game.commands])
	check(game.commands.has(["mark", "met_seo"]), "the mark went through story_command, so a replay records it")
	check(screen.open("seo", game), "a second conversation opens")
	check(screen.session != null and String(screen.session.view()["node"]) == "around", "and starts at the hub, not at the first meeting (%s)" % [screen.session.view()["node"] if screen.session != null else ""])
	screen.free()
	game.story.free()


const SIDE_NODES := ["hello", "around", "more", "want", "want_why", "night", "about", "after_all", "afraid", "hopeful"]


func _side_ids() -> Array:
	var out: Array = []
	for c in _cast()["side"]:
		out.append(String(c["id"]))
	return out


## Every condition string of a file, with where it sits.
func _file_conds(file: Dictionary) -> Array:
	var out: Array = []
	for e in file.get("entries", []):
		out.append_array(e.get("when", []))
	for id in file.get("nodes", {}):
		var node: Dictionary = file["nodes"][id]
		for line in node.get("lines", []):
			out.append_array(line.get("when", []))
		for choice in node.get("choices", []):
			out.append_array(choice.get("when", []))
	for line in file.get("idle", []):
		out.append_array(line.get("when", []))
	return out


func _file_effects(file: Dictionary) -> Array:
	var out: Array = []
	for id in file.get("nodes", {}):
		var node: Dictionary = file["nodes"][id]
		out.append_array(node.get("effects", []))
		for choice in node.get("choices", []):
			out.append_array(choice.get("effects", []))
	return out


## The lines a node shows in this context, speaker's own only.
func _spoken(file: Dictionary, node_id: String, ctx: Dictionary) -> Array:
	var out: Array = []
	for line in file["nodes"][node_id]["lines"]:
		if Dialogue.all_hold(line.get("when", []), ctx) and String(line["who"]) == String(file["person"]):
			out.append(String(line["text"]))
	return out


## M3-2: every side character has a tree: a first meeting, a hub, their want in
## two steps, the city as they see it, somebody else, and what they say once a
## name has been given (docs/STORY.md section 11).
func test_side_cast_trees() -> void:
	var cast := _cast()
	var side := _side_ids()
	check(side.size() >= 12, "twelve side characters or more (%d)" % side.size())
	var set_marks := {}
	var read_marks := {}
	for person in _dialogue_people():
		var any := Dialogue.load_file(person)
		for effect in _file_effects(any):
			if String(effect).begins_with("mark:"):
				set_marks[String(effect).substr(5)] = person
		for cond in _file_conds(any):
			var body := String(cond).trim_prefix("!")
			if body.begins_with("mark:"):
				read_marks[body.substr(5)] = person
	for id in read_marks:
		check(set_marks.has(id), "the mark %s read by %s is set somewhere" % [id, read_marks[id]])
	for person in side:
		var file := Dialogue.load_file(person)
		check(not file.is_empty() and Dialogue.check(file, cast).is_empty(), "%s has a sound file (%s)" % [person, Dialogue.check(file, cast) if not file.is_empty() else "missing"])
		if file.is_empty():
			continue
		var nodes: Dictionary = file["nodes"]
		for id in SIDE_NODES:
			check(nodes.has(id), "%s has the node '%s'" % [person, id])
		var entries: Array = file["entries"]
		check(not entries.is_empty() and (entries.back()["when"] as Array).is_empty() and String(entries.back()["node"]) == "around", "%s: the last entry has no condition and is the hub" % person)
		var hello_at := -1
		for i in entries.size():
			if String(entries[i]["node"]) == "hello":
				hello_at = i
			var when: Array = entries[i]["when"]
			var clue_entry := false
			for cond in when:
				if String(cond).begins_with("can_find:"):
					clue_entry = true
			check(not clue_entry or hello_at == -1, "%s: every clue entry comes before the first meeting (entry %d)" % [person, i])
		check(hello_at != -1 and entries[hello_at]["when"] == ["!mark:met_%s" % person], "%s: 'hello' is entered on !mark:met_%s" % [person, person])
		check((nodes.get("hello", {}).get("effects", []) as Array).has("mark:met_%s" % person), "%s: 'hello' marks the meeting" % person)
		check((nodes.get("want", {}).get("effects", []) as Array).has("mark:want_%s" % person), "%s: 'want' marks that the want was heard" % person)
		for id in nodes:
			var node: Dictionary = nodes[id]
			var finds := false
			for effect in node.get("effects", []):
				if String(effect).begins_with("find:"):
					finds = true
			check(not finds or (node["effects"] as Array).has("mark:met_%s" % person), "%s: the clue node %s also marks the meeting" % [person, id])
			# A hub offers the same four ways on; a topic comes back to 'more'.
			if ["hello", "around", "more", "after_all", "afraid", "hopeful"].has(id):
				var gotos: Array = []
				for choice in node.get("choices", []):
					gotos.append(String(choice.get("goto", "")))
				check(gotos == ["want", "night", "about", ""], "%s: %s offers the want, the city, somebody else and a way out (%s)" % [person, id, gotos])
			if ["want_why", "night", "about"].has(id):
				check(String(node.get("goto", "")) == "more" and (node.get("choices", []) as Array).is_empty(), "%s: %s comes back to 'more'" % [person, id])
		# Nothing a side character says depends on who did it, and trust does not
		# move in a node that can be played again and again.
		var conds := _file_conds(file)
		for cond in conds:
			var body := String(cond).trim_prefix("!")
			check(body != "guilty" and body != "innocent", "%s never reads guilt" % person)
		for id in nodes:
			var node: Dictionary = nodes[id]
			var once := false
			for effect in node.get("effects", []):
				if String(effect).begins_with("find:"):
					once = true
			for choice in node.get("choices", []):
				for effect in choice.get("effects", []):
					if String(effect).begins_with("trust:"):
						var guarded := false
						for cond in choice.get("when", []):
							if String(cond).begins_with("!mark:"):
								guarded = true
						check(once or guarded, "%s: the trust step in %s is in a clue node or behind a mark" % [person, id])
			for effect in node.get("effects", []):
				check(not String(effect).begins_with("trust:") or once, "%s: node %s moves trust only where a clue is found" % [person, id])
			# M3-3: a node may complete a talk step on its forced path (quest:<id>:<step>);
			# starting a quest (quest:<id>) is only ever a choice.
			check(not (node.get("effects", []) as Array).any(func(e): return String(e).begins_with("quest:") and String(e).count(":") == 1), "%s: node %s never starts a quest on its forced path" % [person, id])


## Whoever Clay walks up to, at any beat and whether or not they hold a clue,
## the first conversation introduces them once and every later one starts at a
## node with the four ways on. Checked over the Canon Case and three New Cases.
func test_side_cast_meetings() -> void:
	var side := _side_ids()
	var cases := [_case()]
	for i in 3:
		cases.append(_case("WG-SIDE-%d" % i, {"mode": "new"}))
	var hellos := 0
	for case in cases:
		for beat in range(1, 16):
			var state := _case_played_to(case, beat)
			for person in side:
				var file := Dialogue.load_file(person)
				var fresh := Dialogue.context(case, state, person, 0, {"marks": []})
				var entry := Dialogue.entry_node(file, fresh)
				var holds_clue := false
				for effect in Dialogue.forced_effects(file, fresh):
					if String(effect).begins_with("find:"):
						holds_clue = true
				if not holds_clue:
					hellos += 1
					check(entry == "hello", "%s at beat %d, never met and holding nothing: the first meeting (%s)" % [person, beat, entry])
				check(Dialogue.forced_effects(file, fresh).has("mark:met_%s" % person), "%s at beat %d: the first conversation marks the meeting (%s)" % [person, beat, entry])
				var met := Dialogue.context(case, state, person, 0, {"marks": ["met_%s" % person]})
				var again := Dialogue.entry_node(file, met)
				check(again != "" and again != "hello", "%s at beat %d, met: not introduced twice (%s)" % [person, beat, again])
				var first_lines := _spoken(file, again, met)
				check(not first_lines.is_empty(), "%s at beat %d, met: %s has a line of theirs to say" % [person, beat, again])
				# Every topic has something to say at every beat.
				for topic in ["want", "want_why", "night", "about", "more"]:
					check(not _spoken(file, topic, met).is_empty(), "%s at beat %d: '%s' is not silent" % [person, beat, topic])
				check(_spoken(file, "night", met).size() == 1, "%s at beat %d: one answer about the city, not two (%s)" % [person, beat, _spoken(file, "night", met)])
	check(hellos > 400, "the first meeting was asked for often enough to mean something (%d)" % hellos)


## The city leaves a mark on what they say: the Gate, a frightened zone, a
## hopeful one, a name given. And nobody names a suspect after the accusation
## unless the line is about the person Clay named.
func test_side_cast_reactions() -> void:
	var cast := _cast()
	var case := _case()
	var surnames := {"kade": "Kade", "lin": "Lin", "okafor": "Okafor", "rhee": "Rhee", "castellan": "Castellan"}
	var early := _case_played_to(case, 7)
	var gate := _case_played_to(case, 9)
	var named := _case_played_to(case, 14)
	named.accuse(case, String(case["truth"]["culprit"]))
	var changed_by_gate := 0
	var row_of := func(id: String) -> Dictionary:
		for c in cast["side"]:
			if String(c["id"]) == id:
				return c
		return {}
	for person in _side_ids():
		var file := Dialogue.load_file(person)
		var marks := ["met_%s" % person]
		var opening := func(state: CaseState, more: Dictionary) -> String:
			var m := more.duplicate()
			m["marks"] = marks
			var ctx := Dialogue.context(case, state, person, 0, m)
			var node := Dialogue.entry_node(file, ctx)
			var said := _spoken(file, node, ctx)
			return "%s|%s" % [node, said[0] if not said.is_empty() else ""]
		var steady: String = opening.call(early, {})
		check(String(opening.call(early, {"mood": "afraid"})).begins_with("afraid|") and opening.call(early, {"mood": "afraid"}) != steady, "%s speaks differently in a frightened zone" % person)
		check(String(opening.call(early, {"mood": "hopeful"})).begins_with("hopeful|") or String(opening.call(early, {"mood": "hopeful"})) != steady, "%s speaks differently in a hopeful zone" % person)
		check(String(opening.call(named, {"mood": "hopeful", "at": "haunt"})).begins_with("after_all|"), "%s: once a name is given, that comes first" % person)
		var night_early := _spoken(file, "night", Dialogue.context(case, early, person, 0, {"marks": marks}))
		var night_gate := _spoken(file, "night", Dialogue.context(case, gate, person, 0, {"marks": marks}))
		var night_late := _spoken(file, "night", Dialogue.context(case, _case_played_to(case, 12), person, 0, {"marks": marks}))
		var first_seen := 99
		for part in row_of.call(person)["routine"]:
			first_seen = mini(first_seen, _first_beat_of_part(String(part), String(row_of.call(person)["routine"][part]["zone"])))
		# Someone first met once the canal opens (beat 13) has seen all of it already.
		if first_seen >= 13 or night_early != night_gate or night_gate != night_late or opening.call(gate, {}) != steady:
			changed_by_gate += 1
		# The routine's slots have their own greeting where the routine uses them.
		var row := {}
		for c in cast["side"]:
			if String(c["id"]) == person:
				row = c
		var work_place := ""
		for part in row["routine"]:
			if String(row["routine"][part]["as"]) == "work":
				work_place = String(row["routine"][part]["place"])
		for part in row["routine"]:
			var r: Dictionary = row["routine"][part]
			# Beat 15 comes after the accusation, where 'after_all' speaks first.
			if String(r["as"]) == "haunt" and String(r["place"]) != work_place and _first_beat_of_part(String(part), String(r["zone"])) < 15:
				check(_file_conds(file).has("at:haunt"), "%s is met at a haunt (%s) and has a line for it" % [person, r["place"]])
		# After the accusation: no suspect is named unless the line is about the one accused.
		for id in file["nodes"]:
			for line in file["nodes"][id]["lines"]:
				var when: Array = line.get("when", [])
				if id != "after_all" and not when.has("accused"):
					continue
				for suspect in surnames:
					if String(line["text"]).contains(surnames[suspect]) and String(line["who"]) != "clay":
						check(when.has("fact:accused:%s" % suspect) or when.has("!fact:accused:%s" % suspect), "%s, %s: a line said after the accusation names %s only when it is about the accusation" % [person, id, surnames[suspect]])
	check(changed_by_gate == _side_ids().size(), "every side character has something new to say once the Gate is open or the Row is hit (%d)" % changed_by_gate)


## The first beat whose day-part is `part` at which `zone` is open, or 99.
func _first_beat_of_part(part: String, zone: String) -> int:
	for n in range(1, 16):
		if BeatSheet.part_at(n) == part and BeatSheet.is_open(zone, n):
			return n
	return 99


## cast.json routines (M3-2; M3-4 reads them): four day-parts, each a place
## Clay can walk to, agreeing with the zone schedule.
func test_side_cast_routines() -> void:
	var cast := _cast()
	var region := Region.downtown()
	var rooms: Dictionary = DowntownRegion.interiors()
	for c in cast["side"]:
		var person := String(c["id"])
		var routine: Dictionary = c.get("routine", {})
		check(routine.keys() == cast["day_parts"], "%s has a routine for the four day-parts, in order (%s)" % [person, routine.keys()])
		for part in routine:
			var r: Dictionary = routine[part]
			check(String(r["zone"]) == String(c["schedule"][part]), "%s, %s: the routine and the schedule name the same zone" % [person, part])
			var mark := region.landmark(String(r["place"]))
			check(not mark.is_empty() and String(mark["zone"]) == String(r["zone"]), "%s, %s: %s is a landmark of %s" % [person, part, r["place"], r["zone"]])
			check(Dialogue.AT_SLOTS.has(String(r["as"])), "%s, %s: 'as' is home, work or haunt" % [person, part])
			check(String(r["as"]) != "home" or String(r["zone"]) == String(c["home"]), "%s, %s: a home row is in the home zone" % [person, part])
			if r.has("inside"):
				var room := String(r["inside"]["room"])
				check((cast["interiors"] as Array).has(room), "%s, %s: %s is an interior" % [person, part, room])
				if rooms.has(room):
					check((rooms[room]["landmarks"] as Dictionary).has(String(r["inside"]["place"])), "%s, %s: %s is a landmark inside %s" % [person, part, r["inside"]["place"], room])
		var home: Dictionary = c.get("home_at", {})
		var home_mark := region.landmark(String(home.get("place", "")))
		check(String(home.get("zone", "")) == String(c["home"]) and not home_mark.is_empty() and String(home_mark["zone"]) == String(c["home"]), "%s: home_at is a landmark of the home zone" % person)


func test_named_nodes_have_both_variants() -> void:
	var case := _case()
	var state := CaseState.new()
	for person in CORE_SUSPECTS:
		var file := Dialogue.load_file(person)
		var node: Dictionary = file["nodes"].get("named", {})
		check(not node.is_empty(), "%s has a 'named' node for the accusation" % person)
		var guilty := 0
		var innocent := 0
		for line in node.get("lines", []):
			var conds: Array = line.get("when", [])
			guilty += 1 if conds == ["guilty"] else 0
			innocent += 1 if conds == ["innocent"] else 0
		check(guilty >= 1 and innocent >= 1 and guilty + innocent == node.get("lines", []).size(), "%s answers both ways and every line is one or the other" % person)
		check((node.get("effects", []) as Array).is_empty() and (node.get("choices", []) as Array).is_empty(), "%s: the named node changes nothing" % person)
		# Outside `named`, no line or choice of a suspect reads guilt: nothing a
		# player can hear before the accusation depends on who did it.
		for id in file["nodes"]:
			if id == "named":
				continue
			var conds: Array = []
			for line in file["nodes"][id]["lines"]:
				conds.append_array(line.get("when", []))
			for choice in file["nodes"][id].get("choices", []):
				conds.append_array(choice.get("when", []))
			check(not conds.has("guilty") and not conds.has("innocent") and not conds.has("!guilty") and not conds.has("!innocent"), "%s: node %s does not read guilt" % [person, id])
		for e in file["entries"]:
			check(not (e["when"] as Array).has("guilty") and not (e["when"] as Array).has("innocent"), "%s: no entry reads guilt" % person)
	check(state.beat == 1, "nothing here moved a case")


# --- M2-5: evidence system v2 ---------------------------------------------------

func _case_world() -> CaseWorld:
	var r := Region.downtown()
	var sp := WorldSpaces.new()
	sp.setup(r, DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(r, sp.interiors)
	return cw


## A generation 2 director bound to a fresh CaseWorld (what main and the bot build).
func _bound_story(seed: String = SEED) -> StoryDirector:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(seed, w["district"], 2)
	return story


## Finds every available clue (through find_clue) until the beat reaches `until`.
func _story_played_to(story: StoryDirector, until: int) -> void:
	var moved := true
	while moved and story.state.beat < until:
		moved = false
		for c in story.state.available(story.case):
			if story.state.beat >= until:
				break
			if story.find_clue(c["id"]):
				moved = true


func _point_ids(pts: Array) -> Array:
	var out: Array = []
	for p in pts:
		out.append(p["clue"])
	return out


func test_case_world_places_every_clue() -> void:
	var cw := _case_world()
	var seeds: Array = [SEED]
	for i in 30:
		seeds.append("CW-%d" % i)
	var all_ok := true
	var walk_ok := true
	var share_ok := true
	var door_ok := true
	for seed in seeds:
		var case := _case(seed)
		var pts := cw.all_points(case)
		if pts.size() != case["clues"].size():
			all_ok = false
			print("  %s: %d of %d clues placed" % [seed, pts.size(), case["clues"].size()])
		var sites := {}
		for i in pts.size():
			var pt: Dictionary = pts[i]
			var g: WorldGrid = cw.region.grid if pt["space"] == "" else cw.interiors[pt["space"]].grid
			if not g.is_walkable(pt["cell"]):
				walk_ok = false
				print("  %s: %s at %s in '%s' is not walkable" % [seed, pt["clue"], pt["cell"], pt["space"]])
			var c := _case_clue(case, pt["clue"])
			if c["zone"] == "paper_lantern":
				# M3-10 built the room: its nameless clues lie at Okafor's booth (its clue_place).
				if not (pt["space"] == "paper_lantern" and pt["cell"] == cw.interiors["paper_lantern"].landmark("okafor_booth")["cell"]):
					door_ok = false
			elif c["zone"] == "sublevel_seven":
				# M3-9 built the room: its clues lie at the override console (its clue_place).
				if not (pt["space"] == "sublevel_seven" and pt["cell"] == cw.interiors["sublevel_seven"].landmark("override_console")["cell"]):
					door_ok = false
			if pt["source"] == "site":
				var key := "%s@%s" % [pt["space"], pt["cell"]]
				if sites.has(key):
					share_ok = false
				sites[key] = true
		if seed == SEED:
			var call := cw.point(_case_clue(case, "c_call"))
			check(call["space"] == "clay_office" and call["cell"] == cw.interiors["clay_office"].landmark("office_window")["cell"],
				"c_call is at the office window in the precinct (%s)" % [call])
			check(call["source"] == "talk" and call["person"] == "varga", "c_call is Varga's talk point")
	check(all_ok, "every clue of %d cases has a point" % seeds.size())
	check(walk_ok, "every point is walkable in its space")
	check(door_ok, "clues in the Lantern wait at Okafor's booth; Sublevel Seven's at its override console")
	check(share_ok, "no two site clues share a cell")
	check(cw.point({}).is_empty() and cw.point({"id": "x", "zone": "neon_arcade", "place": "nowhere", "source": "record"}).is_empty(),
		"an unknown landmark has no point")
	check(cw.point({"id": "x", "zone": "neon_arcade", "place": "", "source": "site", "site": 999}).is_empty(), "a site index out of range has no point")
	# M3-10 built the Lantern: a CaseWorld without its layout still sends a nameless place to the door.
	var bare := CaseWorld.new()
	var no_lantern: Dictionary = cw.interiors.duplicate()
	no_lantern.erase("paper_lantern")
	bare.setup(cw.region, no_lantern)
	var lantern := bare.place_cell("paper_lantern", "")
	check(lantern["space"] == "" and lantern["cell"] == cw.region.door("paper_lantern")["cell"], "place_cell: an interior with no layout is its door")
	var inside := cw.place_cell("clay_office", "")
	check(inside["space"] == "clay_office" and inside["cell"] == Vector2i(cw.interiors["clay_office"].exits()[0]) + Vector2i(0, -1),
		"place_cell: an interior with no place is where Clay stands after entering")


func test_case_world_points_follow_state() -> void:
	var story := _bound_story()
	var cw: CaseWorld = story.world
	check(story.state.beat == 1 and _point_ids(cw.points(story.case, story.state)) == ["c_call"], "at beat 1 the only point is c_call")
	check(story.find_clue("c_call"), "c_call is found")
	var ids := _point_ids(cw.points(story.case, story.state))
	check(not ids.has("c_call"), "a found clue has no point")
	var beat2 := false
	for id in ids:
		if int(_case_clue(story.case, id)["beat"]) == 2:
			beat2 = true
	check(story.state.beat == 2 and beat2, "the beat moved and a beat 2 point appeared (%s)" % [ids])
	story.free()


func test_case_world_reach() -> void:
	var cw := _case_world()
	var pt := {"clue": "x", "space": "", "cell": Vector2i(40, 80)}
	var c := Iso.cell_center(Vector2i(40, 80))
	check(cw.in_reach(pt, "", c), "in reach at the cell centre")
	check(cw.in_reach(pt, "", c + Vector2(CaseWorld.REACH - 0.05, 0)), "in reach just inside REACH")
	check(not cw.in_reach(pt, "", c + Vector2(CaseWorld.REACH + 0.1, 0)), "out of reach at REACH + 0.1")
	check(not cw.in_reach(pt, "clay_office", c), "out of reach in the wrong space")


func test_try_find_rules() -> void:
	var story := _bound_story()
	var cw: CaseWorld = story.world
	var call := cw.point(_case_clue(story.case, "c_call"))
	var at := Iso.cell_center(call["cell"])
	var later := {}
	for c in story.case["clues"]:
		if int(c["beat"]) > 1 and not cw.point(c).is_empty():
			later = c
			break
	var lp := cw.point(later)
	check(not cw.try_find(story, later["id"], lp["space"], Iso.cell_center(lp["cell"])), "an unavailable clue in reach is refused")
	check(not cw.try_find(story, "c_call", "clay_office", at + Vector2(3, 0)), "an available clue out of reach is refused")
	check(not cw.try_find(story, "c_call", "", at), "the right tile in the wrong space is refused")
	check(story.state.beat == 1 and story.state.found.is_empty(), "nothing was found by the refusals")
	check(cw.try_find(story, "c_call", "clay_office", at), "in reach and available: found")
	check(story.state.beat == 2, "and the beat moved")
	check(not cw.try_find(story, "c_call", "clay_office", at), "a found clue is refused")
	var slice := StoryDirector.new()
	slice.generate(SEED, DistrictData.DOWNTOWN)
	check(not cw.try_find(slice, "c_call", "clay_office", at), "a director with no case is refused")
	slice.free()
	story.free()


func test_is_calm() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	check(CaseWorld.is_calm(c), "calm at the spawn")
	var e: Dictionary = c.enemies[0]
	e["aggro"] = true
	check(not CaseWorld.is_calm(c), "not calm while an enemy has aggro")
	e["alive"] = false
	check(CaseWorld.is_calm(c), "a dead enemy's aggro does not count")
	e["alive"] = true
	e["aggro"] = false
	c.player["dash_frames"] = 3
	check(not CaseWorld.is_calm(c), "not calm while dashing")
	c.player["dash_frames"] = 0
	c.player["action"] = {"verb": "katana", "frame": 2}
	check(not CaseWorld.is_calm(c), "not calm while an action runs")
	c.player["action"] = {}
	c.player["hp"] = 0.0
	check(not CaseWorld.is_calm(c), "not calm at 0 hp")
	c.player["hp"] = c.player["max_hp"]
	check(CaseWorld.is_calm(c), "calm again")
	w["story"].free()


func test_case_text_fallbacks() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var pairs := {}
	var ok := true
	var stable := true
	for i in 40:
		var case := _case(SEED if i == 0 else "CT-%d" % i)
		for c in case["clues"]:
			pairs["%s/%s" % [CaseData.source_kind(c["source"]), c["kind"]]] = true
			var t := CaseText.clue(case, c, cast)
			if String(t["title"]) == "" or String(t["body"]) == "" or String(t["title"]).contains("{") or String(t["body"]).contains("{"):
				ok = false
				print("  %s: %s" % [c["id"], t])
			if t != CaseText.clue(case, c, cast):
				stable = false
	check(ok, "every clue in 40 cases has a title and body with nothing left to fill (%d source/kind pairs)" % pairs.size())
	check(stable, "the choice is stable for an id")
	for place in CaseData.PLACES:
		check(CaseText.PLACE_NAMES.has(place), "%s has a name for the text" % place)
	var seo := CaseText.clue({"mode": "new"}, {"id": "c_x", "source": "talk:seo", "kind": "witness", "reveals": []}, cast)
	check(String(seo["title"]).contains("Mama Jun Seo") or String(seo["body"]).contains("Mama Jun Seo"), "{name} is the person's name")
	check(CaseText.person_name(cast, "nobody_here") == "Nobody Here", "an unknown id is capitalised")
	check(CaseText.place_name("", "sublevel_seven") == "Sublevel Seven" and CaseText.place_name("seo_cart", "neon_arcade") == "Mama Seo's cart",
		"place names from the bible and the zone names")
	# Lookup order, with temporary tables.
	var canon_path := "user://m2_5_canon.json"
	var clues_path := "user://m2_5_clues.json"
	var f := FileAccess.open(canon_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"c_x": {"title": "Canon title", "body": "Canon body"}}))
	f.close()
	f = FileAccess.open(clues_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"c_x": {"seen:lin:shuttle": {"title": "Variant title", "body": "Variant body"},
		"default": {"title": "Default title", "body": "Default body"}}}))
	f.close()
	CaseText.clear_cache()
	var cx := {"id": "c_x", "source": "site", "kind": "forensic", "reveals": ["seen:lin:shuttle"]}
	check(CaseText.clue({"mode": "canon"}, cx, cast, canon_path, clues_path)["title"] == "Canon title", "the canon table wins in the Canon Case")
	check(CaseText.clue({"mode": "new"}, cx, cast, canon_path, clues_path)["title"] == "Variant title", "a New Case reads the variant for a revealed fact")
	var plain := cx.duplicate()
	plain["reveals"] = []
	check(CaseText.clue({"mode": "new"}, plain, cast, canon_path, clues_path)["title"] == "Default title", "no matching fact: the default")
	var other := cx.duplicate()
	other["id"] = "c_y"
	check(CaseText.clue({"mode": "canon"}, other, cast, canon_path, clues_path) == CaseText.clue({"mode": "canon"}, other, cast, "user://none.json", "user://none2.json"),
		"an id in neither table falls back")
	check(CaseText.load_table("user://none.json").is_empty(), "a missing table is {}")
	_remove(canon_path)
	_remove(clues_path)
	CaseText.clear_cache()


func test_case_panel_navigation() -> void:
	var rows: Array = [{"text": "People", "header": true}, "Varga", "Kade", {"text": "Places", "header": true}, "The bay"]
	check(CasePanel.next_row(rows, 0, 1) == 1 and CasePanel.next_row(rows, 2, 1) == 4, "next_row skips headers going down")
	check(CasePanel.next_row(rows, 4, 1) == 1, "and wraps past the header at the top")
	check(CasePanel.next_row(rows, 1, -1) == 4 and CasePanel.next_row(rows, 4, -1) == 2, "and going up")
	var panel := CasePanel.new()
	var got := {"moved": [], "accepted": [], "cancelled": 0, "turned": []}
	panel.moved.connect(func(i): got["moved"].append(i))
	panel.accepted.connect(func(i): got["accepted"].append(i))
	panel.cancelled.connect(func(): got["cancelled"] += 1)
	panel.turned.connect(func(d): got["turned"].append(d))
	panel.show_panel({"title": "Board", "rows": rows, "hints": [["accept", "Pick"], ["cancel", "Back"]]})
	check(panel.is_open() and panel.index == 1, "the cursor starts on the first row that is not a header")
	panel.handle_action("down")
	check(got["moved"] == [2] and panel.index == 2, "down moves and emits moved")
	panel.handle_action("accept")
	check(got["accepted"] == [2], "accept emits the row")
	panel.handle_action("left")
	panel.handle_action("right")
	check(got["turned"] == [-1, 1], "left and right turn pages")
	panel.handle_action("cancel")
	check(got["cancelled"] == 1, "cancel emits cancelled")
	panel.show_panel({"title": "A clue", "body": "Text.", "hints": [["accept", "Close"]]})
	panel.handle_action("accept")
	check(got["accepted"] == [2, -1], "accept with no list emits -1")
	panel.hide_panel()
	check(not panel.is_open(), "hidden")
	panel.free()


func test_case_panel_fits_1280x800() -> void:
	var rows: Array = []
	for i in 9:
		rows.append("Row %d: a clue with a fairly long name to read" % i)
	var content := {"tag": "Environmental evidence", "title": "A mark that should not be here",
		"body": "The rain has had a go at it and lost.\nYou photograph it against the notebook for scale.\nThe third line.\nThe fourth line.",
		"rows": rows, "hints": [["accept", "Close"], ["cancel", "Back"], ["turn", "Page"], ["move", "Choose"]]}
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	for s in [1.0, 1.5]:
		for pad in [false, true]:
			var size := CasePanel.panel_size(content, s, pad)
			check(size.x <= room.x and size.y <= room.y, "the panel fits 1280x800 at scale %.1f (%s of %s)" % [s, size, room])
	var long := content.duplicate()
	long["body"] = "A very long body. ".repeat(200)
	var big := CasePanel.panel_size(long, 1.5, true)
	check(big.y <= room.y, "a long body is clipped by its scroll, not the screen (%s)" % big)
	var font := ThemeDB.fallback_font
	for pad in [false, true]:
		var text := CasePanel.hint_text(content["hints"], pad)
		var fw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * 1.5)).x
		check(fw < CasePanel.panel_width(1.5) - 2.0 * CasePanel.PAD, "the footer fits at 1.5 (pad=%s, %d)" % [pad, fw])
	check(CasePanel.hint_text([["accept", "Close"]], true) == "A  Close" and CasePanel.hint_text([["accept", "Close"]], false) == "Enter  Close",
		"pad and keyboard labels")


func test_story_save_carries_case() -> void:
	var story := _bound_story()
	_story_played_to(story, 9)
	check(story.state.beat == 9, "the Canon Case played to beat 9 (%d)" % story.state.beat)
	story.board["links"].append(["c_call", "c_scene_trace"])
	var saved := story.to_save()
	var again := _bound_story()
	again.apply_save(JSON.parse_string(JSON.stringify(saved)))
	check(again.state.beat == 9, "same beat after apply_save")
	check(_point_ids(again.world.points(again.case, again.state)) == _point_ids(story.world.points(story.case, story.state)), "same available clues")
	check(JSON.stringify(again.evidence) == JSON.stringify(story.evidence), "same evidence flags")
	check(again.board["links"] == [["c_call", "c_scene_trace"]], "the board comes back")
	var packed := SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row", {}, {}, saved, {}, {})
	var back: Dictionary = JSON.parse_string(JSON.stringify(packed))
	var st: Dictionary = back["story"]
	check(int(st["beat"]) == 9 and st["facts"] == saved["facts"] and st["collected"] == saved["collected"]
		and st["accused"] == "" and st["board"]["links"] == [["c_call", "c_scene_trace"]], "pack_region keeps beat, facts, collected, accused and board")
	check(st.has("interviews") and st.has("flags"), "and the other story keys survive")
	story.free()
	again.free()


func test_story_save_generation_1_unchanged() -> void:
	var w := make_world()
	var story: StoryDirector = w["story"]
	story.collect("ev_1")
	check(story.to_save() == {"collected": ["ev_1"]}, "generation 1 saves exactly {collected} (%s)" % [story.to_save()])
	story.free()


func test_old_region_save_loads_as_beat_1() -> void:
	var story := _bound_story()
	story.apply_save({"collected": ["ev_0"], "beat": 0, "facts": [], "flags": {}, "board": {"links": []}, "interviews": {}, "accused": ""})
	check(story.state.beat == 1 and story.state.found.is_empty(), "an old region save loads at beat 1 with nothing found")
	check(story.board.has("theory") and story.board["links"] == [], "the board gets its missing keys")
	check(_point_ids(story.world.points(story.case, story.state)) == ["c_call"], "and the case starts at the phone call")
	story.free()


func test_generation_2_spawns_unchanged() -> void:
	var sigs: Array = []
	var draws: Array = []
	for bound in [false, true]:
		var w := Region.world_for(2)
		var story := StoryDirector.new()
		if bound:
			var sp := WorldSpaces.new()
			sp.setup(w["region"], DowntownRegion.interiors())
			var cw := CaseWorld.new()
			cw.setup(w["region"], sp.interiors)
			story.bind_world(cw)
		else:
			story.bind_world(null)
		story.generate(SEED, w["district"], 2)
		var combat := CombatSystem.new()
		combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
		Region.spawn_world(w, combat, story.rng)
		sigs.append(_roster_signature(combat))
		draws.append(story.rng.randi())
		check(story.evidence.size() == (38 if bound else 0), "evidence: %d entries (bound=%s)" % [story.evidence.size(), bound])
		story.free()
	check(sigs[0] == sigs[1], "every enemy spawns where it did without a bound world")
	check(draws[0] == draws[1], "the story stream's next draw is the same")


func test_replay_codec_story_list() -> void:
	var path := "user://m2_5_replay.json"
	var rep := {"replay_version": ReplayCodec.REPLAY_VERSION, "seed": SEED, "inputs": [[3, 0, 0, 0]],
		"story": [[1, "find", "c_call"], [40, "present", "okafor|c_herring_first"]]}
	check(ReplayCodec.REPLAY_VERSION == 4 and ReplayCodec.REPLAY_VERSIONS_READ == [1, 2, 3, 4], "version 4 (M3-8), reads 1 to 4")
	ReplayCodec.save(path, rep)
	var back := ReplayCodec.load(path)
	check(back["story"] == rep["story"], "a version 3 round trip keeps the story list")
	ReplayCodec.save(path, {"replay_version": 2, "seed": SEED, "inputs": [[3, 0, 0, 0]]})
	back = ReplayCodec.load(path)
	check(not back.is_empty() and back["story"] == [], "a version 2 file loads with an empty story list")
	ReplayCodec.save(path, {"replay_version": 3, "seed": SEED, "inputs": [],
		"story": [[5, "find", "c_a"], ["x", "find", "c_b"], [6, "find"], [7, 3, "c_c"], "junk", [2, "trust", "seo|1"]]})
	back = ReplayCodec.load(path)
	check(back["story"] == [[2, "trust", "seo|1"], [5, "find", "c_a"]], "malformed rows are dropped and the rest are in tick order (%s)" % [back["story"]])
	_remove(path)


# --- M2-9: the bot plays the case -----------------------------------------------

## The cached Canon Case run (tests 1, 2, 5, 9, 11 share it).
var _canon_case := {}
var _canon_beats: Array = []


func _bot_case(seed: String, extra := {}) -> Dictionary:
	var o := {"case": true}
	o.merge(extra, true)
	return BotRunner.run_headless(seed, o)


func _canon_case_run() -> Dictionary:
	if _canon_case.is_empty():
		var t := Time.get_ticks_msec()
		_canon_beats = []
		_canon_case = _bot_case(SEED, {"on_beat": func(b): _canon_beats.append(b)})
		print("  BOT canon case: ticks=%d deaths=%d clues=%d defeated=%d hash=%d (%d ms)" % [_canon_case["ticks"],
			_canon_case["deaths"], _canon_case["clues"], _canon_case["defeated"], _canon_case["state_hash"], Time.get_ticks_msec() - t])
	return _canon_case


func test_bot_case_canon_end_to_end() -> void:
	var r := _canon_case_run()
	check(r["result"] == "done" and int(r["beat"]) == 15, "the bot closes the Canon Case (%s, beat %d)" % [r["result"], r["beat"]])
	check(r["accused"] == "lin" and r["outcome"] == "proven", "it names Lin and proves it (%s, %s)" % [r["accused"], r["outcome"]])
	check(int(r["deaths"]) <= 2 and int(r["ticks"]) < BotRunner.CASE_MAX_TICKS, "within two deaths and the tick limit (%d, %d)" % [r["deaths"], r["ticks"]])
	check(bool(r["case"]) and bool(r["replay"].get("gated", false)), "a case run is gated and says so in its replay")


func test_bot_case_visits_every_required_clue() -> void:
	var r := _canon_case_run()
	var story := _bound_story()
	var missing: Array = []
	for c in story.case["clues"]:
		if bool(c["required"]) and not (r["found_ids"] as Array).has(c["id"]):
			missing.append(c["id"])
	story.free()
	check(missing.is_empty(), "every required clue was found (missing %s)" % [missing])
	check(_canon_beats == range(2, 16), "the beats came 2 to 15 in order (%s)" % [_canon_beats])


func test_bot_case_is_deterministic() -> void:
	var a := _canon_case_run()
	var b := _bot_case(SEED)
	check(a["state_hash"] == b["state_hash"] and a["ticks"] == b["ticks"], "two Canon runs agree (%d/%d, %d/%d)" % [a["ticks"], b["ticks"], a["state_hash"], b["state_hash"]])


func test_bot_case_replay_reproduces() -> void:
	var a := _canon_case_run()
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	replay["story"] = ReplayCodec.story_rows(replay["story"])
	var b := BotRunner.run_headless("ignored", {"replay": replay})
	check(b["result"] == "done" and b["state_hash"] == a["state_hash"], "the replay reproduces the case (%s)" % b["result"])
	check(b["outcome"] == "proven" and b["accused"] == "lin", "the playback closes it the same way")
	check(b["replay"]["story"] == a["replay"]["story"], "the story rows applied are the rows recorded")


func test_bot_case_reload_each_beat() -> void:
	var a := _canon_case_run()
	var r := _bot_case(SEED, {"reload_each_beat": true})
	print("  BOT canon case reloaded at every beat: ticks=%d hash=%d" % [r["ticks"], r["state_hash"]])
	check(r["result"] == "done" and int(r["reloads"]) == 14, "fourteen reloads and done (%s, %d)" % [r["result"], r["reloads"]])
	check(int(r["state_hash"]) == int(a["state_hash"]), "and ends in the plain run's state (%d, want %d)" % [r["state_hash"], a["state_hash"]])
	check(int(r["reload_mismatches"]) == 0, "every reload through JSON text gave back the state it saved (%d differ)" % r["reload_mismatches"])
	check(r["outcome"] == "proven" and r["accused"] == "lin" and r["found_ids"] == a["found_ids"],
		"it closes the case the same way, with the same clues")


## How many New Case seeds fit the suite's budget (M2-9 spec section 4): about
## ten seconds each on the cloud machine, where the other M2-9 tests and the
## slower region walk already add about 80 of the 150 seconds allowed. The rest
## (WG-BOT-CASE-8, -9) pass too and are covered by --bot-sweep (run log 2026-12-10).
const BOT_CASE_SEEDS := 8


func test_bot_case_new_seeds() -> void:
	for i in BOT_CASE_SEEDS:
		var seed := "WG-BOT-CASE-%d" % i
		var r := _bot_case(seed)
		var story := _bound_story(seed)
		var culprit := String(story.case["truth"]["culprit"])  # the test may read the truth; the bot may not
		story.free()
		print("  BOT new case %s: %s ticks=%d deaths=%d accused=%s outcome=%s" % [seed, r["result"], r["ticks"], r["deaths"], r["accused"], r["outcome"]])
		check(r["result"] == "done" and r["outcome"] == "proven" and r["accused"] == culprit,
			"%s closes proven on the culprit (%s, %s, %s / %s)" % [seed, r["result"], r["outcome"], r["accused"], culprit])


func test_bot_case_dead_end_is_reported() -> void:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	# The call is marked found without its fact, so beat 2 can never unlock.
	story.state.found["c_call"] = true
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var opts := {"case": true, "gated": true, "max_ticks": BotRunner.CASE_MAX_TICKS}
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story, BotPlayer.new(combat, w["grid"], story, opts), opts, sp)
	var res := ""
	while res == "":
		res = runner.tick()
	check(res == "dead_end" and runner.ticks <= BotRunner.DEAD_END_TICKS + 1, "a case that offers nothing ends dead_end (%s at %d)" % [res, runner.ticks])
	check(BotRunner.exit_code("dead_end") == 6, "dead_end exits 6")
	story.free()


func test_bot_case_uses_doors() -> void:
	var r := _canon_case_run()
	var presses := 0
	for input in ReplayCodec.decode(r["replay"]["inputs"]):
		presses += 1 if bool(input["interact"]) else 0
	check(presses >= 2, "the recorded inputs hold Interact presses (%d)" % presses)
	check((r["spaces_seen"] as Array).has("clay_office"), "the bot went into the precinct (%s)" % [r["spaces_seen"]])


func test_bot_case_waits_for_gates() -> void:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var opts := {"case": true, "gated": true}
	var bot := BotPlayer.new(combat, w["grid"], story, opts)
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story, bot, opts, sp)
	var region: Region = w["region"]
	var outside: Array = []
	var samples := 0
	for t in 600:
		if runner.tick() != "":
			break
		if t % 30 != 0 or sp.current != "":
			continue
		var g := bot.goal()
		if String(g["kind"]) != "case":
			continue
		samples += 1
		var zone := region.zone_at(Iso.cell_of(g["target"]))
		if not region.open_zones().has(zone):
			outside.append([runner.ticks, zone, story.state.beat])
	check(samples > 0 and outside.is_empty(), "every target lies in an open zone (%d samples; outside %s)" % [samples, outside])
	story.free()


func test_bot_case_fights_only_when_pressed() -> void:
	var r := _canon_case_run()
	var roster := 0
	for z in CombatData.ZONE_ROSTERS:
		roster += (CombatData.ZONE_ROSTERS[z] as Array).size()
	check(int(r["defeated"]) > 0 and int(r["defeated"]) < roster, "it fights what is in its way, not every zone (%d of %d)" % [r["defeated"], roster])


func test_bot_case_off_changes_nothing() -> void:
	for s in ["HELIX-ALPHA-2049", "REGION-1"]:
		var gen: int = BOT_HASHES[s][0]
		var r := BotRunner.run_headless(s, {"generation_version": 2} if gen == 2 else {})
		check(int(r["state_hash"]) == int(BOT_HASHES[s][1]) and not bool(r["case"]) and not r["replay"].has("gated"),
			"%s without case mode keeps its recorded hash (%d, want %d)" % [s, r["state_hash"], BOT_HASHES[s][1]])


func test_bot_line_fields() -> void:
	var line := BotRunner.bot_line(_canon_case_run())
	check(line.ends_with(" beat=15 open=%d clues=%d accused=lin outcome=proven" % [int(_canon_case["open_clues"]), int(_canon_case["clues"])]),
		"a case result ends with its case fields (%s)" % line)
	var old := {"seed": "S", "result": "done", "ticks": 5, "deaths": 0, "collected": 3, "evidence_total": 3,
		"defeated": 1, "state_hash": 7, "beat": 14, "open_clues": 0, "case": false, "reloads": 0}
	check(BotRunner.bot_line(old) == "BOT seed=S result=done ticks=5 deaths=0 evidence=3/3 defeated=1 hash=7 beat=14 open=0",
		"an old-style result's line is unchanged (%s)" % BotRunner.bot_line(old))
	var reloaded := old.duplicate()
	reloaded["reloads"] = 14
	check(BotRunner.bot_line(reloaded).ends_with(" reloads=14"), "reloads show when there were any")


func test_bot_wrong_accusation_path() -> void:
	var a := _canon_case_run()
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var rows := ReplayCodec.story_rows(replay["story"])
	var last: Array = rows[rows.size() - 1]
	check(last[1] == "accuse" and String(last[2]).begins_with("lin|"), "the run ends on its accusation (%s)" % [last])
	var links: Dictionary = CaseFlow.unpack_accusation(String(last[2]))["links"]
	rows[rows.size() - 1] = [last[0], "accuse", CaseFlow.pack_accusation("kade", links)]
	replay["story"] = rows
	replay.erase("state_hash")
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story,
		BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])), {"replay": replay}, sp)
	while runner.tick() == "":
		pass
	# The header's hash was dropped, so the playback reports "diverged" at its end:
	# the state is read directly instead.
	check(story.is_case_closed() and String(story.flags["accusation"]["outcome"]) == "wrong" and story.state.accused == "kade",
		"the same run with Kade named closes wrong (%s)" % [story.flags.get("accusation", {})])
	check(runner.state_hash() != int(a["state_hash"]), "and ends in another state than the proven run")
	story.free()


func test_grant_replay_refused() -> void:
	var replay := {"replay_version": 3, "seed": SEED, "generation_version": 2, "inputs": [[10, 0, 0, 0]],
		"story": [[2, "grant", "c_call"]], "state_hash": 1, "ticks": 10}
	check(BotRunner.refusal(replay) != "", "a replay with a grant row is refused")
	var r := BotRunner.run_headless("ignored", {"replay": replay})
	check(r["result"] == "refused" and BotRunner.exit_code("refused") == 5, "run_headless refuses it (%s)" % r["result"])
	replay["story"] = [[2, "find", "c_call"]]
	check(BotRunner.refusal(replay) == "", "without one it plays")


func test_bot_death_keeps_found_clues() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], w["spaces"].interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var c: CombatSystem = w["combat"]
	var bot := BotPlayer.new(c, w["grid"], story)
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], c, story, bot, {}, w["spaces"])
	# M2-9: the bot walks into the precinct and takes the call itself.
	var t := 0
	while not story.state.found.has("c_call") and t < 3000 and runner.tick() == "":
		t += 1
	check(story.state.beat >= 2 and story.state.found.has("c_call"), "the first clues are found (beat %d, %d ticks)" % [story.state.beat, t])
	var before := story.to_save()
	c.player["hp"] = 0.0
	runner.tick()
	check(runner.deaths == 1, "one death counted")
	check(story.to_save() == before, "the found set and beat are the checkpoint's after the retry")
	check(story.evidence.size() == 38 and story.state != null, "the case was rebuilt by the retry")
	story.free()


func test_interact_prefers_clue_to_door() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var sp: WorldSpaces = w["spaces"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	# A one-clue case whose record sits at the precinct landmark, which is the
	# precinct's street door cell.
	story.case = {"clues": [{"id": "c_door", "beat": 1, "kind": "digital", "source": "record", "zone": "precinct_row",
		"place": "precinct", "site": -1, "requires": [], "reveals": ["standing:call_logged"]}],
		"beats": [{"unlock": []}, {"unlock": ["never"]}]}
	story.state = CaseState.new()
	var c: CombatSystem = w["combat"]
	var door: Vector2i = w["region"].door("clay_office")["cell"]
	c.player["pos"] = Iso.cell_center(door)
	check(not sp.door_in_reach(c.player["pos"]).is_empty(), "the precinct door is in reach")
	var input := {"interact": true}
	var pt := CaseWorld.interact_point(cw, story, c, sp.current, input)
	check(pt.get("clue", "") == "c_door", "the press opens the clue point")
	if not pt.is_empty() and cw.try_find(story, pt["clue"], sp.current, c.player["pos"]):
		input["interact"] = false  # what main does: the same press cannot also take the door
	check(sp.step(c, input) == WorldSpaces.NO_CHANGE and sp.current == "", "the door was not taken")
	check(story.state.found.has("c_door"), "the clue was found")
	var again := {"interact": true}
	check(CaseWorld.interact_point(cw, story, c, sp.current, again).is_empty(), "the next press has no clue")
	check(sp.step(c, again) == "clay_office", "and takes the door")
	story.free()


func test_view_markers_follow_case() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var sp: WorldSpaces = w["spaces"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	_story_played_to(story, 3)
	var c: CombatSystem = w["combat"]
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, story, rig, w["region"], sp)
	view.sync(0.016)
	check(view.evidence_views.size() == story.evidence.size(), "one marker per evidence entry (%d)" % view.evidence_views.size())
	var ok := true
	var shown := 0
	for ev in story.evidence:
		var want: bool = ev["available"] and not ev["collected"] and ev["space"] == sp.current
		if view.evidence_views[ev["id"]].visible != want:
			ok = false
		shown += 1 if want else 0
	check(ok and shown > 0, "on the street only available, unfound street points show (%d)" % shown)
	var talk_ok := true
	for ev in story.evidence:
		var is_contact: bool = view.evidence_views[ev["id"]].has_meta("contact")
		if is_contact != (ev["source"] in ["talk", "interview"]):
			talk_ok = false
	check(talk_ok, "talk and interview points are contact markers, the rest evidence markers")
	sp.enter(c, "clay_office")
	view.sync(0.016)
	ok = true
	shown = 0
	for ev in story.evidence:
		var want: bool = ev["available"] and not ev["collected"] and ev["space"] == "clay_office"
		if view.evidence_views[ev["id"]].visible != want:
			ok = false
		shown += 1 if want else 0
	check(ok, "inside the precinct the set swaps to its points (%d shown)" % shown)
	view.free()
	rig.free()
	story.free()


# --- M2-4: dialogue runtime and UI ---------------------------------------------

const NO_DIALOGUE := "res://tests/fixtures/no_dialogue/"


## Plays a session to its end: accept through lines, pick the last listed
## choice (usually the one that ends it). Applies every effect through `apply`
## (a Callable taking the effect string). Returns every effect fired, in order.
## A case brought to beat n having found only clues of earlier beats, so the
## clues of beat n itself are all still to find.
func _case_reaching(case: Dictionary, n: int) -> CaseState:
	var state := CaseState.new()
	var moved := true
	while moved and state.beat < n:
		moved = false
		for c in state.available(case):
			if int(c["beat"]) < n and state.find(case, c["id"]):
				moved = true
		while state.beat < n and state.advance(case):
			moved = true
	return state


func _play_session(s: DialogueSession, apply: Callable, limit: int = 300) -> Array:
	var fired: Array = []
	var guard := 0
	while not s.view()["done"] and guard < limit:
		guard += 1
		var out: Array
		var choices: Array = s.view()["choices"]
		if choices.is_empty():
			out = s.advance()
		else:
			out = s.choose(choices.size() - 1)
		for e in out:
			fired.append(e)
			apply.call(String(e))
	return fired


func _apply_to_state(case: Dictionary, state: CaseState) -> Callable:
	return func(effect: String) -> void:
		if effect.begins_with("find:"):
			_find_and_advance(case, state, effect.substr(5))


func test_dialogue_session_walk() -> void:
	var case := _case()
	var state := CaseState.new()
	var file := Dialogue.load_file("varga")
	var before := JSON.stringify(state.to_save())
	var s := DialogueSession.new()
	check(s.start(file, Dialogue.context(case, state, "varga", 0)), "Varga has something to say at beat 1")
	var v := s.view()
	check(v["who"] == "varga" and String(v["text"]).begins_with("Coat, Mercer.") and v["choices"].is_empty(), "the first line, no choices (%s)" % [v])
	check(s.advance().is_empty() and s.view()["text"] == "When?" and s.view()["who"] == "clay", "the second line is Clay's")
	check(s.advance().is_empty() and String(s.view()["text"]).contains("{time:0236}"), "the third line, raw")
	var fired := s.advance()
	check(fired == ["find:c_call"], "the last advance fires the node's effects (%s)" % [fired])
	check(s.view()["choices"] == ["Who called it in?", "Let's go."], "then two choices (%s)" % [s.view()["choices"]])
	check(s.advance().is_empty() and s.view()["choices"].size() == 2, "advance while choices show does nothing")
	check(s.choose(0).is_empty() and String(s.view()["text"]).begins_with("Their security chief."), "choice 0 plays who_called")
	s.advance()
	s.advance()
	s.advance()
	check(s.view()["done"], "and ends")
	check(JSON.stringify(state.to_save()) == before, "the session never changed the state")
	var idle := DialogueSession.new()
	var at4 := _case_reaching(case, 4)
	var only_idle := {"person": "varga", "version": 1, "entries": [], "nodes": {}, "idle": [{"when": [], "text": "Still here."}]}
	check(idle.start(only_idle, Dialogue.context(case, at4, "varga", 0)) and idle.view()["text"] == "Still here.", "no entry: the idle line is a one-line conversation")
	idle.advance()
	check(idle.view()["done"], "which ends after one press")
	var mute := DialogueSession.new()
	check(not mute.start({"person": "varga", "version": 1, "entries": [], "nodes": {}, "idle": []}, Dialogue.context(case, at4, "varga", 0)), "nothing at all to say: start is false")


func test_dialogue_variants_by_fact() -> void:
	var case := _case()
	var state := CaseState.new()
	_find_and_advance(case, state, "c_call")
	var file := Dialogue.load_file("varga")
	var s := DialogueSession.new()
	s.start(file, Dialogue.context(case, state, "varga", 0))
	var lines: Array = [s.view()["text"]]
	while not s.view()["done"] and s.view()["choices"].is_empty():
		s.advance()
		if not s.view()["done"]:
			lines.append(s.view()["text"])
	check(lines.size() == 2 and String(lines[1]).begins_with("Greaves has the kit"), "before the kit: two lines (%s)" % [lines])
	_find_and_advance(case, state, "c_evidence_kit")
	var t := DialogueSession.new()
	var ctx := Dialogue.context(case, state, "varga", 0)
	if Dialogue.entry_node(file, ctx) == "walking_out":
		t.start(file, ctx)
		check(String(t.view()["text"]).begins_with("Car pool."), "after the kit: the third line (%s)" % t.view()["text"])
	else:
		# The beat moved past walking_out; read the node directly.
		var only := file.duplicate(true)
		only["entries"] = [{"when": [], "node": "walking_out"}]
		t.start(only, ctx)
		check(String(t.view()["text"]).begins_with("Car pool."), "after the kit: the third line (%s)" % t.view()["text"])
		t.advance()
		check(t.view()["done"], "and only that one")


func test_dialogue_template_for_missing_file() -> void:
	var case := _case()
	var cast := _cast()
	var at4 := _case_reaching(case, 4)
	var file := Dialogue.for_person(case, at4, "kade", cast, false, NO_DIALOGUE)
	check(DialogueTemplates.is_template(file), "no file for Kade: a template")
	var s := DialogueSession.new()
	check(s.start(file, Dialogue.context(case, at4, "kade", 0)), "the template starts")
	var lines: Array = []
	var fired := _play_session(s, func(_e): pass)
	var t := DialogueSession.new()
	t.start(file, Dialogue.context(case, at4, "kade", 0))
	while not t.view()["done"]:
		lines.append(t.view()["text"])
		t.advance()
	check(fired.back() == "find:c_lie_kade", "it ends with find:c_lie_kade (%s)" % [fired])
	check(lines.size() == 3 and lines[1] == DialogueTemplates.LIES["kade"], "the giving line is his lie (%s)" % [lines])
	check(DialogueTemplates.OPEN["kade"].has(lines[0]), "the opening line is one of his")
	check(t.view()["done"] and file["nodes"]["template"]["lines"][2]["who"] == "note", "the third line is the notebook")
	var at6 := _case_reaching(case, 6)
	var seo := Dialogue.for_person(case, at6, "seo", cast, false, NO_DIALOGUE)
	var line0 := String(seo["nodes"]["template"]["lines"][0]["text"])
	var line1 := String(seo["nodes"]["template"]["lines"][1]["text"])
	check(DialogueTemplates.OPEN[""].has(line0) and DialogueTemplates.GIVE[""].has(line1), "Seo uses the side rows (%s / %s)" % [line0, line1])
	var nothing := Dialogue.for_person(case, CaseState.new(), "kade", cast, false, NO_DIALOGUE)
	var u := DialogueSession.new()
	u.start(nothing, Dialogue.context(case, CaseState.new(), "kade", 0))
	check(u.view()["text"] == DialogueTemplates.IDLE["kade"], "nothing to give: his idle line (%s)" % u.view()["text"])


func test_dialogue_template_when_file_misses_clue() -> void:
	var case := _case()
	var cast := _cast()
	var state := CaseState.new()
	var varga := Dialogue.load_file("varga")
	var dir := "user://m2_4_dialogue/"
	DirAccess.make_dir_recursive_absolute(dir)
	var no_find: Dictionary = varga.duplicate(true)
	no_find["nodes"]["the_call"]["effects"] = []
	var false_entry: Dictionary = varga.duplicate(true)
	false_entry["entries"][0]["when"] = ["can_find:c_call", "after:5"]
	var on_choice: Dictionary = varga.duplicate(true)
	on_choice["nodes"]["the_call"]["effects"] = []
	on_choice["nodes"]["the_call"]["choices"][1]["effects"] = ["find:c_call"]
	for pair in [["no_find", no_find], ["false_entry", false_entry], ["on_choice", on_choice]]:
		var sub := dir + String(pair[0]) + "/"
		DirAccess.make_dir_recursive_absolute(sub)
		var f := FileAccess.open(sub + "varga.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(pair[1]))
		f.close()
		var got := Dialogue.for_person(case, state, "varga", cast, false, sub)
		check(DialogueTemplates.is_template(got), "%s: falls to the template" % pair[0])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sub + "varga.json"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sub))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	var authored := Dialogue.for_person(case, state, "varga", cast)
	check(not DialogueTemplates.is_template(authored) and authored["person"] == "varga" and authored["nodes"].has("the_call"), "the unchanged file is authored")
	check(DialogueTemplates.is_template(Dialogue.for_person(case, state, "varga", cast, true)), "dry = true gives the template")
	# A New Case where Seo's sighting names Lin: her canon line must not play.
	var other := {}
	for i in 200:
		var cs := _case("WG-SEO-%d" % i, {"mode": "new"})
		var c := _case_clue(cs, "c_first_sighting")
		if not c.is_empty() and String(c["source"]) == "talk:seo" and str(c["reveals"]).contains("seen:lin"):
			other = cs
			break
	check(not other.is_empty(), "a New Case where Seo saw Lin exists")
	if not other.is_empty():
		var st := _case_reaching(other, int(_case_clue(other, "c_first_sighting")["beat"]))
		var seo_file := Dialogue.for_person(other, st, "seo", cast)
		var seo_node := Dialogue.entry_node(seo_file, Dialogue.context(other, st, "seo", 0))
		check(not DialogueTemplates.is_template(seo_file) and seo_node == "saw_the_doctor",
			"there Seo talks from the entry written for that sighting, not the Canon one (M3-1b; %s)" % seo_node)
	var canon6 := _case_reaching(case, 6)
	check(not DialogueTemplates.is_template(Dialogue.for_person(case, canon6, "seo", cast)), "in the Canon Case Seo talks from seo.json")


## The whole case by talking: every talk clue found only through for_person and
## a DialogueSession, at minimum trust.
func _talk_whole_case(case: Dictionary, cast: Dictionary, label: String) -> CaseState:
	var state := CaseState.new()
	var apply := _apply_to_state(case, state)
	var guard := 0
	var moved := true
	while moved and guard < 500:
		moved = false
		guard += 1
		for c in state.available(case):
			var source := String(c["source"])
			if source.begins_with("talk:"):
				var person := source.substr(5)
				var file := Dialogue.for_person(case, state, person, cast, false, Dialogue.DIR, Dialogue.TRUST_MIN)
				# A person who holds two clues gives one a conversation, in the
				# file's order (M3-1b): the talk must find something, this clue or
				# the other one they hold.
				var before := state.found.size()
				var s := DialogueSession.new()
				if s.start(file, Dialogue.context(case, state, person, Dialogue.TRUST_MIN)):
					_play_session(s, apply)
				if state.found.size() == before:
					check(false, "%s: talking to %s at beat %d gave nothing (they hold %s)" % [label, person, state.beat, c["id"]])
					_find_and_advance(case, state, String(c["id"]))
				moved = true
			else:
				moved = _find_and_advance(case, state, String(c["id"]))
			if moved:
				break
		if not moved and state.can_accuse(case):
			state.accuse(case, String(case["truth"]["culprit"]))
			while state.advance(case):
				pass
			moved = true
	return state


func test_every_talk_clue_can_be_talked() -> void:
	var cast := _cast()
	var cases: Array = [["canon", _case()]]
	for i in 30:
		cases.append(["seed %d" % i, _case("WG-TALKALL-%d" % i, {"mode": "new"})])
	var ended := 0
	for pair in cases:
		var case: Dictionary = pair[1]
		var state := _talk_whole_case(case, cast, pair[0])
		var all_talk := true
		for c in case["clues"]:
			if String(c["source"]).begins_with("talk:") and not state.found.has(c["id"]):
				all_talk = false
		check(all_talk, "%s: every talk clue was found" % pair[0])
		ended += 1 if state.beat == 15 else 0
		if state.beat != 15:
			check(false, "%s: reached beat %d, not 15" % [pair[0], state.beat])
	check(ended == cases.size(), "all %d cases end at beat 15 by talking (%d)" % [cases.size(), ended])


func test_templates_complete() -> void:
	for id in ["kade", "lin", "okafor", "rhee", "castellan", "varga", ""]:
		check(DialogueTemplates.OPEN.has(id) and DialogueTemplates.GIVE.has(id) and DialogueTemplates.IDLE.has(id), "rows for '%s'" % id)
	for id in ["kade", "lin", "okafor", "rhee", "castellan", "varga"]:
		check(DialogueTemplates.LIES.has(id), "a lie for %s" % id)
	var texts: Array = []
	for table in [DialogueTemplates.OPEN, DialogueTemplates.GIVE]:
		for k in table:
			texts.append_array(table[k])
	for table in [DialogueTemplates.LIES, DialogueTemplates.IDLE]:
		for k in table:
			texts.append(table[k])
	var ok := true
	for t in texts:
		var s := String(t)
		if s.length() >= 240:
			ok = false
		var stripped := s
		for re in ["{time:", "{name:"]:
			stripped = stripped.replace(re, "")
		var bad := false
		var at := s.find("{")
		while at != -1:
			if not (s.substr(at, 6) == "{time:" or s.substr(at, 6) == "{name:"):
				bad = true
			at = s.find("{", at + 1)
		if bad:
			ok = false
	check(ok and texts.size() >= 30, "every template text is short and has only {time:} and {name:} (%d texts)" % texts.size())


func test_people_where() -> void:
	var case := _case()
	var rows_at := func(beat: int, state: CaseState = null) -> Dictionary:
		var st: CaseState = state if state != null else _case_reaching(case, beat)
		var out := {}
		for r in CasePeople.where(case, st):
			out[r["person"]] = r
		return out
	var b1: Dictionary = rows_at.call(1)
	check(b1.has("varga") and b1["varga"]["place"] == "office_window" and b1["varga"]["clue"] == "c_call", "beat 1: Varga at the office window (%s)" % [b1.get("varga")])
	var st3 := CaseState.new()
	for id in ["c_call", "c_evidence_kit"]:
		_find_and_advance(case, st3, id)
	var b3: Dictionary = rows_at.call(3, st3)
	check(st3.beat == 3 and b3.has("castellan") and b3["castellan"]["place"] == "car_pool" and bool(b3["castellan"]["phone"]), "beat 3: a phone row for Castellan at the car pool (%s)" % [b3.get("castellan")])
	var st4 := CaseState.new()
	for id in ["c_call", "c_evidence_kit", "c_captain_line", "c_tod_report"]:
		_find_and_advance(case, st4, id)
	var b4: Dictionary = rows_at.call(4, st4)
	check(st4.beat == 4, "beat 4 reached (%d)" % st4.beat)
	check(b4.has("kade") and b4["kade"]["place"] == "plaza_gate" and b4.has("rhee") and b4["rhee"]["place"] == "plaza_gate", "Kade and Rhee at the plaza gate")
	check(b4.has("lin") and b4["lin"]["place"] == "helix_tower", "Lin at the tower")
	check(not bool(b4["kade"]["phone"]), "Kade is met in person")
	_find_and_advance(case, st4, "c_lie_kade")
	var after: Dictionary = rows_at.call(4, st4)
	check(after.has("kade") and after["kade"]["place"] == "plaza_gate" and after["kade"]["clue"] == "", "after his lie Kade stays where he was, with nothing to give (%s)" % [after.get("kade")])
	var st11 := _case_played_to(case, 11)
	check(st11.beat >= 11, "beat 11 reached (%d)" % st11.beat)
	var b11 := CasePeople.where(case, st11)
	var in_plaza := false
	var varga := false
	for r in b11:
		in_plaza = in_plaza or r["zone"] == "helix_plaza"
		varga = varga or r["person"] == "varga"
	check(not in_plaza and not varga, "beat 11: nobody in the closed plaza, Varga gone")
	var everyone := CasePeople.everyone(case)
	check(everyone.size() >= 10 and everyone[0] == "varga" and everyone.has("okafor"), "everyone lists the people in first-appearance order (%s)" % [everyone])
	var st15 := _case_played_to(case, 14)
	if st15.can_accuse(case):
		st15.accuse(case, "lin")
	var accused := false
	for r in CasePeople.where(case, st15):
		accused = accused or r["person"] == st15.accused
	check(st15.accused != "" and not accused, "the accused has no row")


# --- M3-4: Living City v2 (spec docs/specs/M3-4.md) ------------------------------------

func _rows_by_person(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[String(r["person"])] = r
	return out


func _all_zone_moods(mood: String) -> Dictionary:
	var out := {}
	for z in Region.downtown().zone_ids():
		out[z] = mood
	return out


func test_beat_parts() -> void:
	check(BeatSheet.PARTS == Array(_cast()["day_parts"]), "BeatSheet.PARTS is cast.json day_parts")
	var want := {1: "late_night", 4: "morning", 6: "afternoon", 8: "evening", 9: "late_night", 14: "late_night", 15: "morning"}
	for n in want:
		check(BeatSheet.part_at(n) == want[n], "beat %d is %s (%s)" % [n, want[n], BeatSheet.part_at(n)])
	check(BeatSheet.closed_at(10) == [], "nothing shut at beat 10 (%s)" % [BeatSheet.closed_at(10)])
	check(BeatSheet.closed_at(11) == ["helix_plaza"], "the Plaza shut from beat 11 (%s)" % [BeatSheet.closed_at(11)])
	check(BeatSheet.closed_at(3) == [], "a zone not yet open is not closed")
	check(not _case()["beats"][0].has("part"), "a case's beats carry no day-part (cases stay byte-identical)")


func test_people_routine_by_beat() -> void:
	var case := _case()
	var side: Array = _cast()["side"]
	var at := func(beat: int, rooms: Array = ["clay_office"]) -> Dictionary:
		return _rows_by_person(CasePeople.where(case, _case_reaching(case, beat), side, {"rooms": rooms}))
	var is_at := func(rows: Dictionary, person: String, zone: String, place: String, slot: String = "?") -> bool:
		if not rows.has(person):
			return false
		var r: Dictionary = rows[person]
		return String(r["zone"]) == zone and String(r["place"]) == place and (slot == "?" or String(r["as"]) == slot)
	var b1: Dictionary = at.call(1)
	check(is_at.call(b1, "greaves", "clay_office", "greaves_desk", "work"), "beat 1: Greaves at her desk (%s)" % [b1.get("greaves")])
	check(is_at.call(b1, "brandt", "clay_office", "captain_office"), "beat 1: Brandt in his office (%s)" % [b1.get("brandt")])
	check(is_at.call(b1, "auberon", "precinct_row", "morgue"), "beat 1: Auberon at the morgue (%s)" % [b1.get("auberon")])
	for p in b1:
		check(BeatSheet.is_open(String(b1[p]["zone"]), 1), "beat 1: %s stands somewhere open (%s)" % [p, b1[p]["zone"]])
	var b4: Dictionary = at.call(4)
	check(is_at.call(b4, "marsh", "helix_plaza", "plaza_gate"), "beat 4: Marsh at the gate (%s)" % [b4.get("marsh")])
	check(is_at.call(b4, "finch", "helix_plaza", "shuttle_dock") and is_at.call(b4, "ansah", "helix_plaza", "shuttle_dock"), "beat 4: Finch and Ansah at the dock (%s %s)" % [b4.get("finch"), b4.get("ansah")])
	check(is_at.call(b4, "marchetti", "precinct_row", "precinct", "haunt"), "beat 4: Marchetti at the precinct, a haunt (%s)" % [b4.get("marchetti")])
	var b7: Dictionary = at.call(7)
	check(is_at.call(b7, "greaves", "neon_arcade", "paper_lantern", "haunt"), "beat 7: Greaves at the Lantern's door (%s)" % [b7.get("greaves")])
	var b7r: Dictionary = at.call(7, ["clay_office", "paper_lantern"])
	check(is_at.call(b7r, "greaves", "paper_lantern", "lantern_bar", "haunt"), "beat 7 with the room: Greaves at the bar (%s)" % [b7r.get("greaves")])
	var b9: Dictionary = at.call(9)
	check(is_at.call(b9, "amparo", "the_stacks", "stacks_shelter"), "beat 9: Amparo at the shelter (%s)" % [b9.get("amparo")])
	check(is_at.call(b9, "ruk", "the_stacks", "cutter_shop"), "beat 9: Ruk at his shop (%s)" % [b9.get("ruk")])
	check(is_at.call(b9, "seo", "neon_arcade", "seo_cart"), "beat 9: Seo at the cart (%s)" % [b9.get("seo")])
	var b11: Dictionary = at.call(11)
	check(is_at.call(b11, "marsh", "precinct_row", "row_corner", "home"), "beat 11: Marsh at home on the Row (%s)" % [b11.get("marsh")])
	check(is_at.call(b11, "ansah", "the_stacks", "container_yard", "home"), "beat 11: Ansah at home in the yard (%s)" % [b11.get("ansah")])
	check(not b11.has("finch"), "beat 11: Finch has no row (the canal is not open) (%s)" % [b11.get("finch")])
	var b13: Dictionary = at.call(13)
	check(is_at.call(b13, "tam", "canal_edge", "ferry_stage"), "beat 13: Tam at the ferry stage (%s)" % [b13.get("tam")])
	check(is_at.call(b13, "finch", "canal_edge", "east_bridge"), "beat 13: Finch at the east bridge (%s)" % [b13.get("finch")])


func test_clue_holder_stands_at_the_clue() -> void:
	var side: Array = _cast()["side"]
	var zones: Array = Region.downtown().zone_ids()
	var harsh := {"moods": _all_zone_moods("afraid"), "failed": zones, "rooms": ["clay_office", "paper_lantern"]}
	for seed in [SEED, "BOT-0", "BOT-1", "BOT-2", "BOT-3"]:
		var case := _case(seed)
		for beat in range(1, 16):
			var state := _case_reaching(case, beat)
			var rows := _rows_by_person(CasePeople.where(case, state, side, harsh))
			var held := {}
			for c in case["clues"]:
				var person := CasePeople._person(c)
				if person != "" and not held.has(person) and CasePeople._holds(state, c):
					held[person] = c
			for person in held:
				var c: Dictionary = held[person]
				var gone := CasePeople._gone(case, state).has(person)
				var ok: bool = gone or (rows.has(person) and String(rows[person]["zone"]) == String(c["zone"]) and String(rows[person]["place"]) == String(c["place"]) and String(rows[person]["clue"]) == String(c["id"]))
				check(ok, "%s beat %d: %s stands at %s whatever the city says (%s)" % [seed, beat, person, c["id"], rows.get(person)])
			var plain := CasePeople.where(case, state)
			var same := true
			for r in plain:
				same = same and String(r.get("as", "?")) == ""
			check(same, "%s beat %d: rows without the roster carry as \"\"" % [seed, beat])


func test_frightened_people_go_home() -> void:
	var case := _case()
	var side: Array = _cast()["side"]
	var state := _case_reaching(case, 7)
	var calm := _rows_by_person(CasePeople.where(case, state, side, {"rooms": ["clay_office"]}))
	var rows := _rows_by_person(CasePeople.where(case, state, side, {"rooms": ["clay_office"], "moods": {"neon_arcade": "afraid"}}))
	for person in ["greaves", "finch", "marsh", "ansah", "auberon"]:
		var r: Dictionary = rows.get(person, {})
		check(r.is_empty() or String(r["as"]) != "haunt", "afraid Arcade: %s has left the haunt (%s)" % [person, r])
	check(rows.has("greaves") and rows["greaves"]["place"] == "precinct" and rows["greaves"]["as"] == "home", "Greaves is home at the precinct (%s)" % [rows.get("greaves")])
	check(not rows.has("finch"), "Finch's home is not open: no row (%s)" % [rows.get("finch")])
	check(rows.has("seo") and calm.has("seo") and rows["seo"]["place"] == calm["seo"]["place"] and rows["seo"]["zone"] == "neon_arcade", "Seo keeps the cart lit (%s)" % [rows.get("seo")])


func test_fallen_zone_empties() -> void:
	var case := _case()
	var side: Array = _cast()["side"]
	var state := _case_reaching(case, 9)
	var base := {"rooms": ["clay_office", "paper_lantern"]}
	var fell := {"rooms": ["clay_office", "paper_lantern"], "failed": ["neon_arcade"]}
	var before := _rows_by_person(CasePeople.where(case, state, side, base))
	var after := _rows_by_person(CasePeople.where(case, state, side, fell))
	var side_ids := _side_ids()
	for person in after:
		var r: Dictionary = after[person]
		if side_ids.has(person) and String(r["clue"]) == "":
			check(r["zone"] != "neon_arcade" and r["zone"] != "paper_lantern", "a fallen Arcade: %s is not met there (%s)" % [person, r])
	for person in before:
		var r: Dictionary = before[person]
		if r["zone"] != "neon_arcade" and r["zone"] != "paper_lantern":
			check(after.has(person) and JSON.stringify(after[person]) == JSON.stringify(r), "%s elsewhere is unchanged" % person)
	for beat in range(1, 16):
		var rows := _rows_by_person(CasePeople.where(case, _case_reaching(case, beat), side, {"gone": ["seo"]}))
		check(not rows.has("seo"), "gone: Seo has no row at beat %d" % beat)


func test_city_model_two() -> void:
	# [share standing, gate, threat, panic, hope, mood, afraid first, fell]
	var table := [
		[1.0, "", 60.0, 48.0, 40.0, "", -1, -1],
		[1.0, "open", 90.0, 72.0, 10.0, "afraid", 33, 189],
		[0.5, "open", 65.0, 52.0, 35.0, "", -1, -1],
		[0.0, "open", 40.0, 32.0, 60.0, "hopeful", -1, -1],
		[0.0, "", 10.0, 8.0, 90.0, "hopeful", -1, -1],
	]
	for row in table:
		var c := LivingCity.new()
		c.setup(SEED, ["z"], {}, 2)
		c.set_roster("z", int(float(row[0]) * 10.0), 10)
		c.set_gate("z", String(row[1]))
		var afraid := -1
		var fell := -1
		for t in 400:
			c._turn()
			if afraid < 0 and c.mood_of("z") == "afraid":
				afraid = c.turn
			if fell < 0 and bool(c.districts["z"]["failed"]):
				fell = c.turn
		var d: Dictionary = c.districts["z"]
		var label := "%s gate '%s'" % [row[0], row[1]]
		check(absf(float(d["threat"]) - float(row[2])) < 0.01 and absf(float(d["panic"]) - float(row[3])) < 0.01 and absf(float(d["hope"]) - float(row[4])) < 0.01, "%s settles at %s %s %s (%s)" % [label, row[2], row[3], row[4], d])
		check(c.mood_of("z") == String(row[5]), "%s: mood '%s' (%s)" % [label, row[5], c.mood_of("z")])
		check(afraid == int(row[6]) and fell == int(row[7]), "%s: afraid first at %d, falls at %d (%d, %d)" % [label, row[6], row[7], afraid, fell])
		if fell < 0:
			check(absf(float(d["stability"]) - 80.0) < 0.01, "%s: stability stays 80" % label)
		c.free()
	var floor_city := LivingCity.new()
	floor_city.setup(SEED, ["a", "b"], {}, 2)
	floor_city.set_roster("a", 0, 8)
	floor_city.set_gate("b", "open")
	floor_city.raise_panic_floor(60)
	var inside := true
	for t in 2000:
		floor_city._turn()
		if t % 7 == 0:
			floor_city.on_enemy_cleared("a")
		for id in floor_city.districts:
			var d: Dictionary = floor_city.districts[id]
			for k in ["stability", "threat", "panic", "hope"]:
				inside = inside and float(d[k]) >= 0.0 and float(d[k]) <= 100.0
			inside = inside and float(d["panic"]) >= floor_city.panic_floor
	check(inside, "every value stays in [0, 100] and panic never below the floor for 2000 turns")
	floor_city.free()


## Recorded from main before M3-4 (2026-12-12): model 1's save after 100 turns.
const CITY_MODEL_ONE_100 := "{\"accum\":0.0,\"districts\":{\"downtown\":{\"failed\":true,\"hope\":38.4000000000001,\"panic\":68.1999999999999,\"stability\":0.0,\"threat\":84.8000000000001}},\"panic_floor\":0.0,\"turn\":100}"


func test_city_model_one_unchanged() -> void:
	var c := LivingCity.new()
	c.setup(SEED)
	for t in 100:
		c._turn()
	check(JSON.stringify(c.to_save()) == CITY_MODEL_ONE_100, "model 1 is byte-identical after 100 turns (%s)" % JSON.stringify(c.to_save()))
	check(c.mood_of("downtown") == "", "model 1 has no moods")
	c.free()


func test_city_gates_and_save() -> void:
	var c := LivingCity.new()
	c.setup(SEED, ["the_stacks", "neon_arcade"], {}, 2)
	c.apply_beat_effect({"gate": "gate:the_stacks:open"})
	check(c.gates.get("the_stacks") == "open", "a beat effect opens a Gate (%s)" % [c.gates])
	c.set_roster("the_stacks", 10, 10)
	for t in 400:
		c._turn()
	check(bool(c.districts["the_stacks"].get("warned", false)), "the Stacks was warned once")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.to_save()))
	check(int(saved.get("model", 0)) == 2 and saved["gates"] == {"the_stacks": "open"}, "a model 2 save carries the model and the gates (%s)" % [saved.get("gates")])
	var back := LivingCity.new()
	back.setup(SEED, ["the_stacks", "neon_arcade"], {}, 2)
	back.apply_save(saved)
	check(back.gates == {"the_stacks": "open"} and bool(back.districts["the_stacks"].get("warned", false)), "a load keeps the gates and warned")
	check(back.rosters.is_empty(), "rosters are not saved: empty until fed")
	var old := LivingCity.new()
	old.setup(SEED)
	old.apply_beat_effect({"gate": "gate:downtown:open"})
	var one := old.to_save()
	check(not one.has("model") and not one.has("gates"), "a model 1 save has no model or gates key (%s)" % [one.keys()])
	var toasts: Array = []
	var once := LivingCity.new()
	once.setup(SEED, ["z"], {}, 2)
	once.city_event.connect(func(t): toasts.append(t))
	once.set_gate("z", "open")
	for t in 400:
		once._turn()
	var losses := toasts.filter(func(t): return String(t).begins_with("Civilian losses"))
	check(losses.size() == 1 and toasts.size() == 2, "model 2 warns of a zone once, then its fall (%s)" % [toasts])
	for n in [c, back, old, once]:
		n.free()


func test_stand_cells() -> void:
	var cw := _case_world()
	var cart: Dictionary = cw.place_cell("neon_arcade", "seo_cart")
	var cells := cw.stand_cells("", cart["cell"], 6)
	check(cells.size() == 6, "six cells around Seo's cart (%s)" % [cells])
	var distinct := {}
	var ok := true
	for c in cells:
		distinct[c] = true
		ok = ok and cw.region.grid.is_walkable(c) and c != cart["cell"]
	check(ok and distinct.size() == 6, "walkable, distinct, never the cart's own cell")
	check(cw.stand_cells("", cart["cell"], 6) == cells, "the same list twice")
	var r1: int = cells.map(func(c): return maxi(absi(c.x - cart["cell"].x), absi(c.y - cart["cell"].y))).max()
	check(r1 <= 3, "inside three rings")
	var desk: Dictionary = cw.place_cell("clay_office", "greaves_desk")
	var room: Interior = cw.interiors["clay_office"]
	var inside := cw.stand_cells("clay_office", desk["cell"], 4)
	var in_room := not inside.is_empty()
	for c in inside:
		in_room = in_room and room.grid.is_walkable(c) and not room.is_exit(c)
	check(in_room, "around Greaves's desk: cells in the room's grid (%s)" % [inside])
	var boxed := Vector2i(-1, -1)
	for y in range(1, cw.region.grid.size.y - 1):
		for x in range(1, cw.region.grid.size.x - 1):
			var all_wall := true
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if cw.region.grid.is_walkable(Vector2i(x + dx, y + dy)):
						all_wall = false
			if all_wall:
				boxed = Vector2i(x, y)
				break
		if boxed.x >= 0:
			break
	check(boxed.x >= 0 and cw.stand_cells("", boxed, 4) == [], "a cell boxed in by walls gives [] (%s)" % [boxed])


func _rows_share_ok(cw: CaseWorld, rows: Array, label: String) -> void:
	var by_cell := {}
	for r in rows:
		var key := [r["space"], r["cell"]]
		if not by_cell.has(key):
			by_cell[key] = []
		by_cell[key].append(r)
	for key in by_cell:
		var on: Array = by_cell[key]
		var clue_rows := on.filter(func(r): return String(r["clue"]) != "")
		# Two clue holders on one place still share it (their clues are found from there).
		check(on.size() == 1 or clue_rows.size() == on.size(), "%s: nobody shares %s (%s)" % [label, key, on.map(func(r): return r["person"])])
	for r in rows:
		var grid: WorldGrid = cw.region.grid if String(r["space"]) == "" else cw.interiors[String(r["space"])].grid
		if String(r["clue"]) != "":
			var c := CaseState.clue(_case(), String(r["clue"])) if label.begins_with("canon") else {}
			if not c.is_empty():
				var pt := cw.point(c)
				check(pt["cell"] == r["cell"] and pt["space"] == r["space"], "%s: %s stands on the clue's cell" % [label, r["person"]])
		check(bool(r["phone"]) or grid.is_walkable(r["cell"]) or not r.get("stand", false), "%s: %s's stand cell is walkable" % [label, r["person"]])
		var reachable := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var c2: Vector2i = r["cell"] + Vector2i(dx, dy)
				if grid.is_walkable(c2) and Iso.cell_center(c2).distance_to(Iso.cell_center(r["cell"])) <= CaseWorld.REACH:
					reachable = true
		check(reachable, "%s: %s can be talked to from a walkable tile" % [label, r["person"]])


func test_people_rows_do_not_share_a_cell() -> void:
	var cw := _case_world()
	var case := _case()
	var side: Array = _cast()["side"]
	var rooms: Array = cw.interiors.keys()
	for beat in [4, 7, 9, 13]:
		var rows := cw.people_rows(case, _case_reaching(case, beat), side, {"rooms": rooms})
		check(rows.size() >= 6, "canon beat %d: people placed (%d)" % [beat, rows.size()])
		_rows_share_ok(cw, rows, "canon beat %d" % beat)
	var at7 := _rows_by_person(cw.people_rows(case, _case_reaching(case, 7), side, {"rooms": rooms}))
	check(at7.has("seo") and at7.has("ansah") and at7["seo"]["cell"] != at7["ansah"]["cell"], "beat 7: Seo and Ansah at the cart, apart (%s %s)" % [at7.get("seo"), at7.get("ansah")])
	check(at7.has("finch") and at7.has("marsh") and at7["finch"]["cell"] != at7["marsh"]["cell"], "beat 7: Finch and Marsh at the shuttle stop, apart")
	var plain := cw.people_rows(case, _case_reaching(case, 7))
	var old := true
	for r in plain:
		old = old and not r.has("stand")
	check(old, "without the roster nobody is moved (the old rule)")


func test_gone_people() -> void:
	var story := _bound_story()
	check(story.gone_people() == [], "nobody is gone at beat 1 (%s)" % [story.gone_people()])
	_story_played_to(story, 11)
	check(story.gone_people().has("varga"), "Varga from beat 11 (%s)" % [story.gone_people()])
	_story_at_finale(story)
	story.accuse("kade", {})
	var gone := story.gone_people()
	check(gone.has("kade") and gone.has("lin") and gone.has("varga"), "after a wrong accusation: the person named and the culprit (%s)" % [gone])
	var cw := _case_world()
	var rows := cw.people_rows(story.case, story.state, _cast()["side"], {"gone": gone, "rooms": cw.interiors.keys()})
	for r in rows:
		check(not gone.has(String(r["person"])), "%s is gone and has no row" % r["person"])
	story.free()


class PeopleStubGame:
	extends StubGame
	var slot := ""
	var mood := ""
	func person_slot(_person: String) -> String:
		return slot
	func person_mood(_person: String) -> String:
		return mood


func test_person_slot_and_mood() -> void:
	var opened := func(slot: String, mood: String) -> String:
		var game := PeopleStubGame.new()
		game.story = _bound_story()
		_story_played_to(game.story, 7)
		game.story.apply_command("mark", "met_greaves")
		game.slot = slot
		game.mood = mood
		var screen := DialogueScreen.new()
		var ok := screen.open("greaves", game)
		var node := screen.session._node_id if ok and screen.session != null else "(none)"
		screen.free()
		game.story.free()
		return node
	check(opened.call("haunt", "") == "off_duty", "Greaves in her haunt at beat 7 starts off duty (%s)" % opened.call("haunt", ""))
	check(opened.call("haunt", "afraid") == "afraid", "an afraid zone comes first (%s)" % opened.call("haunt", "afraid"))
	check(opened.call("", "") == "around", "with neither, around (%s)" % opened.call("", ""))


func test_city_feed_counts_rosters() -> void:
	var w := make_region_world()
	var combat: CombatSystem = w["combat"]
	var region: Region = w["region"]
	var counts := CityData.roster_counts(combat, region.zone_ids())
	var want := {"precinct_row": 6, "helix_plaza": 8, "neon_arcade": 14, "the_stacks": 16, "canal_edge": 12}
	for z in want:
		check(int(counts[z]["total"]) == want[z] and int(counts[z]["alive"]) == want[z], "%s: %d echoes, all standing (%s)" % [z, want[z], counts[z]])
	var city := LivingCity.new()
	city.setup(SEED, region.zone_ids(), {}, 2)
	var downed := 0
	for e in combat.enemies:
		if downed < 2 and String(e["id"]).begins_with("neon_arcade/"):
			e["alive"] = false
			downed += 1
	CityData.feed(city, combat, region.zone_ids())
	check(int(city.rosters["neon_arcade"]["alive"]) == 12 and int(city.rosters["neon_arcade"]["total"]) == 14, "two down in the Arcade: 12 of 14 (%s)" % [city.rosters["neon_arcade"]])
	var all := 0
	for z in city.rosters:
		all += int(city.rosters[z]["total"])
	check(all == 56, "the Warden, its pylons and room enemies are not counted (%d)" % all)
	CityData.adopt_gates(city, ["gate:the_stacks:open", "gate:helix_plaza:open"])
	city.set_gate("helix_plaza", "sealed")
	CityData.adopt_gates(city, ["gate:helix_plaza:open"])
	check(city.gates == {"the_stacks": "open", "helix_plaza": "sealed"}, "story gate facts fill only what the city does not know (%s)" % [city.gates])
	city.free()
	w["story"].free()


func test_replay_agrees_with_city_v2() -> void:
	var opts := {"case": true, "max_ticks": 4000, "record": true}
	var a := BotRunner.run_headless(SEED, opts)
	var b := BotRunner.run_headless(SEED, opts)
	var city_a: Dictionary = a.get("city", {})
	check(int(city_a.get("model", 0)) == 2 and int(city_a.get("turn", 0)) > 0, "a gated region run keeps a model 2 city (%s)" % [city_a.keys()])
	check(JSON.stringify(city_a) == JSON.stringify(b.get("city", {})), "the same run twice gives the same city")
	var replayed := BotRunner.run_headless(SEED, {"replay": a["replay"]})
	check(JSON.stringify(replayed.get("city", {})) == JSON.stringify(city_a), "and its replay gives the same again (%s vs %s)" % [replayed.get("city", {}).get("turn"), city_a.get("turn")])
	check(int(replayed["state_hash"]) == int(a["state_hash"]), "the replay agrees on the state too")
	var plain := BotRunner.run_headless("REGION-0", {"generation_version": 2, "max_ticks": 200})
	check(plain.get("city", {}).is_empty(), "an ungated run keeps no city (its hashes do not see one)")


func test_trust_clamped_and_saved() -> void:
	var story := _bound_story()
	check(story.trust_of("varga") == 0, "trust starts at 0")
	story.add_trust("varga", 2)
	check(story.add_trust("varga", 5) == Dialogue.TRUST_MAX, "clamped at +3")
	check(story.add_trust("kade", -9) == Dialogue.TRUST_MIN, "clamped at -3")
	story.quests_started.append("q_test")
	var saved := story.to_save()
	check(saved["interviews"]["varga"]["trust"] == 3 and saved["flags"]["quests_started"] == ["q_test"], "the save carries trust and quests (%s)" % [saved])
	var other := _bound_story()
	var thawed: Dictionary = JSON.parse_string(JSON.stringify(saved))
	thawed["interviews"]["lin"] = {"trust": 9}
	other.apply_save(thawed)
	check(other.trust_of("varga") == 3 and other.trust_of("kade") == -3 and other.trust_of("lin") == 3, "a round trip keeps trust, clamped (%d %d %d)" % [other.trust_of("varga"), other.trust_of("kade"), other.trust_of("lin")])
	check(other.quests_started == ["q_test"], "and quests")
	other.generate(SEED, Region.world_for(2)["district"], 2)
	check(other.interviews.is_empty() and other.quests_started.is_empty(), "generate resets both")
	var fresh := _bound_story()
	var fs := fresh.to_save()
	check(not fs.has("interviews") and not fs.has("flags"), "an untouched director writes neither key, so older hashes stand")
	# commands
	check(story.apply_command("trust", "lin|+1") and story.trust_of("lin") == 1, "trust command")
	check(not story.apply_command("trust", "lin|+0"), "a zero step changes nothing")
	check(not story.apply_command("trust", "varga|+1"), "a step past the cap changes nothing")
	# M3-5: only a quest on offer starts; the live slate is empty, so any id is refused.
	check(not story.apply_command("quest", "q_two") and not story.quests_started.has("q_two"), "a quest not on offer is refused")
	check(not story.apply_command("trust", "nonsense"), "a malformed arg is refused")
	var packed := SaveStore.pack_region(SEED, 2, "new", 0, "precinct_row", {}, {}, story.to_save(), {}, {})
	check(packed["story"]["interviews"]["lin"]["trust"] == 1 and packed["story"]["flags"]["quests_started"].has("q_test"), "the save file carries both")
	story.free()
	other.free()
	fresh.free()


func _talk_varga_run(replay: Dictionary = {}) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var runner := BotRunner.new()
	var inputs: Array = []
	for i in 30:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true}
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	# Stand Clay at Varga's window (the office) and talk.
	var at := cw.place_cell("clay_office", "office_window")
	sp.enter(combat, "clay_office")
	combat.player["pos"] = Iso.cell_center(at["cell"]) + Vector2(0, 1)
	var res := ""
	var t := 0
	while res == "" and t < 30:
		res = runner.tick()
		t += 1
		if t == 5 and replay.is_empty():
			check(runner.story_command("find", "c_call"), "the find is in reach")
			check(runner.story_command("trust", "varga|+1"), "trust is applied")
	var out := {"hash": runner.state_hash(), "interviews": story.interviews.duplicate(true),
		"replay": runner.result()["replay"], "found": story.state.found.has("c_call")}
	story.free()
	return out


func test_dialogue_commands_replay() -> void:
	var a := _talk_varga_run()
	check(a["found"] and a["interviews"].get("varga", {}).get("trust", 0) == 1, "the run talked to Varga (%s)" % [a["interviews"]])
	var rows: Array = a["replay"]["story"]
	check(rows.size() == 2 and rows[1][1] == "trust" and rows[1][2] == "varga|+1", "both commands were recorded (%s)" % [rows])
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _talk_varga_run(replay)
	check(b["hash"] == a["hash"] and b["interviews"] == a["interviews"], "played back: same state hash and interviews (%s / %s)" % [a["interviews"], b["interviews"]])


class StubGame:
	extends RefCounted
	var story: StoryDirector
	var commands: Array = []
	func get_story() -> StoryDirector:
		return story
	func text_scale() -> float:
		return 1.0
	func story_command(command: String, arg: String) -> bool:
		var ok := false
		if command == "find":
			ok = story.find_clue(arg)
		else:
			ok = story.apply_command(command, arg)
		if ok:
			commands.append([command, arg])
		return ok


func test_dialogue_screen_shows_session() -> void:
	var game := StubGame.new()
	game.story = _bound_story()
	var screen := DialogueScreen.new()
	check(screen.open("varga", game), "Varga opens")
	var sh := screen.shown()
	check(sh["title"] == "Detective Ines Varga" and String(sh["body"]).begins_with("Coat, Mercer.") and sh["choices"].is_empty(), "title, first line, no choices (%s)" % [sh])
	screen.handle_action("ui_accept")
	check(screen.shown()["title"] == "Clay Mercer", "Clay's line carries his name")
	screen.handle_action("ui_accept")
	check(String(screen.shown()["body"]).contains("02:36"), "time rendered (%s)" % screen.shown()["body"])
	screen.handle_action("ui_accept")
	check(screen.shown()["choices"].size() == 2 and game.story.state.found.has("c_call"), "after three accepts: two choices, and c_call found")
	screen.handle_action("ui_down")
	check(screen.shown()["cursor"] == 1, "the cursor moves")
	var closed := [false]
	screen.closed.connect(func(): closed[0] = true)
	screen.handle_action("ui_accept")
	check(closed[0], "'Let's go.' ends it and the screen closes")
	game.story.free()
	# cancel on the first line still finds the clue
	var g2 := StubGame.new()
	g2.story = _bound_story()
	var s2 := DialogueScreen.new()
	s2.open("varga", g2)
	var closed2 := [false]
	s2.closed.connect(func(): closed2[0] = true)
	s2.handle_action("ui_cancel")
	check(closed2[0] and g2.story.state.found.has("c_call"), "cancel on the first line finds c_call before closing")
	g2.story.free()
	screen.free()
	s2.free()


func test_dialogue_screen_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var longest := "M".repeat(Dialogue.MAX_TEXT)
	var choices: Array = []
	for i in Dialogue.MAX_CHOICES:
		choices.append("A choice that is about as long as a choice gets, %d" % i)
	for s in [SettingsStore.TEXT_SCALE_MIN, 1.0, SettingsStore.TEXT_SCALE_MAX]:
		for pad in [false, true]:
			var content := DialogueScreen.content_for("Detective Ines Varga", longest, choices, pad)
			var size := CasePanel.panel_size(content, s, pad)
			var full := ThemeDB.fallback_font.get_multiline_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT,
				CasePanel.panel_width(s) - 2.0 * CasePanel.PAD, roundi(CasePanel.BODY_SIZE * s)).y
			check(size.x <= room.x and size.y <= room.y, "fits at %.1f (pad %s): %s" % [s, pad, size])
			check(CasePanel.body_height(content, s) + 0.5 >= full, "the longest line shows whole at %.1f, no scroll" % s)


func test_talk_needs_idle_and_reach() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var sp: WorldSpaces = w["spaces"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var c: CombatSystem = w["combat"]
	var at := cw.place_cell("clay_office", "office_window")
	sp.enter(c, "clay_office")
	c.player["pos"] = Iso.cell_center(at["cell"]) + Vector2(0, 1)
	var row := CaseWorld.talk_row(cw, story, c, sp.current, {"interact": true})
	check(row.get("person", "") == "varga", "in reach, calm, right space: Varga (%s)" % [row])
	check(CaseWorld.talk_row(cw, story, c, sp.current, {"interact": false}).is_empty(), "no press, no talk")
	check(CaseWorld.talk_row(cw, story, c, "", {"interact": true}).is_empty(), "wrong space: nobody")
	c.player["pos"] = Iso.cell_center(at["cell"]) + Vector2(0, 3)
	check(CaseWorld.talk_row(cw, story, c, sp.current, {"interact": true}).is_empty(), "out of reach: nobody")
	c.player["pos"] = Iso.cell_center(at["cell"]) + Vector2(0, 1)
	c.enemies[0]["aggro"] = true
	check(CaseWorld.talk_row(cw, story, c, sp.current, {"interact": true}).is_empty(), "an aggro enemy: nobody")
	c.enemies[0]["aggro"] = false
	# The examine branch no longer answers for a talk clue.
	check(CaseWorld.interact_point(cw, story, c, sp.current, {"interact": true}, CaseWorld.EXAMINE_SOURCES).is_empty(), "the talk clue is not an examine point")
	check(not CaseWorld.EXAMINE_SOURCES.has("talk") and CaseWorld.EXAMINE_SOURCES.has("record"), "examine sources leave talk out")
	story.free()


func test_people_view_streams() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var sp: WorldSpaces = w["spaces"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	for id in ["c_call", "c_evidence_kit"]:
		story.find_clue(id)
	var c: CombatSystem = w["combat"]
	var pv := PeopleView.new()
	pv.setup(story, cw)
	var car := cw.place_cell("precinct_row", "car_pool")
	var pos := Iso.cell_center(car["cell"]) + Vector2(0, 2)
	var before := JSON.stringify([c.to_save(), story.to_save()])
	for i in 120:
		pv.sync("", pos)
	check(JSON.stringify([c.to_save(), story.to_save()]) == before, "120 synced frames changed nothing in the simulation")
	check(not pv.shown_people().has("castellan") and pv.has_phone("castellan"), "the phone row has a handset, no body (%s)" % [pv.shown_people()])
	var rows := CasePeople.where(story.case, story.state)
	var ok := true
	for r in rows:
		var cell := cw.place_cell(String(r["zone"]), String(r["place"]))
		var want: bool = not bool(r["phone"]) and not cell.is_empty() and cell["space"] == "" and pos.distance_to(Iso.cell_center(cell["cell"])) <= PeopleView.SHOW_RADIUS
		if pv.shown_people().has(r["person"]) != want:
			ok = false
	check(ok, "bodies exist only for rows in this space within the radius (%s)" % [pv.shown_people()])
	pv.sync("clay_office", Iso.cell_center(cw.place_cell("clay_office", "greaves_desk")["cell"]))
	check(pv.shown_people().has("brandt") and not pv.shown_people().has("castellan"), "inside the precinct: Brandt, not the street (%s)" % [pv.shown_people()])
	var colliders := 0
	var rings := 0
	for n in pv.find_children("*", "", true, false):
		if n is CollisionObject3D:
			colliders += 1
		if n.name == "Ring" or n.name == "Bar" or n.name == "Telegraph":
			rings += 1
	check(colliders == 0 and rings == 0, "no collider, ring, bar or telegraph on a person (%d, %d)" % [colliders, rings])
	pv.free()
	story.free()


func test_npc_roles_meet_actor_contract() -> void:
	for role in ["char.npc_coat", "char.npc_suit", "char.npc_uniform"]:
		check(AssetTable.CHARACTERS.has(role), "%s is in the table" % role)
		var v := ActorView.create(role)
		check(v != null and v.anim != null, "%s is rigged" % role)
		if v == null:
			continue
		check(v.get_node_or_null("Body") is Node3D, "%s has Body" % role)
		var flash = v.get_meta("flash_materials", null)
		check(flash is Array and not flash.is_empty() and flash[0] is StandardMaterial3D, "%s has flash_materials" % role)
		check(v.get_node_or_null("Ring") == null and v.get_node_or_null("Bar") == null and v.get_node_or_null("Telegraph") == null, "%s has no ring, bar or telegraph" % role)
		var hidden_kit := true
		for ba in v.find_children("*", "BoneAttachment3D", true, false):
			if not String(ba.name).begins_with("Acc_"):
				for m in ba.get_children():
					if m is MeshInstance3D:
						hidden_kit = hidden_kit and not m.visible
		check(hidden_kit, "%s: the kit's weapons are hidden" % role)
		v.free()
	for id in ["varga", "lin", "kade", "seo"]:
		var role := PeopleView.role_for(id)
		check(AssetTable.CHARACTERS.has(role), "%s -> %s" % [id, role])
	check(PeopleView.role_for("kade") == "char.npc_uniform" and PeopleView.role_for("lin") == "char.npc_suit" and PeopleView.role_for("someone") == "char.npc_coat", "the role map")


# --- M2-7 interviews -----------------------------------------------------------------

## Plays a case eagerly up to beat `until`, leaving unfound every interview clue
## of that beat or later and every id in `skip`.
func _interview_state(case: Dictionary, until: int, skip: Array = []) -> CaseState:
	var state := CaseState.new()
	var moved := true
	while moved:
		moved = false
		for c in state.available(case):
			if skip.has(c["id"]) or int(c["beat"]) > until:
				continue
			if String(c["source"]).begins_with("interview:") and int(c["beat"]) >= until:
				continue
			if state.find(case, c["id"]):
				moved = true
		if state.beat < until and state.advance(case):
			moved = true
	return state


## The same on a bound director, through find_clue (which advances on its own).
func _story_interview_state(story: StoryDirector, until: int) -> void:
	var moved := true
	while moved:
		moved = false
		for c in story.state.available(story.case):
			if int(c["beat"]) > until:
				continue
			if String(c["source"]).begins_with("interview:") and int(c["beat"]) >= until:
				continue
			if story.find_clue(c["id"]):
				moved = true
				break


## Where Clay stands to press this interview clue: {"space", "pos"}.
func _interview_spot(story: StoryDirector, clue_id: String) -> Dictionary:
	var pt := story.world.point(CaseState.clue(story.case, clue_id))
	return {"space": String(pt["space"]), "pos": Iso.cell_center(pt["cell"])}


func test_interview_open_and_holdings() -> void:
	var case := _case()
	var st := _interview_state(case, 8)
	check(st.beat == 8, "the Canon Case waits at beat 8 with the interviews unfound (%d)" % st.beat)
	check(Interview.open_clues(case, st, "okafor") == ["c_catch_first"], "Okafor's lie is open (%s)" % [Interview.open_clues(case, st, "okafor")])
	check(Interview.open_clues(case, st, "kade").is_empty(), "Kade has none open")
	var held := Interview.holdings(case, st)
	var ok := not held.is_empty()
	var last_beat := 99
	for id in held:
		var c := CaseState.clue(case, String(id))
		ok = ok and st.found.has(id) and Interview.HOLD_SOURCES.has(CaseData.source_kind(String(c["source"])))
		ok = ok and int(c["beat"]) <= last_beat
		last_beat = int(c["beat"])
	check(ok, "holdings: found site, record and talk clues, newest beat first (%s)" % [held])
	var every := 0
	for c in case["clues"]:
		if st.found.has(c["id"]) and Interview.HOLD_SOURCES.has(CaseData.source_kind(String(c["source"]))):
			every += 1
	check(every == held.size(), "and all of them (%d / %d)" % [held.size(), every])
	var can: Array = []
	for p in CasePeople.everyone(case):
		if Interview.can_present(case, st, p):
			can.append(p)
	check(can == ["okafor"], "only Okafor can be shown evidence (%s)" % [can])


func test_interview_contradicting() -> void:
	var case := _case()
	var st := _interview_state(case, 8)
	check(Interview.contradicting(case, st, "okafor") == ["c_herring_first"], "the courier case contradicts Okafor (%s)" % [Interview.contradicting(case, st, "okafor")])
	var before := _interview_state(case, 8, ["c_herring_first"])
	check(Interview.contradicting(case, before, "okafor").is_empty(), "before it is found, nothing does")
	var st13 := _interview_state(case, 13)
	check(st13.beat == 13 and st13.found.has("c_keystone_doc"), "beat 13 with the keystone document (%d)" % st13.beat)
	check(Interview.contradicting(case, st13, "castellan") == ["c_keystone_doc"], "the keystone document contradicts Castellan (%s)" % [Interview.contradicting(case, st13, "castellan")])


func test_interview_judge() -> void:
	var case := _case()
	var st := _interview_state(case, 8)
	check(Interview.judge(case, st, "okafor", "c_herring_first") == {"result": "caught", "interview": "c_catch_first"}, "the right clue catches")
	var other := ""
	for id in Interview.holdings(case, st):
		if id != "c_herring_first":
			other = id
			break
	check(Interview.judge(case, st, "okafor", other)["result"] == "deflect", "another held clue deflects (%s)" % other)
	var unheld := ""
	for c in case["clues"]:
		if not st.found.has(c["id"]):
			unheld = c["id"]
			break
	check(Interview.judge(case, st, "okafor", unheld)["result"] == "nothing", "a clue not held: nothing")
	check(Interview.judge(case, st, "kade", "c_herring_first")["result"] == "nothing", "no open lie: nothing")
	var two: Dictionary = case.duplicate(true)
	for c in two["clues"]:
		if c["id"] == "c_catch_first":
			c["requires"].append("secret:nobody")
	check(Interview.judge(two, st, "okafor", "c_herring_first")["result"] == "deflect", "half the evidence deflects")
	check(Interview.contradicting(two, st, "okafor").is_empty(), "and nothing contradicts yet")
	var before := JSON.stringify(st.to_save())
	Interview.judge(case, st, "okafor", "c_herring_first")
	check(JSON.stringify(st.to_save()) == before, "judge changes nothing")


func test_present_catches_the_lie() -> void:
	var story := _bound_story()
	_story_interview_state(story, 8)
	check(story.state.beat == 8, "beat 8 (%d)" % story.state.beat)
	var heard: Array = []
	story.lie_caught.connect(func(p: String, id: String) -> void: heard.append([p, id]))
	var at := _interview_spot(story, "c_catch_first")
	var r := story.present("okafor", "c_herring_first", at["space"], at["pos"])
	check(r["result"] == "caught" and r["interview"] == "c_catch_first" and bool(r["changed"]), "caught (%s)" % [r])
	check(story.state.found.has("c_catch_first"), "the interview clue is found")
	check(story.state.knows("caught:okafor") and story.state.knows("secret:okafor"), "caught and secret known")
	check(heard == [["okafor", "c_catch_first"]], "lie_caught heard once (%s)" % [heard])
	check(bool(story.interviews["okafor"]["caught"]), "the record says caught")
	check(story.state.beat == 9, "the beat moves to 9 (%d)" % story.state.beat)
	story.free()


## Held clues that deflect for this person now.
func _wrong_clues(story: StoryDirector, person: String) -> Array:
	var out: Array = []
	for id in Interview.holdings(story.case, story.state):
		if Interview.judge(story.case, story.state, person, id)["result"] == "deflect":
			out.append(id)
	return out


func test_present_wrong_costs_trust_once() -> void:
	var story := _bound_story()
	_story_interview_state(story, 8)
	var at := _interview_spot(story, "c_catch_first")
	var wrong := _wrong_clues(story, "okafor")
	check(wrong.size() >= 4, "at least four wrong clues (%d)" % wrong.size())
	var r := story.present("okafor", wrong[0], at["space"], at["pos"])
	check(r["result"] == "deflect" and bool(r["changed"]) and story.trust_of("okafor") == -1, "a wrong clue: trust -1 (%s)" % [r])
	check(story.interviews["okafor"]["presented"] == [wrong[0]], "presented has it")
	r = story.present("okafor", wrong[0], at["space"], at["pos"])
	check(r["result"] == "deflect" and not bool(r["changed"]) and story.trust_of("okafor") == -1, "the same again: nothing moves")
	for i in range(1, 4):
		story.present("okafor", wrong[i], at["space"], at["pos"])
	check(story.trust_of("okafor") == -3 and story.interviews["okafor"]["presented"].size() == 4, "trust stops at -3 (%d)" % story.trust_of("okafor"))
	r = story.present("okafor", "c_herring_first", at["space"], at["pos"])
	check(r["result"] == "caught", "the right clue still catches at -3")
	story.free()


func test_present_needs_reach() -> void:
	var story := _bound_story()
	_story_interview_state(story, 8)
	var at := _interview_spot(story, "c_catch_first")
	var before := JSON.stringify(story.to_save())
	var far := story.present("okafor", "c_herring_first", at["space"], at["pos"] + Vector2(5, 0))
	var wrong_space := story.present("okafor", "c_herring_first", "nowhere" if at["space"] == "" else "", at["pos"])
	check(far == {"result": "nothing", "interview": "", "changed": false}, "out of reach: nothing (%s)" % [far])
	check(wrong_space["result"] == "nothing" and not bool(wrong_space["changed"]), "wrong space: nothing")
	check(JSON.stringify(story.to_save()) == before and not story.state.found.has("c_catch_first"), "nothing changed")
	story.free()


func test_find_also_catches() -> void:
	var story := _bound_story()
	_story_interview_state(story, 8)
	var heard: Array = []
	story.lie_caught.connect(func(p: String, id: String) -> void: heard.append([p, id]))
	check(story.find_clue("c_catch_first"), "find_clue finds it")
	check(heard == [["okafor", "c_catch_first"]] and bool(story.interviews["okafor"]["caught"]), "lie_caught and caught, no present (%s)" % [heard])
	story.free()


func test_interviews_save_roundtrip() -> void:
	var story := _bound_story()
	_story_interview_state(story, 8)
	var at := _interview_spot(story, "c_catch_first")
	var wrong := _wrong_clues(story, "okafor")
	story.present("okafor", wrong[0], at["space"], at["pos"])
	story.present("okafor", wrong[1], at["space"], at["pos"])
	var half: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	story.present("okafor", "c_herring_first", at["space"], at["pos"])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	var other := _bound_story()
	other.apply_save(saved)
	check(other.interviews == story.interviews, "trust, presented and caught survive (%s / %s)" % [other.interviews, story.interviews])
	check(other.trust_of("okafor") == -2 and bool(other.interviews["okafor"]["caught"]), "the values")
	half["interviews"]["okafor"]["caught"] = true
	half["interviews"]["okafor"]["presented"].append("c_nope")
	var third := _bound_story()
	third.apply_save(half)
	check(not bool(third.interviews["okafor"]["caught"]), "caught without the clue loads as not caught")
	check(third.interviews["okafor"]["presented"] == [wrong[0], wrong[1]], "unknown presented ids are dropped (%s)" % [third.interviews["okafor"]["presented"]])
	# A run that found the interview clue but never chose anything writes no row (hashes stand).
	var quiet := _bound_story()
	_story_interview_state(quiet, 8)
	quiet.find_clue("c_catch_first")
	check(not quiet.to_save().has("interviews"), "a caught-only record is derived, not written")
	var back := _bound_story()
	back.apply_save(JSON.parse_string(JSON.stringify(quiet.to_save())))
	check(bool(back.interviews.get("okafor", {}).get("caught", false)), "and comes back from the found clues")
	for s in [story, other, third, quiet, back]:
		s.free()


func _present_run(replay: Dictionary = {}) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var runner := BotRunner.new()
	var inputs: Array = []
	for i in 30:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true}
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	var at := _interview_spot(story, "c_catch_first")
	if at["space"] != "":
		sp.enter(combat, at["space"])
	combat.player["pos"] = at["pos"]
	var res := ""
	var t := 0
	while res == "" and t < 30:
		res = runner.tick()
		t += 1
		if t == 4 and not replay.is_empty():
			_story_to_beat_8_unrecorded(story)  # before tick 5's rows play back
		if t == 5 and replay.is_empty():
			# Bring the case to beat 8 (state set up as a loaded save would have
			# it, not recorded; M2-9 deleted "grant"), then press.
			_story_to_beat_8_unrecorded(story)
			var wrong := _wrong_clues(story, "okafor")
			check(runner.story_command("present", "okafor|%s" % wrong[0]), "the wrong presentation is applied")
			check(runner.story_command("present", "okafor|c_herring_first"), "the right one is applied")
	var out := {"hash": runner.state_hash(), "interviews": story.interviews.duplicate(true),
		"replay": runner.result()["replay"], "found": story.state.found.has("c_catch_first")}
	story.free()
	return out


## Finds every non-interview clue up to beat 8 straight through find_clue, the
## same in a recording and in its playback (M2-9 replaced the bot's "grant").
func _story_to_beat_8_unrecorded(story: StoryDirector) -> void:
	var moved := true
	while moved:
		moved = false
		for c in story.state.available(story.case):
			if int(c["beat"]) <= 8 and not String(c["source"]).begins_with("interview:") and story.find_clue(c["id"]):
				moved = true
				break


func test_present_command_replay() -> void:
	var a := _present_run()
	check(a["found"] and a["interviews"].get("okafor", {}).get("trust", 0) == -1, "the run caught Okafor after one wrong try (%s)" % [a["interviews"]])
	var rows: Array = a["replay"]["story"]
	var presents := 0
	for r in rows:
		presents += 1 if r[1] == "present" else 0
	check(presents == 2, "both presentations were recorded (%d)" % presents)
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _present_run(replay)
	check(b["hash"] == a["hash"] and b["interviews"] == a["interviews"] and b["found"], "played back: same state hash and interviews (%s / %s)" % [a["interviews"], b["interviews"]])


func test_interview_templates_complete() -> void:
	var suspects := ["kade", "lin", "okafor", "rhee", "castellan"]
	var ids := Dialogue.cast_ids(_cast())
	var errors: Array = []
	var seen := {}
	var shared := false
	for p in suspects:
		check(InterviewTemplates.PROMPT.has(p) and InterviewTemplates.CAUGHT.get(p, []).size() == 2 and InterviewTemplates.DEFLECT.get(p, []).size() == 3, "rows for %s" % p)
		var texts: Array = [InterviewTemplates.PROMPT[p]]
		texts.append_array(InterviewTemplates.CAUGHT[p])
		texts.append_array(InterviewTemplates.DEFLECT[p])
		for t in texts:
			Dialogue._check_text(t, p, ids, errors)
			if seen.has(t) and seen[t] != p:
				shared = true
			seen[t] = p
		check(InterviewTemplates.deflect(p, "c_x", 0) == InterviewTemplates.DEFLECT[p][0] and InterviewTemplates.deflect(p, "c_x", 1) == InterviewTemplates.DEFLECT[p][1] and InterviewTemplates.deflect(p, "c_x", 3) == InterviewTemplates.DEFLECT[p][0], "%s's deflections cycle" % p)
	check(errors.is_empty(), "every text passes the text rules (%s)" % [errors])
	check(not shared, "no two suspects share a line")
	var case := _case()
	var file := InterviewTemplates.caught_file(case, CaseState.clue(case, "c_catch_first"), "okafor", _cast())
	var lines: Array = file["nodes"][InterviewTemplates.NODE]["lines"]
	check(lines.size() == 2 and InterviewTemplates.CAUGHT["okafor"].has(lines[0]["text"]) and lines[1]["who"] == "note", "caught_file: his line, then the notebook")
	var s := DialogueSession.new()
	check(s.play_node(file, Dialogue.context(case, CaseState.new(), "okafor", 0), InterviewTemplates.NODE) and s.view()["text"] == lines[0]["text"], "play_node starts at the node")
	check(not DialogueSession.new().play_node(file, {}, "nowhere"), "a missing node does not start")


func test_every_lie_can_be_caught_by_presenting() -> void:
	var cases: Array = [["canon", _case()]]
	for i in 30:
		cases.append(["seed %d" % i, _case("WG-PRESENT-%d" % i, {"mode": "new"})])
	var bad: Array = []
	for pair in cases:
		var case: Dictionary = pair[1]
		var state := CaseState.new()
		var guard := 0
		var moved := true
		while moved and guard < 500:
			guard += 1
			moved = false
			for p in CasePeople.everyone(case):
				for id in Interview.open_clues(case, state, p):
					if state.knows_all(CaseState.clue(case, id)["requires"]) and Interview.contradicting(case, state, p).is_empty():
						bad.append("%s: %s at beat %d has nothing to present against" % [pair[0], id, state.beat])
			for c in state.available(case):
				var source := String(c["source"])
				if source.begins_with("interview:"):
					var person := source.substr(10)
					var con := Interview.contradicting(case, state, person)
					if con.is_empty():
						bad.append("%s: %s open with nothing to present" % [pair[0], c["id"]])
						continue
					var v := Interview.judge(case, state, person, con[0])
					if v["result"] != "caught":
						bad.append("%s: presenting %s to %s gave %s" % [pair[0], con[0], person, v])
						continue
					moved = _find_and_advance(case, state, String(v["interview"]))
				else:
					moved = _find_and_advance(case, state, String(c["id"]))
				if moved:
					break
			if not moved and state.can_accuse(case):
				state.accuse(case, String(case["truth"]["culprit"]))
				while state.advance(case):
					pass
				moved = true
		var caught_all := true
		for c in case["clues"]:
			if String(c["source"]).begins_with("interview:") and not state.found.has(c["id"]):
				caught_all = false
		if state.beat != 15 or not caught_all:
			bad.append("%s: ended at beat %d, every lie caught: %s" % [pair[0], state.beat, caught_all])
	check(bad.is_empty(), "every lie in %d cases is caught by presenting (%s)" % [cases.size(), bad.slice(0, 5)])


class PresentGame:
	extends RefCounted
	var story: StoryDirector
	var space := ""
	var pos := Vector2.ZERO
	var toasts: Array = []
	func get_story() -> StoryDirector:
		return story
	func text_scale() -> float:
		return 1.0
	func toast(text: String) -> void:
		toasts.append(text)
	func story_command(command: String, arg: String) -> bool:
		match command:
			"find":
				return story.find_clue(arg)
			"present":
				var parts := arg.split("|")
				return bool(story.present(parts[0], parts[1], space, pos)["changed"])
		return story.apply_command(command, arg)


func _present_game() -> PresentGame:
	var g := PresentGame.new()
	g.story = _bound_story()
	_story_interview_state(g.story, 8)
	var at := _interview_spot(g.story, "c_catch_first")
	g.space = at["space"]
	g.pos = at["pos"]
	return g


## Accepts through lines until a choice list shows (or the screen closes).
func _to_choices(screen: DialogueScreen) -> void:
	var guard := 0
	while screen.session != null and screen.shown()["choices"].is_empty() and guard < 40:
		screen.handle_action("ui_accept")
		guard += 1


func test_screen_present_row() -> void:
	var g := _present_game()
	var screen := DialogueScreen.new()
	check(screen.open("okafor", g), "Okafor opens")
	_to_choices(screen)
	var ch: Array = screen.shown()["choices"]
	# At beat 8 Okafor has only his idle line, so the conversation ends on the
	# closing list: "Present evidence...", "Leave".
	check(ch == [DialogueScreen.PRESENT_ROW, DialogueScreen.LEAVE_ROW] and screen.shown()["mode"] == "talk", "the closing list offers Present evidence (%s)" % [ch])
	screen.index = ch.find(DialogueScreen.PRESENT_ROW)
	screen.handle_action("ui_accept")
	var titles: Array = []
	for id in Interview.holdings(g.story.case, g.story.state):
		titles.append(CaseText.clue(g.story.case, CaseState.clue(g.story.case, id), _cast())["title"])
	check(screen.shown()["mode"] == "evidence" and screen.shown()["choices"] == titles, "the evidence list by title (%s)" % [screen.shown()])
	screen.handle_action("ui_cancel")
	check(screen.shown()["mode"] == "talk" and screen.shown()["choices"] == ch, "cancel returns to the choices")
	var v := DialogueScreen.new()
	if v.open("varga", g):
		_to_choices(v)
		var vc: Array = v.shown().get("choices", [])
		check(vc.is_empty() or vc[-1] != DialogueScreen.PRESENT_ROW, "Varga's list has no Present row (%s)" % [vc])
	g.story.free()
	screen.free()
	v.free()


func _caught_flow(dir: String) -> Dictionary:
	var g := _present_game()
	var screen := DialogueScreen.new()
	screen.dir = dir
	screen.open("okafor", g)
	_to_choices(screen)
	screen.index = screen.shown()["choices"].find(DialogueScreen.PRESENT_ROW)
	screen.handle_action("ui_accept")
	var held := Interview.holdings(g.story.case, g.story.state)
	var wrong := _wrong_clues(g.story, "okafor")
	var out := {}
	screen.index = held.find(wrong[0])
	screen.handle_action("ui_accept")
	out["deflect"] = screen.shown()
	screen.handle_action("ui_accept")
	out["back"] = screen.shown()
	out["wrong_row"] = held.find(wrong[0])
	screen.index = held.find("c_herring_first")
	screen.handle_action("ui_accept")
	out["caught"] = screen.shown()
	var bodies: Array = [screen.shown()["body"]]
	var guard := 0
	while screen.session != null and screen.shown()["choices"].is_empty() and guard < 20:
		screen.handle_action("ui_accept")
		guard += 1
		if screen.session != null:
			bodies.append(screen.shown()["body"])
	out["bodies"] = bodies
	out["choices"] = screen.shown()["choices"] if screen.session != null else []
	if screen.session != null and not out["choices"].is_empty():
		screen.index = out["choices"].size() - 1
		screen.handle_action("ui_accept")
		guard = 0
		while screen.session != null and guard < 20:
			screen.handle_action("ui_accept")
			guard += 1
	out["closed"] = screen.session == null and not screen.is_open()
	out["toasts"] = g.toasts.duplicate()
	out["found"] = g.story.state.found.has("c_catch_first")
	g.story.free()
	screen.free()
	return out


func test_screen_caught_and_deflect() -> void:
	var cast := _cast()
	var file := Dialogue.load_file("okafor")
	var block: Dictionary = file["interview"]["c_catch_first"]
	var a := _caught_flow(Dialogue.DIR)
	check(a["deflect"]["mode"] == "deflect" and block["deflect"].has(a["deflect"]["body"]), "a wrong row: one of his deflect lines (%s)" % [a["deflect"]])
	check(a["back"]["mode"] == "evidence" and a["back"]["cursor"] == a["wrong_row"] and a["back"]["dim"].has(a["wrong_row"]), "back to the list, cursor kept, the row dim (%s)" % [a["back"]])
	var first := Dialogue.render(String(file["nodes"][block["caught"]]["lines"][0]["text"]), cast)
	check(a["caught"]["mode"] == "caught" and a["caught"]["body"] == first and a["caught"]["title"] == "Clay Mercer", "the right row: Clay's first line of caught_courier (%s)" % [a["caught"]])
	var note := Dialogue.render(String(file["nodes"][block["caught"]]["lines"][-1]["text"]), cast)
	check(a["bodies"].has(note), "the node plays to its note line")
	check(a["choices"].size() == 3 and not a["choices"].has(DialogueScreen.PRESENT_ROW), "its three choices, no Present row (%s)" % [a["choices"]])
	check(a["closed"] and a["found"] and a["toasts"] == ["Lie caught: Tobi Okafor"], "closes after the branch, with the toast (%s)" % [a["toasts"]])
	var b := _caught_flow(NO_DIALOGUE)
	check(InterviewTemplates.DEFLECT["okafor"].has(b["deflect"]["body"]), "no file: a template deflection (%s)" % b["deflect"]["body"])
	check(b["caught"]["mode"] == "caught" and InterviewTemplates.CAUGHT["okafor"].has(b["caught"]["body"]), "no file: one of his CAUGHT lines (%s)" % b["caught"]["body"])
	check(b["bodies"].size() == 2 and b["choices"].is_empty() and b["closed"] and b["toasts"].size() == 1, "and it closes after the note line (%s)" % [b["bodies"]])


func test_evidence_list_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var rows: Array = []
	for i in 20:
		rows.append({"text": "A found clue with a title about as long as titles get, %d" % i, "dim": i % 3 == 0})
	var content := {"tag": "Present evidence", "title": "Mr Tobi Okafor", "body": InterviewTemplates.PROMPT["rhee"],
		"rows": rows, "hints": [["move", "Pick"], ["accept", "Present"], ["cancel", "Back"]], "max_rows": DialogueScreen.EVIDENCE_ROWS}
	var size := CasePanel.panel_size(content, SettingsStore.TEXT_SCALE_MAX, true)
	check(size.x <= room.x and size.y <= room.y, "fits at the largest text size: %s" % size)
	var panel := CasePanel.new()
	panel.show_panel(content, SettingsStore.TEXT_SCALE_MAX)
	check(panel._list.get_child_count() == 8, "eight rows shown (%d)" % panel._list.get_child_count())
	check(panel.scroll_mark() == "1-8 of 20", "a scroll mark (%s)" % panel.scroll_mark())
	for i in 10:
		panel.handle_action("down")
	check(panel.scroll_mark() == "4-11 of 20" and panel.footer_text().begins_with("4-11 of 20"), "it follows the cursor (%s)" % panel.footer_text())
	panel.free()


# --- M2-3: the frozen Canon Case and the Canon text ---

func _write_json(path: String, data) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(data if data is String else JSON.stringify(data))
	f.close()


## Every clock time in a text, as "02:10".
func _times_in(text: String) -> Array:
	var re := RegEx.new()
	re.compile("\\b[0-2][0-9]:[0-5][0-9]\\b")
	var out: Array = []
	for m in re.search_all(text):
		out.append(m.get_string())
	return out


## "Mama Jun Seo" -> "Seo"; what the text calls a person.
func _surname(cast: Dictionary, id: String) -> String:
	var parts := CaseText.person_name(cast, id).split(" ")
	return parts[parts.size() - 1]


func _has_word(text: String, word: String) -> bool:
	var re := RegEx.new()
	re.compile("(?i)\\b%s\\b" % word)
	return re.search(text) != null


func test_canon_case_frozen() -> void:
	var cast := _cast()
	var counts := _site_counts()
	var kept := CaseGenerator.frozen(cast, counts)
	check(not kept.is_empty(), "story/canon_case.json loads, is the canon seed's and validates")
	if kept.is_empty():
		return
	check(bool(kept["ok"]) and kept["errors"].is_empty() and kept["mode"] == "canon" and kept["seed"] == SEED, "ok, canon, the canon seed")
	check(kept["clues"].size() == 38 and kept["beats"].size() == 15, "38 clues, 15 beats (%d, %d)" % [kept["clues"].size(), kept["beats"].size()])
	check(kept["truth"] == CaseGenerator.canon_truth(cast), "its truth is the cast file's canon block")
	var whole := true
	for c in kept["clues"]:
		if not (c["beat"] is int and c["site"] is int and c["required"] is bool):
			whole = false
	check(whole and kept["version"] is int and kept["beats"][0]["n"] is int, "numbers are whole numbers again after the thaw")
	check(JSON.stringify(_case()) == JSON.stringify(kept), "generate() hands back the frozen case for the canon seed")
	check(JSON.stringify(CaseGenerator.generate(SEED, cast, counts, {"mode": "canon"})) == JSON.stringify(kept), "and for mode canon on the canon seed")
	var fresh := _case(SEED, {"fresh": true})
	check(bool(fresh["ok"]) and fresh["mode"] == "canon", "fresh builds it from the tables")
	if JSON.stringify(fresh) != JSON.stringify(kept):
		print("  NOTE the generator no longer builds the frozen Canon Case; the frozen one is played (re-freeze only on purpose: tools/freeze_canon.gd)")
	var end: CaseState = CaseValidator.walk(kept)["state"]
	check(end.beat == BeatSheet.COUNT and end.found.size() == 38, "an eager walk of the frozen case finds all 38 and ends at beat 15 (%d, %d)" % [end.beat, end.found.size()])
	check(_case("SOME-OTHER-SEED", {"mode": "canon"})["seed"] == "SOME-OTHER-SEED", "another seed in canon mode is built, not read")
	var given: Dictionary = kept["truth"].duplicate(true)
	check(JSON.stringify(_case(SEED, {"truth": given})["truth"]) == JSON.stringify(given), "a given truth is built, not read")
	var story := StoryDirector.new()
	story.generate(SEED, Region.downtown().as_district(), StoryDirector.GENERATION_VERSION_NEXT)
	check(JSON.stringify(story.case) == JSON.stringify(kept), "the director plays the frozen case")
	story.free()
	check(CaseGenerator.thaw({"a": 2.0, "b": [1.0, 2.5, "x", true], "c": {"d": -1.0}}) == {"a": 2, "b": [1, 2.5, "x", true], "c": {"d": -1}}
		and CaseGenerator.thaw({"a": 2.0})["a"] is int, "thaw turns whole floats into ints, all the way down")


func test_frozen_case_refused_when_stale() -> void:
	var cast := _cast()
	var counts := _site_counts()
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CaseGenerator.CANON_PATH))
	var path := "user://m2_3_canon_case.json"
	_write_json(path, good)
	check(not CaseGenerator.frozen(cast, counts, path).is_empty(), "a copy of the frozen file is accepted")
	var broken := {}
	broken["not JSON"] = "{ this is not json"
	broken["a list"] = [1, 2, 3]
	var other_seed := good.duplicate(true)
	other_seed["seed"] = "SOME-OTHER-SEED"
	broken["another seed"] = other_seed
	var other_mode := good.duplicate(true)
	other_mode["mode"] = "new"
	broken["not canon mode"] = other_mode
	var other_version := good.duplicate(true)
	other_version["version"] = CaseData.CASE_VERSION + 1
	broken["another case version"] = other_version
	var other_truth := good.duplicate(true)
	other_truth["truth"]["culprit"] = "kade"
	broken["a truth that is not the cast file's"] = other_truth
	var bad_site := good.duplicate(true)
	for c in bad_site["clues"]:
		if c["source"] == "site":
			c["site"] = 99
			break
	broken["a site the layout does not have"] = bad_site
	var missing := good.duplicate(true)
	missing["clues"] = missing["clues"].filter(func(c): return c["id"] != "c_keystone_doc")
	broken["a case the validator refuses"] = missing
	var no_clues := good.duplicate(true)
	no_clues.erase("clues")
	broken["no clues"] = no_clues
	for why in broken:
		_write_json(path, broken[why])
		check(CaseGenerator.frozen(cast, counts, path).is_empty(), "refused: %s" % why)
		var case := CaseGenerator.generate(SEED, cast, counts, {"canon_path": path})
		check(bool(case["ok"]) and case["mode"] == "canon" and case["clues"].size() >= 37, "then the Canon Case is built from the tables (%s)" % why)
	_remove(path)
	check(CaseGenerator.frozen(cast, counts, "user://no_such_case.json").is_empty(), "a missing file is {}")
	var short := counts.duplicate()
	short["neon_arcade"] = 1
	check(CaseGenerator.frozen(cast, short).is_empty(), "the real file is refused when a zone has lost the site it names")


func test_canon_clue_text() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var case := _case()
	var table := CaseText.load_table(CaseText.CANON_PATH)
	var ids := {}
	for c in case["clues"]:
		ids[c["id"]] = true
	check(table.size() == case["clues"].size(), "one entry per clue of the Canon Case (%d of %d)" % [table.size(), case["clues"].size()])
	for id in table:
		check(ids.has(id), "%s is a clue of the Canon Case" % id)
	var titles := {}
	var re_i := RegEx.new()
	re_i.compile("(^| )I(m|'m|'ve|'d)? ")
	for c in case["clues"]:
		var id := String(c["id"])
		var row: Dictionary = table.get(id, {})
		var title := String(row.get("title", ""))
		var body := String(row.get("body", ""))
		check(title != "" and body != "", "%s has a title and a body" % id)
		check(title.length() <= 40 and body.length() <= 480, "%s: title at most 40, body at most 480 (%d, %d)" % [id, title.length(), body.length()])
		var both := title + " " + body
		check(not both.contains("{") and not both.contains("truth") and not both.contains("\n"), "%s: nothing to fill, no truth, one paragraph" % id)
		check(CaseText.clue(case, c, cast) == {"title": title, "body": body}, "%s: CaseText gives the Canon text, not a fallback" % id)
		check(not titles.has(title), "%s: no other clue has the title '%s'" % [id, title])
		titles[title] = true
		check(re_i.search(body) == null, "%s: the game narrates in the second person; only notebook lines say I" % id)
		# The text states what the clue reveals: every clock time in its facts, and everyone they are about.
		var digits := RegEx.new()
		digits.compile("[0-2][0-9][0-5][0-9]")
		for fact in c["reveals"]:
			for m in digits.search_all(String(fact)):
				var hhmm := m.get_string()
				var clock := "%s:%s" % [hhmm.substr(0, 2), hhmm.substr(2, 2)]
				check(both.contains(clock), "%s says %s (it reveals %s)" % [id, clock, fact])
			for part in String(fact).split(":"):
				if CaseData.SUSPECTS.has(part) or part == "varga":
					check(_has_word(both, _surname(cast, part)), "%s names %s (it reveals %s)" % [id, _surname(cast, part), fact])
		var person := CaseData.source_person(String(c["source"]))
		if person != "":
			check(_has_word(both, _surname(cast, person)), "%s names who said it (%s)" % [id, _surname(cast, person)])
			# It agrees with the conversation: a clock time in the text is one the
			# person's dialogue file says, or one of the clue's own facts.
			var spoken := FileAccess.get_file_as_string(Dialogue.DIR + person + ".json")
			check(spoken != "", "%s: %s has a dialogue file" % [id, person])
			for clock in _times_in(both):
				var hhmm := String(clock).replace(":", "")
				var in_fact := false
				for fact in c["reveals"]:
					if String(fact).contains(hhmm):
						in_fact = true
				check(in_fact or spoken.contains("{time:%s}" % hhmm), "%s: %s is said in %s.json or is in the clue's facts" % [id, clock, person])
	var new_case := _case("M23-NEW")
	for c in new_case["clues"]:
		if table.has(c["id"]):
			var t := CaseText.clue(new_case, c, cast)
			check(t["body"] != String(table[c["id"]]["body"]), "a New Case never reads the Canon text (%s)" % c["id"])
	CaseText.clear_cache()


func test_beat_text_complete() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var table := CaseText.load_table(CaseText.BEATS_PATH)
	check(table.size() == BeatSheet.COUNT, "one row per beat (%d)" % table.size())
	var titles := {}
	var sheet_names := {}
	for b in BeatSheet.BEATS:
		sheet_names[String(b["name"])] = true
	for b in BeatSheet.BEATS:
		var id := String(b["id"])
		var t := CaseText.beat(id)
		check(t["title"] != "" and t["card"] != "" and t["objective"] != "", "%s has a title, a card and an objective" % id)
		check(String(t["title"]).length() <= 28 and String(t["card"]).length() <= 90 and String(t["objective"]).length() <= 80,
			"%s: lengths fit the card (%d, %d, %d)" % [id, String(t["title"]).length(), String(t["card"]).length(), String(t["objective"]).length()])
		var all := "%s %s %s" % [t["title"], t["card"], t["objective"]]
		check(not all.contains("{") and not all.contains("truth") and not _has_word(all, "beat"), "%s: nothing to fill, no beat number" % id)
		check(not titles.has(t["title"]) and not sheet_names.has(t["title"]), "%s: its own title, not the sheet's term ('%s')" % [id, t["title"]])
		titles[t["title"]] = true
		# The same card in every case: it names no suspect but Okafor, whose booth is a standing fact.
		for s in CaseData.SUSPECTS:
			if s != "okafor":
				check(not _has_word(all, _surname(cast, s)), "%s does not name %s" % [id, s])
	check(CaseText.beat("no_such_beat") == {"title": "", "card": "", "objective": ""}, "an unknown beat id gives empty strings")
	CaseText.clear_cache()


func test_epilogue_text() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var canon := _case()
	var new_case := _case("M23-NEW")
	var culprit := String(canon["truth"]["culprit"])
	for key in ["proven", "unproven", "wrong"]:
		var general := CaseText.epilogue(key)
		check(general["title"] != "" and general["body"] != "", "a general epilogue for %s" % key)
		check(CaseText.epilogue(key, new_case) == general, "a New Case with nobody named reads the general one (%s)" % key)
		for s in CaseData.SUSPECTS:
			check(not _has_word(String(general["body"]), _surname(cast, s)), "the general %s epilogue names no suspect (%s)" % [key, s])
		var own := CaseText.epilogue(key, canon)
		check(own != general and own["title"] != "" and _has_word(String(own["body"]), _surname(cast, culprit)),
			"the Canon Case has its own %s epilogue, written for the Canon culprit" % key)
		check(String(own["body"]).length() <= 520 and not String(own["body"]).contains("{"), "and it fits (%d)" % String(own["body"]).length())
	var plain_wrong := CaseText.epilogue("wrong", canon)
	for s in CaseData.SUSPECTS:
		var e := CaseText.epilogue("wrong", canon, s)
		if s == culprit:
			check(e == plain_wrong, "nobody can be wrongly accused of what they did: no wrong:%s page" % s)
			continue
		check(e != plain_wrong and _has_word(String(e["body"]), _surname(cast, s)) and _has_word(String(e["body"]), _surname(cast, culprit)),
			"wrong:%s names who was taken in and who left" % s)
		check(String(e["body"]).length() <= 520, "wrong:%s fits (%d)" % [s, String(e["body"]).length()])
		# What the page says Clay already had is something the Finale cannot open without.
		var clears := String(canon["accusation"]["clears"][s])
		var had := false
		for c in canon["clues"]:
			if bool(c["required"]) and c["reveals"].has(clears):
				had = true
		check(had, "the clue that clears %s is one the Finale requires, so the page may say Clay had it" % s)
	check(CaseText.epilogue("wrong", canon, "nobody") == plain_wrong, "an unknown name reads the plain Canon page")
	check(CaseText.epilogue("no_such_outcome", canon) == {"title": "", "body": ""}, "an unknown outcome is empty")
	var canon_block: Dictionary = CaseText.load_table(CaseText.EPILOGUES_PATH)["canon"]
	for key in canon_block:
		var parts := String(key).split(":")
		check(["proven", "unproven", "wrong"].has(parts[0]) and (parts.size() == 1 or (parts[0] == "wrong" and CaseData.SUSPECTS.has(parts[1]))),
			"canon epilogue key %s is an outcome, or wrong:<suspect>" % key)
	CaseText.clear_cache()


func test_hint_text_complete() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var case := _case()
	for key in ["link", "pillar_cleared", "pillar_opportunity", "pillar_means", "pillar_motive", "interview_mark", "menu_note"]:
		var line := CaseText.hint(key)
		check(line != "" and not line.contains("{"), "hint %s exists with nothing to fill" % key)
		for group in ["core", "side"]:
			for p in cast[group]:
				check(not _has_word(line, String(p["id"])) and not _has_word(line, _surname(cast, String(p["id"]))), "hint %s names nobody (%s)" % [key, p["id"]])
		for c in case["clues"]:
			check(not line.contains(String(c["id"])), "hint %s names no clue" % key)
	check(CaseText.load_table(CaseText.HINTS_PATH).size() == 7, "seven hint lines and no more")
	check(CaseText.hint("no_such_hint") == "", "an unknown key is empty")
	CaseText.clear_cache()


func test_journal_pages() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var canon := _case()
	var table: Dictionary = CaseText.load_table(CaseText.JOURNAL_PATH).get("canon", {})
	var clue_text := CaseText.load_table(CaseText.CANON_PATH)
	check(table.size() == BeatSheet.COUNT, "one Canon page per beat (%d)" % table.size())
	var re_you := RegEx.new()
	re_you.compile("(?i)\\byou(r|rs)?\\b")
	for b in BeatSheet.BEATS:
		var id := String(b["id"])
		var n := int(b["n"])
		var page := CaseText.journal(canon, id)
		check(page["title"] != "" and page["body"] != "" and page == {"title": String(table[id]["title"]), "body": String(table[id]["body"])},
			"%s: the Canon page is the authored one" % id)
		var body := String(page["body"])
		check(body.length() <= 520 and not body.contains("{") and not body.contains("truth"), "%s fits and has nothing to fill (%d)" % [id, body.length()])
		check(re_you.search(body) == null, "%s: the notebook is in Clay's own hand (I, never you)" % id)
		# The page knows only what the walk to this beat must have found: every clock
		# time on it is in the text of a required clue of an earlier beat.
		var known := ""
		for c in canon["clues"]:
			if bool(c["required"]) and int(c["beat"]) < n:
				known += " " + String(clue_text[c["id"]]["title"]) + " " + String(clue_text[c["id"]]["body"])
		if n > 1:
			for clock in _times_in(String(page["title"]) + " " + body):
				check(known.contains(clock), "%s: %s is already in the file when the page is written" % [id, clock])
		# And it names a suspect only once that suspect has been met.
		for s in CaseData.SUSPECTS:
			if _has_word(body, _surname(cast, s)):
				var met := _has_word(known, _surname(cast, s))
				for earlier in BeatSheet.BEATS:
					if int(earlier["n"]) <= n and earlier["meets"].has(s):
						met = true
				check(met, "%s names %s only once Clay has met them or the file names them" % [id, s])
	# A New Case has its own pages since M3-1b (test_new_case_journal); with no
	# "new" block in the table it still gets the beat card's title and line.
	var new_case := _case("M23-NEW")
	var bare_path := "user://m3_1b_journal.json"
	_write_json(bare_path, {"canon": table})
	var fallback := CaseText.journal(new_case, "midpoint", bare_path)
	check(fallback == {"title": CaseText.beat("midpoint")["title"], "body": CaseText.beat("midpoint")["card"]} and fallback["body"] != "",
		"without authored pages a New Case page is the beat card's title and line")
	check(CaseText.journal(new_case, "midpoint") != fallback, "with them it is an authored page")
	_remove(bare_path)
	check(CaseText.journal(canon, "no_such_beat") == {"title": "", "body": ""}, "an unknown beat is empty")
	CaseText.clear_cache()


## M2-3: the body box left out the gap between wrapped lines, so the last line
## of a real clue text (four lines or more) was cut. Found on the first render
## with Canon text.
func test_case_panel_body_shows_whole() -> void:
	var font := ThemeDB.fallback_font
	var four := "The examiner's van, in the bay. Helix tidied everything it carried up except the stretcher. Along one rail the metal is frost-burned in a clean band, the mark deep cold leaves where something has lain against it. A fall on a lab floor does not do that. Wherever Dr. Voss died, it was very cold."
	for s in [SettingsStore.TEXT_SCALE_MIN, 1.0, SettingsStore.TEXT_SCALE_MAX]:
		var size := roundi(CasePanel.BODY_SIZE * s)
		var inner := CasePanel.panel_width(s) - 2.0 * CasePanel.PAD
		var bare := font.get_multiline_string_size(four, HORIZONTAL_ALIGNMENT_LEFT, inner, size).y
		var lines := roundi(bare / font.get_height(size))
		check(lines >= 3, "the sample wraps to several lines at %.1f (%d)" % [s, lines])
		var content := {"tag": "Environmental evidence", "title": "Frost burn on the stretcher rail", "body": four, "hints": [["accept", "Close"]]}
		check(is_equal_approx(CasePanel.text_height(four, inner, size), bare + (lines - 1) * CasePanel.LINE_GAP), "text_height adds the gap between lines at %.1f" % s)
		check(CasePanel.body_height(content, s) + 0.5 >= bare + (lines - 1) * CasePanel.LINE_GAP and CasePanel.body_fits(content, s),
			"the box is as tall as the label draws it at %.1f" % s)
		var panel := CasePanel.new()
		panel.show_panel(content, s)
		check(panel._body.get_theme_constant("line_spacing") == CasePanel.LINE_GAP, "the label spaces its lines by the same number")
		check(not panel.body_overflows() and panel.footer_text() == CasePanel.hint_text(content["hints"], panel._pad), "a body that fits has no scroll note")
		panel.free()
	check(CasePanel.text_height("", 800.0, 20) == 0.0 and is_equal_approx(CasePanel.text_height("One line.", 800.0, 20), font.get_height(20)), "no text is no height; one line has no gap")
	# A body longer than the box scrolls with Up and Down when there is no list.
	var long := {"title": "A long page", "body": "A sentence that goes on for a while. ".repeat(60), "hints": [["accept", "Close"]]}
	var p := CasePanel.new()
	p.show_panel(long, 1.0)
	check(p.body_overflows() and not CasePanel.body_fits(long, 1.0), "a very long body does not fit")
	check(p.footer_text().begins_with("Up / Down  Read on"), "the footer says how to read on (%s)" % p.footer_text())
	check(CasePanel.panel_size(long, 1.5, true).y <= 800.0 - 2.0 * CasePanel.MARGIN, "and the panel still fits the screen")
	var got := {"moved": 0}
	p.moved.connect(func(_i): got["moved"] += 1)
	p.handle_action("down")
	p.handle_action("up")
	check(got["moved"] == 0, "Up and Down on a panel with no list move no cursor")
	p.free()


## Every authored page shows whole, without scrolling, at the largest text size.
func test_canon_text_fits_the_panel() -> void:
	CaseText.clear_cache()
	var canon := _case()
	var pages := {}
	var clue_text := CaseText.load_table(CaseText.CANON_PATH)
	for id in clue_text:
		pages[id] = {"tag": "Environmental evidence", "title": clue_text[id]["title"], "body": clue_text[id]["body"], "hints": [["accept", "Close"]]}
	for b in BeatSheet.BEATS:
		var page := CaseText.journal(canon, String(b["id"]))
		pages["journal " + String(b["id"])] = {"tag": "Notebook", "title": page["title"], "body": page["body"], "hints": [["accept", "Close"]]}
	for key in ["proven", "unproven", "wrong"]:
		pages["epilogue " + key] = CaseText.epilogue(key)
		pages["canon epilogue " + key] = CaseText.epilogue(key, canon)
	for s in CaseData.SUSPECTS:
		pages["canon epilogue wrong:" + s] = CaseText.epilogue("wrong", canon, s)
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	for name in pages:
		for s in [1.0, SettingsStore.TEXT_SCALE_MAX]:
			var size := CasePanel.panel_size(pages[name], s, true)
			check(CasePanel.body_fits(pages[name], s) and size.x <= room.x and size.y <= room.y, "%s shows whole at %.1f (%s)" % [name, s, size])
	CaseText.clear_cache()


# --- M3-1 New Case text ---------------------------------------------------------------

## Every truth the tables allow (the loops of CaseGenerator.roll_truth, exhausted):
## culprit x motive x keystone x method x theory pair x accomplice x window.
func _every_truth() -> Array:
	var cast := _cast()
	var by_id := {}
	var helpers: Array = []
	for c in cast["core"]:
		by_id[c["id"]] = c
		if c["accomplice_capable"]:
			helpers.append(c["id"])
	var out: Array = []
	for culprit in CaseData.SUSPECTS:
		if not by_id[culprit]["culprit_capable"]:
			continue
		for motive in by_id[culprit]["motives"]:
			for keystone in CaseData.keystones_for(culprit, by_id[culprit]["methods"]):
				for method in CaseData.methods_for(keystone, by_id[culprit]["methods"]):
					for pair in CaseData.theory_pairs(culprit, keystone):
						var accomplices: Array = [""]
						for h in helpers:
							if h != culprit and h != pair[0]:
								accomplices.append(h)
						for accomplice in accomplices:
							for tod in CaseData.TOD_WINDOWS:
								out.append({"culprit": culprit, "motive": motive, "method": method, "tod_true": tod,
									"tod_reported": CaseData.TOD_REPORTED, "accomplice": accomplice, "keystone": keystone,
									"keystone_holder": CaseData.KEYSTONES[keystone]["holder"],
									"first_theory": pair[0], "second_theory": pair[1]})
	return out


## The same truths as cases, built without the validator (text tests only read
## the clues). One case per truth.
func _every_built_case() -> Array:
	var counts := _site_counts()
	var out: Array = []
	for truth in _every_truth():
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		out.append(CaseGenerator.build("M31-TEXT", "new", 0, truth, rng, counts))
	return out


## The row of the variants table CaseText.clue picks for this clue: [key, row], or ["", {}].
func _variant_row(table: Dictionary, c: Dictionary) -> Array:
	var variants = table.get(String(c["id"]), null)
	if not (variants is Dictionary):
		return ["", {}]
	for k in variants.keys():
		if c["reveals"].has(k):
			return [k, variants[k]]
	if variants.has("default"):
		return ["default", variants["default"]]
	return ["", {}]


func test_every_combination_validates() -> void:
	var cast := _cast()
	var counts := _site_counts()
	var combos := {}
	var with_helper := {}
	for truth in _every_truth():
		var key := "%s|%s|%s|%s|%s|%s" % [truth["culprit"], truth["motive"], truth["keystone"], truth["method"],
			truth["first_theory"], truth["second_theory"]]
		# One plain case and one with an accomplice per combination, windows in rotation.
		var slot: Dictionary = with_helper if truth["accomplice"] != "" else combos
		if slot.has(key):
			continue
		if truth["tod_true"] != CaseData.TOD_WINDOWS[slot.size() % CaseData.TOD_WINDOWS.size()]:
			continue
		slot[key] = true
		var c := CaseGenerator.generate("M31-COMBO", cast, counts, {"truth": truth, "mode": "new"})
		check(bool(c["ok"]), "%s (helper '%s', %s) is a valid case: %s" % [key, truth["accomplice"], truth["tod_true"], c["errors"]])
	check(combos.size() == 100, "the tables allow 100 combinations of culprit, motive, keystone, method and theories (%d)" % combos.size())
	check(with_helper.size() == combos.size(), "each was also proved with an accomplice (%d)" % with_helper.size())


func test_new_case_clue_text() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var table := CaseText.load_table(CaseText.CLUES_PATH)
	var canon := CaseText.load_table(CaseText.CANON_PATH)
	check(not table.is_empty(), "story/text/clues.json loads")
	var re_i := RegEx.new()
	re_i.compile("(^| )I(m|'m|'ve|'d)? ")
	var digits := RegEx.new()
	digits.compile("[0-2][0-9][0-5][0-9]")
	var seen := {}       # id + reveals -> true: each distinct casting of a clue is checked once
	var used := {}       # "id key" -> true
	var cases := _every_built_case()
	check(cases.size() == 1200, "every truth the tables allow was built (%d)" % cases.size())
	for case in cases:
		var titles := {}
		for c in case["clues"]:
			var id := String(c["id"])
			var picked := _variant_row(table, c)
			var row: Dictionary = picked[1] if picked[1] is Dictionary else {}
			var title := String(row.get("title", ""))
			var body := String(row.get("body", ""))
			if titles.has(title):
				check(false, "%s and %s share the title '%s' in one case" % [id, titles[title], title])
			titles[title] = id
			var sig := "%s %s" % [id, " ".join(c["reveals"])]
			if seen.has(sig):
				continue
			seen[sig] = true
			used["%s %s" % [id, picked[0]]] = true
			check(title != "" and body != "", "%s has authored text for %s" % [id, c["reveals"]])
			if title == "" or body == "":
				continue
			# A clue whose facts change with the case is never served by a default.
			var varies := false
			for f in c["reveals"]:
				var kind := String(f).split(":")[0]
				if not ["standing", "lie", "alibi_claim", "tod_reported", "gate", "secret"].has(kind) and id != "c_castellan_morgue" \
						and not id.begins_with("c_clear_") and id != "c_probe_note":
					varies = true
			if ["c_clear_first", "c_clear_second"].has(id):
				varies = true
			check(not varies or picked[0] != "default", "%s is keyed by a fact it reveals (%s)" % [id, c["reveals"]])
			check(title.length() <= 40 and body.length() <= 480, "%s [%s]: title at most 40, body at most 480 (%d, %d)" % [id, picked[0], title.length(), body.length()])
			var both := title + " " + body
			check(not both.contains("{") and not both.contains("truth") and not both.contains("\n"), "%s [%s]: nothing to fill, one paragraph" % [id, picked[0]])
			check(CaseText.clue(case, c, cast) == {"title": title, "body": body}, "%s [%s]: CaseText gives this row" % [id, picked[0]])
			check(re_i.search(body) == null, "%s [%s]: second person; only notebook lines say I" % [id, picked[0]])
			if canon.has(id):
				check(body != String(canon[id]["body"]), "%s [%s]: a New Case never reads the Canon text" % [id, picked[0]])
			# It states what the clue reveals: every clock time in its facts, everyone they are about.
			var own_times := {}
			var claim_times := {}
			for fact in c["reveals"]:
				for m in digits.search_all(String(fact)):
					var hhmm := m.get_string()
					own_times[hhmm] = true
					var clock := "%s:%s" % [hhmm.substr(0, 2), hhmm.substr(2, 2)]
					check(both.contains(clock), "%s [%s] says %s (it reveals %s)" % [id, picked[0], clock, fact])
				for part in String(fact).split(":"):
					if CaseData.SUSPECTS.has(part) or part == "varga":
						check(_has_word(both, _surname(cast, part)), "%s [%s] names %s (it reveals %s)" % [id, picked[0], _surname(cast, part), fact])
						if CaseData.PEOPLE.has(part):
							for m in digits.search_all(String(CaseData.PEOPLE[part]["claim"])):
								claim_times[m.get_string()] = true
			var person := CaseData.source_person(String(c["source"]))
			if person != "":
				check(_has_word(both, _surname(cast, person)), "%s [%s] names who said it (%s)" % [id, picked[0], _surname(cast, person)])
				# A clock time in something a person said is one of the clue's own
				# facts, one their dialogue file says, or the claim of a suspect
				# the clue is about (a lie already told, quoted back).
				var spoken := FileAccess.get_file_as_string(Dialogue.DIR + person + ".json") if FileAccess.file_exists(Dialogue.DIR + person + ".json") else ""
				for clock in _times_in(both):
					var hhmm := String(clock).replace(":", "")
					check(own_times.has(hhmm) or claim_times.has(hhmm) or spoken.contains("{time:%s}" % hhmm),
						"%s [%s]: %s is in the clue's facts, a quoted claim or %s.json" % [id, picked[0], clock, person])
	# Nothing in the table is dead text, and nothing is misfiled.
	for id in table:
		for key in table[id]:
			check(used.has("%s %s" % [id, key]), "clues.json %s [%s] is read by some case" % [id, key])
	var rows := 0
	for id in table:
		rows += table[id].size()
	check(seen.size() == rows and rows >= 110, "one authored row per distinct casting of a clue (%d castings, %d rows)" % [seen.size(), rows])
	# The table is keyed by what a clue reveals. A row keyed by a hidden fact is never read.
	var hidden_path := "user://m3_1_hidden.json"
	var f := FileAccess.open(hidden_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"c_call": {String(cases[0]["truth_facts"][0]): {"title": "Hidden", "body": "Keyed by what the player must not be told."},
		"default": {"title": "Plain", "body": "Keyed by nothing."}}}))
	f.close()
	CaseText.clear_cache()
	var call_clue: Dictionary = cases[0]["clues"][0]
	check(String(call_clue["id"]) == "c_call" and CaseText.clue(cases[0], call_clue, cast, "user://none.json", hidden_path)["title"] == "Plain",
		"a row keyed by a hidden fact of the case is never chosen")
	_remove(hidden_path)
	CaseText.clear_cache()


func test_new_case_text_fits_the_panel() -> void:
	CaseText.clear_cache()
	var table := CaseText.load_table(CaseText.CLUES_PATH)
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var n := 0
	for id in table:
		for key in table[id]:
			var page := {"tag": "Environmental evidence", "title": table[id][key]["title"], "body": table[id][key]["body"], "hints": [["accept", "Close"]]}
			for s in [1.0, SettingsStore.TEXT_SCALE_MAX]:
				var size := CasePanel.panel_size(page, s, true)
				check(CasePanel.body_fits(page, s) and size.x <= room.x and size.y <= room.y, "%s [%s] shows whole at %.1f (%s)" % [id, key, s, size])
			n += 1
	check(n >= 110, "every New Case clue text measured (%d)" % n)
	CaseText.clear_cache()


## In play, through the generator and the validator: twelve New Case seeds read
## authored text for every clue and never a fallback line.
func test_new_case_reads_no_fallback() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	for i in 12:
		var case := _case("WG-M31-%d" % i)
		check(bool(case["ok"]) and case["mode"] == "new", "WG-M31-%d is a valid New Case" % i)
		for c in case["clues"]:
			var t := CaseText.clue(case, c, cast)
			var fb := CaseText._fill(CaseText.fallback(c), c, cast)
			check(t != fb, "WG-M31-%d %s reads authored text, not a fallback" % [i, c["id"]])
	CaseText.clear_cache()


# --- M3-1b New Case dialogue, journal pages and epilogues -------------------------------

## One built case per combination of culprit, motive, keystone, method and
## theory pair (100): what is said never depends on the accomplice or the window.
func _one_case_per_combination() -> Array:
	var counts := _site_counts()
	var seen := {}
	var out: Array = []
	for truth in _every_truth():
		var key := "%s|%s|%s|%s|%s|%s" % [truth["culprit"], truth["motive"], truth["keystone"], truth["method"],
			truth["first_theory"], truth["second_theory"]]
		if seen.has(key):
			continue
		seen[key] = true
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		out.append(CaseGenerator.build("M31B-TALK", "new", 0, truth, rng, counts))
	return out


## The lines of a node that show under ctx, rendered, speaker first.
func _shown_lines(file: Dictionary, node_id: String, ctx: Dictionary, cast: Dictionary) -> Array:
	var out: Array = []
	for line in file["nodes"][node_id]["lines"]:
		if Dialogue.all_hold(line.get("when", []), ctx):
			out.append([String(line["who"]), Dialogue.render(String(line["text"]), cast)])
	return out


## Clock times ("02:10") a conversation about this clue may say: the clue's own
## facts, the standing claim of every suspect, this case's text for the clue,
## and the text of the clues that reveal what it requires.
func _times_allowed(case: Dictionary, c: Dictionary, cast: Dictionary) -> Dictionary:
	var digits := RegEx.new()
	digits.compile("[0-2][0-9][0-5][0-9]")
	var ok := {}
	for fact in c["reveals"]:
		for m in digits.search_all(String(fact)):
			ok["%s:%s" % [m.get_string().substr(0, 2), m.get_string().substr(2, 2)]] = true
	for s in CaseData.SUSPECTS:
		for m in digits.search_all(String(CaseData.PEOPLE[s]["claim"])):
			ok["%s:%s" % [m.get_string().substr(0, 2), m.get_string().substr(2, 2)]] = true
	var texts: Array = [CaseText.clue(case, c, cast)]
	for other in case["clues"]:
		for need in c["requires"]:
			for f in other["reveals"]:
				if f == need or String(f).begins_with(String(need) + ":"):
					texts.append(CaseText.clue(case, other, cast))
	for t in texts:
		for clock in _times_in(String(t["title"]) + " " + String(t["body"])):
			ok[clock] = true
	return ok


## Every talk clue of every combination is spoken from an authored file, by an
## entry written for exactly that casting, and what is said agrees with the
## clue: its clock times, the people it is about, a notebook line at the end.
func test_new_case_dialogue_is_authored() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var digits := RegEx.new()
	digits.compile("[0-2][0-9][0-5][0-9]")
	var cases := _one_case_per_combination()
	check(cases.size() == 100, "one case per combination (%d)" % cases.size())
	# Clue ids whose facts change with the case: an entry for one of them is guarded.
	var castings := {}
	for case in cases:
		for c in case["clues"]:
			if not castings.has(c["id"]):
				castings[c["id"]] = {}
			castings[c["id"]][" ".join(c["reveals"])] = true
	var canon_nodes := _canon_talk_nodes()
	var seen := {}
	var talked := 0
	var templated := 0
	var new_nodes := 0
	for case in cases:
		var state := CaseState.new()
		var guard := 0
		var moved := true
		while moved and guard < 500:
			moved = false
			guard += 1
			for c in state.available(case):
				var source := String(c["source"])
				if not source.begins_with("talk:"):
					moved = _find_and_advance(case, state, String(c["id"]))
					if moved:
						break
					continue
				var person := source.substr(5)
				var file := Dialogue.for_person(case, state, person, cast)
				var ctx := Dialogue.context(case, state, person, 0)
				talked += 1
				if DialogueTemplates.is_template(file):
					templated += 1
					check(false, "%s: %s holds %s %s and no authored entry gives it (beat %d)" % [case["truth"], person, c["id"], c["reveals"], state.beat])
					moved = _find_and_advance(case, state, String(c["id"]))
					break
				var node_id := Dialogue.entry_node(file, ctx)
				var given: Array = []
				for effect in Dialogue.forced_effects(file, ctx):
					if String(effect).begins_with("find:"):
						given.append(String(effect).substr(5))
				check(given.size() == 1, "%s node %s gives one clue a conversation (%s)" % [person, node_id, given])
				var got: Dictionary = _case_clue(case, given[0]) if not given.is_empty() else {}
				check(not got.is_empty() and String(got["source"]) == source, "%s gives a clue that is theirs to give (%s)" % [person, given])
				if got.is_empty():
					moved = _find_and_advance(case, state, String(c["id"]))
					break
				var sig := "%s %s %s" % [node_id, got["id"], " ".join(got["reveals"])]
				if not seen.has(sig):
					seen[sig] = true
					var entry := {}
					for e in file["entries"]:
						if Dialogue.all_hold(e["when"], ctx):
							entry = e
							break
					if castings[got["id"]].size() > 1:
						var guarded := false
						for cond in entry["when"]:
							if String(cond).begins_with("clue:%s:" % got["id"]):
								guarded = true
						check(guarded, "%s node %s: %s says different things in different cases, so its entry carries a clue: guard" % [person, node_id, got["id"]])
					# What follows is the M3-1b rule for entries written for a New
					# Case. A node the Canon Case also plays was written against the
					# Canon text (docs/STORY.md section 10, rule 3) and is held by
					# the Canon tests; its facts are the same here (the guard above).
					if String(canon_nodes.get(got["id"], "")) == node_id:
						for id in given:
							_find_and_advance(case, state, String(id))
						moved = true
						break
					new_nodes += 1
					var lines := _shown_lines(file, node_id, ctx, cast)
					var all_text := ""
					for l in lines:
						all_text += " " + String(l[1])
					check(not lines.is_empty() and lines.back()[0] == "note", "%s node %s ends on Clay's notebook line" % [person, node_id])
					var note := String(lines.back()[1]) if not lines.is_empty() else ""
					check(_has_word(note, _surname(cast, person)), "%s node %s: the note says who said it" % [person, node_id])
					for fact in got["reveals"]:
						for m in digits.search_all(String(fact)):
							var clock := "%s:%s" % [m.get_string().substr(0, 2), m.get_string().substr(2, 2)]
							check(all_text.contains(clock), "%s node %s says %s (%s reveals %s)" % [person, node_id, clock, got["id"], fact])
						for part in String(fact).split(":"):
							if CaseData.SUSPECTS.has(part):
								check(_has_word(all_text, _surname(cast, part)), "%s node %s names %s (%s reveals %s)" % [person, node_id, _surname(cast, part), got["id"], fact])
					var allowed := _times_allowed(case, got, cast)
					for clock in _times_in(all_text):
						check(allowed.has(clock), "%s node %s: %s is in the clue's facts, its text or a suspect's claim" % [person, node_id, clock])
				for id in given:
					_find_and_advance(case, state, String(id))
				moved = true
				break
			if not moved and state.can_accuse(case):
				state.accuse(case, String(case["truth"]["culprit"]))
				while state.advance(case):
					pass
				moved = true
		check(state.beat == 15, "%s ends at beat 15 by talking (%d)" % [case["truth"], state.beat])
	print("  DIALOGUE 100 combinations: %d conversations with a clue, %d from a template, %d distinct, %d of them written for a New Case" % [talked, templated, seen.size(), new_nodes])
	check(new_nodes == 17, "seventeen castings have an entry the Canon Case never plays: the fourteen M3-1b found on templates, Seo on the last shuttle unmet, and the two Canon-era extras (%d)" % new_nodes)
	check(templated == 0 and talked > 1500, "no New Case conversation that gives a clue is a template (%d of %d)" % [templated, talked])
	CaseText.clear_cache()


## Every lie a New Case can catch has an authored interview: a caught node that
## agrees with the clue, admits the secret and never the murder, and deflections.
func test_new_case_interviews_are_authored() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var seen := {}
	for case in _one_case_per_combination():
		for c in case["clues"]:
			var source := String(c["source"])
			if not source.begins_with("interview:"):
				continue
			var person := source.substr(10)
			var sig := "%s %s" % [person, c["id"]]
			if seen.has(sig):
				continue
			seen[sig] = true
			var file := Dialogue.load_file(person)
			var block: Dictionary = (file.get("interview", {}) as Dictionary).get(c["id"], {})
			check(not block.is_empty() and file["nodes"].has(block.get("caught", "")), "%s has an authored interview for %s" % [person, c["id"]])
			if block.is_empty():
				continue
			check((block["deflect"] as Array).size() >= 3 and String(block.get("prompt", "")) != "", "%s %s: three deflections or more, and a prompt" % [person, c["id"]])
			var node: Dictionary = file["nodes"][block["caught"]]
			var state := CaseState.new()
			var ctx := Dialogue.context(case, state, person, 0)
			var lines := _shown_lines(file, String(block["caught"]), ctx, cast)
			var all_text := ""
			for l in lines:
				all_text += " " + String(l[1])
			check(lines.size() >= 4 and lines[0][0] == "clay" and lines.back()[0] == "note", "%s %s: Clay puts it down first and the notebook has the last line" % [person, c["id"]])
			check(_has_word(String(lines.back()[1]), _surname(cast, person)), "%s %s: the note names who admitted it" % [person, c["id"]])
			var allowed := _times_allowed(case, c, cast)
			for clock in _times_in(all_text):
				check(allowed.has(clock), "%s %s: %s is in the clue, in what it requires or in a suspect's claim" % [person, c["id"], clock])
			for s in CaseData.SUSPECTS:
				if s != person and _has_word(all_text, _surname(cast, s)):
					var known := false
					for f in c["requires"] + c["reveals"]:
						known = known or String(f).contains(":%s" % s)
					var row := CaseText.clue(case, c, cast)
					known = known or _has_word(String(row["body"]), _surname(cast, s))
					check(known, "%s %s names %s only where the clue's own text does" % [person, c["id"], _surname(cast, s)])
			for line in node["lines"]:
				var conds: Array = line.get("when", [])
				check(not conds.has("guilty") and not conds.has("innocent"), "%s %s: a caught lie reads the same whoever did it" % [person, c["id"]])
			var choices: Array = node.get("choices", [])
			check(not choices.is_empty(), "%s %s ends in a choice" % [person, c["id"]])
			for choice in choices:
				for effect in choice.get("effects", []):
					check(String(effect).begins_with("trust:"), "%s %s: a choice after the catch moves trust and nothing else (%s)" % [person, c["id"], effect])
	check(seen.size() == 8, "eight interview clues across the tables: three first theories, four keystones, and Castellan's lie when it is not the keystone (%s)" % [seen.keys()])
	CaseText.clear_cache()


## M3-1b: for_person asks the file about every clue the person holds, so an
## optional clue from an earlier beat does not push a required one to a template.
func test_for_person_uses_any_held_clue() -> void:
	var cast := _cast()
	var found := {}
	for case in _one_case_per_combination():
		if not _case_clue(case, "c_clear_lin").is_empty():
			found = case
			break
	check(not found.is_empty(), "a case where Ansah holds both the argument and Lin's clearing link")
	if found.is_empty():
		return
	var state := _case_reaching(found, 8)
	var held: Array = []
	for c in state.available(found):
		if String(c["source"]) == "talk:ansah":
			held.append(String(c["id"]))
	check(held.has("c_argument") and held.has("c_clear_lin") and held[0] == "c_argument", "he holds both at beat 8, the optional one first in case order (%s)" % [held])
	var file := Dialogue.for_person(found, state, "ansah", cast)
	var ctx := Dialogue.context(found, state, "ansah", 0)
	check(not DialogueTemplates.is_template(file) and Dialogue.gives(file, ctx, "c_clear_lin"), "the authored file speaks, and gives the required one first")
	_find_and_advance(found, state, "c_clear_lin")
	file = Dialogue.for_person(found, state, "ansah", cast)
	check(not DialogueTemplates.is_template(file) and Dialogue.gives(file, Dialogue.context(found, state, "ansah", 0), "c_argument"), "then the argument, still authored")
	check(DialogueTemplates.is_template(Dialogue.for_person(found, _case_reaching(found, 8), "ansah", cast, true)), "dry still forces the template")


func test_new_case_journal() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var block: Dictionary = CaseText.load_table(CaseText.JOURNAL_PATH).get("new", {})
	var canon_pages: Dictionary = CaseText.load_table(CaseText.JOURNAL_PATH).get("canon", {})
	check(block.size() == BeatSheet.COUNT, "a New Case has pages for every beat (%d)" % block.size())
	var re_you := RegEx.new()
	re_you.compile("(?i)\\byou(r|rs)?\\b")
	var used := {}
	var checked := {}
	var by_first := {}
	for case in _every_built_case():
		var known := ""
		var known_by_beat := {}
		var at := 0
		var clues: Array = case["clues"]
		for b in BeatSheet.BEATS:
			var n := int(b["n"])
			while at < clues.size() and int(clues[at]["beat"]) < n:
				if bool(clues[at]["required"]):
					var t := CaseText.clue(case, clues[at], cast)
					known += " " + String(t["title"]) + " " + String(t["body"])
				at += 1
			known_by_beat[n] = known
		for b in BeatSheet.BEATS:
			var id := String(b["id"])
			var n := int(b["n"])
			var page := CaseText.journal(case, id)
			var picked := "default"
			var facts := CaseText.facts_before(case, id)
			for key in block.get(id, {}):
				if key != "default" and CaseText._reveals(facts, String(key)):
					picked = String(key)
					break
			used["%s %s" % [id, picked]] = true
			var row: Dictionary = block.get(id, {}).get(picked, {})
			check(page == {"title": String(row.get("title", "")), "body": String(row.get("body", "?"))}, "%s: the page is the authored one for %s" % [id, picked])
			if n == 7:
				by_first[String(case["truth"]["first_theory"])] = picked
			var body := String(page["body"])
			var sig := "%s %s %d" % [id, picked, hash(known_by_beat[n])]
			if checked.has(sig):
				continue
			checked[sig] = true
			check(body.length() <= 520 and String(page["title"]).length() <= 40 and not body.contains("{") and not body.contains("truth"), "%s [%s] fits and has nothing to fill (%d)" % [id, picked, body.length()])
			check(re_you.search(body) == null, "%s [%s]: the notebook is in Clay's own hand (I, never you)" % [id, picked])
			check(not canon_pages.has(id) or body != String(canon_pages[id]["body"]), "%s [%s] is not the Canon page" % [id, picked])
			if n > 1:
				for clock in _times_in(String(page["title"]) + " " + body):
					check(String(known_by_beat[n]).contains(clock), "%s [%s]: %s is already in the file when the page is written (%s)" % [id, picked, clock, case["truth"]])
			for s in CaseData.SUSPECTS:
				if _has_word(body, _surname(cast, s)):
					var met := _has_word(String(known_by_beat[n]), _surname(cast, s))
					for earlier in BeatSheet.BEATS:
						if int(earlier["n"]) <= n and earlier["meets"].has(s):
							met = true
					check(met, "%s [%s] names %s only once Clay has met them or the file names them (%s)" % [id, picked, s, case["truth"]])
	for id in block:
		for key in block[id]:
			check(used.has("%s %s" % [id, key]), "journal.json new %s [%s] is read by some case" % [id, key])
	check(by_first.size() == 3 and by_first.values().has("seen:okafor") and by_first.values().has("seen:lin") and by_first.values().has("seen:rhee"),
		"the page after the sighting is written for who was seen (%s)" % [by_first])
	# The page is chosen by what the required clues reveal, never by the truth block.
	var a: Dictionary = _every_built_case()[0].duplicate(true)
	var before := CaseText.journal(a, "b_story")
	a["truth"]["first_theory"] = "nobody"
	a["truth"]["culprit"] = "nobody"
	check(CaseText.journal(a, "b_story") == before, "changing the truth block changes no page")
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	for id in block:
		for key in block[id]:
			var content := {"tag": "Notebook", "title": block[id][key]["title"], "body": block[id][key]["body"], "hints": [["accept", "Close"]]}
			for s in [1.0, SettingsStore.TEXT_SCALE_MAX]:
				var size := CasePanel.panel_size(content, s, true)
				check(CasePanel.body_fits(content, s) and size.x <= room.x and size.y <= room.y, "journal new %s [%s] shows whole at %.1f (%s)" % [id, key, s, size])
	CaseText.clear_cache()


## M3-12: the second herring -> [who answers for it, their node, the mark that
## makes it a thing said once]. The first row is the Canon Case's own node,
## which repeats (no mark) and is left as M2-2 wrote it.
const SECOND_NODES := {
	"herring:kade:badge_0205": ["kade", "cornered", ""],
	"herring:kade:token_custody": ["kade", "the_book", "cornered_kade"],
	"herring:lin:lattice_key_log": ["lin", "the_reader", "cornered_lin"],
	"herring:rhee:board_token_reader": ["rhee", "the_plate", "cornered_rhee"],
	"herring:rhee:car_on_quay": ["rhee", "the_car", "cornered_rhee"],
	"herring:okafor:token_fenced": ["okafor", "the_token", "cornered_okafor"],
	"herring:castellan:van_on_shuttle_lane": ["castellan", "the_van", "cornered_castellan"],
}


## The node and every node its choices lead to.
func _node_tree(file: Dictionary, start: String) -> Array:
	var out: Array = []
	var todo: Array = [start]
	while not todo.is_empty():
		var id := String(todo.pop_back())
		if id == "" or out.has(id) or not file["nodes"].has(id):
			continue
		out.append(id)
		todo.append(String(file["nodes"][id].get("goto", "")))
		for choice in file["nodes"][id].get("choices", []):
			todo.append(String(choice.get("goto", "")))
	return out


## M3-12: in every case the tables allow, the person the Midpoint puts at the
## top of the board answers for it: a node of their own, entered on the second
## herring while it stands, heard once, giving no clue and reading no guilt.
func test_second_theory_answers_back() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var used := {}
	var both_ways := {}
	for case in _one_case_per_combination():
		var second := String(case["truth"]["second_theory"])
		var herring := ""
		var known := ""
		for c in case["clues"]:
			if String(c["id"]) == "c_herring_second":
				herring = String(c["reveals"][0])
			if bool(c["required"]) and int(c["beat"]) <= CaseData.BEAT_MIDPOINT:
				var t := CaseText.clue(case, c, cast)
				known += " " + String(t["title"]) + " " + String(t["body"])
		check(SECOND_NODES.has(herring), "%s has a node written for it" % herring)
		if not SECOND_NODES.has(herring):
			continue
		var row: Array = SECOND_NODES[herring]
		var node_id := String(row[1])
		var mark := String(row[2])
		check(String(row[0]) == second, "%s is answered by the second theory (%s)" % [herring, second])
		var file := Dialogue.load_file(second)
		check(file.get("nodes", {}).has(node_id), "%s.json has the node %s" % [second, node_id])
		if not file.get("nodes", {}).has(node_id):
			continue
		var first_time := not used.has(herring)
		used[herring] = true
		var tree := _node_tree(file, node_id)
		for beat in [9, 10, 11, 12, 13]:
			# Beat 13 is looked at as it opens, before the record that clears them.
			var state := _case_played_to(case, beat) if beat < 13 else _case_played_to(case, 12)
			if beat == 13:
				state.advance(case)
			var ctx := Dialogue.context(case, state, second, 0)
			check(state.knows(herring) and not state.knows("herring_explained:%s" % second), "beat %d: the second theory stands (%s)" % [beat, herring])
			check(Dialogue.entry_node(file, ctx) == node_id, "beat %d: %s answers from %s (%s)" % [beat, second, node_id, Dialogue.entry_node(file, ctx)])
			var forced := Dialogue.forced_effects(file, ctx)
			for effect in forced:
				check(not String(effect).begins_with("find:"), "%s gives no clue (%s)" % [node_id, effect])
			if mark != "":
				check(forced.has("mark:%s" % mark), "%s is said once: it sets %s" % [node_id, mark])
				var after := Dialogue.context(case, state, second, 0, {"marks": [mark]})
				check(Dialogue.entry_node(file, after) != node_id, "beat %d: once said, %s goes back to the rest of the file" % [beat, second])
				check(Dialogue.entry_node(file, after) != "" or Dialogue.idle_line(file, after) != "", "and still has something to say")
			if beat <= 10:
				var standing := false
				for r in CasePeople.where(case, state, cast.get("side", [])):
					standing = standing or String(r["person"]) == second
				check(standing, "beat %d: %s can be walked up to" % [beat, second])
			# What is said: no hour the file does not already hold, and where
			# the lie can be caught while the node plays, a line for each way.
			var caught := state.knows("caught:%s" % second)
			both_ways["%s %s" % [node_id, caught]] = true
			for id in tree:
				for line in file["nodes"][id]["lines"]:
					if not Dialogue.all_hold(line.get("when", []), ctx):
						continue
					for clock in _times_in(Dialogue.render(String(line["text"]), cast)):
						check(known.contains(clock), "%s: %s is already in the file (%s)" % [id, clock, herring])
		if mark != "":
			var cleared := _case_played_to(case, 14)
			check(cleared.knows("herring_explained:%s" % second) and Dialogue.entry_node(file, Dialogue.context(case, cleared, second, 0)) != node_id,
				"%s is not said to someone the record has cleared" % node_id)
		if not first_time:
			continue
		for id in tree:
			var node: Dictionary = file["nodes"][id]
			var effects: Array = (node.get("effects", []) as Array).duplicate()
			for choice in node.get("choices", []):
				effects.append_array(choice.get("effects", []))
			for effect in effects:
				check(not String(effect).begins_with("find:") and not String(effect).begins_with("quest:"), "%s: %s finds nothing and starts nothing (%s)" % [second, id, effect])
			check(id == node_id or (node["lines"] as Array).size() <= 2, "%s: the follow-up %s is short" % [second, id])
		check((file["nodes"][node_id]["lines"] as Array).size() <= 7 and not (file["nodes"][node_id].get("choices", []) as Array).is_empty(), "%s is one exchange and ends in choices" % node_id)
		var entry_ok := false
		for e in file["entries"]:
			if String(e["node"]) == node_id:
				entry_ok = (e["when"] as Array).has("fact:%s" % herring) and (e["when"] as Array).has("after:9")
				if mark != "":
					entry_ok = entry_ok and (e["when"] as Array).has("!mark:%s" % mark) and (e["when"] as Array).has("!fact:herring_explained:%s" % second)
		check(entry_ok, "%s is entered on its own herring after the Midpoint, while it stands" % node_id)
	check(used.size() == SECOND_NODES.size(), "every second herring the tables can cast is answered (%d of %d)" % [used.size(), SECOND_NODES.size()])
	# A node that can be heard before and after the person's lie is caught says
	# the disputed thing both ways (STORY.md section 9, rule 10).
	for herring in SECOND_NODES:
		var row: Array = SECOND_NODES[herring]
		if String(row[2]) == "" or not both_ways.has("%s true" % row[1]):
			continue
		var file := Dialogue.load_file(String(row[0]))
		var held := 0
		var open := 0
		for line in file["nodes"][row[1]]["lines"]:
			held += 1 if (line.get("when", []) as Array).has("caught") else 0
			open += 1 if (line.get("when", []) as Array).has("!caught") else 0
		check(held >= 1 and held == open, "%s can be heard after the lie is caught: a line for each way (%d, %d)" % [row[1], open, held])
	check(both_ways.has("the_van true") and both_ways.has("the_van false"), "Castellan's node is the one heard both ways")
	# The Canon Case hears only its own.
	var canon := _case()
	for beat in range(1, 16):
		var state := _case_played_to(canon, beat)
		for herring in SECOND_NODES:
			var row: Array = SECOND_NODES[herring]
			if String(row[2]) != "":
				var file := Dialogue.load_file(String(row[0]))
				check(Dialogue.entry_node(file, Dialogue.context(canon, state, String(row[0]), 0)) != String(row[1]), "the Canon Case never enters %s (beat %d)" % [row[1], beat])
	# Lin's one restated line knows she has been corrected (mark, not catch).
	var lin := Dialogue.load_file("lin")
	for marks in [[], ["cornered_lin"]]:
		var shown := 0
		var ctx := Dialogue.context(canon, CaseState.new(), "lin", 0, {"marks": marks})
		for line in lin["nodes"]["argument"]["lines"]:
			shown += 1 if Dialogue.all_hold(line.get("when", []), ctx) else 0
		check(shown == 3, "Lin on the argument: three lines whether or not the reader was put to her (%d)" % shown)
	CaseText.clear_cache()


## M3-12: the page written as Break into Three opens names who the board
## points at, and nobody else; every other page still names no second theory.
func test_journal_names_the_second_theory() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var block: Dictionary = CaseText.load_table(CaseText.JOURNAL_PATH).get("new", {})
	var pages: Dictionary = block.get("break_into_three", {})
	check(pages.size() == SECOND_NODES.size() and not pages.has("default"), "one page per second herring, and no page for nobody (%d)" % pages.size())
	for key in SECOND_NODES:
		check(pages.has(key), "break_into_three has a page for %s" % key)
	for case in _one_case_per_combination():
		var second := String(case["truth"]["second_theory"])
		var body := String(CaseText.journal(case, "break_into_three")["body"])
		check(_has_word(body, _surname(cast, second)), "the page names %s" % second)
		for other in CaseData.SUSPECTS:
			if other != second:
				check(not _has_word(body, _surname(cast, other)), "and not %s (%s second)" % [other, second])
	CaseText.clear_cache()


func test_new_case_epilogues() -> void:
	CaseText.clear_cache()
	var cast := _cast()
	var block: Dictionary = CaseText.load_table(CaseText.EPILOGUES_PATH).get("new", {})
	var canon_block: Dictionary = CaseText.load_table(CaseText.EPILOGUES_PATH).get("canon", {})
	check(block.size() == 3 * CaseData.SUSPECTS.size(), "a page for each outcome and each person who can be named (%d)" % block.size())
	var re_i := RegEx.new()
	re_i.compile("(^| )I(m|'m|'ve|'d)? ")
	var cases := _one_case_per_combination()
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	for outcome in ["proven", "unproven", "wrong"]:
		var general := CaseText.epilogue(outcome)
		for s in CaseData.SUSPECTS:
			var key := "%s:%s" % [outcome, s]
			var page := CaseText.epilogue(outcome, cases[0], s)
			check(block.has(key) and page == {"title": String(block[key]["title"]), "body": String(block[key]["body"])} and page != general,
				"a New Case reads its own %s page" % key)
			var body := String(page["body"])
			check(body.length() <= 520 and not body.contains("{") and not body.contains("truth"), "%s fits (%d)" % [key, body.length()])
			check(_has_word(body, _surname(cast, s)), "%s names the person the player named" % key)
			for other in CaseData.SUSPECTS:
				if other != s:
					check(not _has_word(body, _surname(cast, other)), "%s names no other suspect (%s): the page cannot know who else it might have been" % [key, other])
			check(re_i.search(body.replace("'I'", "")) == null, "%s is told in the second person" % key)
			check(_times_in(body).is_empty(), "%s quotes no clock time (the hour differs by case)" % key)
			for ck in canon_block:
				check(body != String(canon_block[ck]["body"]), "%s is not a Canon page" % key)
			# The same page whoever did it: the text is chosen by outcome and name alone.
			for case in cases:
				if CaseText.epilogue(outcome, case, s) != page:
					check(false, "%s differs between cases" % key)
					break
			var content := {"tag": "Case closed", "title": page["title"], "body": body, "hints": [["accept", "Close"]]}
			for scale in [1.0, SettingsStore.TEXT_SCALE_MAX]:
				var size := CasePanel.panel_size(content, scale, true)
				check(CasePanel.body_fits(content, scale) and size.x <= room.x and size.y <= room.y, "%s shows whole at %.1f (%s)" % [key, scale, size])
	# What a wrong page says Clay already held is something every case requires
	# before the accusation opens, for every innocent.
	for case in cases:
		for s in case["accusation"]["clears"]:
			var fact := String(case["accusation"]["clears"][s])
			var had := false
			for c in case["clues"]:
				if bool(c["required"]) and c["reveals"].has(fact) and int(c["beat"]) <= CaseData.BEAT_FINALE:
					had = true
			if not had:
				check(false, "%s: what clears %s is not required before the accusation" % [case["truth"], s])
	check(CaseText.epilogue("wrong", cases[0], "nobody") == CaseText.epilogue("wrong") and CaseText.epilogue("wrong", cases[0]) == CaseText.epilogue("wrong"),
		"an unknown name, or none, reads the general page")
	CaseText.clear_cache()


# --- M2-6 Investigation Board -------------------------------------------------------

func _ids_of(clues: Array) -> Array:
	var out: Array = []
	for c in clues:
		out.append(String(c["id"]))
	return out


## Every page id the clue shows on (BoardLogic.page with all clues found).
func _pages_of(case: Dictionary, state: CaseState, id: String) -> Array:
	var out: Array = []
	for p in BoardLogic.pages():
		for g in BoardLogic.page(case, state, p):
			if _ids_of(g["clues"]).has(id) and not out.has(p):
				out.append(p)
	return out


func test_board_subjects_and_groups() -> void:
	var case := _case()
	var cl := func(id: String) -> Dictionary: return CaseState.clue(case, id)
	check(BoardLogic.bears_on(cl.call("c_courier_case"), "lin").has("motive"), "c_courier_case: motive against Lin")
	for s in ["lin", "kade", "rhee", "castellan"]:
		check(BoardLogic.bears_on(cl.call("c_scene_trace"), s).has("means"), "c_scene_trace: means for %s" % s)
	check(BoardLogic.bears_on(cl.call("c_scene_trace"), "okafor").is_empty(), "c_scene_trace: nothing on Okafor")
	check(BoardLogic.bears_on(cl.call("c_clear_first"), "okafor").has("clears"), "c_clear_first clears Okafor")
	for s in CaseData.SUSPECTS:
		check(BoardLogic.bears_on(cl.call("c_catch_keystone"), s).has("opportunity"), "c_catch_keystone (tod_true): opportunity for %s" % s)
	check(BoardLogic.subjects(cl.call("c_scene_trace")) == ["purge_lock"], "a trace's subject is its method")
	check(BoardLogic.subjects(cl.call("c_courier_case")) == ["lin"], "a motive document's subject is its third part")
	check(BoardLogic.subjects(cl.call("c_catch_keystone")) == ["castellan", "tod"], "caught, secret and tod (%s)" % [BoardLogic.subjects(cl.call("c_catch_keystone"))])
	check(BoardLogic.subjects(cl.call("c_call")).is_empty(), "c_call is about nobody")
	var all := _case_played_to(case, 15)
	check(_pages_of(case, all, "c_call") == ["case"], "c_call is on the case page only (%s)" % [_pages_of(case, all, "c_call")])
	check(BoardLogic.pages() == ["case", "kade", "lin", "okafor", "rhee", "castellan", "theory"], "seven pages in order")
	var missing: Array = []
	for i in 30:
		var k := _case("BOARD-%d" % i)
		var st := _case_played_to(k, 15)
		for c in BoardLogic.found_clues(k, st):
			if _pages_of(k, st, String(c["id"])).is_empty():
				missing.append("%s/%s" % [k["seed"], c["id"]])
	check(missing.is_empty(), "over 30 seeds every found clue is on some page (%s)" % [missing])


func test_board_page_only_shows_found() -> void:
	var case := _case()
	var st := _case_played_to(case, 4)
	var late := {}
	for c in case["clues"]:
		if int(c["beat"]) >= 9:
			late[c["id"]] = true
	var leak := false
	var order_ok := true
	var empty_group := false
	for p in BoardLogic.pages():
		var last := -1
		for g in BoardLogic.page(case, st, p):
			var at := BoardLogic.GROUPS.find(g["group"])
			if at <= last:
				order_ok = false
			last = at
			if (g["clues"] as Array).is_empty():
				empty_group = true
			for c in g["clues"]:
				if late.has(c["id"]) or not st.found.has(c["id"]):
					leak = true
	check(not leak, "at beat 4 no page lists an unfound or beat 9 clue")
	check(order_ok, "groups come in GROUPS order")
	check(not empty_group, "empty groups are left out")
	check(BoardLogic.page(case, st, "theory").is_empty(), "the theory page holds no clues")
	check(BoardLogic.page(case, CaseState.new(), "kade").is_empty(), "nothing found: an empty page")


func test_board_links() -> void:
	var case := _case()
	var st := _case_played_to(case, 14)
	var board := BoardLogic.empty_board()
	check(BoardLogic.toggle_link(case, st, board, "c_opportunity", "c_courier_case"), "a link is made")
	check(board["links"] == [["c_courier_case", "c_opportunity"]], "the pair is sorted (%s)" % [board["links"]])
	check(BoardLogic.has_link(board, "c_opportunity", "c_courier_case") and BoardLogic.link_count(board, "c_opportunity") == 1, "has_link either way; counted")
	check(BoardLogic.toggle_link(case, st, board, "c_courier_case", "c_opportunity") and board["links"].is_empty(), "toggling again removes it")
	check(not BoardLogic.toggle_link(case, st, board, "c_call", "c_call"), "a clue with itself is refused")
	check(not BoardLogic.toggle_link(case, st, board, "c_call", "c_routing_code"), "an unfound clue is refused")
	check(not BoardLogic.toggle_link(case, st, board, "c_call", "c_nowhere"), "an unknown clue is refused")
	check(board["links"].is_empty(), "refusals change nothing")
	check(BoardLogic.link_holds(case, "c_courier_case", "c_opportunity"), "c_courier_case + c_opportunity hold (both Lin)")
	check(not BoardLogic.link_holds(case, "c_call", "c_courier_case"), "c_call + c_courier_case do not")
	var before := BoardLogic.linkable_pairs(case, st, board)
	check(before.has(["c_courier_case", "c_opportunity"]), "the holding pair is linkable")
	BoardLogic.toggle_link(case, st, board, "c_courier_case", "c_opportunity")
	var after := BoardLogic.linkable_pairs(case, st, board)
	check(after.size() == before.size() - 1 and not after.has(["c_courier_case", "c_opportunity"]), "linkable_pairs shrinks by one (%d -> %d)" % [before.size(), after.size()])
	BoardLogic.toggle_link(case, st, board, "c_call", "c_courier_case")
	check(BoardLogic.weak_links(case, board) == [["c_call", "c_courier_case"]], "weak_links lists the one that does not hold (%s)" % [BoardLogic.weak_links(case, board)])
	check(board["links"] == [["c_call", "c_courier_case"], ["c_courier_case", "c_opportunity"]], "links stay sorted (%s)" % [board["links"]])


func _theory(case: Dictionary, beat: int, suspect: String, means: String, opp: String, motive: String) -> Dictionary:
	var st := _case_played_to(case, beat)
	var board := BoardLogic.empty_board()
	var ok := BoardLogic.set_theory(case, st, board, {"suspect": suspect, "means": means, "opportunity": opp, "motive": motive})
	if not ok:
		return {"refused": true}
	return BoardLogic.check_theory(case, st, board)


func test_theory_follows_known_facts() -> void:
	var case := _case()
	var r := _theory(case, 8, "okafor", "", "c_herring_first", "c_motive_first")
	check(r.get("pillars", {}) == {"means": "empty", "opportunity": "holds", "motive": "holds"} and not r["holds"], "beat 8, Okafor: opportunity and motive hold, means empty (%s)" % [r])
	r = _theory(case, 8, "okafor", "c_scene_trace", "c_herring_first", "c_motive_first")
	check(r["pillars"]["means"] == "unsupported" and not r["holds"], "beat 8, Okafor: no means is supported (%s)" % [r])
	r = _theory(case, 10, "kade", "c_access_second", "c_herring_second", "c_motive_second")
	check(r["holds"] and not r["cleared"], "beat 10: the theory on Kade holds (%s)" % [r])
	r = _theory(case, 13, "kade", "c_access_second", "c_herring_second", "c_motive_second")
	check(r["cleared"] and not r["holds"], "beat 13: Kade is cleared (%s)" % [r])
	r = _theory(case, 14, "lin", "c_access", "c_opportunity", "c_courier_case")
	check(r["holds"], "beat 14: Lin holds (%s)" % [r])
	r = _theory(case, 14, "lin", "c_access", "c_opportunity", "c_call")
	check(r["pillars"]["motive"] == "wrong_clue" and not r["holds"], "c_call offered for motive: wrong_clue (%s)" % [r])
	check(_theory(case, 14, "", "", "", "").is_empty(), "no suspect: no check")
	check(_theory(case, 4, "lin", "c_access", "", "").get("refused", false), "an unfound clue is refused")
	check(_theory(case, 14, "voss", "", "", "").get("refused", false), "an unknown suspect is refused")


func test_theory_never_reads_truth() -> void:
	var bad: Array = []
	for i in 30:
		var case := _case("THEORY-%d" % i)
		var st := _case_played_to(case, 14)
		var culprit := String(case["truth"]["culprit"])
		var links: Dictionary = case["accusation"]["links"]
		var board := BoardLogic.empty_board()
		var set_ok := BoardLogic.set_theory(case, st, board, {"suspect": culprit, "means": links["means"],
			"opportunity": links["opportunity"], "motive": links["motive"]})
		var r := BoardLogic.check_theory(case, st, board)
		if not set_ok or not bool(r.get("holds", false)):
			bad.append("%s: %s" % [case["seed"], r])
			continue
		var lie: Dictionary = case.duplicate(true)
		var other := String(CaseData.SUSPECTS[(CaseData.SUSPECTS.find(culprit) + 1) % CaseData.SUSPECTS.size()])
		lie["truth"]["culprit"] = other
		lie["truth_facts"] = ["truth:culprit:%s" % other]
		if BoardLogic.check_theory(lie, st, board) != r:
			bad.append("%s changed with the truth" % case["seed"])
	check(bad.is_empty(), "30 seeds: the culprit with the accusation's clues holds, whatever the truth says (%s)" % [bad])


func test_board_command_and_failed_count() -> void:
	var story := _bound_story()
	_story_played_to(story, 11)  # every beat 10 clue found
	var got: Array = []
	story.theory_checked.connect(func(r: Dictionary) -> void: got.append(r))
	var holds := BoardLogic.encode_theory({"suspect": "kade", "means": "c_access_second", "opportunity": "c_herring_second", "motive": "c_motive_second"})
	check(holds == "kade|c_access_second|c_herring_second|c_motive_second", "encode_theory (%s)" % holds)
	check(BoardLogic.decode_theory(holds) == {"suspect": "kade", "means": "c_access_second", "opportunity": "c_herring_second", "motive": "c_motive_second"}, "decode_theory round trip")
	check(BoardLogic.decode_theory("kade|x").is_empty(), "a short arg decodes to {}")
	check(story.board_command("theory", holds) and bool(story.last_check["holds"]), "the theory holds")
	check(int(story.board["failed"]) == 0 and got.size() == 1, "a check that holds counts no failure; theory_checked emitted")
	check(story.board_command("theory", "okafor|||"), "a theory on Okafor with nothing offered")
	check(not bool(story.last_check["holds"]) and int(story.board["failed"]) == 1 and got.size() == 2, "it does not hold: failed 1")
	check(story.board_command("theory", "|||") and story.last_check.is_empty(), "no suspect: the selection is set, no check runs")
	check(int(story.board["failed"]) == 1 and got.size() == 2 and story.board["theory"]["suspect"] == "", "and nothing is counted")
	var before: Dictionary = story.board.duplicate(true)
	check(not story.board_command("theory", "kade|c_routing_code||"), "an unfound clue is refused")
	check(not story.board_command("theory", "nonsense"), "a malformed arg is refused")
	check(not story.board_command("link", "c_call"), "a malformed link is refused")
	check(not story.board_command("shout", "x"), "an unknown command is refused")
	check(story.board == before, "refusals change nothing")
	check(story.board_command("link", "c_call|c_scene_trace") and story.board["links"] == [["c_call", "c_scene_trace"]], "link toggles a pair on")
	story.free()
	var slice := StoryDirector.new()
	slice.generate(SEED, DistrictData.DOWNTOWN)
	check(not slice.board_command("theory", "kade|||"), "no case: refused")
	slice.free()


func test_board_save_roundtrip() -> void:
	var story := _bound_story()
	_story_played_to(story, 11)  # every beat 10 clue found
	story.board_command("link", "c_call|c_scene_trace")
	story.board_command("theory", "okafor|||")
	story.board_command("theory", "kade|c_access_second|c_herring_second|")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	# Okafor fails, then Kade fails: since M2-11 a change of suspect starts the count again, so 1.
	check(saved["board"]["failed"] == 1 and saved["board"]["links"] == [["c_call", "c_scene_trace"]], "the save carries links and failed (%s)" % [saved["board"]])
	var back := _bound_story()
	back.apply_save(saved)
	check(back.board == story.board, "links, theory and failed survive to_save -> JSON -> apply_save (%s / %s)" % [back.board, story.board])
	check(typeof(back.board["failed"]) == TYPE_INT, "failed comes back a whole number")
	var case: Dictionary = story.case
	var dirty := {"links": [["c_call", "c_scene_trace"], ["c_call", "c_routing_code"], ["c_call"], "x", ["c_scene_trace", "c_call"]],
		"theory": {"suspect": "voss", "means": "c_from_another_build", "opportunity": "c_herring_second", "motive": ""},
		"failed": -4, "note": "kept"}
	var clean := BoardLogic.clean(case, story.state, dirty)
	check(clean["links"] == [["c_call", "c_scene_trace"]], "clean drops a link to an unfound clue, malformed pairs and duplicates (%s)" % [clean["links"]])
	check(clean["theory"] == {"suspect": "", "means": "", "opportunity": "c_herring_second", "motive": ""}, "clean drops an unknown suspect and a clue from another build (%s)" % [clean["theory"]])
	check(clean["failed"] == 0 and clean["note"] == "kept", "failed clamped at 0; unknown keys kept")
	var old := _bound_story()
	old.apply_save({"beat": 3, "collected": [], "facts": [], "board": {"links": [], "theory": {}}})
	check(old.board == BoardLogic.empty_board(), "an M2-5 board loads with the full shape (%s)" % [old.board])
	story.free()
	back.free()
	old.free()


## A bound world with spaces and a recording runner; Clay inside his office at
## the desk (or on the street) after the case is played to `beat`.
func _board_world(beat: int, at_desk: bool, replay: Dictionary = {}) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	_story_played_to(story, beat)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	if at_desk:
		var at := cw.place_cell("clay_office", "clay_desk")
		sp.enter(combat, "clay_office")
		combat.player["pos"] = Iso.cell_center(at["cell"]) + Vector2(0, 1)
	var runner := BotRunner.new()
	var inputs: Array = []
	for i in 30:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true}
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	return {"story": story, "runner": runner, "combat": combat, "spaces": sp, "world": cw}


func test_does_not_fit_needs_the_desk() -> void:
	var a := _board_world(12, false)
	var story: StoryDirector = a["story"]
	check(story.state.beat == 12 and story.state.found.has("c_varga_report"), "beat 12, Varga's report read")
	var r := CaseWorld.run_theory(a["runner"].story_command, story, "lin|||")
	check(r["ok"] and r["found"] == "" and not story.state.found.has("c_does_not_fit"), "a check on the street finds nothing (%s)" % [r])
	story.free()
	var b := _board_world(12, true)
	story = b["story"]
	check(b["spaces"].current == "clay_office", "Clay is in his office")
	r = CaseWorld.run_theory(b["runner"].story_command, story, "|||")
	check(r["found"] == "" and not story.state.found.has("c_does_not_fit"), "a theory with no suspect runs no check and finds nothing")
	r = CaseWorld.run_theory(b["runner"].story_command, story, "okafor|||")
	check(r["found"] == "c_does_not_fit" and story.state.found.has("c_does_not_fit") and story.state.beat == 13, "an empty theory with a suspect at the desk: found, beat 13 (%s, beat %d)" % [r, story.state.beat])
	story.free()
	var c := _board_world(11, true)
	story = c["story"]
	check(story.state.beat == 11, "beat 11")
	r = CaseWorld.run_theory(c["runner"].story_command, story, "lin|||")
	check(r["found"] == "" and not story.state.found.has("c_does_not_fit"), "at beat 11 the desk gives nothing")
	story.free()


func _board_replay_run(replay: Dictionary = {}) -> Dictionary:
	var w := _board_world(11, false, replay)
	var runner: BotRunner = w["runner"]
	var story: StoryDirector = w["story"]
	var res := ""
	var t := 0
	while res == "" and t < 30:
		res = runner.tick()
		t += 1
		if t == 5 and replay.is_empty():
			check(runner.story_command("link", "c_call|c_scene_trace"), "the link is applied")
			check(runner.story_command("theory", "kade|c_access_second||"), "the theory is applied")
	var out := {"hash": runner.state_hash(), "board": story.board.duplicate(true), "replay": runner.result()["replay"]}
	story.free()
	return out


func test_replay_carries_board_commands() -> void:
	var a := _board_replay_run()
	var rows: Array = a["replay"]["story"]
	check(rows.size() == 2 and rows[0][1] == "link" and rows[1][1] == "theory" and rows[1][2] == "kade|c_access_second||", "both commands were recorded (%s)" % [rows])
	check(a["board"]["failed"] == 1 and a["board"]["links"].size() == 1, "the run changed the board (%s)" % [a["board"]])
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _board_replay_run(replay)
	check(b["hash"] == a["hash"] and b["board"] == a["board"], "played back: same hash and board (%s / %s)" % [a["board"], b["board"]])


func test_board_screen_flow() -> void:
	var story := _bound_story()
	_story_played_to(story, 11)
	var panel := CasePanel.new()
	var screen := BoardScreen.new()
	screen.setup(panel)
	var sent: Array = []
	var closed := [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	screen.command.connect(func(n: String, arg: String) -> void:
		sent.append([n, arg])
		story.board_command(n, arg)
		screen.refresh(story.board, story.last_check))
	var cast := _cast()
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var sane := func() -> bool:
		var rows := screen.rows()
		for r in rows:
			if String(r["text"]).strip_edges() == "":
				return false
		var size := CasePanel.panel_size({"tag": BoardScreen.TAG, "title": "x", "rows": rows, "hints": [["accept", "x"]]}, 1.5, true)
		return size.x <= room.x and size.y <= room.y
	screen.open(story.case, story.state, story.board, cast, 1.0, "kade")
	check(panel.is_open() and screen.mode == "page" and screen.page_id() == "kade", "opens on Kade's page")
	var rows := screen.rows()
	check(not rows.is_empty() and bool(rows[0]["header"]) and rows[0]["text"] == "Means", "the page starts with a group header (%s)" % [rows])
	check(sane.call(), "page rows are not empty and fit")
	check(panel.index == 1, "the cursor skips the header")
	panel.handle_action("accept")
	check(screen.mode == "clue" and screen.rows()[0]["text"] == BoardScreen.LINK_ROW and screen.rows().size() == 5, "a clue: link, three uses, back (%s)" % [screen.rows()])
	panel.handle_action("accept")
	check(screen.mode == "pick_link" and sane.call(), "picking a clue to link")
	panel.handle_action("accept")
	check(sent.size() == 1 and sent[0][0] == "link" and story.board["links"].size() == 1, "one link command, one link (%s)" % [sent])
	check(screen.mode == "clue", "back on the clue")
	panel.handle_action("cancel")
	check(screen.mode == "page" and String(screen.rows()[panel.index]["text"]).ends_with("(1 link)"), "back on the page; the clue shows its link (%s)" % [screen.rows()[panel.index]])
	# Pin a clue as means from the page.
	panel.handle_action("accept")
	panel.select_row(1)
	panel.handle_action("accept")
	check(screen.mode == "page" and screen.selection()["suspect"] == "kade" and screen.selection()["means"] != "", "Use for means pins it against Kade (%s)" % [screen.selection()])
	check(panel.footer_shown().begins_with("Pinned as means against Marcus Kade"), "the footer says so (%s)" % panel.footer_shown())
	check(sent.size() == 1, "pinning sends nothing")
	# Turn to the theory page (Left from the case page wraps).
	screen.open(story.case, story.state, story.board, cast, 1.0, "case")
	check(screen.rows().size() > 0 and screen.rows()[0]["text"] == "Other", "the case page holds one group, Other")
	panel.handle_action("left")
	check(screen.mode == "theory" and screen.page_id() == "theory", "Left from the case page wraps to the theory")
	check(screen.rows().size() == 5 and screen.rows()[4]["text"] == BoardScreen.RUN_ROW, "theory rows (%s)" % [screen.rows()])
	panel.handle_action("accept")  # suspect row: cycle
	check(screen.selection()["suspect"] != "", "accept on the suspect row cycles (%s)" % screen.selection()["suspect"])
	while screen.selection()["suspect"] != "kade":
		panel.handle_action("accept")
	panel.select_row(2)
	panel.handle_action("accept")
	check(screen.mode == "pick_pillar" and screen.rows()[0]["text"] == BoardScreen.NOTHING_ROW and sane.call(), "picking an opportunity clue")
	panel.select_row(1)
	panel.handle_action("accept")
	check(screen.mode == "theory" and screen.selection()["opportunity"] != "" and panel.index == 2, "pinned, back on the same row")
	panel.select_row(4)
	panel.handle_action("accept")
	check(sent.size() == 2 and sent[1][0] == "theory" and sent[1][1].begins_with("kade|"), "one theory command (%s)" % [sent])
	check(screen.mode == "result" and screen.rows().size() == 3, "the result: three verdict rows (%s)" % [screen.rows()])
	var verdict_ok := true
	for r in screen.rows():
		var after := String(r["text"]).get_slice(": ", 1)
		if not BoardScreen.VERDICTS.values().has(after):
			verdict_ok = false
	check(verdict_ok, "each row reads a verdict")
	panel.handle_action("accept")
	check(screen.mode == "theory", "accept goes back to the theory")
	panel.handle_action("right")
	check(screen.mode == "page" and screen.page_id() == "case", "Right from the theory wraps to the case page")
	check(screen.selection()["suspect"] == "kade", "the selection survives a page turn")
	panel.handle_action("cancel")
	check(closed[0] and not panel.is_open(), "cancel closes and emits closed")
	# A check with no suspect: back to the theory with a note.
	screen.open(story.case, story.state, story.board, cast, 1.0, "theory")
	while screen.selection()["suspect"] != "":
		panel.handle_action("accept")
	panel.select_row(4)
	panel.handle_action("accept")
	check(screen.mode == "theory" and panel.footer_shown().begins_with(BoardScreen.NO_SUSPECT), "nobody chosen: no result, a note (%s)" % panel.footer_shown())
	# The desk rule's page.
	screen.show_found("c_does_not_fit")
	check(screen.mode == "found" and screen.rows().size() == 1 and screen.rows()[0]["text"] == "Back", "the found clue shows with one row")
	panel.handle_action("accept")
	check(screen.mode == "theory", "Back returns to the theory")
	story.free()
	panel.free()


func test_board_opens_only_when_calm() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var story := _bound_story()
	check(CaseWorld.can_open_board(story, c, false, false, false, ""), "calm, a case, nothing open: the board opens")
	c.enemies[0]["aggro"] = true
	check(not CaseWorld.can_open_board(story, c, false, false, false, ""), "not with an aggro enemy")
	c.enemies[0]["aggro"] = false
	check(not CaseWorld.can_open_board(story, c, true, false, false, ""), "not while paused")
	check(not CaseWorld.can_open_board(story, c, false, true, false, ""), "not while downed")
	check(not CaseWorld.can_open_board(story, c, false, false, true, ""), "not with a bot at the wheel")
	check(not CaseWorld.can_open_board(story, c, false, false, false, "dialogue"), "not over another story screen")
	var slice := StoryDirector.new()
	slice.generate(SEED, DistrictData.DOWNTOWN)
	check(not CaseWorld.can_open_board(slice, c, false, false, false, ""), "not on generation 1 (no case)")
	slice.free()
	story.free()
	w["story"].free()


func test_board_action_registered() -> void:
	InputSetup.register()
	check(InputSetup.ACTIONS.has("board"), "board is an action")
	var key := false
	for ev in InputMap.action_get_events("board"):
		if ev is InputEventKey and ev.physical_keycode == KEY_TAB:
			key = true
	check(key, "Tab opens the board")
	check(_has_pad_button("board", JOY_BUTTON_RIGHT_STICK), "R3 opens the board")
	var shared: Array = []
	for action in InputSetup.ACTIONS:
		if action != "board" and _has_pad_button(action, JOY_BUTTON_RIGHT_STICK):
			shared.append(action)
	check(shared.is_empty(), "R3 is on no other action (%s)" % [shared])
	check(Hud.hint_text("explore", true).contains("Board R3") and Hud.hint_text("explore", false).contains("Board Tab"), "the hint line names the board button")


func test_pause_menu_board_row() -> void:
	check(PauseMenu.ITEMS.has("board") and PauseMenu.ITEMS.find("board") == PauseMenu.ITEMS.find("resume") + 1, "board sits under Resume")
	check(PauseMenu.item_label("board", {}) == "Investigation Board", "its label")
	var m := PauseMenu.new()
	var got := []
	m.board_requested.connect(func(): got.append("board"))
	m.settings_requested.connect(func(): got.append("settings"))
	m.open({"has_case": true})
	m.select(PauseMenu.ITEMS.find("board"))
	m.handle_action("accept")
	check(got == ["board"], "accept on the row asks for the board (%s)" % [got])
	got.clear()
	m.open({"has_case": false})
	m.select(PauseMenu.ITEMS.find("board"))
	m.handle_action("accept")
	check(got.is_empty(), "with no case the row does nothing (%s)" % [got])
	m.free()


# --- M2-8: accusation flow, beat gating -----------------------------------------

## The director at the Finale with every clue up to beat 14 found (so the
## accusation is open).
func _story_at_finale(story: StoryDirector) -> void:
	var moved := true
	while moved:
		moved = false
		for c in story.state.available(story.case):
			if int(c["beat"]) <= CaseData.BEAT_FINALE and story.find_clue(c["id"]):
				moved = true
				break


func test_case_flow_offerable() -> void:
	var case := _case()
	var state := _case_played_to(case, 14)
	check(state.beat == 14, "the Canon Case at beat 14 (%d)" % state.beat)
	var motive := CaseFlow.offerable(case, state, "motive")
	for id in ["c_courier_case", "c_motive_first", "c_motive_second"]:
		check(motive.has(id), "motive offers %s (%s)" % [id, motive])
	var opp := CaseFlow.offerable(case, state, "opportunity")
	var about := {}
	for id in opp:
		for f in _case_clue(case, id)["reveals"]:
			if String(f).begins_with("alibi_true:"):
				about[String(f).split(":")[1]] = true
	check(about.has("okafor") and about.has("kade") and about.has("lin"), "opportunity offers clues about Okafor, Kade and Lin (%s)" % [about.keys()])
	var means := CaseFlow.offerable(case, state, "means")
	check(means.has("c_access") and means.has("c_access_second"), "means offers both access records (%s)" % [means])
	for pillar in CaseFlow.PILLARS:
		for id in CaseFlow.offerable(case, state, pillar):
			check(state.found.has(id), "%s offers only found clues (%s)" % [pillar, id])
	var early := _case_played_to(case, 4)
	check(CaseFlow.offerable(case, early, "motive").is_empty(), "nothing to offer for motive at beat 4")
	check(CaseFlow.offerable(case, state, "nonsense").is_empty(), "an unknown pillar offers nothing")


func test_case_flow_link_holds() -> void:
	var case := _case()
	var state := _case_played_to(case, 14)
	check(CaseFlow.link_holds(case, state, "lin", "means", "c_access"), "c_access holds for means against Lin")
	check(not CaseFlow.link_holds(case, state, "kade", "means", "c_access"), "c_access does not hold against Kade")
	check(CaseFlow.link_holds(case, state, "lin", "opportunity", "c_opportunity"), "c_opportunity holds for Lin")
	check(state.knows("clears:kade") and not CaseFlow.link_holds(case, state, "kade", "opportunity", "c_herring_second"),
		"Kade's record does not hold once he is cleared")
	check(CaseFlow.link_holds(case, state, "lin", "motive", "c_courier_case"), "the courier case holds for Lin's motive")
	check(not CaseFlow.link_holds(case, state, "lin", "motive", "c_motive_first"), "Okafor's ledger is not Lin's motive")
	check(not CaseFlow.link_holds(case, state, "lin", "means", "c_courier_case"), "a clue of the wrong kind never holds")
	check(not CaseFlow.link_holds(case, state, "lin", "means", ""), "an empty link never holds")
	var mid := _case_played_to(case, 10)
	check(not mid.knows("tod_true"), "beat 10: the true time is not known")
	var offered := CaseFlow.offerable(case, mid, "opportunity")
	check(not offered.is_empty(), "beat 10 offers opportunity clues (%s)" % [offered])
	for id in offered:
		for s in CaseData.SUSPECTS:
			check(not CaseFlow.link_holds(case, mid, s, "opportunity", id), "before tod_true no opportunity link holds (%s, %s)" % [s, id])
	var unfound := CaseState.new()
	check(not CaseFlow.link_holds(case, unfound, "lin", "means", "c_access"), "an unfound clue never holds")


func test_case_flow_outcomes() -> void:
	var case := _case()
	var state := _case_played_to(case, 14)
	var best := CaseFlow.best_links(case, state, "lin")
	check(best["means"] != "" and best["opportunity"] != "" and best["motive"] != "", "best_links finds all three for Lin (%s)" % [best])
	check(CaseFlow.outcome(case, state, "lin", best) == "proven", "Lin with best_links is proven")
	var thin: Dictionary = best.duplicate()
	thin["motive"] = ""
	check(CaseFlow.outcome(case, state, "lin", thin) == "unproven", "Lin with an empty motive is unproven")
	check(CaseFlow.outcome(case, state, "kade", CaseFlow.best_links(case, state, "kade")) == "wrong", "Kade with anything is wrong")
	check(CaseFlow.outcome(case, state, "kade", best) == "wrong", "Kade with Lin's links is wrong")
	var proven := 0
	for i in 30:
		var c := _case("WG-ACCUSE-%d" % i)
		if not bool(c["ok"]):
			continue
		var st := _case_played_to(c, 14)
		var v := st.viable(c)
		if v.is_empty():
			check(false, "seed %d: someone is viable at the Finale" % i)
			continue
		if CaseFlow.outcome(c, st, String(v[0]), CaseFlow.best_links(c, st, String(v[0]))) == "proven":
			proven += 1
		else:
			check(false, "seed %d: best_links(viable()[0]) is proven" % i)
	check(proven == 30, "30 seeds: the supported name with best_links is proven (%d)" % proven)


func test_pack_accusation_roundtrip() -> void:
	var links := {"means": "c_access", "opportunity": "c_opportunity", "motive": "c_courier_case"}
	var arg := CaseFlow.pack_accusation("lin", links)
	check(arg == "lin|c_access|c_opportunity|c_courier_case", "packed (%s)" % arg)
	var back := CaseFlow.unpack_accusation(arg)
	check(back["suspect"] == "lin" and back["links"] == links, "unpacked (%s)" % [back])
	var empty := CaseFlow.unpack_accusation(CaseFlow.pack_accusation("kade", {}))
	check(empty["suspect"] == "kade" and empty["links"] == {"means": "", "opportunity": "", "motive": ""}, "empty links survive (%s)" % [empty])
	var part := CaseFlow.unpack_accusation(CaseFlow.pack_accusation("rhee", {"opportunity": "c_x"}))
	check(part["links"]["means"] == "" and part["links"]["opportunity"] == "c_x" and part["links"]["motive"] == "", "a gap keeps its place (%s)" % [part])
	check(CaseFlow.unpack_accusation("")["suspect"] == "", "an empty arg names nobody")


func test_director_accuse() -> void:
	var story := _bound_story()
	_story_played_to(story, 10)
	check(story.accuse("kade", {}).is_empty() and story.flags.is_empty(), "refused before the Finale")
	check(not story.is_gone("varga"), "Varga is still here at beat 10")
	_story_at_finale(story)
	check(story.state.beat == 14 and story.state.can_accuse(story.case), "the accusation is open at beat 14")
	check(story.is_gone("varga"), "Varga is gone from beat 11")
	check(not story.is_case_closed(), "not closed before the accusation")
	var got: Array = []
	story.accusation_made.connect(func(r: Dictionary) -> void: got.append(r))
	check(story.accuse("nobody", {}).is_empty(), "an unknown name is refused")
	var r := story.accuse("kade", {"means": "c_access_second", "motive": "c_not_a_clue"})
	check(r["suspect"] == "kade" and r["outcome"] == "wrong" and not bool(r["correct"]), "accusing Kade is wrong (%s)" % [r])
	check(r["links"] == {"means": "c_access_second", "opportunity": "", "motive": ""}, "a link that is not offerable is dropped (%s)" % [r["links"]])
	check(story.flags.get("accusation", {}) == r, "the result is in flags")
	check(story.state.beat == 15 and story.state.accused == "kade", "beat 15, Kade named")
	check(got.size() == 1, "accusation_made once (%d)" % got.size())
	check(story.accuse("lin", {}).is_empty() and got.size() == 1 and story.state.accused == "kade", "cannot be repeated")
	check(story.is_gone("kade") and story.is_gone("lin"), "the wrong name and the culprit are both gone")
	check(not story.is_gone("okafor") and not story.is_gone("rhee"), "the others are not")
	check(story.is_case_closed(), "the case is closed")
	story.free()
	var right := _bound_story()
	_story_at_finale(right)
	var ok := right.accuse("lin", CaseFlow.best_links(right.case, right.state, "lin"))
	check(ok["outcome"] == "proven" and bool(ok["correct"]) and bool(ok["supported"]), "Lin with her links is proven (%s)" % [ok])
	check(not right.is_gone("lin") and not right.is_gone("kade"), "a right name takes nobody away")
	right.free()


func test_director_flags_save() -> void:
	var story := _bound_story()
	_story_played_to(story, 3)
	story.flags = {"beats_applied": 3, "gates": ["gate:x:open"], "varga_out": false}
	story.quests_started.append("q_one")  # M3-5: the command only starts a quest on offer
	var saved := story.to_save()
	check(saved["flags"]["beats_applied"] == 3 and saved["flags"]["quests_started"] == ["q_one"], "flags and quests share the key (%s)" % [saved["flags"]])
	var back := _bound_story()
	back.apply_save(JSON.parse_string(JSON.stringify(saved)))
	check(int(back.flags["beats_applied"]) == 3 and back.flags["gates"] == ["gate:x:open"] and not back.flags.has("quests_started"),
		"flags come back (%s)" % [back.flags])
	check(back.quests_started == ["q_one"], "quests come back")
	var old := _bound_story()
	old.apply_save({"beat": 2, "collected": [], "facts": []})
	check(old.flags.is_empty(), "an old save without flags gives {}")
	var fresh := _bound_story()
	check(not fresh.to_save().has("flags"), "a fresh director writes no flags (hashes unchanged)")
	story.free()
	back.free()
	old.free()
	fresh.free()


func _city() -> LivingCity:
	var city := LivingCity.new()
	city.setup(SEED, Region.downtown().zone_ids())
	return city


func test_city_beat_effect() -> void:
	var city := _city()
	var events: Array = []
	city.city_event.connect(func(t: String) -> void: events.append(t))
	var def := BeatSheet.beat(9)
	city.apply_beat_effect(def["city"])
	check(is_equal_approx(float(city.districts["the_stacks"]["stability"]), 80.0 + float(def["city"]["stability"])), "the Stacks drop by the sheet's number")
	check(is_equal_approx(float(city.districts["precinct_row"]["stability"]), 80.0), "other zones keep theirs")
	city.apply_beat_effect({"stability": -500.0, "zones": ["the_stacks"]})
	check(float(city.districts["the_stacks"]["stability"]) == 0.0, "clamped at 0")
	city.apply_beat_effect({"stability": -5.0, "zones": ["nowhere"]})
	check(city.districts.size() == 5 and not city.districts.has("nowhere"), "an unknown zone is skipped")
	city.apply_beat_effect(BeatSheet.beat(3)["city"])
	check(is_equal_approx(float(city.districts["precinct_row"]["stability"]), 78.0), "no zone list: every record")
	city.apply_beat_effect({})
	check(events.is_empty(), "no city_event (%s)" % [events])
	city.free()


func test_city_panic_floor() -> void:
	var city := _city()
	for id in city.districts:
		city.districts[id]["panic"] = 5.0
	city.raise_panic_floor(CaseFlow.WRONG_PANIC_STEP)
	check(city.panic_floor == 15.0, "the floor is 15")
	for id in city.districts:
		check(float(city.districts[id]["panic"]) == 15.0, "%s panic lifted to the floor" % id)
		city.districts[id]["panic"] = 0.0
	city.advance(LivingCity.TURN_SECONDS)
	for id in city.districts:
		check(float(city.districts[id]["panic"]) >= 15.0, "%s never under the floor after a turn" % id)
	var saved := city.to_save()
	var back := _city()
	back.apply_save(JSON.parse_string(JSON.stringify(saved)))
	check(back.panic_floor == 15.0, "the floor survives a save")
	back.raise_panic_floor(100.0)
	check(back.panic_floor == LivingCity.PANIC_FLOOR_MAX and back.panic_floor == 60.0, "clamped at 60")
	var old := _city()
	old.apply_save({"turn": 3, "districts": {}})
	check(old.panic_floor == 0.0, "an old save has no floor")
	city.free()
	back.free()
	old.free()


func _region_zones_at(region: Region, beat: int) -> Array:
	var out: Array = []
	for z in BeatSheet.open_at(beat):
		if region.has_zone(String(z)):
			out.append(String(z))
	return out


func test_beat_gate_region_beat() -> void:
	var story := _bound_story()
	check(BeatGate.region_beat(story, false) == Region.OPEN_ALL, "not gated: OPEN_ALL")
	check(BeatGate.region_beat(story, true) == 1, "gated: the beat")
	story.flags["ungated"] = true
	check(BeatGate.region_beat(story, true) == Region.OPEN_ALL, "ungated: OPEN_ALL")
	story.flags.erase("ungated")
	var slice := StoryDirector.new()
	slice.generate(SEED, DistrictData.DOWNTOWN, 1)
	check(BeatGate.region_beat(slice, true) == Region.OPEN_ALL and BeatGate.region_beat(null, true) == Region.OPEN_ALL, "no case: OPEN_ALL")
	var region: Region = story.world.region
	check(region.open_zones().size() == 5, "built open")
	var changed := BeatGate.sync(region, story, true)
	check(region.open_zones() == ["precinct_row"], "beat 1: only the Row (%s)" % [region.open_zones()])
	check(not changed.is_empty() and BeatGate.sync(region, story, true).is_empty(), "sync reports the change once")
	BeatGate.sync(region, story, false)
	check(region.open_zones().size() == 5, "ungated again: all open")
	check(BeatGate.sync(null, story, true).is_empty(), "no region: nothing")
	story.free()
	slice.free()


func test_beat_gate_follows_the_case() -> void:
	var story := _bound_story()
	var region: Region = story.world.region
	BeatGate.sync(region, story, true)
	var seen := {1: region.open_zones() == _region_zones_at(region, 1)}
	story.beat_changed.connect(func(b: int) -> void:
		BeatGate.sync(region, story, true)
		seen[b] = region.open_zones() == _region_zones_at(region, b))
	_story_at_finale(story)
	var acc := story.accuse(String(story.state.viable(story.case)[0]), {})
	check(not acc.is_empty() and story.state.beat == 15, "the case reaches beat 15")
	for b in range(1, 16):
		check(bool(seen.get(b, false)), "beat %d: the open zones are the sheet's" % b)
	story.free()


func test_beat_gate_eject() -> void:
	var region := Region.downtown(11)
	var open := region.open_zones()
	check(not open.has("helix_plaza"), "beat 11: the Plaza is shut")
	var plaza := region.zone_rect("helix_plaza")
	var inside := Vector2.ZERO
	for y in range(plaza.position.y + plaza.size.y / 2, plaza.end.y):
		var c := Vector2i(plaza.position.x + plaza.size.x / 2, y)
		if region.grid.is_walkable(c):
			inside = Iso.cell_center(c)
			break
	var out := BeatGate.eject(region, inside)
	check(region.grid.is_walkable(Iso.cell_of(out)) and open.has(region.zone_at(Iso.cell_of(out))), "out of the Plaza onto an open walkable cell (%s)" % [out])
	var g: Rect2i = region.gate("row_plaza")["cells"]
	var gate_pos := Iso.cell_center(g.position)
	check(not region.grid.is_walkable(g.position), "the closed gate cell is blocked")
	out = BeatGate.eject(region, gate_pos)
	check(out != gate_pos and region.grid.is_walkable(Iso.cell_of(out)) and open.has(region.zone_at(Iso.cell_of(out))), "off the shut gate (%s)" % [out])
	check(out.distance_to(gate_pos) < 4.0, "to a near cell (%.1f)" % out.distance_to(gate_pos))
	var spawn := Iso.cell_center(region.player_spawn())
	check(BeatGate.eject(region, spawn + Vector2(0.2, -0.1)) == spawn + Vector2(0.2, -0.1), "already fine: unchanged")
	var size := region.size()
	for i in 20:
		var p := Vector2(float(posmod(hash("x%d" % i), size.x)) + 0.5, float(posmod(hash("y%d" % i), size.y)) + 0.5)
		var q := BeatGate.eject(region, p)
		check(region.grid.is_walkable(Iso.cell_of(q)), "sample %d never ends inside a wall (%s -> %s)" % [i, p, q])


func test_pending_beats_run_once() -> void:
	check(CaseFlow.pending_beats({}, 3) == [1, 2, 3] and CaseFlow.pending_beats({"beats_applied": 3}, 3).is_empty(), "pending_beats")
	var story := _bound_story()
	_story_played_to(story, 9)
	var beat := story.state.beat
	check(beat >= 9, "at beat 9 or past (%d)" % beat)
	var city := _city()
	var ran := BeatGate.run_pending(story, city)
	check(ran == range(1, beat + 1), "runs 1 to %d in order (%s)" % [beat, ran])
	check(int(story.flags["beats_applied"]) == beat, "beats_applied")
	check(story.flags["gates"] == ["gate:the_stacks:open"], "the Stacks gate fact is stored (%s)" % [story.flags.get("gates")])
	var want := 80.0
	for n in ran:
		var eff: Dictionary = BeatSheet.beat(int(n))["city"]
		if not eff.has("zones") or (eff["zones"] as Array).has("the_stacks"):
			want += float(eff.get("stability", 0.0))
	check(want < 80.0 - 12.0 and is_equal_approx(float(city.districts["the_stacks"]["stability"]), want), "each beat hit the Stacks once (%.1f)" % want)
	check(BeatGate.run_pending(story, city).is_empty(), "a second call runs none")
	check(not bool(story.flags.get("varga_out", false)), "Varga is not out yet")
	var back := _bound_story()
	back.apply_save(JSON.parse_string(JSON.stringify(story.to_save())))
	BeatGate.after_load(back, story.to_save())
	check(BeatGate.run_pending(back, null).is_empty(), "after a save and load: none")
	_story_played_to(story, 11)
	BeatGate.run_pending(story, null)
	check(bool(story.flags.get("varga_out", false)), "beat 11 takes Varga out")
	story.free()
	back.free()
	city.free()


func test_old_save_stays_ungated() -> void:
	var story := _bound_story()
	var region: Region = story.world.region
	var old := {"beat": 0, "collected": ["ev_0"]}
	story.apply_save(old)
	BeatGate.after_load(story, old)
	check(bool(story.flags.get("ungated", false)), "a beat-0 save is ungated")
	BeatGate.sync(region, story, true)
	check(region.open_zones().size() == 5, "every gate open")
	var again := _bound_story()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	again.apply_save(saved)
	BeatGate.after_load(again, saved)
	BeatGate.sync(again.world.region, again, true)
	check(again.world.region.open_zones().size() == 5, "saved and loaded again: still open")
	var newer := _bound_story()
	var gated_save := {"beat": 1, "collected": [], "facts": []}
	newer.apply_save(gated_save)
	BeatGate.after_load(newer, gated_save)
	BeatGate.sync(newer.world.region, newer, true)
	check(newer.world.region.open_zones() == ["precinct_row"], "a save with a real beat stays gated")
	story.free()
	again.free()
	newer.free()


func test_gating_keeps_rosters() -> void:
	var a := make_region_world(SEED, 1)
	var b := make_region_world(SEED)
	var sig := func(c: CombatSystem) -> String:
		var out: Array = []
		for e in c.enemies:
			out.append([e["id"], e["pos"].x, e["pos"].y, e["home"].x, e["home"].y])
		return JSON.stringify(out)
	check(sig.call(a["combat"]) == sig.call(b["combat"]), "beat 1 and OPEN_ALL give the same enemies")
	a["story"].free()
	b["story"].free()


func _accuse_run(replay: Dictionary = {}) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	_story_at_finale(story)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	var inputs: Array = []
	for i in 30:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true, "gated": true}
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	var open_at_start: Array = w["region"].open_zones()
	var res := ""
	var t := 0
	while res == "" and t < 40:
		res = runner.tick()
		t += 1
		if t == 5 and replay.is_empty():
			check(runner.story_command("accuse", CaseFlow.pack_accusation("lin", CaseFlow.best_links(story.case, story.state, "lin"))), "the accusation is applied")
	var out := {"hash": runner.state_hash(), "flags": story.flags.duplicate(true), "replay": runner.result()["replay"],
		"open_at_start": open_at_start, "open": w["region"].open_zones(), "beat": story.state.beat, "gated": runner.gated}
	story.free()
	return out


func test_accuse_command_replays() -> void:
	var a := _accuse_run()
	check(a["gated"] and a["open_at_start"] == _region_zones_at(Region.downtown(), 14), "the gated runner put the gates at beat 14 (%s)" % [a["open_at_start"]])
	check(a["beat"] == 15 and a["flags"]["accusation"]["outcome"] == "proven", "the result carries the outcome (%s)" % [a["flags"].get("accusation")])
	check(int(a["flags"]["beats_applied"]) == 15, "beat 15's effect ran (%s)" % [a["flags"]])
	var rows: Array = a["replay"]["story"]
	check(rows.size() == 1 and rows[0][1] == "accuse", "the command was recorded (%s)" % [rows])
	check(bool(a["replay"].get("gated", false)), "the replay says it was gated")
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _accuse_run(replay)
	check(b["gated"] and b["hash"] == a["hash"] and b["flags"] == a["flags"], "played back: same hash and flags")
	var plain := BotRunner.new()
	check(not plain.gated, "gating defaults to off")


func test_accusation_screen_flow() -> void:
	var story := _bound_story()
	_story_at_finale(story)
	var cast := _cast()
	var names := {}
	for id in CaseData.SUSPECTS:
		names[id] = CaseText.person_name(cast, id)
	var screen := AccusationScreen.new()
	var got: Array = []
	var closed := [0]
	screen.confirmed.connect(func(s: String, l: Dictionary) -> void: got.append([s, l]))
	screen.cancelled.connect(func() -> void: closed[0] += 1)
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var fits := func() -> bool:
		var size := CasePanel.panel_size(screen.content(), SettingsStore.TEXT_SCALE_MAX, true)
		return size.x <= room.x and size.y <= room.y
	screen.open(story.case, story.state, names, 1.0)
	check(screen.is_open() and screen.step == 0 and screen.index == 0, "opens on who, cursor on the first row")
	var rows: Array = screen.content()["rows"]
	check(rows.size() == 5 and rows[0] == names["kade"] and rows[1] == names["lin"], "suspects in CaseData order (%s)" % [rows])
	check(fits.call(), "step 0 fits at the largest text size")
	screen.handle_action("ui_down")
	screen.handle_action("ui_accept")
	check(screen.step == 1 and screen.suspect == "lin", "Lin picked")
	var best := CaseFlow.best_links(story.case, story.state, "lin")
	for i in 3:
		var pillar := String(CaseFlow.PILLARS[i])
		var offers := CaseFlow.offerable(story.case, story.state, pillar)
		check(screen.content()["rows"].size() == offers.size() + 1 and screen.content()["rows"].back() == AccusationScreen.LEAVE_EMPTY,
			"%s: the offer list and Leave it empty" % pillar)
		check(fits.call(), "%s step fits" % pillar)
		screen.select_row(offers.find(best[pillar]))
		screen.handle_action("ui_accept")
	check(screen.step == 4 and screen.content()["rows"] == [AccusationScreen.SAY_IT, AccusationScreen.NOT_YET], "the confirm")
	check(String(screen.content()["body"]).begins_with(AccusationScreen.CONFIRM_BODY) and fits.call(), "the warning shows and fits")
	screen.handle_action("ui_cancel")
	check(screen.step == 3 and screen.index == CaseFlow.offerable(story.case, story.state, "motive").find(best["motive"]), "cancel steps back to the row it left")
	screen.handle_action("ui_accept")
	screen.handle_action("ui_accept")
	check(got.size() == 1 and got[0][0] == "lin" and got[0][1] == best, "confirmed once with those ids (%s)" % [got])
	check(not screen.is_open(), "the screen closes")
	screen.open(story.case, story.state, names, 1.0)
	screen.handle_action("ui_accept")
	screen.handle_action("ui_cancel")
	check(screen.step == 0 and closed[0] == 0, "back to who")
	screen.handle_action("ui_cancel")
	check(closed[0] == 1 and not screen.is_open(), "cancel at step 0 closes")
	# An empty list says so.
	var early := _bound_story()
	_story_played_to(early, 4)
	screen.open(early.case, early.state, names, 1.0)
	screen.handle_action("ui_accept")
	screen.handle_action("ui_accept")
	screen.handle_action("ui_accept")
	check(screen.step == 3 and String(screen.content()["body"]).contains(AccusationScreen.EMPTY_LIST)
		and screen.content()["rows"] == [AccusationScreen.LEAVE_EMPTY], "nothing to offer: the line and one row (%s)" % [screen.content()])
	screen.free()
	story.free()
	early.free()


func test_launch_args_story_gated() -> void:
	check(LaunchArgs.story_gated({}), "a plain run is gated")
	check(LaunchArgs.story_gated({"seed": "X", "load": true}), "seed and load stay gated")
	check(not LaunchArgs.story_gated({"fixture": "at:plaza_gate"}), "a fixture is not")
	check(not LaunchArgs.story_gated({"beat": "9"}), "--beat is not")
	check(not LaunchArgs.story_gated({"bot": true}), "--bot is not")
	check(LaunchArgs.story_gated({"bot": true, "bot-case": true}), "--bot --bot-case is")
	check(not LaunchArgs.story_gated({"replay": "x.json"}), "--replay leaves it to the replay header")
	check(LaunchArgs.beat_arg({"beat": "9"}) == 9 and LaunchArgs.beat_arg({"beat": "all"}) == Region.OPEN_ALL
		and LaunchArgs.beat_arg({"beat": true}) == Region.OPEN_ALL, "--beat=N and --beat=all")


func test_named_answer_plays() -> void:
	var lines := {}
	for who in ["lin", "kade"]:
		var g := PresentGame.new()
		g.story = _bound_story()
		_story_at_finale(g.story)
		check(not g.story.accuse(who, {}).is_empty(), "%s named" % who)
		var screen := DialogueScreen.new()
		var closed := [0]
		screen.closed.connect(func() -> void: closed[0] += 1)
		check(screen.open_node(who, g, "named") and screen.is_open(), "%s answers" % who)
		lines[who] = String(screen.shown()["body"])
		var guard := 0
		while screen.is_open() and guard < 10:
			screen.handle_action("ui_accept")
			guard += 1
		check(closed[0] == 1 and not screen.is_open(), "%s: the answer ends and closes" % who)
		var none := DialogueScreen.new()
		none.dir = NO_DIALOGUE
		check(not none.open_node(who, g, "named"), "%s: with no file there is no answer (the epilogue opens directly)" % who)
		check(not screen.open_node(who, g, "no_such_node"), "%s: a missing node is no answer" % who)
		screen.free()
		none.free()
		g.story.free()
	var file := Dialogue.load_file("lin")
	var first_guilty := ""
	for l in file["nodes"]["named"]["lines"]:
		if Array(l.get("when", [])).has("guilty"):
			first_guilty = Dialogue.render(String(l["text"]), _cast())
			break
	check(lines["lin"] == first_guilty, "Lin's first guilty line (%s)" % lines["lin"])
	var kade := Dialogue.load_file("kade")
	var first_innocent := ""
	for l in kade["nodes"]["named"]["lines"]:
		if Array(l.get("when", [])).has("innocent"):
			first_innocent = Dialogue.render(String(l["text"]), _cast())
			break
	check(lines["kade"] == first_innocent, "Kade's first innocent line (%s)" % lines["kade"])


func test_hud_objective_follows_the_beat() -> void:
	var story := _bound_story()
	check(Hud.objective_text(story).begins_with(CaseText.beat("opening_image")["objective"]), "beat 1's objective (%s)" % Hud.objective_text(story))
	_story_played_to(story, 9)
	var id := String(BeatSheet.beat(story.state.beat)["id"])
	check(Hud.objective_text(story).begins_with(CaseText.beat(id)["objective"]) and Hud.objective_text(story).contains("Evidence"), "the beat's objective and the count")
	_story_at_finale(story)
	story.accuse("kade", {})
	check(Hud.objective_text(story) == "Case closed.", "closed")
	var slice := StoryDirector.new()
	slice.generate(SEED, DistrictData.DOWNTOWN, 1)
	check(Hud.objective_text(slice).begins_with("Case: the murder of Dr. Elara Voss"), "the slice keeps its line")
	story.free()
	slice.free()


func test_beat_card() -> void:
	var card := BeatCard.new()
	var text := CaseText.beat(String(BeatSheet.beat(9)["id"]))
	card.show_beat(text["title"], text["card"])
	check(card.is_open() and text["title"] == "The Seam", "the card shows the beat's title")
	check(is_equal_approx(card.time_left(), BeatCard.SHOW_SECONDS), "for five seconds")
	card._process(2.0)
	check(card.is_open() and card.modulate.a == 1.0, "whole until the last second")
	card._process(2.5)
	check(card.is_open() and card.modulate.a < 1.0, "then it fades")
	card._process(1.0)
	check(not card.is_open(), "gone after five seconds")
	card.reduced_motion = true
	card.show_beat("x", "y")
	card._process(4.5)
	check(card.is_open() and card.modulate.a == 1.0, "reduced motion: no fade")
	card.handle_action("ui_accept")
	check(not card.is_open(), "accept dismisses it")
	var size := CasePanel.panel_size({"title": text["title"], "body": text["card"], "rows": [], "hints": []}, SettingsStore.TEXT_SCALE_MAX, true)
	check(size.y + BeatCard.top_for(SettingsStore.TEXT_SCALE_MAX) < (Hud.layout(SettingsStore.TEXT_SCALE_MAX)["lesson"] as Rect2).position.y, "fits above the lesson strip at the largest text size (M4-2: top_for)")
	card.free()


# --- M2-11: Story-mode detection hints ---------------------------------------------

func test_hints_enabled_by_difficulty() -> void:
	check(CaseHints.enabled("story"), "story shows hints")
	check(not CaseHints.enabled("normal") and not CaseHints.enabled("hard"), "normal and hard do not")
	check(not CaseHints.enabled("") and not CaseHints.enabled("easy"), "an unknown id does not")
	for id in CombatData.DIFFICULTY_ORDER:
		check(CaseHints.enabled(id) == bool(CombatData.DIFFICULTY[id]["hints"]), "%s follows CombatData's hints flag" % id)


## Found ids of the case in case order.
func _found_ids(case: Dictionary, st: CaseState) -> Array:
	var out: Array = []
	for c in BoardLogic.found_clues(case, st):
		out.append(String(c["id"]))
	return out


func test_link_nudge_basics() -> void:
	var case := _case()
	var st := _case_played_to(case, 9)
	var a := ""
	var b := ""
	var x := ""
	var y := ""
	var ids := _found_ids(case, st)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var p := String(ids[i])
			var q := String(ids[j])
			if a == "" and BoardLogic.link_holds(case, p, q):
				a = p
				b = q
			if x == "" and not BoardLogic.link_holds(case, p, q):
				x = p
				y = q
	check(a != "" and x != "", "beat 9 has a pair that holds and one that does not (%s+%s, %s+%s)" % [a, b, x, y])
	check(CaseHints.link_nudge(case, st, [a, b], []) == [a, b], "two linkable cards: the pair (%s)" % [CaseHints.link_nudge(case, st, [a, b], [])])
	check(CaseHints.link_nudge(case, st, [a, b], [BoardLogic._pair(a, b)]).is_empty(), "once linked: nothing")
	check(CaseHints.link_nudge(case, st, [a], []).is_empty(), "one card: nothing")
	check(CaseHints.link_nudge(case, st, [x, y], []).is_empty(), "two cards that do not belong together: nothing")
	check(CaseHints.link_nudge(case, st, [a, a], []).is_empty(), "the same card twice: nothing")
	check(CaseHints.link_nudge({}, st, [a, b], []).is_empty() and CaseHints.link_nudge(case, null, [a, b], []).is_empty(), "no case or no state: nothing")


func test_link_nudge_only_found_and_placed() -> void:
	var case := _case()
	var st := _case_played_to(case, 9)
	var unfound := ""
	for c in case["clues"]:
		if not st.found.has(c["id"]):
			unfound = String(c["id"])
			break
	var ids := _found_ids(case, st)
	var with_unfound: Array = [unfound]
	with_unfound.append_array(ids)
	var r := CaseHints.link_nudge(case, st, with_unfound, [])
	check(not r.is_empty() and not r.has(unfound), "an unfound id on the board is never returned (%s, %s)" % [unfound, r])
	# Only the first found card placed: any pair would need a card that is not on the board.
	var only: Array = [ids[0], unfound]
	check(CaseHints.link_nudge(case, st, only, []).is_empty(), "a found clue that is not placed is never returned")
	var bad: Array = []
	var nudges := 0
	for i in 30:
		var c := _case("NUDGE-%d" % i)
		for beat in [8, 10, 13]:
			var s := _case_played_to(c, beat)
			var placed := _found_ids(c, s)
			var p := CaseHints.link_nudge(c, s, placed, [])
			if p.is_empty():
				continue
			nudges += 1
			if p.size() != 2 or not s.found.has(p[0]) or not s.found.has(p[1]) \
					or not BoardLogic.can_link(c, s, p[0], p[1]) or not BoardLogic.link_holds(c, p[0], p[1]):
				bad.append("%s@%d %s" % [c["seed"], beat, p])
	check(bad.is_empty() and nudges > 0, "30 seeds at beats 8, 10, 13: every nudge is two found cards that link and hold (%d nudges; %s)" % [nudges, bad])


func test_link_nudge_is_stable() -> void:
	var case := _case()
	var st := _case_played_to(case, 10)
	var placed := _found_ids(case, st)
	placed.reverse()
	var first := CaseHints.link_nudge(case, st, placed, [])
	check(first.size() == 2, "a nudge at beat 10 (%s)" % [first])
	var same := true
	for i in 5:
		same = same and CaseHints.link_nudge(case, st, placed, []) == first
	check(same, "the same board gives the same pair every call")
	# The later card first, then the earlier: the pair is placed[0] with the first card after it that links.
	check(placed.find(first[0]) < placed.find(first[1]), "returned in placed order")
	var back := CaseState.new()
	back.apply_save(case, JSON.parse_string(JSON.stringify(st.to_save())))
	check(CaseHints.link_nudge(case, back, placed, []) == first, "and after a save round trip")
	var links: Array = [BoardLogic._pair(first[0], first[1])]
	var next := CaseHints.link_nudge(case, st, placed, links)
	check(next != first and (next.is_empty() or next.size() == 2), "linking it moves the nudge on (%s)" % [next])


func test_weak_pillar_waits_for_three() -> void:
	var case := _case()
	var st := _case_played_to(case, 8)
	for n in 3:
		check(CaseHints.weak_pillar(case, st, "okafor", n) == "", "%d failed checks: no hint" % n)
	check(CaseHints.weak_pillar(case, st, "okafor", 3) != "", "three: a pillar")
	check(CaseHints.weak_pillar(case, st, "okafor", 4) == CaseHints.weak_pillar(case, st, "okafor", 3), "four: the same pillar")
	check(CaseHints.pillar_key("means") == "pillar_means" and CaseHints.pillar_key("cleared") == "pillar_cleared", "pillar_key")
	check(CaseHints.pillar_key("") == "" and CaseHints.pillar_key("truth") == "", "pillar_key of nothing is empty")
	for p in CaseHints.PILLAR_ORDER:
		check(CaseText.hint(CaseHints.pillar_key(p)) != "", "pillar %s has a line" % p)


func test_weak_pillar_follows_known_facts() -> void:
	var case := _case()
	var rows := [[8, "okafor", "means"], [9, "okafor", "cleared"], [13, "lin", "means"], [14, "lin", ""],
		[13, "kade", "cleared"]]
	for r in rows:
		var st := _case_played_to(case, int(r[0]))
		var got := CaseHints.weak_pillar(case, st, String(r[1]), 3)
		check(got == String(r[2]), "beat %d about %s: '%s' (got '%s', deduce %s)" % [r[0], r[1], r[2], got, st.deduce(case)[r[1]]])
	check(CaseHints.weak_pillar(case, _case_played_to(case, 14), "voss", 3) == "", "an unknown id: nothing")
	check(CaseHints.weak_pillar(case, null, "lin", 3) == "", "no state: nothing")


func test_weak_pillar_matches_deduce() -> void:
	var bad: Array = []
	for i in 30:
		var case := _case("PILLAR-%d" % i)
		for beat in range(8, 15):
			var st := _case_played_to(case, beat)
			var d: Dictionary = st.deduce(case)
			for s in CaseData.SUSPECTS:
				var p := CaseHints.weak_pillar(case, st, s, 3)
				var e: Dictionary = d[s]
				var all_hold: bool = e["means"] and e["opportunity"] and e["motive"] and not e["cleared"]
				if p == "":
					if not all_hold:
						bad.append("%s@%d %s: nothing but %s" % [case["seed"], beat, s, e])
				elif p == "cleared":
					if not e["cleared"]:
						bad.append("%s@%d %s: cleared but %s" % [case["seed"], beat, s, e])
				elif bool(e[p]) or e["cleared"]:
					bad.append("%s@%d %s: %s but %s" % [case["seed"], beat, s, p, e])
	check(bad.is_empty(), "30 seeds, beats 8 to 14, every suspect: the pillar named is one deduce does not support (%s)" % [bad.slice(0, 5)])


func test_contradicted_lines_gate() -> void:
	var case := _case()
	var seen := 0
	for beat in [4, 8, 13]:
		var st := _interview_state(case, beat)
		for s in CaseData.SUSPECTS:
			check(CaseHints.contradicted_lines(case, st, s, false).is_empty(), "hints off: nothing for %s at %d" % [s, beat])
			var want := Interview.contradicting(case, st, s)
			seen += want.size()
			check(CaseHints.contradicted_lines(case, st, s, true) == want, "hints on: Interview.contradicting for %s at %d" % [s, beat])
	check(seen >= 2, "the three beats hold something to mark (%d)" % seen)
	var caught := _case_played_to(case, 9)
	check(CaseHints.contradicted_lines(case, caught, "okafor", true).is_empty(), "a lie already caught is never marked")


func test_failed_checks_saved() -> void:
	var story := _bound_story()
	_story_played_to(story, 11)
	for i in 3:
		story.board_command("theory", "okafor|||")
	check(int(story.board["failed"]) == 3, "three failed checks on Okafor (%d)" % int(story.board["failed"]))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	var back := _bound_story()
	back.apply_save(saved)
	check(int(back.board["failed"]) == 3, "the count survives a save round trip")
	check(CaseHints.weak_pillar(back.case, back.state, "okafor", int(back.board["failed"])) != "", "and still gives the hint")
	story.board_command("theory", "okafor|||")
	check(int(story.board["failed"]) == 4, "a fourth failure on the same suspect counts on")
	story.board_command("theory", "kade|c_access_second|c_herring_second|c_motive_second")
	check(bool(story.last_check["holds"]) and int(story.board["failed"]) == 0, "a check that holds resets it")
	story.board_command("theory", "kade|||")
	story.board_command("theory", "kade|||")
	check(int(story.board["failed"]) == 2, "two on Kade")
	story.board_command("theory", "rhee|||")
	check(int(story.board["failed"]) == 1, "a change of suspect starts the count again (this failure is the first)")
	story.board_command("theory", "|||")
	story.board_command("theory", "rhee|||")
	check(int(story.board["failed"]) == 2, "a selection with nobody runs no check and is not a change of suspect")
	story.free()
	back.free()


func test_hints_change_nothing() -> void:
	var case := _case()
	var runs: Array = []
	for with_hints in [false, true]:
		var st := CaseState.new()
		var links: Array = []
		var moved := true
		while moved:
			moved = false
			for c in st.available(case):
				if with_hints:
					var placed := _found_ids(case, st)
					var pair := CaseHints.link_nudge(case, st, placed, links)
					if not pair.is_empty():
						links.append(BoardLogic._pair(pair[0], pair[1]))
					for s in CaseData.SUSPECTS:
						CaseHints.weak_pillar(case, st, s, 3)
						CaseHints.contradicted_lines(case, st, s, true)
					CaseHints.enabled("story")
				if st.find(case, c["id"]):
					moved = true
			if st.beat < 14 and st.advance(case):
				moved = true
		runs.append(JSON.stringify(st.to_save()))
	check(runs[0] == runs[1], "the case state is the same with every hint asked at every step")
	# Recorded before M2-11 (Build B 2026-12-09): the canon walk on Story.
	# Re-recorded with M2-9 (Build A 2026-12-10): the bot walks into the precinct
	# and talks instead of the retired "grant" (was 9538 / 3230348178). Re-recorded with M3-7: the bot hacks (was 13923 / 3558462316). Re-recorded with M3-8: the bot picks perks (was 14018 / 4003689684).
	var r := BotRunner.run_headless(SEED, {"generation_version": 2, "difficulty": "story"})
	print("  BOT canon walk difficulty=story: ticks=%d hash=%d" % [int(r["ticks"]), int(r["state_hash"])])
	check(String(r["result"]) == "done" and int(r["state_hash"]) == 1747160469 and int(r["ticks"]) == 14280, "the bot's canon walk on Story keeps its hash (%s, %s)" % [r["ticks"], r["state_hash"]])  # M3-3: every promise breaks (with the slate emptied 14315 / 1012416199 came back, 2026-12-13). M3-10 (was 14091 / 761929489: Hackers and Stalkers, the Lantern's clues inside; M3-9 13974 / 1395214850)


## The board at beat 10 of the Canon Case with nothing linked: Kade's page.
func _hint_board(on: bool) -> Dictionary:
	var story := _bound_story()
	_story_played_to(story, 11)
	var panel := CasePanel.new()
	var screen := BoardScreen.new()
	screen.setup(panel)
	screen.command.connect(func(n: String, arg: String) -> void:
		story.board_command(n, arg)
		screen.refresh(story.board, story.last_check))
	screen.set_hints(on)
	screen.open(story.case, story.state, story.board, _cast(), 1.0, "kade")
	return {"story": story, "panel": panel, "screen": screen}


func test_board_shows_hint_only_on_story() -> void:
	var b := _hint_board(true)
	var story: StoryDirector = b["story"]
	var panel: CasePanel = b["panel"]
	var screen: BoardScreen = b["screen"]
	var pair := screen.nudge()
	check(pair.size() == 2, "a nudge on Kade's page (%s)" % [pair])
	var marked: Array = []
	for i in panel.marked_rows():
		marked.append(String(screen._ids[i]))
	check(marked.has(pair[0]) and marked.has(pair[1]) and marked.size() >= 2, "both cards carry the ring (%s)" % [marked])
	var other := true
	for id in marked:
		other = other and pair.has(id)
	check(other, "and no other card does")
	check(panel.hint_line_shown() == CaseText.hint("link"), "the link line shows (%s)" % panel.hint_line_shown())
	check(not panel.hint_line_shown().contains("Kade") and not panel.hint_line_shown().contains("c_"), "the line names nothing")
	screen.set_hints(false)
	check(panel.marked_rows().is_empty() and panel.hint_line_shown() == "" and screen.nudge().is_empty(), "hints off while open: marks and line gone at once")
	check(screen.mode == "page" and screen.page_id() == "kade", "still on Kade's page")
	screen.set_hints(true)
	check(panel.marked_rows().size() >= 2 and panel.hint_line_shown() != "", "and back on")
	# Linking the pair moves the nudge on.
	story.board_command("link", "%s|%s" % [pair[0], pair[1]])
	screen.refresh(story.board, story.last_check)
	check(screen.nudge() != pair, "once linked, that pair is not nudged again (%s)" % [screen.nudge()])
	# The pillar line: three failed checks on Okafor (no means known at beat 10? deduce decides).
	var want := CaseHints.weak_pillar(story.case, story.state, "okafor", 3)
	screen.open(story.case, story.state, story.board, _cast(), 1.0, "theory")
	for i in 2:
		screen.run_check({"suspect": "okafor"})
		check(panel.hint_line_shown() == "", "failed check %d: no pillar line yet" % (i + 1))
	screen.run_check({"suspect": "okafor"})
	check(want != "" and panel.hint_line_shown() == CaseText.hint(CaseHints.pillar_key(want)), "the third shows the pillar line (%s: %s)" % [want, panel.hint_line_shown()])
	screen.run_check({"suspect": "okafor"})
	check(panel.hint_line_shown() == CaseText.hint(CaseHints.pillar_key(want)), "a fourth shows it again")
	screen.set_hints(false)
	check(screen.mode == "result" and panel.hint_line_shown() == "", "hints off: the result keeps its verdicts, no pillar line")
	var off := _hint_board(false)
	check((off["panel"] as CasePanel).marked_rows().is_empty() and (off["panel"] as CasePanel).hint_line_shown() == "", "Normal: the same board shows neither")
	for d in [b, off]:
		(d["story"] as StoryDirector).free()
		(d["panel"] as CasePanel).free()


func test_interview_mark_on_story() -> void:
	for on in [true, false]:
		var g := _present_game()
		var screen := DialogueScreen.new()
		screen.set_hints(on)
		check(screen.open("okafor", g), "Okafor opens")
		_to_choices(screen)
		check(screen.shown()["choices"] == [DialogueScreen.PRESENT_ROW, DialogueScreen.LEAVE_ROW], "the closing list under his line")
		check(screen.title_marked() == on and screen.hint_line_shown() == (CaseText.hint("interview_mark") if on else ""), "hints %s: his line is marked %s (%s)" % [on, on, screen.hint_line_shown()])
		screen.set_hints(not on)
		check(screen.title_marked() == (not on), "switching while open follows at once")
		screen.set_hints(on)
		screen.index = 0
		screen.handle_action("ui_accept")
		check(screen.shown()["mode"] == "evidence" and screen.title_marked() == on and screen.marked_rows().is_empty(), "the evidence list: his prompt marked, no clue row marked (by what stays the player's move)")
		if on:
			screen.index = Interview.holdings(g.story.case, g.story.state).find("c_herring_first")
			screen.handle_action("ui_accept")
			var guard := 0
			while screen.session != null and guard < 40:
				if not screen.shown()["choices"].is_empty():
					screen.index = screen.shown()["choices"].size() - 1
				screen.handle_action("ui_accept")
				guard += 1
			check(g.story.state.found.has("c_catch_first"), "the lie is caught")
			check(screen.open("okafor", g), "Okafor again")
			check(not screen.title_marked() and screen.hint_line_shown() == "", "once caught, nothing of his is marked")
		g.story.free()
		screen.free()


func test_hint_line_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var font := ThemeDB.fallback_font
	var rows: Array = []
	for i in 12:
		rows.append({"text": "A found clue with a title about as long as titles get, %d" % i, "mark": i < 2})
	for key in ["link", "pillar_cleared", "pillar_opportunity", "pillar_means", "pillar_motive", "interview_mark"]:
		var content := {"tag": BoardScreen.TAG, "title": "Marcus Kade, Helix security chief", "body": "", "rows": rows,
			"hints": [["move", "Pick"], ["accept", "Read"], ["turn", "Page 2 / 7"], ["cancel", "Close"]],
			"hint_line": CaseText.hint(key), "title_mark": true}
		var s := SettingsStore.TEXT_SCALE_MAX
		var size := CasePanel.panel_size(content, s, true)
		var w := font.get_string_size(CaseText.hint(key), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * s)).x
		check(size.x <= room.x and size.y <= room.y and w + (CasePanel.RING_SIZE + CasePanel.RING_GAP) * s < size.x - 2.0 * CasePanel.PAD, "%s fits at the largest text size (%s, line %d)" % [key, size, w])
	var plain := CasePanel.panel_size({"title": "x", "rows": rows, "hints": []}, 1.0, true)
	var with_line := CasePanel.panel_size({"title": "x", "rows": rows, "hints": [], "hint_line": "y"}, 1.0, true)
	check(with_line.y > plain.y, "the hint line is counted in the panel's height")
	check(Palette.BY_NAME.get("HINT") == Palette.HINT, "HINT is a palette name")
	for c in [Palette.RED, Palette.HEALTH, Palette.GREEN, Palette.CYAN, Palette.YELLOW, Palette.MAGENTA]:
		check(not Palette.HINT.is_equal_approx(c), "HINT is its own colour")


func test_pause_note_on_story() -> void:
	# M4-2: the note moved to the Settings page.
	check(SettingsMenu.note_text({"difficulty": "story"}) == CaseText.hint("menu_note"), "Story: the hint note")
	check(SettingsMenu.note_text({"difficulty": "normal"}) == SettingsMenu.NOTE and SettingsMenu.note_text({"difficulty": "hard"}) == SettingsMenu.NOTE, "Normal and Hard: the standing note")
	check(SettingsMenu.note_text({}) == SettingsMenu.NOTE, "no difficulty: the default's note")
	var m := SettingsMenu.new()
	m.open({"difficulty": "normal", "has_case": true})
	check(m.body_shown() == SettingsMenu.NOTE, "the page shows the standing note on Normal (%s)" % m.body_shown())
	var got: Array = []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.handle_action("left")
	check(got == [["difficulty", "story"]] and m.body_shown() == CaseText.hint("menu_note"), "Left to Story: the note changes at once (%s, %s)" % [got, m.body_shown()])
	check(CasePanel.body_fits(SettingsMenu.content_for({"difficulty": "story"}, true), SettingsStore.TEXT_SCALE_MAX), "it fits")
	m.free()


# --- M3-6: New Game flow ---------------------------------------------------------

func _title_open(save_info: Dictionary, offer: String = "EMBER-QUAY-41", check_fn = null) -> TitleScreen:
	var t := TitleScreen.new()
	var fn: Callable = check_fn if check_fn != null else func(_s: String) -> bool: return true
	t.open(save_info, offer, fn)
	return t


func _title_record(t: TitleScreen) -> Array:
	var got: Array = []
	t.continue_requested.connect(func(): got.append("continue"))
	t.canon_requested.connect(func(): got.append("canon"))
	t.new_case_requested.connect(func(s): got.append("new:" + String(s)))
	t.quit_requested.connect(func(): got.append("quit"))
	return got


func test_new_game_seed_roundtrip() -> void:
	var bad := 0
	for f in NewGame.FIRST.size():
		for s in NewGame.SECOND.size():
			for n in [0, 7, 99]:
				var parts := {"first": f, "second": s, "number": n}
				var text := NewGame.seed_text(parts)
				if NewGame.parse(text) != parts or text.get_slice("-", 2).length() != 2:
					bad += 1
	check(bad == 0, "every pair round-trips with numbers 0, 7, 99 (%d bad)" % bad)
	check(NewGame.seed_text({"first": 8, "second": 23, "number": 7}) == "EMBER-QUAY-07", "numbers are two digits")
	check(NewGame.seed_text({"first": 40, "second": -1, "number": 141}) == "EMBER-ZENITH-41", "indices wrap")
	for t in ["HELIX-ALPHA-2049", "", "EMBER-QUAY", "EMBER-QUAY-100", "ember-quay-41", "EMBER-NOPE-41"]:
		check(NewGame.parse(t).is_empty(), "parse(%s) is {}" % t)


func test_new_game_words() -> void:
	var cast := StoryDirector.load_cast()
	var banned := {"HELIX": true}
	for group in ["core", "side"]:
		for p in cast.get(group, []):
			banned[String(p.get("id", "")).to_upper()] = true
			for w in String(p.get("name", "")).split(" "):
				banned[w.to_upper()] = true
	for k in CaseData.PLACES.keys():
		banned[String(k).to_upper()] = true
	for list in [NewGame.FIRST, NewGame.SECOND]:
		var seen := {}
		for w in list:
			var ok: bool = w == w.to_upper() and w.length() >= 3 and w.length() <= 7 and not seen.has(w)
			check(ok, "%s: upper case, 3 to 7 letters, distinct" % w)
			seen[w] = true
			check(not banned.has(w), "%s is not a cast name, place id or HELIX" % w)
		check(list.size() == 32 and seen.size() == 32, "32 distinct words")
	for w in NewGame.FIRST:
		check(not NewGame.SECOND.has(w), "%s is in one list only" % w)
	var canon := NewGame.canon_seed(cast)
	check(canon != "" and NewGame.parse(canon).is_empty(), "no seed the lists can make is the canon seed")


func test_new_game_seed_from() -> void:
	check(NewGame.seed_from(123456) == NewGame.seed_from(123456), "same integer, same seed")
	var seen := {}
	var all_parse := true
	for i in 1000:
		var s := NewGame.seed_from(5000000 + i)
		seen[s] = true
		all_parse = all_parse and not NewGame.parse(s).is_empty()
	check(seen.size() >= 900, "1000 integers give at least 900 seeds (%d)" % seen.size())
	for n in [-1, -32, -1025, -9223372036854775807]:
		check(not NewGame.parse(NewGame.seed_from(n)).is_empty(), "negative %d gives a seed" % n)
	check(all_parse, "every result parses")


func test_new_game_step_wraps() -> void:
	var size := {"first": 32, "second": 32, "number": 100}
	for slot in NewGame.SLOTS:
		var low := {"first": 0, "second": 0, "number": 0}
		var down := NewGame.step(low, slot, -1)
		check(int(down[slot]) == int(size[slot]) - 1, "%s wraps down" % slot)
		var high := low.duplicate()
		high[slot] = int(size[slot]) - 1
		check(int(NewGame.step(high, slot, 1)[slot]) == 0, "%s wraps up" % slot)
		var mid := {"first": 5, "second": 6, "number": 7}
		var moved := NewGame.step(mid, slot, 1)
		for other in NewGame.SLOTS:
			if other != slot:
				check(moved[other] == mid[other], "step on %s leaves %s" % [slot, other])
		check(int(moved[slot]) == int(mid[slot]) + 1, "step on %s moves it by one" % slot)


func test_new_game_playable() -> void:
	var cast := StoryDirector.load_cast()
	var counts: Dictionary = Region.downtown().as_district()["site_counts"]
	var bad: Array = []
	for i in 40:
		var s := NewGame.seed_from(i * 7919)
		var case := CaseGenerator.generate(s, cast, counts)
		if not NewGame.playable(s, cast, counts) or String(case.get("mode", "")) != "new":
			bad.append(s)
	check(bad.is_empty(), "40 offered seeds are playable New Cases (%s)" % [bad])
	check(not NewGame.playable(NewGame.canon_seed(cast), cast, counts), "the canon seed is not a New Case")
	check(not NewGame.playable("EMBER-QUAY-41", {}, counts), "a broken cast file starts nothing")


func test_new_game_labels() -> void:
	var cast := StoryDirector.load_cast()
	var canon := NewGame.canon_seed(cast)
	check(NewGame.case_label(canon, cast) == "Canon Case", "the canon label")
	check(NewGame.case_label("EMBER-QUAY-41", cast) == "New Case  EMBER-QUAY-41", "a New Case label, two spaces")
	check(NewGame.mode_for(canon, cast) == "canon" and NewGame.mode_for("EMBER-QUAY-41", cast) == "new", "save modes")


func test_launch_args_wants_title() -> void:
	check(LaunchArgs.wants_title({}), "a plain launch shows the title")
	for key in ["fixture", "screenshot", "capture", "perf", "bot", "replay", "seed", "load", "gen", "beat", "bot-sweep"]:
		check(not LaunchArgs.wants_title({key: "x"}), "--%s starts in the world" % key)
	check(LaunchArgs.wants_title({"quality": "deck", "difficulty": "story"}), "run settings still show the title")


func test_title_rows() -> void:
	var parts := NewGame.parse("EMBER-QUAY-41")
	check(not String(TitleScreen.rows_for("root", {}, parts, "")[0]).begins_with("Continue"), "no save, no Continue row")
	check(TitleScreen.rows_for("root", {"label": "Canon Case"}, parts, "")[0] == "Continue  Canon Case", "with a save Continue leads")
	check(TitleScreen.rows_for("root", {}, parts, "") == ["Canon Case", "New Case", "Settings", "Quit"], "the root rows (M4-2: Settings)")
	check(TitleScreen.rows_for("new", {}, parts, "")[0] == "Start  EMBER-QUAY-41", "New Case shows the offered seed")
	check(TitleScreen.rows_for("seed", {}, parts, "") == ["First   < EMBER >", "Second   < QUAY >", "Number   < 41 >", "Use this seed"], "the three parts between < and >")
	check(TitleScreen.rows_for("confirm", {}, parts, "new") == ["Start", "Not yet"], "the confirm rows")


func test_title_flow_no_save() -> void:
	var t := _title_open({})
	var got := _title_record(t)
	check(t.mode == "root" and t.index == 0 and t.rows_shown()[0] == "Canon Case", "opens on the root, cursor on the first row")
	t.select_row(TitleScreen.row_ids("root", {}).find("canon"))
	t.handle_action("ui_accept")
	check(got == ["canon"], "Canon Case asks for the canon case once (%s)" % [got])
	got.clear()
	t.open({}, "EMBER-QUAY-41", func(_s): return true)
	t.select_row(TitleScreen.row_ids("root", {}).find("new"))
	t.handle_action("ui_accept")
	check(t.mode == "new" and t.body_shown() == TitleScreen.NEW_BODY, "New Case opens its page")
	t.handle_action("ui_accept")
	check(got == ["new:EMBER-QUAY-41"], "Start asks for the offered seed and nothing else (%s)" % [got])
	t.free()


func test_title_flow_with_save() -> void:
	var save := {"label": "Canon Case"}
	var t := _title_open(save)
	var got := _title_record(t)
	t.select_row(TitleScreen.row_ids("root", save).find("canon"))
	t.handle_action("accept")
	check(t.mode == "confirm" and t.index == 1 and t.rows_shown()[1] == "Not yet", "Canon Case asks first, cursor on Not yet")
	t.handle_action("accept")
	check(t.mode == "root" and got.is_empty(), "Not yet goes back with no signal")
	t.select_row(TitleScreen.row_ids("root", save).find("canon"))
	t.handle_action("accept")
	t.handle_action("cancel")
	check(t.mode == "root" and got.is_empty(), "cancel goes back with no signal")
	t.select_row(TitleScreen.row_ids("root", save).find("canon"))
	t.handle_action("accept")
	t.handle_action("up")
	t.handle_action("accept")
	check(got == ["canon"], "Start emits the canon case once (%s)" % [got])
	got.clear()
	t.open(save, "EMBER-QUAY-41", func(_s): return true)
	t.select_row(TitleScreen.row_ids("root", save).find("new"))
	t.handle_action("accept")
	t.handle_action("accept")
	check(t.mode == "confirm" and t.index == 1 and got.is_empty(), "New Case Start asks first too")
	t.handle_action("cancel")
	check(t.mode == "new" and got.is_empty(), "and goes back to New Case")
	t.handle_action("accept")
	t.select_row(0)
	t.handle_action("accept")
	check(got == ["new:EMBER-QUAY-41"], "Start emits the seed once (%s)" % [got])
	t.free()


func test_title_seed_edit() -> void:
	var t := _title_open({}, "EMBER-QUAY-00")
	t.select_row(1)
	t.handle_action("accept")
	t.select_row(2)
	t.handle_action("accept")
	check(t.mode == "seed" and t.index == 0, "Set the seed opens on the first part")
	t.handle_action("ui_right")
	check(NewGame.seed_text(t.parts) == "FERRO-QUAY-00", "right on First changes only the first word (%s)" % NewGame.seed_text(t.parts))
	t.select_row(2)
	t.handle_action("left")
	check(NewGame.seed_text(t.parts) == "FERRO-QUAY-99", "left on Number from 00 gives 99")
	check(t.index == 2, "the cursor stays on the row")
	t.select_row(3)
	t.handle_action("accept")
	check(t.mode == "new" and t.rows_shown()[0] == "Start  FERRO-QUAY-99", "Use this seed returns with the edited seed")
	t.select_row(2)
	t.handle_action("accept")
	t.handle_action("right")
	t.handle_action("down")
	t.handle_action("right")
	t.handle_action("cancel")
	check(t.mode == "new" and t.rows_shown()[0] == "Start  FERRO-QUAY-99", "cancel keeps the seed as it was")
	t.free()


func test_title_refuses_unplayable() -> void:
	var t := _title_open({}, "EMBER-QUAY-41", func(s: String) -> bool: return s != "EMBER-QUAY-41")
	var got := _title_record(t)
	t.select_row(1)
	t.handle_action("accept")
	t.handle_action("accept")
	check(got.is_empty() and t.mode == "new" and t.body_shown() == TitleScreen.REFUSED_BODY, "an unplayable seed never starts (%s)" % [got])
	t.select_row(1)
	t.handle_action("accept")
	check(t.offered_seed() != "EMBER-QUAY-41" and t.body_shown() == TitleScreen.NEW_BODY, "Roll another offers a seed the check accepts (%s)" % t.offered_seed())
	var picky := _title_open({}, "EMBER-QUAY-41", func(s: String) -> bool: return s.ends_with("-50"))
	picky.select_row(1)
	picky.handle_action("accept")
	picky.select_row(1)
	picky.handle_action("accept")
	check(picky.offered_seed().ends_with("-50"), "Roll another steps the number until the check passes (%s)" % picky.offered_seed())
	t.free()
	picky.free()


func test_title_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var font := ThemeDB.fallback_font
	var s := SettingsStore.TEXT_SCALE_MAX
	var widest_parts := {"first": NewGame.FIRST.find("YARROW"), "second": NewGame.SECOND.find("CULVERT"), "number": 88}
	for mode in ["root", "new", "seed", "confirm"]:
		for refused in [false, true]:
			var content := TitleScreen.content_for(mode, {"label": "New Case  YARROW-CULVERT-88"}, widest_parts, refused)
			for pad in [false, true]:
				var size := CasePanel.panel_size(content, s, pad)
				check(size.x <= room.x and size.y <= room.y, "%s fits at the largest text size (%s)" % [mode, size])
				var hw := font.get_string_size(CasePanel.hint_text(content["hints"], pad), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * s)).x
				check(hw <= size.x - 2.0 * CasePanel.PAD, "%s hints fit" % mode)
			check(CasePanel.body_fits(content, s), "%s body shows whole" % mode)
			for r in content["rows"]:
				var w := font.get_string_size("> " + String(r), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * s)).x
				check(w <= CasePanel.panel_width(s) - 2.0 * CasePanel.PAD, "row '%s' fits (%d)" % [r, w])


func test_pause_title_row() -> void:
	var i := PauseMenu.ITEMS.find("title")
	check(i == PauseMenu.ITEMS.find("load") + 1 and i == PauseMenu.ITEMS.find("quit") - 1, "Quit to title sits between load and quit")
	var m := PauseMenu.new()
	var got: Array = []
	m.title_requested.connect(func(): got.append("title"))
	m.quit_requested.connect(func(): got.append("quit"))
	m.open({"case_label": "New Case  EMBER-QUAY-41"})
	m.select(i)
	check(m.title_label() == PauseMenu.TITLE_LABEL, "the plain label")
	m.handle_action("accept")
	check(got.is_empty() and m.title_label() == PauseMenu.TITLE_ARMED, "one press changes the label and emits nothing")
	m.handle_action("accept")
	check(got == ["title"], "the second press asks for the title once (%s)" % [got])
	got.clear()
	m.handle_action("accept")
	m.handle_action("up")
	m.handle_action("down")
	check(m.title_label() == PauseMenu.TITLE_LABEL, "moving away resets it")
	m.handle_action("accept")
	check(got.is_empty(), "so one press is not enough again")
	m.handle_action("accept")
	check(got == ["title"], "two presses again")
	check(PauseMenu.case_line("Canon Case") == "Case: Canon Case", "case_line")
	check(m.case_line_shown() == "Case: New Case  EMBER-QUAY-41", "the menu shows the case line (%s)" % m.case_line_shown())
	var font := ThemeDB.fallback_font
	var w := font.get_string_size("> " + PauseMenu.TITLE_ARMED, HORIZONTAL_ALIGNMENT_LEFT, -1, PauseMenu.ROW_SIZE).x
	check(w < 1280.0 - 2.0 * PauseMenu.MARGIN, "the armed label fits (%d)" % w)
	m.free()


func test_started_case_is_the_seeds_case() -> void:
	var district := Region.downtown().as_district()
	var cast := StoryDirector.load_cast()
	var s := NewGame.seed_from(424242)
	var a := StoryDirector.new()
	a.generate(s, district, 2)
	check(String(a.case.get("seed", "")) == s and a.case.get("mode") == "new" and bool(a.case.get("ok", false)), "a started New Case is the seed's case")
	var b := StoryDirector.new()
	b.generate(s, district, 2)
	check(JSON.stringify(a.case) == JSON.stringify(b.case), "the same seed twice gives the same case")
	var c := StoryDirector.new()
	c.generate(NewGame.canon_seed(cast), district, 2)
	check(JSON.stringify(c.case) == JSON.stringify(CaseGenerator.frozen(cast, district["site_counts"])), "the canon seed plays the frozen case")
	var bound := Callable(NewGame, "playable").bind(cast, district["site_counts"])
	check(bool(bound.call(s)) and not bool(bound.call(NewGame.canon_seed(cast))), "the bound check main passes works")


# --- M3-7: the Cyberdeck's Hack ---------------------------------------------------------

## A slice world with only the listed enemies alive: [[role, offset from Clay], ...].
## Clay stands at (14.5, 12.5). Returns the world plus "list" (the enemies in order).
func hack_arena(placements: Array) -> Dictionary:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	c.player["pos"] = Vector2(14.5, 12.5)
	var used := {}
	var list: Array = []
	for pl in placements:
		for e in c.enemies:
			if e["role"] == pl[0] and not used.has(e["id"]):
				used[e["id"]] = true
				e["pos"] = c.player["pos"] + Vector2(pl[1])
				e["home"] = e["pos"]
				list.append(e)
				break
	for e in c.enemies:
		if not used.has(e["id"]):
			c._mark_defeated(e)  # in the ledger too, so a save and load agree
			c.defeated.append(e["id"])
	w["list"] = list
	return w


## Steps until the cast started by a Hack press lands (or 40 ticks). Returns the tick count.
func _cast_hack(c: CombatSystem) -> int:
	var landed := [false]
	var cb := func(_p, _d, kind, _l): if kind == "hack": landed[0] = true
	c.hit_landed.connect(cb)
	c.step({"hack": true})
	var n := 1
	while not landed[0] and n < 40:
		c.step({})
		n += 1
	c.hit_landed.disconnect(cb)
	return n


func test_hack_data_complete() -> void:
	var V: Dictionary = CombatData.VERBS.get("cyberdeck", {})
	for k in ["startup", "active", "recovery", "cooldown", "cost", "damage", "range"]:
		check(V.has(k), "cyberdeck has %s" % k)
	var S := CombatData.STATUS
	for pair in [["stun", "frames"], ["stun", "boss_mult"], ["burn", "interval"], ["burn", "ticks"], ["burn", "damage"],
			["turn", "frames"], ["turn", "hp_fraction"], ["turn", "always_roles"], ["turn", "seek_range"]]:
		check(S.has(pair[0]) and S[pair[0]].has(pair[1]), "STATUS.%s.%s" % pair)
	check(int(V["cooldown"]) > int(S["stun"]["frames"]), "the cooldown outlasts the stun: no stun lock on one target")
	var total: float = float(V["damage"]) + int(S["burn"]["ticks"]) * float(S["burn"]["damage"])
	check(total < float(CombatData.VERBS["katana"]["damage"]), "a whole Hack (%d) does less than one katana swing" % total)
	check(CombatData.hack_stun_frames({"boss": true}) == int(int(S["stun"]["frames"]) * float(S["stun"]["boss_mult"])), "a boss gets half the stun")


func test_hack_stuns_and_frees_token() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL
	c.step({})
	check(e["state"] == "windup" and e["has_token"], "the bruiser commits and holds a token")
	_cast_hack(c)
	check(e["state"] == "stagger", "the Hack staggers it out of the windup (%s)" % e["state"])
	check(c.tokens_in_use() == 0, "and its token is free")
	check(int(e["stun"]) > 0 and int(e["burn_ticks"]) > 0, "it is stunned and burning")
	var frames := int(CombatData.STATUS["stun"]["frames"])
	var hp0: float = c.player["hp"]
	var back := -1
	for t in frames + 2:
		c.step({})
		if e["state"] == "pursue" and back < 0:
			back = t + 2  # ticks since the hit, counting the hit's own tick as 1
	check(c.player["hp"] == hp0, "Clay takes nothing while it is stunned")
	# The stun counts the hit's own tick, as every stagger does: stunned for 75 ticks, free on the 75th.
	check(back == frames, "it is back in pursue as the stun runs out (tick %d)" % back)


func test_hack_target_rule() -> void:
	var w := hack_arena([["swarm", Vector2(0, 2)], ["sniper", Vector2(-6, 0)]])
	var c: CombatSystem = w["combat"]
	var swarm: Dictionary = w["list"][0]
	var sniper: Dictionary = w["list"][1]
	check(c.grid.line_of_sight(c.player["pos"], sniper["pos"]), "the arena has a clear line west")
	sniper["state"] = "windup"
	var t = c.hack_target()
	check(t != null and t["id"] == sniper["id"], "a windup beats a nearer idle enemy")
	sniper["state"] = "idle"
	t = c.hack_target()
	check(t != null and t["id"] == swarm["id"], "with no windup, the nearest")
	swarm["turned"] = 100
	t = c.hack_target()
	check(t != null and t["id"] == sniper["id"], "a turned enemy is never the target")
	# Beyond range, and behind a wall.
	var w2 := hack_arena([["bruiser", Vector2(-10, 0)]])
	var c2: CombatSystem = w2["combat"]
	check(c2.hack_target() == null, "beyond range: no target")
	var hidden := Vector2.INF
	for dx in range(-8, 9):
		for dy in range(-8, 9):
			var p: Vector2 = c2.player["pos"] + Vector2(dx, dy)
			if p.distance_to(c2.player["pos"]) <= 8.0 and c2.grid.is_walkable_point(p, CombatData.ENEMY_RADIUS) \
					and not c2.grid.line_of_sight(c2.player["pos"], p) and hidden == Vector2.INF:
				hidden = p
	check(hidden != Vector2.INF, "found a spot behind a wall")
	w2["list"][0]["pos"] = hidden
	check(c2.hack_target() == null, "behind a wall: no target")
	var st: float = c2.player["stamina"]
	c2.step({"hack": true})
	check(c2.player["stamina"] == st and c2.player["action"].is_empty() and int(c2.player["cooldowns"].get("cyberdeck", 0)) == 0,
		"a press with no target costs nothing and starts nothing")


func test_burn_total_exact() -> void:
	var w := duel("bruiser", Vector2(4.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	var B: Dictionary = CombatData.STATUS["burn"]
	var hits := []  # [frame, kind, hp lost]
	var last := [e["hp"]]
	c.hit_landed.connect(func(_p, _d, kind, _l):
		hits.append([c.frame, kind, last[0] - e["hp"]])
		last[0] = e["hp"])
	_cast_hack(c)
	check(hits.size() == 1 and hits[0][1] == "hack" and _near(hits[0][2], 6.0), "the Hack itself removes exactly 6 (%s)" % [hits])
	var h: int = hits[0][0]
	for t in 400:
		c.player["hp"] = c.player["max_hp"]
		c.step({})
	var burns := hits.filter(func(x): return x[1] == "burn")
	var frames_ok := burns.size() == int(B["ticks"])
	var total := 0.0
	for i in burns.size():
		total += burns[i][2]
		frames_ok = frames_ok and burns[i][0] - h == int(B["interval"]) * (i + 1) - 1
	check(frames_ok, "six burns, every 30 ticks counting the hit's own tick (%s)" % [burns.map(func(x): return x[0] - h)])
	check(_near(total, 24.0) and _near(float(e["max_hp"]) - e["hp"], 30.0), "30 in total (%f burn, %f lost)" % [total, e["max_hp"] - e["hp"]])
	# Two Hacks 60 frames apart: 2 + 6 burns, never 12.
	var w2 := duel("bruiser", Vector2(4.0, 0))
	var c2: CombatSystem = w2["combat"]
	var kinds := []
	c2.hit_landed.connect(func(_p, _d, kind, _l): kinds.append([c2.frame, kind]))
	_cast_hack(c2)
	var h1: int = c2.frame
	while c2.frame < h1 + 60 - int(CombatData.VERBS["cyberdeck"]["startup"]) - 1:
		c2.player["hp"] = c2.player["max_hp"]
		c2.step({})
	c2.player["cooldowns"]["cyberdeck"] = 0
	c2.player["stamina"] = c2.player["max_stamina"]
	_cast_hack(c2)
	for t in 500:
		c2.player["hp"] = c2.player["max_hp"]
		c2.step({})
	var hacks := kinds.filter(func(x): return x[1] == "hack")
	var nburn := kinds.filter(func(x): return x[1] == "burn").size()
	check(hacks.size() == 2 and hacks[1][0] - hacks[0][0] == 60, "two Hacks land 60 frames apart (%s)" % [hacks])
	check(nburn == 2 + int(B["ticks"]), "a second Hack resets the burn: %d ticks, not 12" % nburn)


func test_stagger_never_shortens() -> void:
	var w := duel("bruiser", Vector2(1.0, 0))
	var c: CombatSystem = w["combat"]
	var e: Dictionary = w["enemy"]
	c._apply_hack(e)
	run(c, 10)
	var remaining: int = e["stagger_frames"] - e["state_frame"]
	check(remaining > int(CombatData.VERBS["katana"]["stagger"]), "a long stun is running (%d)" % remaining)
	c.player["weapon"] = "katana"
	c.player["facing"] = Vector2(1, 0)
	var hit := [false]
	c.hit_landed.connect(func(_p, _d, kind, _l): if kind == "katana": hit[0] = true)
	c.step({"attack": true})
	var n := 1
	while not hit[0] and n < 20:
		c.step({})
		n += 1
	check(hit[0], "the katana lands")
	var left: int = e["stagger_frames"] - e["state_frame"]
	check(e["state"] == "stagger" and left >= remaining - n, "the katana's 20 frames do not cut the stun short (%d left, at least %d)" % [left, remaining - n])


func test_turn_rule() -> void:
	var w := hack_arena([["bruiser", Vector2(2, 0)], ["bruiser", Vector2(-2, 0)], ["swarm", Vector2(0, 2)], ["drifter", Vector2(0, -2)]])
	var c: CombatSystem = w["combat"]
	var full: Dictionary = w["list"][0]
	var weak: Dictionary = w["list"][1]
	var swarm: Dictionary = w["list"][2]
	var drifter: Dictionary = w["list"][3]
	weak["hp"] = 45.0
	for e in w["list"]:
		c._apply_hack(e)
	check(int(full["turned"]) == 0 and int(full["stun"]) > 0, "a full-health Bruiser is stunned, not turned")
	check(int(weak["turned"]) == int(CombatData.STATUS["turn"]["frames"]) and int(weak["stun"]) == 0 and weak["state"] == "pursue",
		"a Bruiser at half health is turned and acts at once")
	check(int(swarm["turned"]) > 0, "a full-health Swarm is turned")
	check(int(drifter["turned"]) == 0 and int(drifter["stun"]) > 0 and drifter["aggro"], "the Drifter is stunned and woken, never turned")
	var boss := {"passive": false, "boss": true}
	check(not CombatData.hack_turns(boss, "warden", 1.0, 420.0), "a boss is never turned")
	check(CombatData.hack_stun_frames(boss) * 2 <= int(CombatData.STATUS["stun"]["frames"]), "and gets half the stun")
	check(CombatData.hack_turns(CombatData.ROLES["bruiser"], "bruiser", 45.0, 90.0) and not CombatData.hack_turns(CombatData.ROLES["bruiser"], "bruiser", 46.0, 90.0),
		"the line is at half health")


func test_turned_attacks_enemy_never_clay() -> void:
	var w := hack_arena([["swarm", Vector2(1, 0)], ["bruiser", Vector2(2.0, 0.6)]])
	var c: CombatSystem = w["combat"]
	var swarm: Dictionary = w["list"][0]
	var bruiser: Dictionary = w["list"][1]
	swarm["turned"] = int(CombatData.STATUS["turn"]["frames"])
	swarm["aggro"] = true
	c._set_state(swarm, "pursue")
	var from_swarm := [0]
	var turned_hits := [0]
	c.player_hurt.connect(func(a): if is_equal_approx(a, float(CombatData.ROLES["swarm"]["damage"])): from_swarm[0] += 1)
	c.hit_landed.connect(func(_p, _d, kind, _l): if kind == "turned": turned_hits[0] += 1)
	var token := false
	for t in int(CombatData.STATUS["turn"]["frames"]):
		c.player["hp"] = c.player["max_hp"]
		c.step({})
		token = token or swarm["has_token"]
	check(bruiser["hp"] < bruiser["max_hp"] and turned_hits[0] > 0, "the turned Swarm hurts the Bruiser (%d hits, hp %d)" % [turned_hits[0], bruiser["hp"]])
	check(from_swarm[0] == 0, "and never Clay")
	check(not token, "it never holds an attack token")
	check(int(swarm["turned"]) == 0 and swarm["aggro"] and swarm["state"] == "pursue", "afterwards it is aggro and hunting Clay (%s)" % swarm["state"])
	check(bruiser["aggro"], "the Bruiser kept hunting Clay")
	# A turned Sniper's shot passes through Clay and hits an enemy.
	var w2 := hack_arena([["sniper", Vector2(-3, 0)], ["swarm", Vector2(3, 0)]])
	var c2: CombatSystem = w2["combat"]
	var sn: Dictionary = w2["list"][0]
	var sw: Dictionary = w2["list"][1]
	sn["turned"] = int(CombatData.STATUS["turn"]["frames"])
	sn["aggro"] = true
	c2._set_state(sn, "pursue")
	sw["aggro"] = true
	c2._stagger(sw, 400)  # hold the target still
	var hp_sw: float = sw["hp"]
	var shot_hit := [false]
	c2.hit_landed.connect(func(_p, _d, kind, _l): if kind == "turned": shot_hit[0] = true)
	for t in 200:
		c2.step({})
	check(shot_hit[0] and sw["hp"] < hp_sw, "the turned Sniper's shot hits the Swarm (hp %d)" % sw["hp"])
	check(c2.player["hp"] == c2.player["max_hp"], "it passed through Clay")


func test_turned_kill_rewards_once() -> void:
	var w := hack_arena([["swarm", Vector2(1, 0)], ["bruiser", Vector2(2.0, 0.6)]])
	var c: CombatSystem = w["combat"]
	var swarm: Dictionary = w["list"][0]
	var bruiser: Dictionary = w["list"][1]
	swarm["turned"] = int(CombatData.STATUS["turn"]["frames"])
	swarm["aggro"] = true
	c._set_state(swarm, "pursue")
	bruiser["hp"] = 1.0
	var fired := []
	c.enemy_defeated.connect(func(id, _x, _c): fired.append(id))
	var xp: int = c.player["xp"]
	var cr: int = c.player["credits"]
	for t in 300:
		c.player["hp"] = c.player["max_hp"]
		c.step({})
		if not bruiser["alive"]:
			break
	run(c, 30)
	var R: Dictionary = CombatData.ROLES["bruiser"]
	check(not bruiser["alive"], "the turned Swarm finishes the Bruiser")
	check(c.player["xp"] - xp == int(R["xp"]) and c.player["credits"] - cr == int(R["credits"]), "Clay gets its reward once")
	check(c.defeated.count(bruiser["id"]) == 1 and fired.count(bruiser["id"]) == 1, "one ledger entry, one signal")
	# A burn kill.
	var w2 := hack_arena([["swarm", Vector2(2, 0)]])
	var c2: CombatSystem = w2["combat"]
	var s2: Dictionary = w2["list"][0]
	s2["hp"] = 8.0
	var fired2 := []
	c2.enemy_defeated.connect(func(id, _x, _c): fired2.append(id))
	var xp2: int = c2.player["xp"]
	c2._apply_hack(s2)
	run(c2, 120)
	check(not s2["alive"] and c2.player["xp"] - xp2 == int(CombatData.ROLES["swarm"]["xp"]), "a burn kill rewards once")
	check(c2.defeated.count(s2["id"]) == 1 and fired2.size() == 1, "one ledger entry, one signal")


func test_status_save_roundtrip() -> void:
	var w := hack_arena([["bruiser", Vector2(4, 0)], ["swarm", Vector2(-3, 1)], ["sniper", Vector2(0, -5)]])
	var c: CombatSystem = w["combat"]
	var bruiser: Dictionary = w["list"][0]
	var swarm: Dictionary = w["list"][1]
	c._apply_hack(bruiser)
	c._apply_hack(swarm)
	c.player["cooldowns"]["cyberdeck"] = 200
	run(c, 20)
	var data := c.to_save()
	var snap := {}
	for s in data["enemies"]:
		snap[s["id"]] = s
	check(int(snap[bruiser["id"]].get("stun", 0)) == int(bruiser["stun"]) and int(snap[bruiser["id"]].get("burn_ticks", 0)) == int(bruiser["burn_ticks"]),
		"stun and burn are saved")
	check(int(snap[swarm["id"]].get("turned", 0)) == int(swarm["turned"]) and not snap[w["list"][2]["id"]].has("stun"), "turned is saved; zeros are not written")
	check(int(data["player"].get("hack_cd", 0)) == int(c.player["cooldowns"]["cyberdeck"]), "the Hack cooldown is saved")
	var json: Dictionary = JSON.parse_string(JSON.stringify(data))
	var loaded := []
	for i in 2:
		var w2 := make_world()
		var c2: CombatSystem = w2["combat"]
		c2.apply_save(json)
		loaded.append(c2)
	var b2: Dictionary = {}
	for e in loaded[0].enemies:
		if e["id"] == bruiser["id"]:
			b2 = e
	check(int(b2["stun"]) == int(bruiser["stun"]) and int(b2["burn_ticks"]) == int(bruiser["burn_ticks"]) and int(b2["burn_wait"]) == int(bruiser["burn_wait"]),
		"the countdowns come back")
	check(b2["state"] == "stagger" and int(b2["stagger_frames"]) == int(bruiser["stun"]), "a stunned enemy loads staggered for what is left")
	check(int(loaded[0].player["cooldowns"].get("cyberdeck", 0)) == 200 - 20, "the cooldown comes back (no free recharge)")
	for t in 400:
		var inp := {"move": Vector2(cos(t * 0.05), sin(t * 0.07)).normalized(), "hack": t % 90 == 0, "attack": t % 23 == 0}
		c.step(inp)
		loaded[0].step(inp)
		loaded[1].step(inp)
	check(JSON.stringify(loaded[0].to_save()) == JSON.stringify(loaded[1].to_save()), "two loads of one save step the same")
	var sa := JSON.stringify(c.to_save())
	var sb := JSON.stringify(loaded[0].to_save())
	if sa != sb:
		print("  A ", sa.substr(0, 900))
		print("  B ", sb.substr(0, 900))
	check(sa == sb, "and the same as the world that saved it")
	# Missing keys load as zeros; a wild value is clamped.
	var raw: Dictionary = JSON.parse_string(JSON.stringify(data))
	for s in raw["enemies"]:
		s.erase("stun")
		s.erase("burn_ticks")
		s.erase("burn_wait")
		s["turned"] = 99999
	raw["player"]["hack_cd"] = 99999
	var w3 := make_world()
	var c3: CombatSystem = w3["combat"]
	c3.apply_save(raw)
	var ok := true
	for e in c3.enemies:
		if e["alive"] and e["id"] in snap:
			ok = ok and int(e["stun"]) == 0 and int(e["burn_ticks"]) == 0 and int(e["turned"]) == int(CombatData.STATUS["turn"]["frames"])
	check(ok, "missing keys load as zero, turned is clamped")
	check(int(c3.player["cooldowns"].get("cyberdeck", 0)) == int(CombatData.VERBS["cyberdeck"]["cooldown"]), "hack_cd is clamped")


func test_replay_codec_hack_bit() -> void:
	check(bool(ReplayCodec.unpack(ReplayCodec.pack({"hack": true}))["hack"]), "hack survives pack and unpack")
	check(int(ReplayCodec.pack({"hack": true})[2]) == 128, "hack is bit 128")
	var clear := true
	for b in 128:
		clear = clear and not bool(ReplayCodec.unpack([0, 0, b])["hack"])
	check(clear, "a row with bits 0..127 has no hack")


func _hack_fight(inputs: Array) -> String:
	var w := hack_arena([["bruiser", Vector2(4, 0)], ["swarm", Vector2(-3, 1)], ["sniper", Vector2(-6, 0)], ["swarm", Vector2(0, 3)]])
	var c: CombatSystem = w["combat"]
	c.set_tuning("story", CombatData.HEALTH_STEPS_MAX)  # Clay lives through the script
	for inp in inputs:
		c.step(ReplayCodec.quantize(inp))
	return JSON.stringify(c.to_save())


func test_hack_replay_deterministic() -> void:
	var inputs: Array = []
	for t in 1200:
		var inp := {"move": Vector2(cos(t * 0.03), sin(t * 0.05)).normalized() * 0.15}
		inp["hack"] = t in [70, 420, 770, 1120]
		inp["attack"] = t % 97 == 0
		inp["dash"] = t % 211 == 100
		inputs.append(inp)
	var w := hack_arena([["bruiser", Vector2(4, 0)], ["swarm", Vector2(-3, 1)], ["sniper", Vector2(-6, 0)], ["swarm", Vector2(0, 3)]])
	var c: CombatSystem = w["combat"]
	c.set_tuning("story", CombatData.HEALTH_STEPS_MAX)  # Clay lives through the script
	var hacks := [0]
	c.hit_landed.connect(func(_p, _d, kind, _l): if kind == "hack": hacks[0] += 1)
	for inp in inputs:
		c.step(ReplayCodec.quantize(inp))
	check(hacks[0] >= 3, "the scripted fight lands Hacks (%d)" % hacks[0])
	var a := _hack_fight(inputs)
	check(a == JSON.stringify(c.to_save()), "the same inputs give the same state")
	check(a == _hack_fight(ReplayCodec.decode(ReplayCodec.encode(inputs))), "and so does the encoded replay")


## Recorded on main 778abfe before M3-7: the bot without Hack keeps these.
const BOT_HASHES_NO_HACK := {
	"HELIX-ALPHA-2049": [1, 3228797212], "BOT-3": [1, 2203253136],
	"REGION-0": [2, 2623174550], "REGION-1": [2, 2973874028],  # M3-3 (M3-10: 653883279, 3922391663; before 595368788, 3721207653; M3-9 2795100584, 4293951569)
}


func test_no_hack_changes_nothing() -> void:
	for s in BOT_HASHES_NO_HACK:
		var gen: int = BOT_HASHES_NO_HACK[s][0]
		var opts := {"use_hack": false, "use_perks": false}  # M3-8: level-up picks came after these hashes
		if gen == 2:
			opts["generation_version"] = 2
		var r := BotRunner.run_headless(s, opts)
		var clear := true
		for row in r["replay"]["inputs"]:
			clear = clear and (int(row[3]) & 128) == 0
		check(clear and int(r["state_hash"]) == int(BOT_HASHES_NO_HACK[s][1]), "%s with no Hack keeps its pre-M3-7 hash (%d)" % [s, r["state_hash"]])


func test_bot_uses_hack() -> void:
	var w := hack_arena([["sniper", Vector2(-6, 0)], ["bruiser", Vector2(4, 1)], ["bruiser", Vector2(5, -1)]])
	var c: CombatSystem = w["combat"]
	var sniper: Dictionary = w["list"][0]
	w["list"][2]["hp"] = 60.0
	for e in w["list"]:
		e["aggro"] = true
		c._set_state(e, "pursue")
	var bot := BotPlayer.new(c, w["grid"], w["story"])
	var first := {}
	var presses := 0
	for t in 900:
		if c.player["hp"] <= 0.0:
			break
		var inp := bot.next_input()
		if t == 0:
			check(inp.has("hack"), "the bot's input carries hack")
		if bool(inp.get("hack", false)):
			presses += 1
			if first.is_empty():
				var tgt = c.hack_target()
				first = {"target": tgt["id"] if tgt != null else "", "sniper_windup": sniper["alive"] and sniper["state"] == "windup"}
				var best = null
				for e in w["list"]:
					if e["alive"] and e["aggro"] and c.player["pos"].distance_to(e["pos"]) <= float(CombatData.VERBS["cyberdeck"]["range"]) \
							and c.grid.line_of_sight(c.player["pos"], e["pos"]) and (best == null or e["hp"] > best["hp"]):
						best = e
				first["best"] = best["id"] if best != null else ""
		c.step(ReplayCodec.quantize(inp))
	check(presses >= 1, "the bot presses Hack (%d times)" % presses)
	check(not first.is_empty() and ((first["target"] == sniper["id"] and first["sniper_windup"]) or first["target"] == first["best"]),
		"its first press is on a winding-up Sniper or the toughest enemy in reach (%s)" % [first])


func test_hack_action_on_controller() -> void:
	InputSetup.register()
	check("hack" in InputSetup.ACTIONS and InputMap.has_action("hack"), "hack is a registered action")
	check(_has_pad_button("hack", JOY_BUTTON_LEFT_SHOULDER), "Hack is on LB")
	var key := false
	var mouse := false
	for ev in InputMap.action_get_events("hack"):
		key = key or (ev is InputEventKey and ev.physical_keycode == KEY_K)
		mouse = mouse or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT)
	check(key and mouse, "and on K and the right mouse button")
	for z in ["zoom_in", "zoom_out"]:
		var axis := false
		for ev in _pad_events(z):
			axis = axis or (ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_RIGHT_Y)
		check(axis and not _has_pad_button(z, JOY_BUTTON_LEFT_SHOULDER) and not _has_pad_button(z, JOY_BUTTON_RIGHT_SHOULDER), "%s moved to the right stick" % z)
		check(_near(InputMap.action_get_deadzone(z), InputSetup.TRIGGER_DEADZONE), "%s needs a firm push" % z)
	# M4-2: the hint line names three controls; the Controls list names them all.
	check(Hud.action_label("hack", true) == "LB" and Hud.action_label("zoom", true) == "R-stick" and Hud.action_label("hack", false) == "K", "the controls list names the Hack and the zoom")
	check(Hud.hack_text({"cooldowns": {}}) == "HACK" and Hud.hack_text({"cooldowns": {"cyberdeck": 300}}) == "HACK 5s" \
		and Hud.hack_text({"cooldowns": {"cyberdeck": 121}}) == "HACK 3s", "the stats line counts whole seconds, rounded up")
	# No two actions share a pad event, except Back (quick_save / restart).
	var seen := {}
	var clash := []
	for action in InputSetup.ACTIONS:
		for ev in _pad_events(action):
			var k := ("b%d" % ev.button_index) if ev is InputEventJoypadButton else ("a%d:%d" % [ev.axis, signf(ev.axis_value)])
			if seen.has(k) and not (k == "b%d" % JOY_BUTTON_BACK and [seen[k], action].has("quick_save") and [seen[k], action].has("restart")):
				clash.append([seen[k], action])
			seen[k] = action
	check(clash.is_empty(), "no two actions share a pad input (%s)" % [clash])


func test_glitch_overlay_shared() -> void:
	var a := MaterialLibrary.glitch_overlay("CYAN", false)
	check(a is ShaderMaterial and a == MaterialLibrary.glitch_overlay("CYAN", false), "one shared overlay per colour")
	check(a != MaterialLibrary.glitch_overlay("CYAN", true) and a != MaterialLibrary.glitch_overlay("GREEN", false), "and per reduced-motion flag")
	check(float(MaterialLibrary.glitch_overlay("CYAN", true).get_shader_parameter("motion")) == 0.0, "reduced motion holds the bands still")
	var v := ActorView.create("char.bruiser")
	var e := {"stun": 0, "burn_ticks": 0, "turned": 0}
	v.set_status(e, false)
	var meshes := v.status_meshes()
	check(not meshes.is_empty(), "the actor has body meshes")
	var none := true
	for m in meshes:
		none = none and (m as MeshInstance3D).material_overlay == null
	check(none, "no status, no overlay")
	e["stun"] = 30
	v.set_status(e, false)
	check((meshes[0] as MeshInstance3D).material_overlay == a, "stunned: cyan bands")
	e["turned"] = 30
	v.set_status(e, false)
	check((meshes[0] as MeshInstance3D).material_overlay == MaterialLibrary.glitch_overlay("GREEN", false), "turned wins: green")
	check(v.ring_color() == Palette.GREEN, "and the ring is green")
	check(not v.get_meta("flash_materials", []).has(a) and not v.get_meta("flash_materials", []).has(MaterialLibrary.glitch_overlay("GREEN", false)),
		"the overlay never joins the flash materials")
	e = {"stun": 0, "burn_ticks": 0, "turned": 0}
	v.set_status(e, false)
	check((meshes[0] as MeshInstance3D).material_overlay == null and v.ring_color() == Palette.RED, "and it all goes back")
	v.free()


# --- M3-8: level-up choices and the Character Sheet ------------------------------

## A world whose combat has seed_text set (perk_offer reads it).
func _perk_world(seed: String = SEED) -> Dictionary:
	var w := make_world(seed)
	w["combat"].seed_text = seed
	return w


## The first seed "PERK-n" whose level-2 offer holds id.
func _seed_offering(id: String) -> String:
	for i in 500:
		var s := "PERK-%d" % i
		if CombatData.perk_offer(s, 2, []).has(id):
			return s
	return ""


func test_player_stats_base() -> void:
	var s := CombatData.player_stats([], 0)
	check(s["max_hp"] == float(CombatData.PLAYER["max_hp"]) and s["stamina_regen"] == float(CombatData.PLAYER["stamina_regen"])
		and s["speed"] == float(CombatData.PLAYER["speed"]) and s["dash_cooldown"] == float(CombatData.DASH["cooldown"]),
		"no picks: PLAYER and DASH numbers exactly (%s)" % [s])
	for k in ["pulse_damage_mult", "katana_damage_mult", "damage_taken_mult", "credits_mult"]:
		check(s[k] == 1.0, "no picks: %s is 1.0" % k)
	check(s.keys().size() == CombatData.STAT_CLAMPS.size(), "every STAT_CLAMPS key and no other")
	var picks := ["vital", "hot_cell", "vital"]
	var copy := picks.duplicate()
	check(CombatData.player_stats(picks, 1) == CombatData.player_stats(picks, 1), "pure: same input, same output")
	check(picks == copy, "the input list is not mutated")
	var c := CombatSystem.new()
	c.setup(WorldGrid.new(), Vector2(1, 1))
	check(c.stats == s and c.player["max_hp"] == 100.0 and c.player["damage_taken_mult"] == 1.0, "a fresh system starts at the base stats")


func test_player_stats_clamped() -> void:
	var all: Array = []
	for id in CombatData.PERK_ORDER:
		var fifty: Array = []
		fifty.resize(50)
		fifty.fill(id)
		var at_max: Array = []
		at_max.resize(int(CombatData.PERKS[id]["max"]))
		at_max.fill(id)
		check(CombatData.player_stats(fifty) == CombatData.player_stats(at_max), "50 x %s is the same as max copies" % id)
		all.append_array(fifty)
	for steps in [0, 4, 99, -3]:
		var st := CombatData.player_stats(all, steps)
		for k in CombatData.STAT_CLAMPS:
			var r: Array = CombatData.STAT_CLAMPS[k]
			check(st[k] >= float(r[0]) and st[k] <= float(r[1]), "%s inside its clamp with every perk x50, steps %d (%s)" % [k, steps, st[k]])
		check(st["dash_cooldown"] > float(CombatData.DASH["iframes"]), "dash cooldown stays above the i-frames (steps %d)" % steps)
	check(CombatData.player_stats(["nope", "", "VITAL"]) == CombatData.player_stats([]), "unknown ids ignored")
	check(CombatData.player_stats([7, null, {}, "vital"]) == CombatData.player_stats(["vital"]), "non-strings ignored")
	check(CombatData.STAT_CLAMPS["dash_cooldown"][0] > CombatData.DASH["iframes"], "the dash floor is above the i-frames")
	# An absurd table (every amount x100 either way, max 50): every stat still lands
	# inside its clamp. This is the check that fails when a clamp is removed.
	for sign in [1.0, -1.0]:
		var wild := {}
		var picks: Array = []
		for id in CombatData.PERKS:
			var row: Dictionary = CombatData.PERKS[id].duplicate()
			row["amount"] = absf(float(row["amount"])) * 100.0 * sign
			row["max"] = 50
			wild[id] = row
			for n in 50:
				picks.append(id)
		var st := CombatData.player_stats(picks, 99, wild)
		for k in CombatData.STAT_CLAMPS:
			var r: Array = CombatData.STAT_CLAMPS[k]
			check(st[k] >= float(r[0]) and st[k] <= float(r[1]), "%s inside its clamp with an absurd table (sign %d, %s)" % [k, sign, st[k]])


func test_health_steps_compose() -> void:
	check(is_equal_approx(CombatData.player_stats(["vital", "vital", "vital"], 2)["max_hp"], 290.0), "3 vital + 2 steps = (100 + 45) x 2.0")
	check(is_equal_approx(CombatData.player_stats([], 4)["max_hp"], 300.0), "0 picks + 4 steps = 300")
	check(is_equal_approx(CombatData.player_stats([], 4)["max_hp"], CombatData.max_hp_for(4)), "agrees with max_hp_for")


func test_perk_offer_deterministic() -> void:
	var a := CombatData.perk_offer("EMBER-QUAY-41", 3, ["vital"])
	check(a == CombatData.perk_offer("EMBER-QUAY-41", 3, ["vital"]), "same seed, level and choices: same offer")
	var distinct := {}
	for id in a:
		distinct[id] = true
	check(a.size() == 3 and distinct.size() == 3, "three distinct ids (%s)" % [a])
	var differ := false
	for lvl in range(2, 7):
		differ = differ or CombatData.perk_offer("SEED-A", lvl, []) != CombatData.perk_offer("SEED-B", lvl, [])
	check(differ, "two seeds differ somewhere across levels 2 to 6")
	var bad := 0
	for i in 200:
		var seed := "OFFER-%d" % i
		var choices: Array = []
		for lvl in range(2, 7):
			var offer := CombatData.perk_offer(seed, lvl, choices)
			var avail := 0
			for id in CombatData.PERK_ORDER:
				if CombatData.perk_count(choices, id) < int(CombatData.PERKS[id]["max"]):
					avail += 1
			if offer.size() != mini(3, avail):
				bad += 1
			for id in offer:
				if CombatData.perk_count(choices, id) >= int(CombatData.PERKS[id]["max"]):
					bad += 1
			for id in BotPlayer.PERK_PRIORITY:
				if offer.has(id):
					choices.append(id)
					break
	check(bad == 0, "no maxed perk offered and full offers over 200 seeds of bot picking (%d bad)" % bad)
	var nearly: Array = []
	for id in CombatData.PERK_ORDER.slice(0, CombatData.PERK_ORDER.size() - 2):
		for n in int(CombatData.PERKS[id]["max"]):
			nearly.append(id)
	check(CombatData.perk_offer("X", 6, nearly).size() == 2, "two perks left: an offer of two")
	var full: Array = nearly.duplicate()
	for id in CombatData.PERK_ORDER.slice(CombatData.PERK_ORDER.size() - 2):
		for n in int(CombatData.PERKS[id]["max"]):
			full.append(id)
	check(CombatData.perk_offer("X", 6, full).is_empty(), "nothing left: an empty offer")
	check(CombatData.xp_to_next(0) == 100 and CombatData.xp_to_next(260) == 190 and CombatData.xp_to_next(1000) == 0
		and CombatData.xp_to_next(5000) == 0, "xp_to_next")


func test_pick_applies_and_keeps_hp_fraction() -> void:
	var seed := _seed_offering("vital")
	check(seed != "", "a seed offers vital at level 2")
	var w := _perk_world(seed)
	var c: CombatSystem = w["combat"]
	c.step({"pick": 1})
	check(c.player["level_choices"].is_empty(), "a pick with nothing pending changes nothing")
	c.grant_xp(100)
	c.player["hp"] = 50.0
	c.step({"pick": 0})
	c.step({"pick": 9})
	check(c.player["level_choices"].is_empty() and c.pending_choices() == 1, "slot 0 and slot 9 change nothing")
	var slot: int = c.current_offer().find("vital") + 1
	c.step({"pick": slot})
	check(c.player["level_choices"] == ["vital"], "the pick is stored (%s)" % [c.player["level_choices"]])
	check(c.player["max_hp"] == 115.0 and is_equal_approx(c.player["hp"], 57.5), "max hp 115, hp keeps its fraction (%s)" % c.player["hp"])
	check(c.stats["max_hp"] == 115.0 and c.pending_choices() == 0, "stats follow; nothing pending")
	c.step({"pick": 1})
	check(c.player["level_choices"] == ["vital"], "a second pick with nothing pending is ignored")
	# Effective on the tick of the pick: a dash on the same tick as a quick_step pick.
	var s2 := _seed_offering("quick_step")
	var w2 := _perk_world(s2)
	var c2: CombatSystem = w2["combat"]
	c2.grant_xp(100)
	c2.step({"pick": c2.current_offer().find("quick_step") + 1, "dash": true, "move": Vector2(1, 0)})
	check(c2.player["dash_cd"] == 26, "a dash on the pick's own tick uses the new cooldown (%d)" % c2.player["dash_cd"])
	w["story"].free()
	w2["story"].free()


func test_level_up_signal() -> void:
	var w := _perk_world()
	var c: CombatSystem = w["combat"]
	var got: Array = []
	c.level_up_ready.connect(func(lvl, offer): got.append([lvl, offer]))
	c.grant_xp(100)
	check(got.size() == 1 and got[0][0] == 2 and got[0][1] == c.current_offer(), "one signal for level 2 with the offer (%s)" % [got])
	c.grant_xp(10)
	check(got.size() == 1, "more xp with a choice already pending: no new signal")
	var w2 := _perk_world()
	var c2: CombatSystem = w2["combat"]
	var got2: Array = []
	c2.level_up_ready.connect(func(lvl, offer): got2.append([lvl, offer]))
	c2.grant_xp(250)
	check(c2.pending_choices() == 2 and got2.size() == 1 and got2[0][0] == 2, "250 xp: two pending, one signal so far")
	c2.step({"pick": 1})
	check(got2.size() == 2 and got2[1][0] == 3 and got2[1][1] == c2.current_offer(), "the second signal follows the first pick (%s)" % [got2])
	c2.step({"pick": 1})
	check(got2.size() == 2 and c2.pending_choices() == 0, "no signal once nothing is pending")
	w["story"].free()
	w2["story"].free()


func test_pending_derived_after_load() -> void:
	var w := _perk_world()
	var c: CombatSystem = w["combat"]
	c.grant_xp(250)
	c.step({"pick": 2})
	var offer := c.current_offer()
	check(c.pending_choices() == 1, "level 3 with one pick: one pending")
	var data: Dictionary = JSON.parse_string(JSON.stringify(c.to_save()))
	var w2 := _perk_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_save(data)
	check(c2.pending_choices() == 1 and c2.current_offer() == offer, "after a load: the same pending choice and offer")
	check(c2.player["level_choices"] == c.player["level_choices"], "the picks come back")
	var cut := data.duplicate(true)
	cut["player"]["xp"] = 100
	cut["player"]["level_choices"] = ["vital", "vital", "keen_edge"]
	var w3 := _perk_world()
	var c3: CombatSystem = w3["combat"]
	c3.apply_save(cut)
	check(c3.player["level_choices"] == ["vital"], "more picks than level - 1 are cut (%s)" % [c3.player["level_choices"]])
	cut["player"]["xp"] = 250
	cut["player"]["level_choices"] = ["bogus", 5, "hot_cell", null]
	c3.apply_save(cut)
	check(c3.player["level_choices"] == ["hot_cell"], "unknown ids and non-strings dropped (%s)" % [c3.player["level_choices"]])
	cut["player"]["level_choices"] = "vital"
	c3.apply_save(cut)
	check(c3.player["level_choices"] == [] and c3.player["max_hp"] == 100.0, "a malformed list loads as no picks")
	cut["player"]["damage_taken_mult"] = 0.25
	c3.apply_save(cut)
	check(c3.player["damage_taken_mult"] == 1.0, "a saved damage_taken_mult is not read: derived wins")
	for x in [w, w2, w3]:
		x["story"].free()


func test_level_choices_save_roundtrip() -> void:
	var w := _perk_world()
	var c: CombatSystem = w["combat"]
	c.set_tuning("normal", 1)
	c.grant_xp(450)
	for i in 3:
		c.step({"pick": 1})
	var picks: Array = c.player["level_choices"].duplicate()
	check(picks.size() == 3, "three picks made")
	var packed := SaveStore.pack(SEED, 1, "new", 10, SaveStore.DEFAULT_ZONE, c.to_save(), {}, {}, {})
	var back: Dictionary = JSON.parse_string(JSON.stringify(packed))
	check(back["player"]["level_choices"] == picks, "pack writes the picks (%s)" % [back["player"]["level_choices"]])
	var w2 := _perk_world()
	var c2: CombatSystem = w2["combat"]
	c2.set_tuning("normal", 1)
	c2.apply_save(SaveStore.combat_view(back, SaveStore.DEFAULT_ZONE))
	check(c2.player["level_choices"] == picks and c2.stats == c.stats and c2.player["max_hp"] == c.player["max_hp"],
		"choices, stats and max hp equal after the round trip")
	c.grant_xp(250)
	c.step({"pick": 1})
	var again := SaveStore.pack(SEED, 1, "new", 20, SaveStore.DEFAULT_ZONE, c.to_save(), {}, {}, back)
	check(again["player"]["level_choices"] == c.player["level_choices"] and again["player"]["level_choices"].size() == 4,
		"a second pack over the previous payload keeps the newer list")
	var none := SaveStore.pack(SEED, 1, "new", 30, SaveStore.DEFAULT_ZONE, {"player": {}}, {}, {}, back)
	check(none["player"]["level_choices"] == picks, "a combat save without picks keeps the previous payload's")
	var region := SaveStore.pack_region(SEED, 2, "new", 10, "precinct_row", c.to_save()["player"], {}, {}, {}, {})
	check(region["player"]["level_choices"] == c.player["level_choices"], "pack_region writes them too")
	w["story"].free()
	w2["story"].free()


func test_stats_drive_combat() -> void:
	var w := _perk_world()
	var c: CombatSystem = w["combat"]
	c.player["level_choices"] = ["quick_step", "quick_step", "quick_step"]
	c._recompute_stats()
	for e in c.enemies:
		e["alive"] = false
	c.step({"dash": true, "move": Vector2(1, 0)})
	check(c.player["dash_cd"] == 18, "quick_step x3: dash cooldown 18 frames (%d)" % c.player["dash_cd"])
	w["story"].free()
	var d := duel("bruiser", Vector2(3, 0))
	var dc: CombatSystem = d["combat"]
	dc.player["level_choices"] = ["hot_cell"]
	dc._recompute_stats()
	var e: Dictionary = d["enemy"]
	var hp0: float = e["hp"]
	dc.step({"attack": true})
	for i in 40:
		if e["hp"] < hp0:
			break
		dc.step({})
	check(is_equal_approx(hp0 - e["hp"], 12.0 * 1.12), "hot_cell: a pulse hit deals 12 x 1.12 (%s)" % (hp0 - e["hp"]))
	d["story"].free()
	var f := duel("bruiser", Vector2(3, 0))
	var fc: CombatSystem = f["combat"]
	fc.player["level_choices"] = ["finders_fee"]
	fc._recompute_stats()
	var paid: Array = []
	fc.enemy_defeated.connect(func(_id, _xp, cr): paid.append(cr))
	f["enemy"]["hp"] = 1.0
	fc.step({"attack": true})
	for i in 60:
		fc.step({})
	check(paid == [17] and fc.player["credits"] == 17, "finders_fee: a Bruiser pays 17 credits, once (%s, %d)" % [paid, fc.player["credits"]])
	fc.player["level_choices"] = ["thick_coat", "thick_coat", "thick_coat"]
	fc._recompute_stats()
	check(is_equal_approx(fc.player["damage_taken_mult"], 0.76), "thick_coat x3: damage taken 0.76")
	fc.set_tuning("story", 0)
	fc.player["damage_taken_mult"] = -50.0  # hand-set absurd
	var before: float = fc.player["hp"]
	fc.player["iframes"] = 0
	fc._hurt_player(10.0)
	check(is_equal_approx(before - fc.player["hp"], 10.0 * CombatData.DAMAGE_TAKEN_MULT_MIN), "an absurd multiplier still lands inside the damage clamp")
	f["story"].free()


func test_replay_codec_pick() -> void:
	var ok := true
	for pick in 4:
		for bits in 256:
			if bits & 48 != 0:
				continue
			var row := [5, -7, bits | (pick << 4)]
			var u := ReplayCodec.unpack(row)
			ok = ok and int(u["pick"]) == pick and ReplayCodec.pack(u) == row
	check(ok, "pick 0 to 3 round-trips with every other bit")
	check(ReplayCodec.pack({"pick": 9})[2] == 48 and ReplayCodec.pack({"pick": -2})[2] == 0, "pick clamps to 0..3")
	check(int(ReplayCodec.unpack([0, 0, 1 | 2 | 4 | 8])["pick"]) == 0, "a v1 row decodes with pick 0")
	check(ReplayCodec.REPLAY_VERSION == 4 and ReplayCodec.REPLAY_VERSIONS_READ.has(3), "version 4 reads 1 to 3")
	for v in [1, 2, 3, 4]:
		var path := "user://test_replay_v%d.json" % v
		ReplayCodec.save(path, {"replay_version": v, "seed": SEED, "inputs": [[3, 0, 0, 1]]})
		check(not ReplayCodec.load(path).is_empty(), "load accepts version %d" % v)
		_remove(path)


func test_replay_with_choice_reproduces() -> void:
	var rec := BotRunner.run_headless(SEED, {"clear_all": true})
	check(rec["ok"] and rec["level_choices"].size() >= 1, "the clear-all run picks a perk (%s, %s)" % [rec["result"], rec["level_choices"]])
	var back := BotRunner.run_headless("ignored", {"replay": rec["replay"]})
	check(back["result"] == "done" and back["state_hash"] == rec["state_hash"] and back["level_choices"] == rec["level_choices"],
		"the replay gives the same state hash and picks")


func test_bot_never_stalls_on_offer() -> void:
	for s in BOT_SEEDS:
		var r := BotRunner.run_headless(s, {"clear_all": true})
		check(r["ok"] and int(r["pending_choices"]) == 0 and r["level_choices"].size() == int(r["level"]) - 1,
			"%s clear-all: done with nothing pending (%s, level %d, %s)" % [s, r["result"], r["level"], r["level_choices"]])


## Same hashes as before M3-8 when the bot makes no pick.
func test_no_perks_changes_nothing() -> void:
	for s in BOT_HASHES_NO_PERKS:
		var gen: int = BOT_HASHES_NO_PERKS[s][0]
		var opts := {"use_perks": false}
		if gen == 2:
			opts["generation_version"] = 2
		var r := BotRunner.run_headless(s, opts)
		var clear := true
		for row in r["replay"]["inputs"]:
			clear = clear and (int(row[3]) & 48) == 0
		check(clear and int(r["state_hash"]) == int(BOT_HASHES_NO_PERKS[s][1]), "%s with no picks keeps its pre-M3-8 hash (%d)" % [s, r["state_hash"]])


## Recorded on main 55f2166 before M3-8 (the BOT_HASHES of M3-7).
const BOT_HASHES_NO_PERKS := {
	"HELIX-ALPHA-2049": [1, 2520760332], "BOT-3": [1, 2756931013],
	"REGION-0": [2, 2646128491], "REGION-1": [2, 88252528],  # M3-3 (M3-10: 1007307012, 707391553; before 1188452751, 208963853; M3-9 2808828414, 3273517779)
}


func test_level_up_menu_navigation() -> void:
	var m := LevelUpMenu.new()
	var got: Array = []
	m.chosen.connect(func(slot): got.append(slot))
	m.open(2, ["vital", "hot_cell", "keen_edge"], [])
	check(m.visible and m.index == 0, "opens on the first card")
	m.handle_action("left")
	check(m.index == 2, "left from the first wraps to the last")
	m.handle_action("right")
	m.handle_action("right")
	check(m.index == 1, "right moves on and wraps")
	m.handle_action("cancel")
	check(got.is_empty() and m.visible, "cancel emits nothing and the menu stays open")
	m.handle_action("accept")
	check(got == [2], "accept emits chosen(index + 1) (%s)" % [got])
	var t := LevelUpMenu.card_text("vital", [])
	check(t["label"] == "Stubborn" and t["effect"] == "Max HP 100 -> 115" and t["rank"] == "1 / 3", "card text from player_stats (%s)" % [t])
	check(LevelUpMenu.card_text("vital", ["vital"], 2)["effect"] == "Max HP 230 -> 260", "card effect counts the health option")
	check(LevelUpMenu.card_text("thick_coat", ["thick_coat"])["rank"] == "2 / 3", "rank counts earlier picks")
	m.free()


func test_level_up_menu_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * LevelUpMenu.MARGIN, 800.0 - 2.0 * LevelUpMenu.MARGIN)
	var font := ThemeDB.fallback_font
	for s in [1.0, 1.5]:
		var worst := Vector2.ZERO
		for i in 30:
			var choices: Array = []
			var offer := CombatData.perk_offer("FIT-%d" % i, 2, choices)
			var size := LevelUpMenu.layout_size(offer, choices, s)
			worst = Vector2(maxf(worst.x, size.x), maxf(worst.y, size.y))
		var every := LevelUpMenu.layout_size(["vital", "thick_coat", "finders_fee"], [], s)
		worst = Vector2(maxf(worst.x, every.x), maxf(worst.y, every.y))
		var every2 := LevelUpMenu.layout_size(["quick_step", "long_stride", "second_wind"], [], s)
		worst = Vector2(maxf(worst.x, every2.x), maxf(worst.y, every2.y))
		var every3 := LevelUpMenu.layout_size(["hot_cell", "keen_edge", "vital"], [], s)
		worst = Vector2(maxf(worst.x, every3.x), maxf(worst.y, every3.y))
		check(worst.x <= room.x and worst.y <= room.y, "the level-up screen fits at scale %.1f (%s of %s)" % [s, worst, room])
		for id in CombatData.PERK_ORDER:
			var t := LevelUpMenu.card_text(id, [])
			var lw := font.get_string_size(LevelUpMenu.MARKER + String(t["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(LevelUpMenu.LABEL_SIZE * s)).x
			check(lw <= LevelUpMenu.CARD_W - 2.0 * LevelUpMenu.CARD_PAD, "%s's label fits one line at %.1f" % [id, s])


func test_character_sheet_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CharacterSheet.MARGIN, 800.0 - 2.0 * CharacterSheet.MARGIN)
	var all: Array = []
	for id in CombatData.PERK_ORDER:
		for n in int(CombatData.PERKS[id]["max"]):
			all.append(id)
	var player := {"xp": 1000, "credits": 99999, "level_choices": all.slice(0, 5)}
	for s in [1.0, 1.5]:
		var size := CharacterSheet.layout_size(player, CombatData.player_stats(all, 4), s)
		check(size.x <= room.x and size.y <= room.y, "the sheet fits at scale %.1f (%s of %s)" % [s, size, room])


func test_character_sheet_rows() -> void:
	var base := CombatData.player_stats([])
	var rows := CharacterSheet.rows({"level_choices": []}, base)
	check(rows.size() == 8, "eight stat rows")
	var arrows := false
	for r in rows:
		arrows = arrows or String(r[2]) != "" or CharacterSheet.row_text(r).contains("->")
	check(not arrows, "no picks: no arrows")
	var picked := CharacterSheet.rows({"level_choices": ["vital"]}, CombatData.player_stats(["vital"]))
	check(CharacterSheet.row_text(picked[0]) == "Max HP   100 -> 115", "after vital the Max HP row reads 100 -> 115 (%s)" % CharacterSheet.row_text(picked[0]))
	check(CharacterSheet.picks_text({"level_choices": ["vital", "hot_cell"]}) == "Picks: Stubborn, Hot Cell", "pick labels in order")
	check(CharacterSheet.picks_text({"level_choices": []}) == CharacterSheet.NO_PICKS, "no picks yet")
	check(CharacterSheet.level_text({"xp": 260}) == "Level 3   XP 260 / 450", "level line (%s)" % CharacterSheet.level_text({"xp": 260}))
	check(CharacterSheet.level_text({"xp": 1200}).ends_with("MAX"), "MAX at the cap")
	var sheet := CharacterSheet.new()
	var closed := [0]
	sheet.closed.connect(func(): closed[0] += 1)
	sheet.open({"xp": 100, "credits": 3, "level_choices": ["vital"]}, CombatData.player_stats(["vital"]))
	check(sheet.visible and sheet.shown_rows()[0].contains("-> 115"), "the open sheet shows the arrow")
	sheet.handle_action("left")
	check(sheet.visible and closed[0] == 0, "read-only: moving does nothing")
	sheet.handle_action("cancel")
	check(not sheet.visible and closed[0] == 1, "cancel closes it")
	sheet.free()


func test_pause_menu_sheet_row() -> void:
	var i := PauseMenu.ITEMS.find("sheet")
	check(i >= 0 and PauseMenu.ITEMS[i + 1] == "settings", "sheet sits directly above Settings (M4-2; above load before)")
	check(PauseMenu.item_label("sheet", {}) == "Character sheet", "labelled Character sheet")
	var m := PauseMenu.new()
	var got := [0]
	m.sheet_requested.connect(func(): got[0] += 1)
	m.open({})
	m.select(i)
	m.handle_action("accept")
	check(got[0] == 1, "accept emits sheet_requested")
	m.free()


# --- M3-9: Helix Sublevel Seven and the Aperture Warden -----------------------------

const BOSS_ROOM := "sublevel_seven"


## A region world with WorldSpaces, Clay inside Sublevel Seven's antechamber.
func _boss_world(diff: String = "normal", shields: int = 0) -> Dictionary:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	c.set_tuning(diff, 0)
	c.set_boss_shields(shields)
	w["spaces"].enter(c, BOSS_ROOM)
	return w


## Walks the trigger: Clay just north of the lock, one tick.
func _start_boss(w: Dictionary, pos: Vector2 = Vector2(14.5, 15.5)) -> void:
	var c: CombatSystem = w["combat"]
	c.player["pos"] = pos
	c.step({})


func _room(c: CombatSystem, suffix: String) -> Dictionary:
	for e in c.enemies:
		if e["id"] == BOSS_ROOM + "/" + suffix:
			return e
	return {}


## Clay cannot die in a scripted fight.
func _tough(c: CombatSystem) -> void:
	c.player["max_hp"] = 1.0e9
	c.player["hp"] = 1.0e9


## Breaks n pylons (south, west, east) through _damage_enemy; adds sealed again when reseal.
func _break_pylons(c: CombatSystem, n: int, reseal: bool = true) -> void:
	for i in n:
		var p := _room(c, "e%02d_pylon" % (i + 1))
		c._damage_enemy(p, 1000.0)
	if reseal:
		for e in c.enemies:
			if CombatSystem.is_room_enemy(e) and int(e.get("wave", -1)) >= 0:
				e["sealed"] = true
				e["has_token"] = false
				e["aggro"] = false
				e["state"] = "idle"


func _room_hash(c: CombatSystem) -> int:
	var parts: Array = []
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e):
			parts.append([e["id"], e["pos"].x, e["pos"].y, e["hp"], e["state"], e["state_frame"], e["alive"]])
	return hash(JSON.stringify(parts))


func test_boss_data_shape() -> void:
	var B := CombatData.BOSS
	check(float(CombatData.ROLES["warden"]["hp"]) == 420.0 and float(CombatData.ROLES["pylon"]["hp"]) == 70.0, "Warden 420, pylon 70")
	check(B["pylon_pos"].size() == 3, "three pylons")
	for pat in B["patterns"]:
		for a in pat:
			check(B["attacks"].has(a), "pattern entry %s is an attack" % a)
	for a in B["attacks"]:
		var A: Dictionary = B["attacks"][a]
		check(int(A["windup"]) >= CombatData.WINDUP_FLOOR and int(A["active"]) >= 1 and int(A["recover"]) >= 1, "%s frames sane" % a)
	var G: Array = B["guard"]
	check(G.size() == 4 and float(G[0]) == 1.0 and float(G[3]) == 0.0, "guard 1.0 .. 0.0 (%s)" % [G])
	for i in 3:
		check(float(G[i]) >= float(G[i + 1]), "guard never rises with more pylons")
	check(B["gap"].size() == 4, "four gaps")
	for g in B["gap"]:
		check(int(g) > 0, "gap positive")
	var room := Interior.new()
	room.build(InteriorSublevelSeven.LAYOUT)
	var g: WorldGrid = room.grid
	check(g.is_water(Iso.cell_of(B["warden_pos"])), "the Warden hangs over a water cell (the well)")
	for p in B["pylon_pos"]:
		check(g.is_water(Iso.cell_of(p)), "pylon %s stands on a socket (water)" % p)
	for wave in B["adds"]:
		for add in wave:
			check(CombatData.ROLES.has(add[0]), "add %s is a role" % add[0])
			check(g.is_walkable_point(add[1], CombatData.ENEMY_RADIUS), "add at %s is walkable" % add[1])
	var lock: Rect2i = B["lock_rect"]
	for x in range(lock.position.x, lock.end.x):
		check(g.is_walkable(Vector2i(x, lock.position.y)), "lock cell %d walkable" % x)
	check(not g.is_walkable(Vector2i(lock.position.x - 1, lock.position.y)) and not g.is_walkable(Vector2i(lock.end.x, lock.position.y)),
		"the lock is the gap in the y 17 wall")
	var want := {"bolt": [50, 40, 34], "fan": [63, 50, 43], "nova": [75, 60, 51]}
	for a in want:
		var got := [CombatData.boss_windup(a, "story"), CombatData.boss_windup(a, "normal"), CombatData.boss_windup(a, "hard")]
		check(got == want[a], "%s telegraphs story / normal / hard %s (%s)" % [a, want[a], got])
		for v in got:
			check(int(v) >= CombatData.WINDUP_FLOOR, "%s never under the floor" % a)
	check(g.walkable_cells().size() == 662, "662 walkable tiles (%d)" % g.walkable_cells().size())


func test_boss_room_spawn_is_seed_free() -> void:
	for seed in ["HELIX-ALPHA-2049", "BOSS-1", "BOSS-2"]:
		var sigs: Array = []
		var nexts: Array = []
		for with_room in [false, true]:
			var w := Region.world_for(2)
			var story := StoryDirector.new()
			story.generate(seed, w["district"], 2)
			var c := CombatSystem.new()
			c.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
			if with_room:
				Region.spawn_world(w, c, story.rng)
			else:
				c.spawn_region(story.rng, w["region"])
			var street: Array = []
			for e in c.enemies:
				if not CombatSystem.is_room_enemy(e):
					street.append([e["id"], e["home"].x, e["home"].y])
			sigs.append(JSON.stringify(street))
			nexts.append(story.rng.randi())
			if with_room:
				var room: Array = []
				for e in c.enemies:
					if CombatSystem.is_room_enemy(e):
						room.append(e["id"])
						check(String(e["space"]) == BOSS_ROOM, "%s is in the room's space" % e["id"])
						check(bool(e["sealed"]) == (int(e["wave"]) >= 0), "%s sealed only when an add" % e["id"])
				check(room == ["sublevel_seven/e00_warden", "sublevel_seven/e01_pylon", "sublevel_seven/e02_pylon", "sublevel_seven/e03_pylon",
					"sublevel_seven/e04_swarm", "sublevel_seven/e05_swarm", "sublevel_seven/e06_swarm", "sublevel_seven/e07_bruiser"],
					"eight room enemies, ids as in the table (%s)" % [room])
			story.free()
		check(sigs[0] == sigs[1], "%s: the street is the same with the room" % seed)
		check(nexts[0] == nexts[1], "%s: the room draws no rng" % seed)


func test_boss_starts_and_locks() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	var g: WorldGrid = c.grid
	var started := []
	c.boss_started.connect(func(id): started.append(id))
	var wd := _room(c, "e00_warden")
	run(c, 300)
	check(wd["state"] == "idle" and c.projectiles.is_empty() and not c.boss_active, "300 ticks in the antechamber: nothing")
	check(g.is_walkable(Vector2i(14, 17)), "the lock is open")
	var windup_at := -1
	c.player["pos"] = Vector2(14.5, 18.5)
	for i in 400:
		if c.player["pos"].y > 16.5:
			c.player["pos"].y -= 0.1
		c.step({})
		if windup_at < 0 and wd["state"] == "windup":
			windup_at = i
	check(started.size() == 1 and c.boss_active, "boss_started once (%d)" % started.size())
	check(not g.is_walkable(Vector2i(14, 17)) and g.find_path(c.player["pos"], Iso.cell_center(Vector2i(14, 22))).is_empty(),
		"the lock is shut: no path to the exit")
	check(g.is_walkable_point(c.player["pos"]), "Clay stands on a walkable point")
	check(windup_at > int(CombatData.BOSS["opening_frames"]), "no windup before the opening grace (%d)" % windup_at)
	w["story"].free()


func test_warden_guarded_by_pylons() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	var phases: Array = []
	c.boss_phase_changed.connect(func(ph, st): phases.append([ph, st]))
	var wd := _room(c, "e00_warden")
	c._spawn_projectile("player", wd["pos"] + Vector2(0, 2.0), Vector2(0, -1), 16.0, 12.0, 45, 0.35)
	var deflected := false
	for i in 10:
		c.step({})
		deflected = deflected or int(wd["deflect"]) > 0
	check(float(wd["hp"]) == 420.0 and deflected, "three pylons: no damage, deflect shows (%s)" % wd["hp"])
	var losses: Array = []
	for i in 3:
		c._damage_enemy(_room(c, "e%02d_pylon" % (i + 1)), 1000.0)
		var before: float = wd["hp"]
		c._damage_enemy(wd, 100.0)
		losses.append(roundi(before - float(wd["hp"])))
	check(losses == [35, 70, 100], "the Warden loses 35, 70, 100 (%s)" % [losses])
	check(phases == [[1, 2], [2, 1], [3, 0]], "boss_phase_changed (1,2) (2,1) (3,0): %s" % [phases])
	w["story"].free()


func test_pylon_shields() -> void:
	var w := _boss_world("normal", 2)
	var c: CombatSystem = w["combat"]
	_start_boss(w)
	for i in 3:
		check(int(_room(c, "e%02d_pylon" % (i + 1))["shield"]) == 2, "pylon %d has two charges" % (i + 1))
	var p := _room(c, "e01_pylon")
	c._damage_enemy(p, 34.0)
	check(int(p["shield"]) == 2 and float(p["hp"]) == 70.0, "34 damage: still two charges")
	c._damage_enemy(p, 2.0)
	check(int(p["shield"]) == 1, "36 in all: one charge")
	c._damage_enemy(p, 100.0)
	check(int(p["shield"]) == 0 and float(p["hp"]) == 70.0, "100 more: no charge, hp untouched (overflow discarded)")
	c._damage_enemy(p, 70.0)
	check(not p["alive"], "70 more: broken")
	c.set_boss_shields(9)
	check(c.boss_shields == 3, "shields clamp to 3")
	c.set_boss_shields(-2)
	check(c.boss_shields == 0, "and to 0")
	w["story"].free()


## Records each attack the Warden starts and the frames between a recover's
## end and the next windup.
func _boss_sequence(phase: int, clay: Vector2, ticks: int) -> Dictionary:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	_break_pylons(c, phase)
	c.player["pos"] = clay
	var wd := _room(c, "e00_warden")
	var seq: Array = []
	var gaps: Array = []
	var recover_end := -1
	var last := String(wd["state"])
	for t in ticks:
		c.step({})
		c.player["pos"] = clay
		var st := String(wd["state"])
		if st != last:
			if st == "windup":
				seq.append(String(wd["attack"]))
				if recover_end >= 0:
					gaps.append(t - recover_end - 1)
			elif st == "pursue" and last == "recover":
				recover_end = t
			last = st
	var out := {"seq": seq, "gaps": gaps, "hash": _room_hash(c)}
	w["story"].free()
	return out


func test_boss_pattern_is_fixed() -> void:
	var B := CombatData.BOSS
	var far := Vector2(8.5, 11.5)  # behind the west-centre pillar, past nova_skip_range
	for phase in 4:
		var r := _boss_sequence(phase, far, 1800)
		var pat: Array = B["patterns"][phase]
		var ok: bool = r["seq"].size() >= 6
		for i in r["seq"].size():
			var want := String(pat[i % pat.size()])
			if want == "nova":
				want = "bolt"
			if r["seq"][i] != want:
				ok = false
		check(ok, "phase %d: the cycle is the pattern, novas as bolts far away (%s)" % [phase, r["seq"]])
		var gaps_ok: bool = not r["gaps"].is_empty()
		for g in r["gaps"]:
			if int(g) != int(B["gap"][phase]):
				gaps_ok = false
		check(gaps_ok, "phase %d: %d frames between attacks (%s)" % [phase, B["gap"][phase], r["gaps"]])
		var again := _boss_sequence(phase, far, 1800)
		check(again["hash"] == r["hash"] and again["seq"] == r["seq"], "phase %d: two runs the same" % phase)
	var near := _boss_sequence(1, Vector2(15.5, 9.0), 1200)
	var pat1: Array = B["patterns"][1]
	var ok1: bool = near["seq"].size() >= 3
	for i in near["seq"].size():
		if near["seq"][i] != pat1[i % pat1.size()]:
			ok1 = false
	check(ok1, "phase 1 close in: bolt, bolt, nova (%s)" % [near["seq"]])


## A fresh fight at phase, Clay at pos, the Warden's cycle set so its next
## choice is attack. Returns the world.
func _boss_attack_world(attack: String, phase: int, pos: Vector2, diff: String = "normal") -> Dictionary:
	var w := _boss_world(diff)
	var c: CombatSystem = w["combat"]
	_start_boss(w)
	_break_pylons(c, phase)
	c.player["pos"] = pos
	var wd := _room(c, "e00_warden")
	wd["cycle"] = CombatData.BOSS["patterns"][phase].find(attack)
	wd["wait"] = 0
	return w


func test_boss_attack_frames() -> void:
	# bolt and fan: nothing before the windup ends, then the shots.
	for row in [["bolt", 0, 1], ["fan", 2, 3]]:
		var w := _boss_attack_world(row[0], row[1], Vector2(8.5, 11.5))
		var c: CombatSystem = w["combat"]
		_tough(c)
		var wd := _room(c, "e00_warden")
		c.step({})
		check(wd["state"] == "windup" and wd["attack"] == row[0], "%s winds up" % row[0])
		var frames := CombatData.boss_windup(row[0], "normal")
		var early := false
		for i in frames - 1:
			c.step({})
			if not c.projectiles.is_empty():
				early = true
		check(not early and wd["state"] == "windup", "%s: nothing before %d frames" % [row[0], frames])
		c.step({})
		check(c.projectiles.size() == row[2], "%s: %d shot(s) on the last windup frame (%d)" % [row[0], row[2], c.projectiles.size()])
		if row[0] == "fan" and c.projectiles.size() == 3:
			var a0: float = rad_to_deg(c.projectiles[0]["dir"].angle_to(c.projectiles[1]["dir"]))
			var a1: float = rad_to_deg(c.projectiles[1]["dir"].angle_to(c.projectiles[2]["dir"]))
			check(absf(absf(a0) - 18.0) < 0.01 and absf(absf(a1) - 18.0) < 0.01, "fan shots 18 degrees apart (%.2f, %.2f)" % [a0, a1])
		w["story"].free()
	# nova: hit on the first active frame, once; not from 5.2 tiles; not through i-frames.
	for row in [[4.0, true, false], [5.2, false, false], [4.0, false, true]]:
		var pos := Vector2(15.0, 5.0 + float(row[0]))
		var w := _boss_attack_world("nova", 1, pos)
		var c: CombatSystem = w["combat"]
		var wd := _room(c, "e00_warden")
		c.player["max_hp"] = 1000.0
		c.player["hp"] = 1000.0
		var hp_at := {}
		var fire_tick := -1
		for t in 140:
			c.step({})
			c.player["pos"] = pos
			if wd["state"] == "attack" and fire_tick < 0:
				fire_tick = t
				if row[2]:
					c.player["iframes"] = CombatData.DASH["iframes"]
			hp_at[t] = float(c.player["hp"])
		check(fire_tick == CombatData.boss_windup("nova", "normal"), "nova fires after its windup (%d)" % fire_tick)
		var lost := 1000.0 - float(hp_at[139])
		if row[1]:
			check(hp_at[fire_tick] == 1000.0, "nova: nothing on the fire frame (one before active)")
			check(hp_at[fire_tick + 1] == 1000.0 - 22.0, "nova: 22 on the first active frame (%s)" % hp_at[fire_tick + 1])
			check(is_equal_approx(lost, 22.0), "nova: hit once only (%s)" % lost)
		else:
			check(lost == 0.0, "nova at %.1f tiles%s: no hit (%s)" % [row[0], " with i-frames" if row[2] else "", lost])
		w["story"].free()


func test_boss_difficulty() -> void:
	var want := {"story": 22.0 * 0.6, "hard": 22.0 * 1.4}
	for diff in ["story", "hard"]:
		var w := _boss_attack_world("nova", 1, Vector2(15.0, 9.0), diff)
		var c: CombatSystem = w["combat"]
		var wd := _room(c, "e00_warden")
		check(float(wd["max_hp"]) == 420.0 and float(_room(c, "e02_pylon")["max_hp"]) == 70.0, "%s: hp unchanged" % diff)
		c.player["max_hp"] = 1000.0
		c.player["hp"] = 1000.0
		c.step({})
		check(int(wd["windup_frames"]) == CombatData.boss_windup("nova", diff), "%s: the windup is scaled" % diff)
		run(c, 100)
		check(is_equal_approx(1000.0 - float(c.player["hp"]), want[diff]), "%s: nova deals %.1f (%.1f)" % [diff, want[diff], 1000.0 - float(c.player["hp"])])
		w["story"].free()
	# The Warden never waits for a token.
	var w2 := _boss_world("story")
	var c2: CombatSystem = w2["combat"]
	_tough(c2)
	_start_boss(w2)
	_break_pylons(c2, 1, false)
	var sw := _room(c2, "e04_swarm")
	sw["has_token"] = true
	check(c2.tokens_in_use() >= c2.attack_tokens(), "a Swarm holds the only token on story")
	var wd2 := _room(c2, "e00_warden")
	wd2["wait"] = 0
	var wound := false
	for i in 10:
		sw["has_token"] = true
		c2.step({})
		if wd2["state"] == "windup":
			wound = true
	check(wound, "the Warden winds up anyway")
	w2["story"].free()


func test_boss_adds_release() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	var adds: Array = []
	for s in ["e04_swarm", "e05_swarm", "e06_swarm", "e07_bruiser"]:
		adds.append(_room(c, s))
	for a in adds:
		check(a["sealed"], "%s sealed at the start" % a["id"])
	c.player["pos"] = Vector2(12.5, 3.4)
	c.player["facing"] = Vector2(0, -1)
	var t = c.nearest_visible_enemy(20.0)
	check(t == null or not bool(t.get("sealed", false)), "auto-aim never picks a sealed add")
	c.player["weapon"] = "katana"
	c.step({"attack": true})
	run(c, 20)
	check(float(adds[0]["hp"]) == 25.0, "a swing over a sealed Swarm hits nothing")
	c._damage_enemy(_room(c, "e01_pylon"), 1000.0)
	for i in 3:
		check(not adds[i]["sealed"] and adds[i]["state"] == "pursue", "%s released by the first pylon" % adds[i]["id"])
	check(adds[3]["sealed"], "the Bruiser still sealed")
	c._damage_enemy(_room(c, "e02_pylon"), 1000.0)
	check(not adds[3]["sealed"] and adds[3]["state"] == "pursue", "the Bruiser released by the second")
	var cap_ok := true
	for i in 400:
		c.step({})
		if c.tokens_in_use() > c.attack_tokens():
			cap_ok = false
	check(cap_ok, "tokens never exceed the level's cap")
	var before := 0
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e) and not e.get("sealed", false):
			before += 1
	c._damage_enemy(_room(c, "e03_pylon"), 1000.0)
	var after := 0
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e) and not e.get("sealed", false):
			after += 1
	check(before == after, "the third pylon releases nothing")
	w["story"].free()


func test_boss_immovable() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	_break_pylons(c, 3)
	var wd := _room(c, "e00_warden")
	wd["wait"] = 100000
	# A pylon: a fresh fight, one pylon left standing.
	var w2 := _boss_world()
	var c2: CombatSystem = w2["combat"]
	_tough(c2)
	_start_boss(w2)
	_room(c2, "e00_warden")["wait"] = 100000
	var py := _room(c2, "e01_pylon")
	for pair in [[c, wd, Vector2(15.0, 7.2)], [c2, py, Vector2(15.5, 14.7)]]:
		var cs: CombatSystem = pair[0]
		var e: Dictionary = pair[1]
		cs.player["pos"] = pair[2]
		cs.player["facing"] = Vector2(0, -1)
		cs.player["weapon"] = "katana"
		var pos0: Vector2 = e["pos"]
		var hp0: float = e["hp"]
		var stopped := false
		cs.step({"attack": true})
		for i in 25:
			cs.step({})
			if cs.hitstop > 0:
				stopped = true
		check(e["pos"] == pos0, "%s does not move" % e["role"])
		check(e["state"] != "stagger", "%s is not staggered" % e["role"])
		check(stopped, "%s: hit-stop applied" % e["role"])
		check(is_equal_approx(hp0 - float(e["hp"]), float(CombatData.VERBS["katana"]["damage"])), "%s hit once by the swing (%s)" % [e["role"], hp0 - float(e["hp"])])
	w["story"].free()
	w2["story"].free()


func test_boss_radius() -> void:
	for row in [[1.3, true], [1.7, false]]:
		var w := _boss_world()
		var c: CombatSystem = w["combat"]
		_tough(c)
		_start_boss(w)
		_break_pylons(c, 3)
		var wd := _room(c, "e00_warden")
		wd["wait"] = 100000
		c._spawn_projectile("player", Vector2(15.0 + float(row[0]), 12.0), Vector2(0, -1), 16.0, 12.0, 45, 0.35)
		run(c, 40)
		check((float(wd["hp"]) < 420.0) == row[1], "a shot %.1f tiles from the centre %s" % [row[0], "hits" if row[1] else "misses"])
		w["story"].free()
	check(CombatSystem.radius_of({"role": "bruiser"}) == CombatData.ENEMY_RADIUS, "a Bruiser's hit radius is unchanged (0.35 + 0.3)")


func test_auto_aim_skips_guarded() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	c.player["pos"] = Vector2(15.5, 9.0)
	var t = c.nearest_visible_enemy(10.0)
	check(t != null and t["role"] == "pylon", "the pylon, though the guarded Warden is nearer (%s)" % [t["id"] if t != null else "none"])
	t = c.nearest_visible_enemy(4.2)
	check(t != null and t["role"] == "warden", "only the guarded Warden in range: the Warden")
	w["story"].free()


func test_boss_pays_once() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	var ended: Array = []
	c.boss_ended.connect(func(id, won): ended.append([id, won]))
	var led0 := c.defeated.size()
	var xp0 := int(c.player["xp"])
	var cr0 := int(c.player["credits"])
	_break_pylons(c, 2, false)
	c._damage_enemy(_room(c, "e04_swarm"), 100.0)
	c._damage_enemy(_room(c, "e05_swarm"), 100.0)
	check(c.defeated.size() == led0 and int(c.player["xp"]) == xp0, "pylons and adds pay nothing and enter no ledger yet")
	c._damage_enemy(_room(c, "e00_warden"), 5000.0)
	check(int(c.player["xp"]) == xp0 + 300 and int(c.player["credits"]) == cr0 + 150, "the Warden pays 300 xp and 150 credits")
	var all_in := true
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e) and (e["alive"] or not c.defeated.has(e["id"])):
			all_in = false
	check(all_in and c.defeated.size() == led0 + 8, "all eight room ids enter the ledger at once")
	check(c.grid.is_walkable(Vector2i(14, 17)) and not c.boss_active, "the lock opens")
	check(ended == [[CombatData.BOSS_WARDEN_ID, true]], "boss_ended(id, true) once (%s)" % [ended])
	check(c.projectiles.is_empty(), "no projectile left")
	check(c.boss_view().is_empty(), "boss_view is {} after the win")
	# Save, JSON, a fresh world, load.
	var save := c.to_save()
	save["player"].merge(w["spaces"].to_save(), true)
	var back: Dictionary = JSON.parse_string(JSON.stringify(save))
	var w2 := _spaces_world()
	var c2: CombatSystem = w2["combat"]
	BotRunner.apply_checkpoint(c2, back)
	BotRunner.apply_spaces(w2["spaces"], c2, back["player"])
	check(c2.space == BOSS_ROOM and c2.boss_defeated(), "loaded in the room, the Warden in the ledger")
	var dead := true
	for e in c2.enemies:
		if CombatSystem.is_room_enemy(e) and e["alive"]:
			dead = false
	check(dead, "every room enemy stays defeated")
	var xp1 := int(c2.player["xp"])
	c2.player["pos"] = Vector2(14.5, 10.5)
	run(c2, 30)
	check(not c2.boss_active and int(c2.player["xp"]) == xp1, "the room is quiet: no fight, no xp again")
	w["story"].free()
	w2["story"].free()


func test_boss_resets_on_death_and_load() -> void:
	# (a) Clay dies mid-fight; the bot's restore regenerates the world.
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	var cp := c.to_save()
	cp["player"].merge(sp.to_save(), true)
	_start_boss(w)
	_break_pylons(c, 2, false)
	c._damage_enemy(_room(c, "e00_warden"), 220.0 / 0.7)  # one pylon standing: guard 0.7
	check(is_equal_approx(float(_room(c, "e00_warden")["hp"]), 200.0), "the Warden at 200")
	c.player["hp"] = 0.0
	var story: StoryDirector = w["story"]
	story.generate(SEED, w["district"], 2)
	c.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]), SEED)
	Region.spawn_world(w, c, story.rng)
	BotRunner.apply_checkpoint(c, cp)
	BotRunner.apply_spaces(sp, c, cp["player"])
	var fresh := float(_room(c, "e00_warden")["hp"]) == 420.0
	for i in 3:
		fresh = fresh and float(_room(c, "e%02d_pylon" % (i + 1))["hp"]) == 70.0 and _room(c, "e%02d_pylon" % (i + 1))["alive"]
	for s in ["e04_swarm", "e05_swarm", "e06_swarm", "e07_bruiser"]:
		fresh = fresh and _room(c, s)["sealed"] and _room(c, s)["alive"]
	check(fresh, "after a death: pylons 70, Warden 420, adds sealed")
	check(c.grid.is_walkable(Vector2i(14, 17)) and not c.boss_active, "the lock open, no fight")
	var room_ids := 0
	for id in c.defeated:
		if String(id).begins_with(BOSS_ROOM + "/"):
			room_ids += 1
	check(room_ids == 0, "no room id in the ledger")
	# (b) a save made mid-fight.
	_start_boss(w)
	_break_pylons(c, 2, false)
	c.player["pos"] = Vector2(15.0, 10.0)
	c.player["hp"] = c.player["max_hp"] * 0.5
	var save := c.to_save()
	save["player"].merge(sp.to_save(), true)
	var leaked := false
	for e in save["enemies"]:
		if String(e["id"]).begins_with(BOSS_ROOM):
			leaked = true
	for z in save["zones"]:
		for e in save["zones"][z]["enemies"]:
			if String(e["id"]).begins_with(BOSS_ROOM):
				leaked = true
	check(not leaked and not save["zones"].has(BOSS_ROOM), "no room enemy in any enemies list, no room ledger yet")
	var back: Dictionary = JSON.parse_string(JSON.stringify(save))
	var w2 := _spaces_world()
	var c2: CombatSystem = w2["combat"]
	BotRunner.apply_checkpoint(c2, back)
	BotRunner.apply_spaces(w2["spaces"], c2, back["player"])
	check(c2.space == BOSS_ROOM and c2.player["pos"] == Iso.cell_center(InteriorSublevelSeven.LAYOUT["spawn"]),
		"loaded at the room's spawn (%s)" % [c2.player["pos"]])
	check(is_equal_approx(float(c2.player["hp"]) / float(c2.player["max_hp"]), 0.5), "hp as saved")
	check(not c2.boss_active and float(_room(c2, "e00_warden")["hp"]) == 420.0, "the fight is not running and fresh")
	w["story"].free()
	w2["story"].free()


func test_boss_ledger_survives_pack() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	_break_pylons(c, 3)
	c._damage_enemy(_room(c, "e00_warden"), 5000.0)
	var out := SaveStore.pack_region(SEED, 2, "new", 10, "canal_edge", c.to_save()["player"],
		c.zones_to_save(), w["story"].to_save(), {})
	var zones := SaveStore.region_zones(out)
	check(zones.has(BOSS_ROOM) and zones[BOSS_ROOM]["defeated"].size() == 8, "pack keeps the room's ledger")
	var w2 := _spaces_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_zones(zones)
	check(c2.boss_defeated() and not _room(c2, "e00_warden")["alive"], "and it loads")
	var w3 := _spaces_world()
	var c3: CombatSystem = w3["combat"]
	var old := zones.duplicate(true)
	old.erase(BOSS_ROOM)
	c3.apply_zones(old)
	check(not c3.boss_defeated() and _room(c3, "e00_warden")["alive"], "an old save without it: the room is fresh")
	w["story"].free()
	w2["story"].free()
	w3["story"].free()


func test_boss_leaves_street_alone() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	var h0 := _room_hash(c)
	var stepped_room := false
	for i in 3000:
		c.player["pos"] = Vector2(15.0 + float(i % 7) * 0.1, 5.0)  # the street under the room's coordinates
		c.step({})
		if _room_hash(c) != h0:
			stepped_room = true
	check(not stepped_room, "no room enemy steps or changes while Clay is on the street")
	check(c.zones_to_save().size() == w["region"].zone_ids().size(), "the street's save has no room entry")
	w["story"].free()


func test_boss_cyberdeck() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	var wd := _room(c, "e00_warden")
	var py := _room(c, "e01_pylon")
	# Guarded: the hack's damage and burn are multiplied by 0.
	c._apply_hack(wd)
	check(float(wd["hp"]) == 420.0, "a Hack on the guarded Warden deals nothing")
	check(not CombatSystem.is_turned(wd), "the Warden is never turned")
	check(int(wd["stun"]) == CombatData.hack_stun_frames(CombatData.ROLES["warden"]) and wd["state"] == "stagger", "the Warden is stunned for half time")
	run(c, int(wd["stun"]) + 2)
	check(wd["state"] == "pursue" and int(wd["stun_guard"]) > 0, "after the stun: back to its loop, stun-guarded")
	c._apply_hack(wd)
	check(wd["state"] != "stagger" and int(wd["stun"]) == 0, "a second Hack inside the guard does not stun")
	run(c, 200)
	check(float(wd["hp"]) == 420.0, "burn ticks on the guarded Warden do nothing")
	c._apply_hack(py)
	check(py["state"] != "stagger" and int(py["stun"]) == 0 and not CombatSystem.is_turned(py), "a pylon ignores stun and is never turned")
	run(c, 200)
	check(is_equal_approx(float(py["hp"]), 70.0 - 6.0 - 24.0), "a pylon takes the Hack and its burn in full (%s)" % py["hp"])
	# hack_target skips sealed adds.
	c.player["pos"] = Vector2(12.5, 3.6)
	var t = c.hack_target()
	check(t == null or not bool(t.get("sealed", false)), "hack_target never picks a sealed add")
	w["story"].free()


func test_bot_beats_warden() -> void:
	var base := {"generation_version": 2, "start_space": BOSS_ROOM, "until_boss": true}
	var runs := [["normal", 0, 2], ["story", 0, 1], ["normal", 2, 99], ["hard", 0, -1]]
	var normal := {}
	for row in runs:
		var o := base.duplicate()
		o["difficulty"] = row[0]
		if int(row[1]) > 0:
			o["boss_shields"] = row[1]
		var r := BotRunner.run_headless(SEED, o)
		print("  BOT boss difficulty=%s shields=%d: %s ticks=%d deaths=%d" % [row[0], row[1], r["result"], r["ticks"], r["deaths"]])
		if int(row[2]) < 0:
			continue  # Hard is run and printed, not asserted
		check(r["result"] == "done" and bool(r["boss_defeated"]), "the bot beats the Warden on %s with %d shields (%s)" % [row[0], row[1], r["result"]])
		check(int(r["deaths"]) <= int(row[2]), "%s: at most %d deaths (%d)" % [row[0], row[2], r["deaths"]])
		if row[0] == "normal" and int(row[1]) == 0:
			normal = r
	if not normal.is_empty():
		var rep := BotRunner.run_headless("ignored", {"replay": normal["replay"]})
		check(rep["result"] == "done" and rep["state_hash"] == normal["state_hash"], "the boss run replays to the same hash (%s)" % rep["result"])


func test_boss_view_and_hud() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	check(c.boss_view().is_empty(), "boss_view is {} before the start")
	_start_boss(w)
	var bv := c.boss_view()
	var keys_ok := true
	for k in ["name", "hp", "max_hp", "guard", "phase", "pylons"]:
		if not bv.has(k):
			keys_ok = false
	check(keys_ok and bv["pylons"].size() == 3 and bv["guard"] == 0.0 and bv["name"] == "APERTURE WARDEN", "boss_view has the documented keys (%s)" % [bv])
	var screen := Rect2(0, 0, 1280, 800)
	var r := Hud.boss_rect()
	check(screen.encloses(r), "the boss block is inside 1280x800 (%s)" % [r])
	var hp_rect := Rect2(Hud.MARGIN, Hud.MARGIN, Hud.hp_bar_width(float(CombatData.STAT_CLAMPS["max_hp"][1])), 12)
	check(not r.intersects(hp_rect), "clear of the widest health bar (%s, %s)" % [r, hp_rect])
	var toast_rect := Rect2(Hud.MARGIN, Hud.TOAST_TOP, Hud.TOAST_W, 80)
	check(not r.intersects(toast_rect), "clear of the toast column")
	var hud := Hud.new()
	var root := Control.new()
	hud._build_boss(root)
	hud._boss_root.get_parent().remove_child(hud._boss_root)
	hud.add_child(hud._boss_root)
	hud.set_boss(bv)
	check(hud.boss_shown(), "set_boss shows the bar")
	check(hud._boss_guard.visible, "GUARDED while the guard is 0")
	_break_pylons(c, 1)
	hud.set_boss(c.boss_view())
	check(not hud._boss_guard.visible, "no GUARDED once a pylon is down")
	hud.set_boss({})
	check(not hud.boss_shown(), "{} hides it")
	c._damage_enemy(_room(c, "e00_warden"), 5000.0)
	check(c.boss_view().is_empty(), "boss_view is {} after the win")
	root.free()
	hud.free()
	w["story"].free()


func test_boss_kit_contract() -> void:
	for role in ["warden", "pylon"]:
		var n := BossKit.build(role)
		check(n != null, "BossKit builds %s" % role)
		for child in ["Body", "Ring", "Telegraph", "Bar"]:
			check(n.get_node_or_null(child) != null, "%s has %s" % [role, child])
		check(not n.get_node("Bar").visible, "%s: Bar hidden" % role)
		n.free()
	check(BossKit.build("bruiser") == null, "anything else: null")
	var wv := ActorView.create("char.warden")
	var bv := ActorView.create("char.bruiser")
	var wa := BuildingKit.aabb_of(wv.get_node("Body"))
	var ba := BuildingKit.aabb_of(bv.get_node("Body"))
	check(wa.size.x > ba.size.x and wa.size.y > ba.size.y, "the Warden is wider and taller than a Bruiser (%s vs %s)" % [wa.size, ba.size])
	var pv := ActorView.create("char.pylon")
	check(pv != null and pv.get_node_or_null("Body/Top") != null, "ActorView.create returns the pylon")
	check(ActorView.pick_enemy({"alive": true, "role": "warden", "state": "windup", "state_frame": 3})["logical"] == "idle", "pick_enemy: idle for the boss")
	bv.free()
	pv.free()
	wv.free()
	# _sync_boss shows only what the attack needs.
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	root.add_child(view)  # the telegraph is placed with global transforms
	view.build(w["district"], c, w["story"], rig, w["region"], w["spaces"])
	var wd := _room(c, "e00_warden")
	var v: ActorView = view.enemy_views.get(wd["id"])
	check(v != null, "the room's views exist once Clay is inside")
	if v != null:
		var tele: Node3D = v.get_node("Telegraph")
		var shown := func() -> Array:
			var out: Array = []
			for n in ["Line0", "Line1", "Line2", "Disc"]:
				if tele.visible and tele.get_node(n).visible:
					out.append(n)
			return out
		view._sync_boss(v, wd, 0.0)
		check(shown.call().is_empty(), "nothing outside a windup")
		for row in [["bolt", ["Line0"]], ["fan", ["Line0", "Line1", "Line2"]], ["nova", ["Disc"]]]:
			wd["attack"] = row[0]
			wd["state"] = "windup"
			wd["state_frame"] = 10
			wd["windup_frames"] = 40
			view._sync_boss(v, wd, 0.0)
			check(shown.call() == row[1], "%s windup shows %s (%s)" % [row[0], row[1], shown.call()])
		wd["state"] = "attack"
		wd["state_frame"] = 2
		view._sync_boss(v, wd, 0.0)
		check(shown.call() == ["Disc"], "the disc stays through the nova's active frames")
		wd["state"] = "recover"
		view._sync_boss(v, wd, 0.0)
		check(shown.call().is_empty(), "and goes in recover")
	root.remove_child(view)
	view.free()
	rig.free()
	w["story"].free()


# --- M3-10: the Paper Lantern, the Hacker and the Stalker -------------------------

const LANTERN := "paper_lantern"
const LANTERN_LANDMARKS := ["okafor_booth", "lantern_bar", "lantern_stage"]


func test_paper_lantern_layout() -> void:
	var L: Dictionary = DowntownRegion.interiors().get(LANTERN, {})
	check(not L.is_empty() and L == InteriorPaperLantern.LAYOUT, "the region's interiors include the Lantern's layout")
	var room := Interior.new()
	room.build(L)
	check(room.id == LANTERN and room.grid.size == Vector2i(24, 16), "24 x 16 (%s)" % room.grid.size)
	var reach := _flood(room.grid, room.spawn())
	check(reach.size() == 290, "290 walkable tiles from the spawn (%d)" % reach.size())
	check(room.grid.walkable_cells().size() == 290, "and they are one piece (%d walkable)" % room.grid.walkable_cells().size())
	for c in room.exits() + L["evidence_sites"] + L["street_lights"]:
		check(reach.has(Vector2i(c)), "cell %s reached" % [c])
	for id in LANTERN_LANDMARKS:
		check(reach.has(Vector2i(room.landmark(id)["cell"])), "landmark %s reached" % id)
	var cells := {}
	var overlap := false
	for b in L["buildings"]:
		for x in range(int(b[0]), int(b[0]) + int(b[2])):
			for y in range(int(b[1]), int(b[1]) + int(b[3])):
				if cells.has(Vector2i(x, y)):
					overlap = true
				cells[Vector2i(x, y)] = true
		check(BuildingKit.CODE_KINDS.has(String(b[6])), "kind %s is built in code" % b[6])
	check(not overlap, "no row overlaps another")
	check(room.clue_place() == "okafor_booth", "its nameless clues are at Okafor's booth")
	var other := Interior.new()
	other.build(DowntownRegion.interiors()["clay_office"])
	check(other.clue_place() == "", "a room without the key has no clue place")
	var bible := FileAccess.get_file_as_string("res://docs/story/BIBLE.md")
	for id in LANTERN_LANDMARKS:
		check(bible.contains("`%s`" % id) and bible.contains(String(room.landmark(id)["name"])), "the bible names %s" % id)
	check(not CaseData.PLACES.has("okafor_booth"), "no clue names the room's landmarks (not in CaseData.PLACES)")


func test_lantern_clue_place() -> void:
	var cw := _case_world()
	check(cw.place_cell(LANTERN, "") == {"space": LANTERN, "cell": Vector2i(19, 12)}, "place '' in the Lantern is Okafor's booth (%s)" % [cw.place_cell(LANTERN, "")])
	var office: Interior = cw.interiors["clay_office"]
	check(cw.place_cell("clay_office", "") == {"space": "clay_office", "cell": Vector2i(office.exits()[0]) + Vector2i(0, -1)},
		"the precinct still falls back to one tile inside its exit")
	var case := CaseGenerator.frozen(_cast(), _site_counts())
	var pt := cw.point(_case_clue(case, "c_lie_okafor"))
	check(pt.get("space", "") == LANTERN and pt.get("cell", Vector2i(-1, -1)) == Vector2i(19, 12), "c_lie_okafor is at the booth (%s)" % [pt])


func test_okafor_stands_at_his_booth() -> void:
	var story := _bound_story()
	_story_played_to(story, 7)
	check(story.state.beat == 7, "the Canon Case reached beat 7 (%d)" % story.state.beat)
	var cw: CaseWorld = story.world
	var row := {}
	for r in cw.people_rows(story.case, story.state):
		if r["person"] == "okafor":
			row = r
	check(not row.is_empty() and row["space"] == LANTERN, "Okafor stands in the Lantern (%s)" % [row])
	if row.is_empty():
		story.free()
		return
	var booth := Iso.cell_center(Vector2i(19, 12))
	check(Iso.cell_center(row["cell"]).distance_to(booth) <= 1.6, "within reach of booth four")
	var door: Vector2i = cw.region.door(LANTERN)["cell"]
	check(not cw.try_find(story, "c_lie_okafor", "", Iso.cell_center(door)), "not found from the street door")
	check(cw.try_find(story, "c_lie_okafor", LANTERN, booth), "found at the booth")
	story.free()


func test_lantern_has_no_enemies() -> void:
	var w := make_region_world()
	for e in w["combat"].enemies:
		check(String(e["space"]) != LANTERN and String(e["zone"]) != LANTERN, "%s is not in the Lantern" % e["id"])
	check(InteriorPaperLantern.LAYOUT["encounter_sites"].is_empty(), "the room has no encounter sites")
	w["story"].free()


## An open arena for the M3-10 role tests: Clay at (20.5, 15.5) on a 40 x 30
## grid, then one enemy per placement [role, offset from Clay], in order.
## Clay cannot die. walls: grid rows (x, y, w, h).
func m310_arena(placements: Array, walls: Array = []) -> Dictionary:
	var g := WorldGrid.new()
	g.build({"size": Vector2i(40, 30), "buildings": walls})
	var c := CombatSystem.new()
	var at := Vector2(20.5, 15.5)
	c.setup(g, at)
	c.player["max_hp"] = 100000.0
	c.player["hp"] = 100000.0
	for i in placements.size():
		var pl: Array = placements[i]
		var e := CombatSystem._new_enemy("t/e%02d_%s" % [i, pl[0]], String(pl[0]), i, at + Vector2(pl[1]), "")
		c.enemies.append(e)
	return {"combat": c, "list": c.enemies}


func _wake(c: CombatSystem, e: Dictionary) -> void:
	e["aggro"] = true
	c._set_state(e, "pursue")
	e["state_frame"] = CombatData.MIN_DWELL


func test_hacker_shields_nearest_ally() -> void:
	# Clay far west; the Hacker at +10, its allies 3 and 6 tiles south of it.
	var w := m310_arena([["hacker", Vector2(10, 0)], ["bruiser", Vector2(10, 3)], ["bruiser", Vector2(10, -6)]])
	var c: CombatSystem = w["combat"]
	var h: Dictionary = w["list"][0]
	var near: Dictionary = w["list"][1]
	var far: Dictionary = w["list"][2]
	c.player["pos"] = Vector2(2.5, 15.5)
	for e in w["list"]:
		_wake(c, e)
	var fired: Array = []
	c.shield_changed.connect(func(id, on): fired.append([id, on]))
	check(c.shield_target(h) == near, "the nearer ally is the target")
	var took_token := false
	for f in 120:
		c.step({})
		took_token = took_token or h["has_token"]
		if CombatSystem.shield_of(near) > 0.0:
			break
	check(CombatSystem.shield_of(near) == 30.0 and CombatSystem.shield_of(far) == 0.0, "the nearer has 30, the other 0 (%s, %s)" % [near["support_shield"], far["support_shield"]])
	check(fired == [[near["id"], true]], "shield_changed fired once with true (%s)" % [fired])
	check(not took_token, "a shield cast takes no attack token")
	check(c.shield_target(h) == far, "next time it would pick the bare one")


func test_shield_soaks_then_breaks() -> void:
	var w := m310_arena([["bruiser", Vector2(6, 0)], ["hacker", Vector2(9, 0)]])
	var c: CombatSystem = w["combat"]
	var b: Dictionary = w["list"][0]
	var h: Dictionary = w["list"][1]
	var fired: Array = []
	c.shield_changed.connect(func(id, on): fired.append([id, on]))
	b["support_shield"] = 30.0
	b["support_shield_until"] = c.frame + 360
	check(c._damage_enemy(b, 20.0), "a hit the shield takes whole is reported soaked")
	check(b["hp"] == 90.0 and is_equal_approx(CombatSystem.shield_of(b), 10.0), "20 damage: hp untouched, shield 10")
	check(b["flash"] > 0, "a soaked hit still flashes")
	check(not c._damage_enemy(b, 20.0), "a hit that gets through is not soaked")
	check(b["hp"] == 80.0 and CombatSystem.shield_of(b) == 0.0, "20 more: 10 hp lost (%s)" % b["hp"])
	check(fired == [[b["id"], false]], "shield_changed(false) on the break (%s)" % [fired])
	# A soaked katana hit does not stagger.
	b["support_shield"] = 30.0
	b["support_shield_until"] = c.frame + 360
	c.stats["katana_damage_mult"] = 0.5
	b["pos"] = c.player["pos"] + Vector2(1.0, 0)
	c.player["facing"] = Vector2(1, 0)
	c.player["weapon"] = "katana"
	c.step({"attack": true})
	for f in 12:
		c.step({})
	check(b["hp"] == 80.0 and CombatSystem.shield_of(b) > 0.0, "the swing was soaked (hp %s, shield %s)" % [b["hp"], b["support_shield"]])
	check(b["state"] != "stagger", "a soaked hit does not stagger (%s)" % b["state"])
	# Left alone it drops after 360 frames.
	b["support_shield_until"] = c.frame + 360
	fired.clear()
	for f in 359:
		c.step({})
	check(CombatSystem.shield_of(b) > 0.0, "still up at 359 frames")
	c.step({})
	check(CombatSystem.shield_of(b) == 0.0 and fired == [[b["id"], false]], "dropped by itself after 360 (%s)" % [fired])
	# Never cast on a shielded ally, never over 30.
	_wake(c, b)
	_wake(c, h)
	b["support_shield"] = 30.0
	b["support_shield_until"] = c.frame + 100000
	check(c.shield_target(h) == null, "a shielded ally is never a target")
	var most := 0.0
	b["support_shield"] = 0.0
	b["support_shield_until"] = 0
	for f in 1500:
		c.step({})
		for e in c.enemies:
			most = maxf(most, CombatSystem.shield_of(e))
	check(most <= 30.0, "a shield never exceeds 30 (%s)" % most)


func test_hacker_jams_when_alone() -> void:
	var w := m310_arena([["hacker", Vector2(5, 0)]])
	var c: CombatSystem = w["combat"]
	var h: Dictionary = w["list"][0]
	_wake(c, h)
	var bolt := {}
	var token := false
	for f in 120:
		c.step({})
		token = token or (h["state"] == "windup" and h["has_token"])
		for pr in c.projectiles:
			if pr["owner"] == "enemy":
				bolt = pr
		if not bolt.is_empty():
			break
	check(token, "a jam cast takes a token")
	check(bolt.get("effect", "") == "jam" and c.projectiles.size() == 1, "one bolt with effect jam (%s)" % [bolt])
	for f in 120:
		c.step({})
		if c.is_jammed():
			break
	check(c.is_jammed(), "the bolt jammed Clay")
	h["alive"] = false  # no second bolt from it
	var hit_at: int = c.player["jam_until"] - 180
	check(hit_at <= c.frame and hit_at >= c.frame - 1, "jammed for 180 frames from the hit (until %d, now %d)" % [c.player["jam_until"], c.frame])
	c.player["stamina"] = 40.0
	var rose := false
	var sprint_ok := false
	for f in 60:
		c.step({"move": Vector2(0, 1), "sprint": true})
		rose = rose or c.player["stamina"] > 40.0
		sprint_ok = sprint_ok or c.can_sprint() or c.is_sprinting()
	check(not rose, "stamina does not rise while jammed")
	check(not sprint_ok, "no sprint while jammed")
	# A second bolt at frame 60 of the jam refreshes, never extends.
	c._spawn_projectile("enemy", c.player["pos"], Vector2(1, 0), 0.0, 1.0, 10, 0.25)
	c.projectiles.back()["effect"] = "jam"
	c.step({})
	check(c.player["jam_until"] == c.frame + 180, "a second hit refreshes to 180 ahead (%d at %d)" % [c.player["jam_until"], c.frame])
	check(c.player["jam_until"] - c.frame <= CombatData.SUPPORT["jam_frames_max"], "never more than the clamp ahead")
	c.step({})  # the bolt is gone
	for f in 181:
		c.step({})
	check(not c.is_jammed() and c.can_sprint(), "the jam ends")
	var before: float = c.player["stamina"]
	c.step({})
	check(c.player["stamina"] > before or before >= c.player["max_stamina"], "and stamina refills again")
	# A dash's i-frames beat the bolt.
	c.player["iframes"] = 12
	c._spawn_projectile("enemy", c.player["pos"], Vector2(1, 0), 0.0, 1.0, 10, 0.25)
	c.projectiles.back()["effect"] = "jam"
	c.step({})
	check(not c.is_jammed(), "a dash through the bolt is not jammed")
	check(not c.to_save()["player"].has("jam_until"), "the jam is never saved")


func test_hacker_cooldown_and_distance() -> void:
	var w := m310_arena([["hacker", Vector2(5, 0)]])
	var c: CombatSystem = w["combat"]
	var h: Dictionary = w["list"][0]
	_wake(c, h)
	var starts: Array = []
	var last := ""
	for f in 1200:
		c.step({})
		if h["state"] == "windup" and last != "windup":
			starts.append(c.frame)
		last = h["state"]
		c.player["iframes"] = 2  # bolts pass: only the cadence is under test
	var gaps_ok := starts.size() >= 3
	for i in range(1, starts.size()):
		gaps_ok = gaps_ok and int(starts[i]) - int(starts[i - 1]) >= 240
	check(gaps_ok, "casts of one Hacker are at least 240 frames apart (%s)" % [starts])
	# Backs away from Clay at 3 tiles like a Sniper.
	h["pos"] = c.player["pos"] + Vector2(3, 0)
	_wake(c, h)
	h["cast_at"] = c.frame + 10000
	for f in 60:
		c.step({})
	check(h["pos"].distance_to(c.player["pos"]) > 4.0, "it backs away (%.2f)" % h["pos"].distance_to(c.player["pos"]))
	# Killing it leaves its ally's shield to time out.
	var w2 := m310_arena([["hacker", Vector2(8, 0)], ["bruiser", Vector2(8, 2)]])
	var c2: CombatSystem = w2["combat"]
	var h2: Dictionary = w2["list"][0]
	var b2: Dictionary = w2["list"][1]
	c2.player["pos"] = Vector2(2.5, 15.5)
	_wake(c2, h2)
	_wake(c2, b2)
	for f in 120:
		c2.step({})
		if CombatSystem.shield_of(b2) > 0.0:
			break
	check(CombatSystem.shield_of(b2) > 0.0, "the ally is shielded")
	c2._damage_enemy(h2, 999.0)
	check(not h2["alive"] and CombatSystem.shield_of(b2) > 0.0, "the Hacker falls, the shield stays")
	for f in 400:
		c2.step({})
	check(CombatSystem.shield_of(b2) == 0.0, "then it times out")


func test_stalker_never_attacks_unseen() -> void:
	var w := m310_arena([["stalker", Vector2(4, 2)]])
	var c: CombatSystem = w["combat"]
	var s: Dictionary = w["list"][0]
	_wake(c, s)
	var prev := String(s["state"])
	var bad := 0
	var windups := 0
	var left_vanish := -1000
	var early := 0
	c.player_hurt.connect(func(_a):
		if c.frame - left_vanish < CombatData.windup_for("stalker", "normal"):
			early += 1)
	for f in 3000:
		var dir := Vector2(0, 1) if (f / 60) % 2 == 0 else Vector2(0, -1)
		c.step({"move": dir})
		c.player["hp"] = c.player["max_hp"]
		var now := String(s["state"])
		if now != prev:
			if now in ["windup", "attack"] and prev not in ["pursue", "windup"]:
				bad += 1
			if now == "windup":
				windups += 1
			if prev == "vanish":
				left_vanish = c.frame
		prev = now
	check(windups >= 5, "it does attack (%d windups)" % windups)
	check(bad == 0, "every windup came from pursue, never from vanish (%d bad)" % bad)
	check(early == 0, "no damage within a telegraph of leaving the fade (%d)" % early)


func test_stalker_flanks() -> void:
	var w := m310_arena([["stalker", Vector2(5, 0)]])
	var c: CombatSystem = w["combat"]
	var s: Dictionary = w["list"][0]
	c.player["facing"] = Vector2(1, 0)
	_wake(c, s)
	var at := -1
	for f in 240:
		c.step({})
		c.player["facing"] = Vector2(1, 0)
		if s["state"] == "windup":
			at = f
			break
	check(at >= 0, "it attacks within 240 ticks (%d)" % at)
	check(s["pos"].x < c.player["pos"].x, "from behind Clay (stalker x %.2f, Clay x %.2f)" % [s["pos"].x, c.player["pos"].x])
	# A wall right behind Clay: it attacks from the front and does not stall.
	var w2 := m310_arena([["stalker", Vector2(5, 0)]], [[18, 10, 2, 11]])
	var c2: CombatSystem = w2["combat"]
	var s2: Dictionary = w2["list"][0]
	c2.player["facing"] = Vector2(1, 0)
	_wake(c2, s2)
	var at2 := -1
	for f in 240:
		c2.step({})
		c2.player["facing"] = Vector2(1, 0)
		if s2["state"] == "windup":
			at2 = f
			break
	check(at2 >= 0 and s2["pos"].x > c2.player["pos"].x, "with a wall behind him it comes from the front (%d, x %.2f)" % [at2, s2["pos"].x])


func test_stalker_vanishes_once_per_attack() -> void:
	var w := m310_arena([["stalker", Vector2(-0.9, 0)]])
	var c: CombatSystem = w["combat"]
	var s: Dictionary = w["list"][0]
	_wake(c, s)
	var prev := ""
	var from := ""
	for f in 200:
		prev = String(s["state"])
		c.step({})
		c.player["hp"] = c.player["max_hp"]
		if s["state"] == "vanish":
			from = prev
			break
	check(s["state"] == "vanish" and from == "recover", "after a recover it fades (%s from %s)" % [s["state"], from])
	check(c.nearest_visible_enemy(20.0) == null, "the Pulse Gun's aim loses it")
	check(not s["has_token"], "no token while faded")
	var d0: float = s["pos"].distance_to(c.player["pos"])
	for f in 30:
		c.step({})
	check(s["pos"].distance_to(c.player["pos"]) > d0 + 1.0, "it moves away while nearer than 5 tiles")
	for f in 59:
		c.step({})
	check(s["state"] == "vanish", "still faded at 89 frames")
	c.step({})
	check(s["state"] == "pursue", "back to pursue after 90 (%s)" % s["state"])
	# No second fade without an attack between.
	c._set_state(s, "recover")
	s["state_frame"] = int(CombatData.ROLES["stalker"]["recover"]) - 1
	c.step({})
	check(s["state"] == "pursue", "a recover with no attack since the fade does not fade again (%s)" % s["state"])
	# A hit during the fade staggers it and ends the fade.
	s["vanished_since_attack"] = false
	c._set_state(s, "recover")
	s["state_frame"] = int(CombatData.ROLES["stalker"]["recover"]) - 1
	c.step({})
	check(s["state"] == "vanish", "after another attack it may fade again")
	c._damage_enemy(s, 1.0)
	c._stagger(s, 12)
	check(s["state"] == "stagger", "a hit during the fade staggers it")
	for f in 14:
		c.step({})
	check(s["state"] == "pursue", "and the fade is over (%s)" % s["state"])


func test_new_roles_meet_actor_contract() -> void:
	for role in ["hacker", "stalker"]:
		check(CombatData.ROLES.has(role) and AssetTable.CHARACTERS.has("char." + role), "%s has numbers and a character row" % role)
		var C: Dictionary = AssetTable.CHARACTERS.get("char." + role, {})
		check(Palette.BY_NAME.has(String(C.get("ring", ""))), "%s has a ring colour" % role)
		for st in ["idle", "pursue", "windup", "attack", "recover", "stagger", "return", "vanish", "defeated"]:
			var pk := ActorView.pick_enemy(_enemy_dict(role, st, 3))
			var clip := ActorView.clip_for("char." + role, String(pk["logical"]))
			check(clip != "", "%s: %s maps to a clip (%s)" % [role, st, pk["logical"]])
		check(WorldView3D.CAST_ROLES.has(role) or WorldView3D.CAST_ROLES.has("char." + role), "%s is in the view's cast" % role)
	check(ActorView.pick_enemy(_enemy_dict("stalker", "vanish", 3))["logical"] == "move", "vanish plays the move clip")


## The first ten enemy homes per zone for SEED, recorded on main 6bdaeb5 before
## M3-10 changed four roster tokens in place: the positions must not move.
const M310_HOMES := {
	"precinct_row": [Vector2(13.5, 91.5), Vector2(13.5, 53.5), Vector2(14.2, 53.95), Vector2(12.95, 54.1), Vector2(45.5, 53.5), Vector2(45.5, 93.5)],
	"helix_plaza": [Vector2(70.5, 47.5), Vector2(23.5, 48.5), Vector2(1.5, 48.5), Vector2(52.5, 48.5), Vector2(57.5, 35.5), Vector2(58.2, 35.95), Vector2(56.95, 36.1), Vector2(18.5, 1.5)],
	"neon_arcade": [Vector2(66.5, 97.5), Vector2(91.5, 118.5), Vector2(92.2, 118.95), Vector2(90.95, 119.1), Vector2(91.5, 92.5), Vector2(92.2, 92.95), Vector2(90.95, 93.1), Vector2(91.5, 105.5), Vector2(61.5, 118.5), Vector2(61.5, 80.5)],
	"the_stacks": [Vector2(115.5, 85.5), Vector2(143.5, 112.5), Vector2(155.5, 92.5), Vector2(138.5, 61.5), Vector2(111.5, 118.5), Vector2(112.2, 118.95), Vector2(110.95, 119.1), Vector2(126.5, 107.5), Vector2(127.2, 107.95), Vector2(125.95, 108.1)],
	"canal_edge": [Vector2(108.5, 48.5), Vector2(110.5, 14.5), Vector2(140.5, 48.5), Vector2(91.5, 29.5), Vector2(158.5, 48.5), Vector2(75.5, 47.5), Vector2(76.2, 47.95), Vector2(74.95, 48.1), Vector2(152.5, 32.5), Vector2(158.5, 16.5)],
}


func test_rosters_still_56() -> void:
	var want := {"precinct_row": 6, "helix_plaza": 8, "neon_arcade": 14, "the_stacks": 16, "canal_edge": 12}
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var per := {}
	var roles := {}
	for e in c.enemies:
		if CombatSystem.is_room_enemy(e):
			continue
		var z := String(e["zone"])
		if not per.has(z):
			per[z] = []
		per[z].append(e)
		if e["role"] in ["hacker", "stalker"]:
			roles["%s:%s" % [z, e["role"]]] = int(roles.get("%s:%s" % [z, e["role"]], 0)) + 1
	for z in want:
		check(per.get(z, []).size() == want[z], "%s has %d enemies (%d)" % [z, want[z], per.get(z, []).size()])
	check(roles == {"neon_arcade:stalker": 1, "the_stacks:stalker": 1, "the_stacks:hacker": 1, "canal_edge:hacker": 1},
		"two Hackers (Stacks, canal) and two Stalkers (Arcade, Stacks); none on the Row or the Plaza (%s)" % [roles])
	var same := true
	for z in M310_HOMES:
		var homes: Array = M310_HOMES[z]
		for i in homes.size():
			if Vector2(per[z][i]["home"]).distance_to(homes[i]) > 0.01:
				same = false
				print("  %s #%d at %s, was %s" % [z, i, per[z][i]["home"], homes[i]])
	check(same, "every enemy stands where the old rosters put it for the same seed")
	w["story"].free()


func test_new_roles_drop_and_save() -> void:
	for role in ["hacker", "stalker"]:
		check(CombatData.DROPS.has(role) and CombatData.drop_chance(role) > 0.0
			and float(CombatData.DROPS[role]["chance"]) <= CombatData.DROP_CHANCE_MAX, "%s drops, under the clamp" % role)
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var stalker := {}
	var hacker := {}
	for e in c.enemies:
		if e["role"] == "stalker" and e["zone"] == "neon_arcade":
			stalker = e
		if e["role"] == "hacker" and e["zone"] == "canal_edge":
			hacker = e
	check(not stalker.is_empty() and not hacker.is_empty(), "the Arcade's Stalker and the canal's Hacker spawned")
	# A CP2 save: this Arcade slot was a Bruiser at 90 hp; the canal slot a defeated Sniper.
	var old_live := CombatSystem.slot_of(stalker["id"]) + "_bruiser"
	var old_dead := CombatSystem.slot_of(hacker["id"]) + "_sniper"
	var data := c.to_save()
	data["zones"]["neon_arcade"]["enemies"].append({"id": old_live, "pos": [stalker["home"].x, stalker["home"].y], "hp": 90.0, "aggro": false})
	data["zones"]["canal_edge"]["defeated"].append(old_dead)
	var w2 := make_region_world()
	var c2: CombatSystem = w2["combat"]
	c2.apply_save(data)
	c2.apply_zones(data["zones"])
	var s2 := {}
	var h2 := {}
	for e in c2.enemies:
		if e["id"] == stalker["id"]:
			s2 = e
		if e["id"] == hacker["id"]:
			h2 = e
	check(s2["alive"] and s2["hp"] == 35.0, "the old Bruiser's 90 hp loads as a Stalker's 35, alive (%s)" % s2["hp"])
	check(not h2["alive"] and c2.defeated.has(h2["id"]), "a slot cleared under its old role stays cleared")
	check(not c2.defeated.has(old_dead), "the ledger names the enemy that stands there now")
	# The flat save (generation 1 path) resolves the same way.
	var w3 := make_region_world()
	var c3: CombatSystem = w3["combat"]
	c3.apply_save({"defeated": [old_dead], "enemies": [{"id": old_live, "pos": [stalker["home"].x, stalker["home"].y], "hp": 90.0, "aggro": true}]})
	var s3 := {}
	var h3 := {}
	for e in c3.enemies:
		if e["id"] == stalker["id"]:
			s3 = e
		if e["id"] == hacker["id"]:
			h3 = e
	check(s3["hp"] == 35.0 and s3["state"] == "pursue" and CombatSystem.shield_of(s3) == 0.0, "a flat save's snapshot is clamped too, with no shield")
	check(not h3["alive"], "and its ledger keeps the slot cleared")
	check(CombatSystem.resolve_id("precinct_row/e99_bruiser", {}) == "precinct_row/e99_bruiser", "an unknown id comes back unchanged")
	for x in [w, w2, w3]:
		x["story"].free()


## One bot fight in the slice street against a Hacker, a shielded Bruiser and a
## Stalker. Returns [cleared, ticks, deaths].
func _bot_vs_new_roles(diff: String) -> Array:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	for ev in story.evidence:
		ev["collected"] = true
	c.set_tuning(diff, 0)
	var at: Vector2 = c.player["pos"]
	var list: Array = []
	var spots := [["hacker", Vector2(6, 0)], ["bruiser", Vector2(3, 1)], ["stalker", Vector2(-4, 0)]]
	for i in spots.size():
		var p: Vector2 = at + spots[i][1]
		for tries in 12:
			if c.grid.is_walkable_point(p, 0.4):
				break
			p += Vector2(0, 1)
		var e := CombatSystem._new_enemy("t/e%02d_%s" % [i, spots[i][0]], spots[i][0], i, p, "")
		e["aggro"] = true
		e["state"] = "pursue"
		list.append(e)
	c.enemies = list
	c.defeated = []
	list[1]["support_shield"] = 30.0
	list[1]["support_shield_until"] = 360
	var bot := BotPlayer.new(c, w["grid"], story, {"clear_all": true})
	var deaths := 0
	var ticks := 0
	var idle := 0
	while ticks < 3600:
		var alive := 0
		for e in list:
			if e["alive"]:
				alive += 1
		if alive == 0:
			break
		var input := bot.next_input()
		c.step(input)
		ticks += 1
		if c.player["hp"] <= 0.0:
			deaths += 1
			c.player["hp"] = c.player["max_hp"]
	var cleared := true
	for e in list:
		cleared = cleared and not e["alive"]
	w["story"].free()
	return [cleared, ticks, deaths]


func test_bot_fights_new_roles() -> void:
	for diff in ["story", "normal", "hard"]:
		var r := _bot_vs_new_roles(diff)
		print("  %s: cleared %s in %d ticks, %d deaths" % [diff, r[0], r[1], r[2]])
		check(r[0], "%s: the bot clears a Hacker, a shielded Bruiser and a Stalker (%d ticks)" % [diff, r[1]])
		check(r[2] == 0, "%s: without dying (%d)" % [diff, r[2]])
	# Target order: the Hacker in sight first, a shielded enemy last, never a faded Stalker.
	var w := m310_arena([["bruiser", Vector2(2, 0)], ["hacker", Vector2(6, 0)], ["stalker", Vector2(-2, 0)]])
	var c: CombatSystem = w["combat"]
	var story := StoryDirector.new()
	for e in w["list"]:
		_wake(c, e)
	var bot := BotPlayer.new(c, c.grid, story)
	check(bot._fight_target() == w["list"][1], "the Hacker in sight comes first")
	w["list"][1]["alive"] = false
	w["list"][0]["support_shield"] = 30.0
	check(bot._fight_target() == w["list"][2], "a shielded enemy comes after a bare one")
	c._set_state(w["list"][2], "vanish")
	check(bot._fight_target() == w["list"][0], "a faded Stalker is never a target")
	check(bot.waiting_on_vanish(), "and the bot knows it is waiting on one")
	story.free()


func test_new_roles_view() -> void:
	var v := ActorView.create("char.bruiser")
	v.set_support_shield(true)
	var sr := v.get_node_or_null("ShieldRing")
	check(sr != null and sr.visible, "a shielded enemy gets a ShieldRing")
	check(sr != null and sr.get_node_or_null("Bubble") != null, "and a bubble over the body")
	v.set_support_shield(false)
	check(not sr.visible, "it hides when the shield drops")
	v.free()
	var s := ActorView.create("char.stalker")
	var mats: Array = s.get_meta("flash_materials", [])
	s.set_vanished(true)
	var faded := not mats.is_empty()
	for m in mats:
		faded = faded and MaterialLibrary.is_faded(m)
	check(s.is_vanished() and faded, "a faded Stalker's own materials fade")
	s.set_vanished(false)
	var back := true
	for m in mats:
		back = back and not MaterialLibrary.is_faded(m)
	check(back, "and come back")
	var other := ActorView.create("char.stalker")
	check(not MaterialLibrary.is_faded(other.get_meta("flash_materials")[0]), "another Stalker is untouched")
	other.free()
	s.free()
	check(Hud.stamina_color({}, true) == Palette.CYAN_DIM and Hud.stamina_color({}, false) == Palette.CYAN, "the stamina bar is CYAN_DIM while jammed")
	check(Hud.JAM_TAG == "JAMMED", "the tag reads JAMMED")
	var h := PrimitiveKit.telegraph(Node3D.new(), "hacker")
	check(h.mesh is BoxMesh, "a Hacker's telegraph is an aim line")
	h.get_parent().free()


# --- M3-5: quests, fates and the Notebook ---------------------------------------------

const QUEST_FIXTURE := "res://tests/fixtures/quests/quests.json"
const QUEST_FIXTURE_DIR := "res://tests/fixtures/quests/"


func _quest_slate() -> Dictionary:
	return Quests.load_slate(QUEST_FIXTURE).duplicate(true)


## A bound generation 2 director reading the fixture slate.
func _quest_story(seed: String = SEED) -> StoryDirector:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.quests_path = QUEST_FIXTURE
	story.generate(seed, w["district"], 2)
	return story


## The region's combat for a story (spawned as main and the runner do).
func _quest_combat(story: StoryDirector) -> CombatSystem:
	var w := Region.world_for(2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(story.seed_text)
	Region.spawn_world(w, combat, rng)
	return combat


func _alley_open(story: StoryDirector) -> void:
	_story_played_to(story, 6)
	story.apply_command("mark", "want_dragan")


func test_quest_slate_check() -> void:
	var cast := _cast()
	var places := _case_world().quest_places()
	var good := _quest_slate()
	check(Quests.check(good, cast, places).is_empty(), "the fixture slate is sound (%s)" % [Quests.check(good, cast, places)])
	var breaks := {
		"a duplicate id": func(s: Dictionary) -> void: s["quests"][1]["id"] = "q_test_alley",
		"an id without q_": func(s: Dictionary) -> void: s["quests"][0]["id"] = "test_alley",
		"a giver who is not side cast": func(s: Dictionary) -> void: s["quests"][0]["giver"] = "kade",
		"five steps": func(s: Dictionary) -> void:
			var st: Array = s["quests"][0]["steps"]
			for i in 3:
				var extra: Dictionary = st[1].duplicate(true)
				extra["id"] = "s_more%d" % i
				st.append(extra),
		"no steps": func(s: Dictionary) -> void: s["quests"][0]["steps"] = [],
		"an unknown goal kind": func(s: Dictionary) -> void: s["quests"][0]["steps"][0]["goal"]["kind"] = "escort",
		"a fact goal on truth": func(s: Dictionary) -> void: s["quests"][2]["steps"][0]["goal"]["fact"] = "truth:culprit:kade",
		"a clear with radius 0": func(s: Dictionary) -> void: s["quests"][0]["steps"][0]["goal"]["radius"] = 0,
		"a place not of its zone": func(s: Dictionary) -> void: s["quests"][0]["steps"][0]["goal"]["place"] = "shuttle_dock",
		"a fate for a core id": func(s: Dictionary) -> void: s["quests"][0]["broken"]["effects"] = ["fate:lin:gone"],
		"a fate other than gone": func(s: Dictionary) -> void: s["quests"][0]["broken"]["effects"] = ["fate:dragan:hurt"],
		"a city step of 21": func(s: Dictionary) -> void: s["quests"][0]["kept"]["effects"] = ["city:neon_arcade:hope:+21"],
		"a reward of 201": func(s: Dictionary) -> void: s["quests"][0]["kept"]["effects"] = ["reward:xp:201"],
		"an open condition that is refused": func(s: Dictionary) -> void: s["quests"][0]["open"] = ["guilty"],
		"an open condition on mood": func(s: Dictionary) -> void: s["quests"][0]["open"] = ["mood:afraid"],
		"a malformed condition": func(s: Dictionary) -> void: s["quests"][0]["open"] = ["after:sixteen"],
		"a title of 41 characters": func(s: Dictionary) -> void: s["quests"][0]["title"] = "x".repeat(41),
		"find in an outcome": func(s: Dictionary) -> void: s["quests"][0]["kept"]["effects"] = ["find:c_x"],
		"quest in an outcome": func(s: Dictionary) -> void: s["quests"][0]["kept"]["effects"] = ["quest:q_test_supplies"],
		"a deadline of 16": func(s: Dictionary) -> void: s["quests"][0]["deadline"] = 16,
		"version 2": func(s: Dictionary) -> void: s["version"] = 2,
	}
	for why in breaks:
		var bad := _quest_slate()
		breaks[why].call(bad)
		check(not Quests.check(bad, cast, places).is_empty(), "%s breaks the slate" % why)
	check(Quests.parse_effect("trust:seo:+1") == {"kind": "trust", "a": "seo", "b": "", "n": 1}, "trust parses")
	check(is_equal_approx(float(Quests.parse_effect("city:the_stacks:stability:-6")["n"]), -6.0), "city parses signed")
	check(Quests.parse_effect("trust:seo:1").is_empty() and Quests.parse_effect("reward:gold:5").is_empty(), "malformed effects are {}")


func test_live_quest_slate_sound() -> void:
	var slate := Quests.load_slate()
	check(not slate.is_empty(), "story/text/quests.json loads")
	var cast := _cast()
	check(Quests.check(slate, cast, _case_world().quest_places()).is_empty(), "the live slate passes check (%s)" % [Quests.check(slate, cast, _case_world().quest_places())])
	for id in Quests.ids(slate):
		var q := Quests.quest(slate, id)
		# The offer: an entry on quest:<id>:offered whose node fires quest:<id> from a choice, never forced.
		var file := Dialogue.load_file(String(q["giver"]))
		var offer_ok := false
		for e in file.get("entries", []):
			if not (e.get("when", []) as Array).has("quest:%s:offered" % id):
				continue
			var node: Dictionary = file["nodes"].get(String(e["node"]), {})
			var forced := (node.get("effects", []) as Array).has("quest:%s" % id)
			var chosen := false
			for c in node.get("choices", []):
				chosen = chosen or (c.get("effects", []) as Array).has("quest:%s" % id)
			offer_ok = offer_ok or (chosen and not forced)
		check(offer_ok, "%s: the giver's file offers it from a choice" % id)
		for s in q["steps"]:
			if String(s["goal"]["kind"]) != "talk":
				continue
			var who := String(s["goal"]["person"])
			var f := Dialogue.load_file(who)
			var fires := false
			for e in f.get("entries", []):
				if not (e.get("when", []) as Array).has("quest:%s:%s" % [id, s["id"]]):
					continue
				var at := String(e["node"])
				var seen := {}
				while at != "" and f["nodes"].has(at) and not seen.has(at):
					seen[at] = true
					if (f["nodes"][at].get("effects", []) as Array).has("quest:%s:%s" % [id, s["id"]]):
						fires = true
					if not (f["nodes"][at].get("choices", []) as Array).is_empty():
						break
					at = String(f["nodes"][at].get("goto", ""))
			check(fires, "%s %s: %s's file fires the step on the forced path" % [id, s["id"], who])


## M3-3: the slate as a whole. Six to ten promises, each opening on its giver's
## want, each with a deadline, every ending told by the giver (unless the ending
## takes the giver away) and by one other person.
func test_live_quests_shape() -> void:
	var slate := Quests.load_slate()
	var ids := Quests.ids(slate)
	check(ids.size() >= 6 and ids.size() <= 10, "six to ten quests (%d)" % ids.size())
	var kinds := {}
	var givers := {}
	var reads := {}  # condition -> [people whose file reads it]
	for person in _dialogue_people():
		for cond in _file_conds(Dialogue.load_file(person)):
			var body := String(cond).trim_prefix("!")
			if body.begins_with("quest:"):
				if not reads.has(body):
					reads[body] = []
				if not (reads[body] as Array).has(person):
					(reads[body] as Array).append(person)
	for id in ids:
		var q := Quests.quest(slate, id)
		var giver := String(q["giver"])
		check(not givers.has(giver), "%s: %s gives one quest only" % [id, giver])
		givers[giver] = true
		check((q["open"] as Array).has("mark:want_%s" % giver), "%s opens on want_%s" % [id, giver])
		check(int(q["deadline"]) > 0, "%s has a deadline" % id)
		var opens := 1
		for cond in q["open"]:
			if String(cond).begins_with("after:"):
				opens = int(String(cond).substr(6))
		check(int(q["deadline"]) - opens >= 2, "%s leaves two beats or more between its opening and its deadline" % id)
		for s in q["steps"]:
			kinds[String(s["goal"]["kind"])] = true
		check(String((q["steps"] as Array).back()["goal"]["kind"]) == "talk", "%s ends by telling somebody" % id)
		var giver_goes := false
		for ending in ["kept", "broken"]:
			check(not (q[ending]["effects"] as Array).is_empty(), "%s %s changes something" % [id, ending])
			var fated := (q[ending]["effects"] as Array).has("fate:%s:gone" % giver)
			giver_goes = giver_goes or fated
			var who: Array = reads.get("quest:%s:%s" % [id, ending], [])
			var others := who.filter(func(p): return p != giver)
			check(not others.is_empty(), "%s %s: somebody besides %s speaks of it (%s)" % [id, ending, giver, who])
			check(fated or who.has(giver), "%s %s: %s speaks of it" % [id, ending, giver])
		check(not (q["kept"]["effects"] as Array).any(func(e): return String(e).begins_with("fate:")), "%s: keeping a promise loses nobody" % id)
	check(kinds.has("talk") and kinds.has("clear") and kinds.has("fetch"), "the slate walks, fights and fetches (%s)" % [kinds.keys()])


## The first entry of a person's file whose `when` names the condition, {} if none.
func _quest_entry(person: String, cond: String) -> Dictionary:
	for e in Dialogue.load_file(person).get("entries", []):
		if (e.get("when", []) as Array).has(cond):
			return e
	return {}


func _quest_ctx(story: StoryDirector, person: String) -> Dictionary:
	return Dialogue.context(story.case, story.state, person, story.trust_of(person),
		{"marks": story.marks, "quests": story.quests, "offered": story.quests_offered()})


## M3-3: every promise can be kept the moment it opens, in the Canon Case and in
## New Cases: the giver and everyone a step sends Clay to are standing somewhere
## at that beat, every fetch place is open, every clear has targets, and the
## commands a player's buttons send carry it through to "kept".
func test_live_quests_can_be_kept() -> void:
	var slate := Quests.load_slate()
	var cast := _cast()
	for seed in [SEED, "WG-QUEST-1", "WG-QUEST-2", "WG-QUEST-3"]:
		for id in Quests.ids(slate):
			var q := Quests.quest(slate, id)
			var giver := String(q["giver"])
			var opens := 1
			for cond in q["open"]:
				if String(cond).begins_with("after:"):
					opens = int(String(cond).substr(6))
			var story := _bound_story(seed)
			var combat := _quest_combat(story)
			_story_played_to(story, opens)
			var where := "%s %s" % [seed, id]
			check(story.state.beat == opens and not story.quests_offered().has(id), "%s: not on offer before the want is heard" % where)
			story.apply_command("mark", "want_%s" % giver)
			check(story.quests_offered().has(id), "%s: on offer at beat %d once the want is heard" % [where, opens])
			var rows := CasePeople.where(story.case, story.state, cast["side"], {"rooms": story.world.interiors.keys()})
			var standing := func(person: String) -> bool:
				return rows.any(func(r: Dictionary) -> bool: return String(r["person"]) == person)
			check(standing.call(giver), "%s: %s can be found at beat %d" % [where, giver, opens])
			var offer := _quest_entry(giver, "quest:%s:offered" % id)
			check(not offer.is_empty() and Dialogue.all_hold(offer["when"], _quest_ctx(story, giver)), "%s: the giver's offer entry holds" % where)
			story.quests_tick(BotRunner.quest_world(combat, story.world, story))  # deadlines already passed break first
			var gone_before := story.fated().size()
			check(story.apply_command("quest", id), "%s: starts" % where)
			var guard := 0
			while String(story.quests[id]["state"]) == "active" and guard < 12:
				guard += 1
				story.quests_tick(BotRunner.quest_world(combat, story.world, story))
				var row: Dictionary = story.quests[id]
				var step := Quests.current_step(q, row)
				if step.is_empty():
					continue
				var goal: Dictionary = step["goal"]
				var sw := "%s %s" % [where, step["id"]]
				match String(goal["kind"]):
					"talk":
						var person := String(goal["person"])
						check(standing.call(person), "%s: %s can be found" % [sw, person])
						var e := _quest_entry(person, "quest:%s:%s" % [id, step["id"]])
						check(not e.is_empty() and Dialogue.all_hold(e["when"], _quest_ctx(story, person)), "%s: %s's entry for the step holds" % [sw, person])
						check(story.apply_command("quest", "%s:%s" % [id, step["id"]]), "%s: the talk step completes" % sw)
					"fetch":
						var at := story.world.place_cell(String(goal["zone"]), String(goal["place"]))
						check(not at.is_empty() and BeatSheet.is_open(String(goal["zone"]), story.state.beat), "%s: the fetch place is open" % sw)
						if not at.is_empty():
							check(story.quest_take(id, String(at["space"]), Iso.cell_center(at["cell"])), "%s: taken from its place" % sw)
					"clear":
						check(BeatSheet.is_open(String(goal["zone"]), story.state.beat), "%s: the zone is open" % sw)
						var targets: Array = row["targets"]
						check(targets.size() >= int(goal["least"]), "%s: %d targets fixed (least %d)" % [sw, targets.size(), goal["least"]])
						for t in targets:
							check(String(t).begins_with(String(goal["zone"]) + "/"), "%s: target %s is in the zone" % [sw, t])
							if not combat.defeated.has(String(t)):
								combat.defeated.append(String(t))
			story.quests_tick(BotRunner.quest_world(combat, story.world, story))
			check(String(story.quests[id]["state"]) == "kept", "%s: kept (%s)" % [where, story.quests[id]])
			check(story.fated().size() == gone_before, "%s: keeping it loses nobody" % where)
			var told := _quest_entry(giver, "quest:%s:kept" % id)
			check(not told.is_empty() and Dialogue.all_hold((told["when"] as Array).filter(func(c): return not String(c).begins_with("after:")), _quest_ctx(story, giver)),
				"%s: the giver has something to say about it" % where)
			story.free()


## M3-3: every offer through the real screen. With the want heard, walking up
## to the giver starts at the ask; the first choice sends the quest command and
## the other leaves by the hub with nothing promised.
func test_live_quest_offers_through_the_screen() -> void:
	var slate := Quests.load_slate()
	for id in Quests.ids(slate):
		var q := Quests.quest(slate, id)
		var giver := String(q["giver"])
		var opens := 1
		for cond in q["open"]:
			if String(cond).begins_with("after:"):
				opens = int(String(cond).substr(6))
		var game := StubGame.new()
		game.story = _bound_story()
		_story_played_to(game.story, opens)
		# What the giver has to tell comes first (the clue entries lead the file).
		for c in game.story.state.available(game.story.case):
			if CaseData.source_person(String(c["source"])) == giver:
				game.story.find_clue(String(c["id"]))
		check(game.story.state.beat < Quests.deadline_of(q), "%s: still open" % id)
		game.story.apply_command("mark", "met_%s" % giver)
		game.story.apply_command("mark", "want_%s" % giver)
		var offer := String(_quest_entry(giver, "quest:%s:offered" % id).get("node", ""))
		for accept in [false, true]:
			var screen := DialogueScreen.new()
			var opened := screen.open(giver, game)
			check(opened and String(screen.session.view()["node"]) == offer, "%s: %s starts at the ask (%s)" % [id, giver, offer])
			var guard := 0
			var chose := false
			while opened and screen.is_open() and guard < 30:
				guard += 1
				var choices: Array = screen.shown()["choices"]
				if not choices.is_empty():
					if chose:
						screen.index = choices.size() - 1  # the hub's way out
					else:
						check(choices.size() == 2, "%s: the ask has two answers (%s)" % [id, choices])
						screen.index = 0 if accept else 1
						chose = true
				screen.handle_action("ui_accept")
			screen.free()
			check(game.story.quests.has(id) == accept, "%s: %s" % [id, "saying yes starts it" if accept else "the other answer promises nothing"])
		game.story.free()


## M3-3: the worst player. Nothing is promised, so every deadline breaks, and the
## case still plays to its end: a clue whose holder a broken promise took away is
## found as a record at its fallback place, and nobody gone is left standing.
func test_live_quests_break_without_stranding() -> void:
	var slate := Quests.load_slate()
	var cast := _cast()
	var records := 0
	var seeds: Array = [SEED]
	for i in 24:
		seeds.append("WG-BROKEN-%d" % i)
	for seed in seeds:
		var story := _bound_story(seed)
		var combat := _quest_combat(story)
		var moved := true
		var stuck := ""
		while moved:
			moved = false
			story.quests_tick(BotRunner.quest_world(combat, story.world, story))
			var rows := CasePeople.where(story.case, story.state, cast["side"],
				{"rooms": story.world.interiors.keys(), "gone": story.gone_people()})
			for g in story.fated():
				check(not rows.any(func(r: Dictionary) -> bool: return String(r["person"]) == g), "%s beat %d: %s is gone and stands nowhere" % [seed, story.state.beat, g])
			for c in story.state.available(story.case):
				var pt := story.world.point(c)
				var holder := CaseData.source_person(String(c["source"]))
				if bool(c.get("required", false)) and pt.is_empty():
					stuck = String(c["id"])
				if CaseData.source_kind(String(c["source"])) == "talk" and story.fated().has(holder) and not pt.is_empty():
					records += 1
					check(String(pt["source"]) == "record" and String(pt["person"]) == "", "%s %s: %s is gone, so it is a record" % [seed, c["id"], holder])
				if pt.is_empty():
					continue
				if story.world.try_find(story, String(c["id"]), String(pt["space"]), Iso.cell_center(pt["cell"])):
					moved = true
					break
		check(stuck == "", "%s: no required clue is lost with its holder (%s)" % [seed, stuck])
		check(story.state.beat >= 14, "%s: the case reaches the Finale with every promise broken (beat %d)" % [seed, story.state.beat])
		for id in Quests.ids(slate):
			var dl := Quests.deadline_of(Quests.quest(slate, id))
			if dl <= story.state.beat:
				check(String(story.quests.get(id, {}).get("state", "")) == "broken", "%s: %s broke at its deadline" % [seed, id])
		story.free()
	check(records > 0, "some case needed a gone holder's record (%d clue points)" % records)
	print("  QUESTS broken everywhere: %d cases to the Finale, %d clue points turned to records" % [seeds.size(), records])


## M3-3: CaseWorld.point for a talk clue whose holder a quest took away.
func test_gone_holder_leaves_a_record() -> void:
	var story := _bound_story()
	var cw: CaseWorld = story.world
	var c := {}
	for clue in story.case["clues"]:
		if CaseData.source_kind(String(clue["source"])) == "talk" and CaseData.source_person(String(clue["source"])) == "seo":
			c = clue
			break
	check(not c.is_empty() and String(c.get("fallback", "")) != "", "the Canon Case has a talk clue of Seo's with a fallback")
	var before := cw.point(c)
	check(String(before["source"]) == "talk" and String(before["person"]) == "seo", "with Seo in the city it is hers to tell")
	check(not cw.is_absent("seo") and story.fated().is_empty(), "nobody is gone at the start")
	story.fates["seo"] = "gone"
	var after := cw.point(c)
	var at := cw.place_cell(CaseData.zone_of_place(String(c["fallback"])), String(c["fallback"]))
	check(String(after["source"]) == "record" and String(after["person"]) == "" and after["cell"] == at["cell"] and after["space"] == at["space"],
		"with Seo gone it is a record at %s (%s)" % [c["fallback"], after])
	check(CaseWorld.EXAMINE_SOURCES.has(String(after["source"])), "which Interact examines")
	var bare: Dictionary = c.duplicate(true)
	bare["fallback"] = ""
	var left := cw.point(bare)
	check(String(left["source"]) == "record" and left["cell"] == before["cell"], "a clue with no fallback is left where its holder stood")
	var other := {}
	for clue in story.case["clues"]:
		if CaseData.source_person(String(clue["source"])) == "greaves":
			other = clue
	check(String(cw.point(other)["source"]) == "talk", "somebody else's clue is untouched")
	# The beat's lost ally and the accused are the story's own: not "absent".
	_story_played_to(story, 12)
	check(story.is_gone("varga") and not cw.is_absent("varga"), "Varga is gone by the story, not by a promise")
	story.free()
	check(not cw.is_absent("seo"), "a freed director leaves nobody absent")


func test_quest_offered() -> void:
	var story := _quest_story()
	check(story.quests_offered().is_empty(), "nothing on offer at beat 1 (%s)" % [story.quests_offered()])
	story.apply_command("mark", "want_finch")
	check(story.quests_offered() == ["q_test_believed"], "the tape once Finch's want is heard (%s)" % [story.quests_offered()])
	story.apply_command("mark", "want_dragan")
	check(not story.quests_offered().has("q_test_alley"), "the alley waits for beat 6")
	_story_played_to(story, 6)
	check(story.quests_offered().has("q_test_alley"), "the alley at beat 6 with the want heard (%s)" % [story.quests_offered()])
	check(story.apply_command("quest", "q_test_believed") and not story.quests_offered().has("q_test_believed"), "a started quest is no longer on offer")
	var late := _quest_story()
	late.apply_command("mark", "want_finch")
	late.apply_command("mark", "want_dragan")
	_story_played_to(late, 13)
	check(late.state.beat >= 13 and late.quests_offered().is_empty(), "none on offer at or after its deadline (%s at beat %d)" % [late.quests_offered(), late.state.beat])
	story.free()
	late.free()


func test_quest_start_command() -> void:
	var story := _quest_story()
	var heard: Array = []
	story.quest_changed.connect(func(id: String, what: String) -> void: heard.append([id, what]))
	check(not story.apply_command("quest", "q_test_alley"), "refused when not on offer")
	_alley_open(story)
	check(story.apply_command("quest", "q_test_alley"), "accepted once on offer")
	check(not story.apply_command("quest", "q_test_alley"), "refused twice")
	check(story.quests_started == ["q_test_alley"], "quests_started has it (%s)" % [story.quests_started])
	var row: Dictionary = story.quests["q_test_alley"]
	check(row["state"] == "active" and int(row["step"]) == 0 and row["at"] == "s_clear", "active at step 0 (%s)" % [row])
	check(heard == [["q_test_alley", "made"]], "quest_changed fired made (%s)" % [heard])
	check(not story.apply_command("quest", "q_nothing") and not story.apply_command("quest", "q_test_alley:s_clear"), "an unknown quest and a clear step are refused")
	story.free()


func test_clear_targets() -> void:
	var roster := [
		{"id": "z/b", "zone": "z", "cell": [12, 10]}, {"id": "z/a", "zone": "z", "cell": [10, 12]},
		{"id": "z/far", "zone": "z", "cell": [40, 40]}, {"id": "z/mid", "zone": "z", "cell": [20, 10]},
		{"id": "y/near", "zone": "y", "cell": [10, 10]},
	]
	var goal := {"kind": "clear", "zone": "z", "place": "p", "radius": 5, "least": 2}
	var t := Quests.clear_targets(goal, roster, [10, 10])
	check(t == ["z/a", "z/b"], "inside the radius, by distance then id (%s)" % [t])
	goal["least"] = 3
	t = Quests.clear_targets(goal, roster, [10, 10])
	check(t == ["z/a", "z/b", "z/mid"], "fewer than least inside: the least nearest of the zone (%s)" % [t])
	goal["least"] = 9
	t = Quests.clear_targets(goal, roster, [10, 10])
	check(t.size() == 4 and not t.has("y/near"), "never another zone; fewer when the zone has fewer (%s)" % [t])
	check(Quests.clear_targets(goal, roster, [10, 10]) == t, "the same list twice")
	for id in t:
		check(typeof(id) == TYPE_STRING, "targets are plain ids")


func test_clear_step_advances() -> void:
	var story := _quest_story()
	var combat := _quest_combat(story)
	_alley_open(story)
	story.apply_command("quest", "q_test_alley")
	var world := BotRunner.quest_world(combat, story.world, story)
	var first := story.quests_tick(world)
	check(first.size() == 1 and first[0]["what"] == "made", "the first tick carries the command's change (%s)" % [first])
	var targets: Array = story.quests["q_test_alley"]["targets"]
	check(not targets.is_empty(), "targets are fixed once the roster is known (%s)" % [targets])
	for id in targets:
		check(String(id).begins_with("neon_arcade/"), "%s is an Arcade enemy" % id)
	world = BotRunner.quest_world(combat, story.world, story)
	check(story.quests_tick(world).is_empty() and story.quests["q_test_alley"]["at"] == "s_clear", "none defeated: nothing changes")
	world["defeated"] = targets.duplicate()
	var moved := story.quests_tick(world)
	check(moved.size() == 1 and moved[0]["what"] == "step" and story.quests["q_test_alley"]["at"] == "s_tell", "all defeated: on to s_tell (%s)" % [moved])
	# Targets already defeated when the quest starts move it on the first tick.
	var again := _quest_story()
	again.quests_tick(BotRunner.quest_world(combat, again.world, again))  # the roster, before any quest
	_alley_open(again)
	var goal: Dictionary = Quests.quest(again.quest_slate, "q_test_alley")["steps"][0]["goal"]
	var cell := again.world.place_cell("neon_arcade", "paper_lantern")["cell"] as Vector2i
	var roster: Array = []
	for e in combat.enemies:
		var c := Iso.cell_of(e["home"])
		roster.append({"id": String(e["id"]), "zone": String(e["id"]).get_slice("/", 0), "cell": [c.x, c.y]})
	var gone := Quests.clear_targets(goal, roster, [cell.x, cell.y])
	again.apply_command("quest", "q_test_alley")
	var w2 := BotRunner.quest_world(combat, again.world, again)
	w2["defeated"] = gone
	var ch := again.quests_tick(w2)
	check(again.quests["q_test_alley"]["at"] == "s_tell" and ch.size() == 2, "already-defeated targets move it on the first tick (%s)" % [ch])
	story.free()
	again.free()


func test_talk_step_needs_its_line() -> void:
	var story := _quest_story()
	var combat := _quest_combat(story)
	_alley_open(story)
	story.apply_command("quest", "q_test_alley")
	var world := BotRunner.quest_world(combat, story.world, story)
	story.quests_tick(world)
	check(not story.apply_command("quest", "q_test_alley:s_tell"), "the talk step is refused while s_clear is current")
	world["defeated"] = (story.quests["q_test_alley"]["targets"] as Array).duplicate()
	story.quests_tick(world)
	story.add_trust("dragan", 2)
	check(story.apply_command("quest", "q_test_alley:s_tell"), "accepted once it is current")
	check(not story.apply_command("quest", "q_test_alley:s_tell"), "and only once")
	var done := story.quests_tick(world)
	check(done.size() == 1 and done[0]["what"] == "kept" and story.quests["q_test_alley"]["state"] == "kept", "kept on the next tick (%s)" % [done])
	check(story.trust_of("dragan") == Dialogue.TRUST_MAX, "trust moved by 2, clamped (%d)" % story.trust_of("dragan"))
	check(story.marks.has("test_alley_kept"), "the mark is set")
	check(done[0]["effects"] == ["city:neon_arcade:hope:+10", "reward:xp:60"], "the caller gets exactly the city and reward effects (%s)" % [done[0]["effects"]])
	story.free()


func test_fetch_step() -> void:
	var story := _quest_story()
	var cw: CaseWorld = story.world
	_story_played_to(story, 9)
	story.apply_command("mark", "want_amparo")
	check(cw.quest_points(story.quest_slate, story.quests).is_empty(), "no fetch point before the quest starts")
	check(story.apply_command("quest", "q_test_supplies"), "the supplies quest starts (beat %d)" % story.state.beat)
	var pts := cw.quest_points(story.quest_slate, story.quests)
	var court: Vector2i = cw.region.landmark("arcade_court")["cell"]
	check(pts.size() == 1 and pts[0]["cell"] == court and pts[0]["space"] == "" and pts[0]["step"] == "s_fetch", "one point at Arcade Court (%s)" % [pts])
	var at := Iso.cell_center(court)
	check(not story.quest_take("q_test_supplies", "", at + Vector2(4, 0)), "out of reach: refused")
	check(not story.quest_take("q_test_supplies", "clay_office", at), "from another space: refused")
	check(cw.quest_point_in_reach(story.quest_slate, story.quests, "", at)["quest"] == "q_test_supplies", "in reach: the point")
	check(story.quest_take("q_test_supplies", "", at), "in reach: taken")
	check(story.quests["q_test_supplies"]["at"] == "s_give", "the step moved on")
	check(cw.quest_points(story.quest_slate, story.quests).is_empty(), "no fetch point after")
	check(not story.quest_take("q_test_supplies", "", at), "and it cannot be taken twice")
	story.free()


func test_fact_step() -> void:
	var story := _quest_story()
	story.apply_command("mark", "want_finch")
	story.apply_command("quest", "q_test_believed")
	story.quests_tick({})
	var kept_at := -1
	var known_at := -1
	var guard := 0
	while story.state.beat < 13 and guard < 200:
		guard += 1
		var c := story.state.available(story.case)
		if c.is_empty() or not story.find_clue(String(c[0]["id"])):
			break
		var knows := story.state.knows("standing:aperture_open")
		for ch in story.quests_tick({}):
			if ch["what"] == "kept":
				kept_at = guard
		if knows and known_at == -1:
			known_at = guard
		if kept_at != -1:
			break
	check(known_at != -1 and kept_at == known_at, "kept on the tick after the fact is known, not before (known %d, kept %d)" % [known_at, kept_at])
	check(story.trust_of("finch") == 1, "trust +1")
	story.free()


func test_deadline_breaks_once() -> void:
	var story := _quest_story()
	story.apply_command("mark", "want_dragan")
	_story_played_to(story, 11)
	var ch := story.quests_tick({})
	var broken: Array = ch.filter(func(c: Dictionary) -> bool: return c["id"] == "q_test_alley")
	check(broken.size() == 1 and broken[0]["what"] == "broken", "one broken change at beat 11 for a quest nobody took (%s)" % [ch])
	check(broken.size() == 1 and broken[0]["effects"] == ["city:neon_arcade:panic:+8"], "the city effect goes to the caller")
	check(story.fate_of("dragan") == "gone" and story.is_gone("dragan") and story.gone_people().has("dragan"), "Dragan is gone (%s)" % [story.gone_people()])
	var cw: CaseWorld = story.world
	var rows := cw.people_rows(story.case, story.state, _cast()["side"], {"gone": story.gone_people(), "rooms": cw.interiors.keys()})
	check(not rows.any(func(r: Dictionary) -> bool: return r["person"] == "dragan"), "people_rows has no Dragan")
	check(story.quests_tick({}).is_empty(), "a second tick returns nothing")
	var active := _quest_story()
	_alley_open(active)
	active.apply_command("quest", "q_test_alley")
	active.quests_tick({})
	_story_played_to(active, 11)
	var ch2 := active.quests_tick({})
	check(ch2.size() == 1 and ch2[0]["what"] == "broken" and active.quests["q_test_alley"]["state"] == "broken", "an active quest breaks too (%s)" % [ch2])
	var kept := _quest_story()
	var combat := _quest_combat(kept)
	_alley_open(kept)
	kept.apply_command("quest", "q_test_alley")
	var w := BotRunner.quest_world(combat, kept.world, kept)
	kept.quests_tick(w)
	w["defeated"] = (kept.quests["q_test_alley"]["targets"] as Array).duplicate()
	kept.quests_tick(w)
	kept.apply_command("quest", "q_test_alley:s_tell")
	kept.quests_tick(w)
	_story_played_to(kept, 11)
	check(kept.quests_tick(w).is_empty() and kept.quests["q_test_alley"]["state"] == "kept" and not kept.is_gone("dragan"), "a kept quest is never broken")
	story.free()
	active.free()
	kept.free()


func test_fate_never_core_and_never_unset() -> void:
	var story := _quest_story()
	var data := story.to_save()
	data["flags"] = {"fates": {"lin": "gone", "seo": "moved"}}
	story.apply_save(data)
	check(story.fates.is_empty() and not story.is_gone("lin") and not story.is_gone("seo"), "a core fate and an unknown fate are dropped (%s)" % [story.fates])
	story.fates["dragan"] = "gone"
	var back := _quest_story()
	back.apply_save(JSON.parse_string(JSON.stringify(story.to_save())))
	check(back.fate_of("dragan") == "gone" and back.is_gone("dragan"), "a gone fate survives a round trip")
	back.generate(SEED, Region.world_for(2)["district"], 2)
	check(back.fates.is_empty() and back.quests.is_empty(), "generate clears fates and quests")
	story.free()
	back.free()


func test_quests_save_roundtrip() -> void:
	var story := _quest_story()
	story.quests = {
		"q_test_alley": {"state": "active", "step": 0, "targets": ["neon_arcade/e01_bruiser", "neon_arcade/e02_swarm"], "at": "s_clear"},
		"q_test_supplies": {"state": "kept", "step": 2, "targets": [], "at": ""},
		"q_test_believed": {"state": "broken", "step": 0, "targets": [], "at": ""},
	}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	saved["flags"]["quests"]["q_nope"] = {"state": "active", "step": 0, "targets": []}
	saved["flags"]["quests"]["q_test_believed"]["state"] = "abandoned"
	var back := _quest_story()
	back.apply_save(saved)
	check(back.quests.size() == 2, "an unknown id and a bad state are dropped (%s)" % [back.quests.keys()])
	check(back.quests.get("q_test_alley", {}) == story.quests["q_test_alley"], "the active row comes back with its targets (%s)" % [back.quests.get("q_test_alley")])
	check(back.quests.get("q_test_supplies", {}).get("state", "") == "kept" and int(back.quests["q_test_supplies"]["step"]) == 2, "the kept row comes back")
	var plain := _bound_story()
	var fs := plain.to_save()
	check(not fs.has("flags") and not JSON.stringify(fs).contains("quests") and not JSON.stringify(fs).contains("fates"), "a director with no quest writes no quests or fates key")
	var none := _quest_story()
	check(JSON.stringify(none.to_save()) == JSON.stringify(fs), "a slate with no quest taken writes the same bytes as no slate")
	story.free()
	back.free()
	plain.free()
	none.free()


func test_dialogue_quest_conditions() -> void:
	for good in ["quest:q_a:offered", "quest:q_a:active", "quest:q_a:kept", "quest:q_a:broken", "quest:q_a:s_go", "!quest:q_a:kept"]:
		check(Dialogue.cond_error(good) == "", "%s is a condition" % good)
	for bad in ["quest:x:offered", "quest:q_a", "quest:q_a:", "quest:q_a:done", "quest:q_a:s_go:x", "quest:Q_A:kept"]:
		check(Dialogue.cond_error(bad) != "", "%s is refused" % bad)
	check(Dialogue.effect_error("quest:q_a") == "" and Dialogue.effect_error("quest:q_a:s_go") == "", "both effect forms")
	check(Dialogue.effect_error("quest:x") != "" and Dialogue.effect_error("quest:q_a:go") != "", "a bad quest effect is refused")
	var story := _bound_story()
	var ctx := func(rows: Dictionary, offered: Array) -> Dictionary:
		return Dialogue.context(story.case, story.state, "seo", 0, {"quests": rows, "offered": offered})
	check(Dialogue.holds("quest:q_a:offered", ctx.call({}, ["q_a"])), "offered")
	check(not Dialogue.holds("quest:q_a:offered", ctx.call({"q_a": {"state": "active", "step": 0, "at": "s_go"}}, ["q_a"])), "a taken quest is not offered")
	var active: Dictionary = ctx.call({"q_a": {"state": "active", "step": 0, "at": "s_go"}}, [])
	check(Dialogue.holds("quest:q_a:active", active) and Dialogue.holds("quest:q_a:s_go", active) and not Dialogue.holds("quest:q_a:s_two", active), "active and its current step")
	check(Dialogue.holds("quest:q_a:kept", ctx.call({"q_a": {"state": "kept", "step": 1, "at": ""}}, [])), "kept")
	check(Dialogue.holds("quest:q_a:broken", ctx.call({"q_a": {"state": "broken", "step": 0, "at": ""}}, [])), "broken")
	check(not Dialogue.holds("quest:q_a:s_go", ctx.call({"q_a": {"state": "kept", "step": 1, "at": "s_go"}}, [])), "a step holds only while active")
	var bare := Dialogue.context(story.case, story.state, "seo", 0)
	var any := false
	for c in ["quest:q_a:offered", "quest:q_a:active", "quest:q_a:kept", "quest:q_a:broken", "quest:q_a:s_go"]:
		any = any or Dialogue.holds(c, bare)
	check(not any, "no context keys: nothing holds")
	story.free()


func test_quest_offer_is_a_choice() -> void:
	var game := StubGame.new()
	game.story = _quest_story()
	_alley_open(game.story)
	game.story.apply_command("mark", "met_dragan")
	var walk := func(choice_text: String) -> String:
		var screen := DialogueScreen.new()
		screen.dir = QUEST_FIXTURE_DIR
		if not screen.open("dragan", game):
			screen.free()
			return "(closed)"
		var first := String(screen.session.view()["node"])
		var guard := 0
		while screen.is_open() and guard < 30:
			guard += 1
			var choices: Array = screen.shown()["choices"]
			if not choices.is_empty():
				var pick := choices.size() - 1
				for i in choices.size():
					if String(choices[i]).contains(choice_text):
						pick = i
				screen.index = pick
			screen.handle_action("ui_accept")
		screen.free()
		return first
	check(walk.call("Not tonight") == "ask_alley", "with the quest on offer the conversation starts at the ask")
	check(not game.commands.any(func(c: Array) -> bool: return c[0] == "quest"), "leaving by the other choice starts nothing (%s)" % [game.commands])
	check(walk.call("see what I can do") == "ask_alley", "the ask again")
	check(game.commands.has(["quest", "q_test_alley"]), "taking the choice sends the quest command (%s)" % [game.commands])
	check(walk.call("") != "ask_alley", "afterwards the entry no longer holds")
	game.story.free()


## A short gated-off runner with the fixture slate: starts the supplies quest,
## takes the fetch at Arcade Court and completes the talk step (when replay is {}).
func _quest_run(replay: Dictionary = {}, finch: bool = false, notes: bool = true, map_at: int = -1) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.quests_path = QUEST_FIXTURE
	story.generate(SEED, w["district"], 2)
	_story_played_to(story, 9)
	story.apply_command("mark", "want_amparo")
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	combat.player["pos"] = Iso.cell_center(w["region"].landmark("arcade_court")["cell"])
	var inputs: Array = []
	for i in 20:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true}
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	runner.promise_notes_on = notes
	var res := ""
	var t := 0
	while res == "" and t < 30:
		res = runner.tick()
		t += 1
		if replay.is_empty() and finch and t == 8:
			check(runner.story_command("mark", "want_finch"), "the finch mark is a story command")
		if replay.is_empty() and t == map_at:
			_m410_open_map_in_run(w["region"], story, cw, sp, combat)
		if replay.is_empty():
			if t == 2:
				check(runner.story_command("quest", "q_test_supplies"), "the quest starts in the runner")
			if t == 4:
				check(runner.story_command("quest_take", "q_test_supplies"), "the fetch is taken in reach")
			if t == 6:
				check(runner.story_command("quest", "q_test_supplies:s_give"), "the talk step completes")
	var out := {"hash": runner.state_hash(), "quests": story.quests.duplicate(true), "replay": runner.result()["replay"],
		"credits": int(combat.player["credits"]), "notices": runner.promise_notices.duplicate(true),
		"story_save": JSON.stringify(story.to_save()), "flag_keys": story.to_save().get("flags", {}).keys(),
		"result_keys": runner.result().keys()}
	story.free()
	return out


func test_quest_commands_replay() -> void:
	var a := _quest_run()
	check(a["quests"].get("q_test_supplies", {}).get("state", "") == "kept", "the run kept the promise (%s)" % [a["quests"]])
	check(a["credits"] >= 40, "the reward reached combat (%d credits)" % a["credits"])
	var rows: Array = a["replay"]["story"]
	check(rows.size() == 3 and rows[1][1] == "quest_take", "three commands recorded (%s)" % [rows])
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _quest_run(replay)
	check(b["hash"] == a["hash"] and b["quests"] == a["quests"], "played back: same hash and quests (%s / %s)" % [b["hash"], a["hash"]])


func test_no_quests_changes_nothing() -> void:
	check(not Quests.load_slate().is_empty(), "the live slate is read")
	if not Quests.ids(Quests.load_slate()).is_empty():
		return  # M3-3's slate is on main: its deadlines may move the case runs (re-recorded on purpose)
	var r := BotRunner.run_headless("REGION-0", {"generation_version": 2})
	check(int(r["state_hash"]) == int(BOT_HASHES["REGION-0"][1]), "REGION-0 keeps its recorded hash with the empty slate (%d)" % r["state_hash"])


func test_notebook_pages() -> void:
	var story := _bound_story()
	check(NotebookScreen.case_pages(story.case, 1).size() == 1, "beat 1: one page")
	var pages := NotebookScreen.case_pages(story.case, 9)
	check(pages.size() == 9, "beat 9: nine pages")
	check(pages[0]["body"] == CaseText.journal(story.case, String(BeatSheet.beat(9)["id"]))["body"]
		and pages[8]["body"] == CaseText.journal(story.case, String(BeatSheet.beat(1)["id"]))["body"], "newest first, each the journal's page")
	check(NotebookScreen.case_pages({}, 9).is_empty(), "no case: no pages")
	var slate := _quest_slate()
	var quests := {
		"q_test_believed": {"state": "broken", "step": 0, "targets": [], "at": ""},
		"q_test_supplies": {"state": "kept", "step": 2, "targets": [], "at": ""},
		"q_test_alley": {"state": "active", "step": 1, "targets": [], "at": "s_tell"},
	}
	var rows := NotebookScreen.promise_rows(slate, quests, _cast())
	check(rows.size() == 3 and rows[0]["state"] == "active" and rows[1]["state"] == "kept" and rows[2]["state"] == "broken", "active, kept, broken (%s)" % [rows])
	check(String(rows[0]["body"]).ends_with("Tell Vesna Dragan it is done."), "an active row ends with its current step")
	check(String(rows[2]["body"]).ends_with("He has stopped talking to police."), "a broken row ends with its ending")
	check(rows[0]["giver"] == Dialogue.person_name(_cast(), "dragan"), "the giver by name")
	check(NotebookScreen.promise_rows(slate, {}, _cast()).is_empty(), "an untaken offer is never listed")
	var screen := NotebookScreen.new()
	var closed := [0]
	screen.closed.connect(func() -> void: closed[0] += 1)
	screen.open(story.case, 9, slate, quests, _cast(), 1.0)
	check(screen.page == "case" and screen.shown()["body"] == pages[0]["body"], "opens on the newest case page")
	screen.handle_action("down")
	check(screen.shown()["body"] == pages[1]["body"], "down turns the page")
	screen.handle_action("right")
	check(screen.page == "promises" and screen.shown()["rows"].size() == 3 and String(screen.shown()["rows"][0]).begins_with("OPEN"), "right: the promises, tagged (%s)" % [screen.shown()["rows"]])
	screen.handle_action("down")
	check(String(screen.shown()["body"]).ends_with("The cupboard is full."), "down picks the next promise")
	screen.handle_action("cancel")
	check(not screen.is_open() and closed[0] == 1, "B closes it")
	screen.open({}, 0, {}, {}, _cast(), 1.0)
	check(screen.shown()["body"] == NotebookScreen.EMPTY_CASE, "nothing written yet")
	screen.handle_action("right")
	check(screen.shown()["body"] == NotebookScreen.EMPTY_PROMISES, "no promises made")
	screen.free()
	story.free()


func test_notebook_fits_1280x800() -> void:
	var story := _bound_story()
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var pages := NotebookScreen.case_pages(story.case, BeatSheet.COUNT)
	var longest := 0
	var at := 0
	for i in pages.size():
		if String(pages[i]["body"]).length() > longest:
			longest = String(pages[i]["body"]).length()
			at = i
	for scale in [1.0, 1.5]:
		var content := NotebookScreen.case_content(pages, at)
		var size := CasePanel.panel_size(content, scale, true)
		check(size.x <= room.x and size.y <= room.y and CasePanel.body_fits(content, scale), "the longest journal page (%d characters) fits whole at %.1f (%s)" % [longest, scale, size])
		var quests := {
			"q_test_believed": {"state": "broken", "step": 0, "targets": [], "at": ""},
			"q_test_supplies": {"state": "active", "step": 0, "targets": [], "at": "s_fetch"},
			"q_test_alley": {"state": "kept", "step": 2, "targets": [], "at": ""},
		}
		var rows := NotebookScreen.promise_rows(_quest_slate(), quests, _cast())
		for i in rows.size():
			var pc := NotebookScreen.promises_content(rows, i)
			var ps := CasePanel.panel_size(pc, scale, true)
			check(ps.x <= room.x and ps.y <= room.y and CasePanel.body_fits(pc, scale), "a three-row promises page fits at %.1f (row %d)" % [scale, i])
			var font := ThemeDB.fallback_font
			for line in pc["rows"]:
				var lw := font.get_string_size("> " + String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * scale)).x
				check(lw <= CasePanel.panel_width(scale) - 2.0 * CasePanel.PAD, "the row '%s' fits its width at %.1f" % [line, scale])
		check(font_fits(NotebookScreen.tabs_text("promises"), CasePanel.TAG_SIZE, scale), "the tabs fit at %.1f" % scale)
	story.free()


func font_fits(text: String, size: int, scale: float) -> bool:
	var w := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * scale)).x
	return w <= CasePanel.panel_width(scale) - 2.0 * CasePanel.PAD


func test_pause_notebook_row() -> void:
	var i := PauseMenu.ITEMS.find("notebook")
	check(i != -1 and PauseMenu.ITEMS[i - 1] == "board", "notebook directly after the board (%s)" % [PauseMenu.ITEMS])
	var m := PauseMenu.new()
	var got: Array = []
	m.notebook_requested.connect(func() -> void: got.append("notebook"))
	m.open({"has_case": false})
	m.select(i)
	m.handle_action("accept")
	check(got.is_empty(), "dim and inert with no case")
	m.open({"has_case": true})
	m.select(i)
	m.handle_action("accept")
	check(got == ["notebook"], "accepting it emits notebook_requested")
	m.free()


func test_outcomes_reach_city_and_combat() -> void:
	var r := Region.downtown()
	var city := LivingCity.new()
	city.setup("Q", r.zone_ids(), {}, 2)
	city.districts["neon_arcade"]["hope"] = 95.0
	var story := _quest_story()
	var combat := _quest_combat(story)
	var xp := int(combat.player["xp"])
	var kept: Array = []
	for e in Quests.quest(_quest_slate(), "q_test_alley")["kept"]["effects"]:
		var k := String(Quests.parse_effect(String(e))["kind"])
		if k == "city" or k == "reward":
			kept.append(e)
	BotRunner.apply_quest_effects(kept, city, combat)
	check(is_equal_approx(float(city.districts["neon_arcade"]["hope"]), 100.0), "hope +10, clamped at 100 (%s)" % city.districts["neon_arcade"]["hope"])
	check(int(combat.player["xp"]) == xp + 60, "60 XP through grant_xp")
	BotRunner.apply_quest_effects(["reward:credits:40"], null, combat)
	check(int(combat.player["credits"]) == 40, "credits to the field")
	check(not city.nudge("neon_arcade", "threat", 5.0) and not city.nudge("nowhere", "hope", 5.0), "nudge refuses an unknown key or zone")
	var before := float(city.districts["the_stacks"]["stability"])
	check(city.nudge("the_stacks", "stability", -500.0) and is_equal_approx(float(city.districts["the_stacks"]["stability"]), maxf(0.0, before - 20.0)), "a nudge is clamped to 20 and to the range")
	city.free()
	story.free()


# --- M3-13: the bot keeps promises --------------------------------------------------

func test_launch_bot_quests_flag() -> void:
	var good := [{"bot": true, "bot-case": true, "bot-quests": true}, {"bot-sweep": "10", "bot-quests": true}]
	var bad := [{"bot": true, "bot-quests": true}, {"bot-quests": true}]
	var replay := {"bot": true, "bot-case": true, "bot-quests": true, "replay": "x.json"}
	for a in good:
		check(LaunchArgs.bot_quests(a) and LaunchArgs.bot_quests_error(a) == "", "--bot-quests counts with %s" % [a.keys()])
	for a in bad:
		check(not LaunchArgs.bot_quests(a) and LaunchArgs.bot_quests_error(a) == "--bot-quests needs --bot-case or --bot-sweep",
			"--bot-quests alone is refused (%s)" % [a.keys()])
	check(not LaunchArgs.bot_quests(replay) and LaunchArgs.bot_quests_error(replay) == "", "with --replay the flag is ignored without an error")
	check(not LaunchArgs.bot_quests({"bot": true, "bot-case": true}) and LaunchArgs.bot_quests_error({"bot": true}) == "", "no flag, no error")


## A live-slate world for the keeper's planner (spec 4): a bound director,
## the region's combat spawned as the runner spawns it, a BotPlayer with
## quests on and a runner attached to the same world (its people rows are the
## bot's). Clay at the spawn. {"story", "combat", "spaces", "bot", "runner"}.
func _keeper_world(beat: int, seed: String = SEED) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(seed, w["district"], 2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]), seed)
	Region.spawn_world(w, combat, story.rng)
	_story_played_to(story, beat)
	story.quests_tick(BotRunner.quest_world(combat, cw, story))  # the roster
	var opts := {"case": true, "quests": true}
	var bot := BotPlayer.new(combat, w["grid"], story, opts)
	var runner := BotRunner.new()
	runner.attach(seed, w["district"], w["grid"], combat, story, bot, opts, sp)
	return {"story": story, "combat": combat, "spaces": sp, "bot": bot, "runner": runner, "world": cw}


## Clay onto a walkable cell of `space` within reach (1.6 tiles) of `cell`;
## the bot forgets its cached goal (a teleport, as after a restore).
func _keeper_put(k: Dictionary, space: String, cell: Vector2i) -> bool:
	var sp: WorldSpaces = k["spaces"]
	var combat: CombatSystem = k["combat"]
	if sp.current != space:
		if sp.current != "":
			sp.leave(combat)
		if space != "":
			sp.enter(combat, space)
	var g: WorldGrid = combat.grid
	var best := Vector2(INF, INF)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := cell + Vector2i(dx, dy)
			var at := Iso.cell_center(c)
			if g.is_walkable_point(at) and at.distance_to(Iso.cell_center(cell)) <= CaseWorld.REACH \
					and (best.x == INF or at.distance_to(Iso.cell_center(cell)) < best.distance_to(Iso.cell_center(cell))):
				best = at
	if best.x == INF:
		return false
	combat.player["pos"] = best
	(k["bot"] as BotPlayer).reset()
	return true


func _keeper_free(k: Dictionary) -> void:
	(k["story"] as StoryDirector).free()


func _goals_of(bot: BotPlayer, id: String) -> Array:
	return bot.quest_goals().filter(func(g: Dictionary) -> bool: return String(g["quest"]) == id)


func _row_in(rows: Array, person: String) -> Dictionary:
	for r in rows:
		if String(r["person"]) == person:
			return r
	return {}


func test_bot_quest_goals_follow_the_slate() -> void:
	var k := _keeper_world(3)
	var story: StoryDirector = k["story"]
	var combat: CombatSystem = k["combat"]
	var bot: BotPlayer = k["bot"]
	var runner: BotRunner = k["runner"]
	var tick := func() -> void: story.quests_tick(BotRunner.quest_world(combat, story.world, story))
	var greaves := _row_in(runner.people_rows_now(), "greaves")
	check(not greaves.is_empty(), "Greaves stands somewhere at beat 3")
	var goals := bot.quest_goals()
	check(goals.size() == 1 and goals[0]["quest"] == "q_room" and goals[0]["kind"] == "hear" and goals[0]["command"] == ["mark", "want_greaves"]
		and goals[0]["space"] == greaves.get("space") and goals[0]["cell"] == greaves.get("cell"),
		"beat 3: one goal, hear Greaves's want at his row (%s)" % [goals])
	story.apply_command("mark", "want_greaves")
	goals = bot.quest_goals()
	check(goals.size() == 1 and goals[0]["kind"] == "promise" and goals[0]["command"] == ["quest", "q_room"], "then the promise (%s)" % [goals])
	check(story.apply_command("quest", "q_room"), "q_room starts")
	tick.call()
	goals = bot.quest_goals()
	var targets: Array = story.quests["q_room"]["targets"]
	check(goals.size() == 1 and goals[0]["kind"] == "clear" and targets.has(goals[0]["enemy"]) and goals[0]["command"] == []
		and goals[0]["space"] == "", "then a clear goal on one of the row's targets (%s, %s)" % [goals, targets])
	for t in targets:
		combat.defeated.append(String(t))
	tick.call()
	goals = bot.quest_goals()
	check(goals.size() == 1 and goals[0]["kind"] == "talk" and goals[0]["command"] == ["quest", "q_room:s_tell"]
		and goals[0]["cell"] == greaves.get("cell"), "every target down: tell Greaves (%s)" % [goals])
	bot.bind_people(func() -> Array:
		return runner.people_rows_now().filter(func(r: Dictionary) -> bool: return String(r["person"]) != "greaves"))
	check(_goals_of(bot, "q_room").is_empty(), "Greaves stands nowhere: no goal for q_room")
	var kind := String(bot.goal()["kind"])
	check(kind != "blocked" and kind != "dead_end", "and that is not a stall or a block (%s)" % kind)
	_keeper_free(k)

	k = _keeper_world(9)
	story = k["story"]
	bot = k["bot"]
	story.apply_command("mark", "want_seo")
	check(story.apply_command("quest", "q_licence") and story.apply_command("quest", "q_licence:s_ask"), "beat 9: q_licence made, Greaves asked")
	goals = _goals_of(bot, "q_licence")
	check(goals.size() == 1 and goals[0]["kind"] == "fetch" and goals[0]["space"] == "clay_office" and goals[0]["command"] == ["quest_take", "q_licence"],
		"the drawer is a fetch goal in Clay's office (%s)" % [goals])
	_keeper_free(k)

	k = _keeper_world(3)
	var off := BotPlayer.new(k["combat"], (k["combat"] as CombatSystem).grid, k["story"], {"case": true})
	off.bind_case(k["spaces"], k["world"])
	off.bind_people((k["runner"] as BotRunner).people_rows_now)
	check(off.quest_goals().is_empty() and not off.keep_promises, "with keep_promises off there are no quest goals")
	_keeper_free(k)


func test_bot_quest_commands_need_reach() -> void:
	var k := _keeper_world(3)
	var combat: CombatSystem = k["combat"]
	var bot: BotPlayer = k["bot"]
	var runner: BotRunner = k["runner"]
	for e in combat.enemies:
		e["alive"] = false  # nothing to fight: the planner's answer is about reach
	var greaves := _row_in(runner.people_rows_now(), "greaves")
	check(bot.next_command() == [] and not runner.quest_reach_ok("mark", "want_greaves"), "at the spawn: no command, and the audit says no")
	check(not runner.quest_reach_ok("quest", "q_room:s_tell"), "nor for a talk step with Greaves")
	check(_keeper_put(k, String(greaves["space"]), greaves["cell"]), "Clay stands by Greaves")
	check(bot.next_command() == ["mark", "want_greaves"], "in reach: the bot hears the want (%s, goal %s)" % [bot.next_command(), bot.goal()])
	check(runner.quest_reach_ok("mark", "want_greaves") and runner.quest_reach_ok("quest", "q_room:s_tell"), "and the audit agrees")
	var e: Dictionary = combat.enemies[0]
	e["alive"] = true
	e["aggro"] = true
	bot.reset()
	check(bot.next_command() == [], "an enemy with aggro: no command (the calm rule)")
	e["alive"] = false
	e["aggro"] = false
	check(not runner.quest_reach_ok("mark", "want_nobody"), "a mark that is not a giver's want fails the audit")
	check(runner.quest_reach_ok("find", "x") and runner.quest_reach_ok("quest_take", "q_room"), "other commands carry their own reach check")
	_keeper_free(k)


func test_bot_quest_priority() -> void:
	# (a) beat 3, q_room on offer (deadline 11): nearest first.
	var k := _keeper_world(3)
	var story: StoryDirector = k["story"]
	var bot: BotPlayer = k["bot"]
	var runner: BotRunner = k["runner"]
	for e in (k["combat"] as CombatSystem).enemies:
		e["alive"] = false
	story.apply_command("mark", "want_greaves")
	var greaves := _row_in(runner.people_rows_now(), "greaves")
	var clue := {}
	for pt in story.world.points(story.case, story.state):
		if bool(CaseState.clue(story.case, String(pt["clue"])).get("required", false)) \
				and (pt["space"] != greaves["space"] or Iso.cell_center(pt["cell"]).distance_to(Iso.cell_center(greaves["cell"])) > 4.0):
			clue = pt
			break
	check(not clue.is_empty(), "a required clue away from Greaves is open at beat 3")
	check(_keeper_put(k, String(clue["space"]), clue["cell"]), "Clay on the clue's point")
	check(bot.goal()["kind"] == "case" and bot.goal()["id"] == clue["clue"], "on a clue, the clue first (%s)" % [bot.goal()])
	check(_keeper_put(k, String(greaves["space"]), greaves["cell"]), "Clay by Greaves")
	check(bot.goal()["kind"] == "quest" and bot.goal()["id"] == "q_room", "by Greaves, the promise first (%s)" % [bot.goal()])
	_keeper_free(k)

	# (b) beat 9, q_street on offer with deadline 10: urgent, before any clue.
	k = _keeper_world(9)
	story = k["story"]
	bot = k["bot"]
	for e in (k["combat"] as CombatSystem).enemies:
		e["alive"] = false
	story.apply_command("mark", "want_dragan")
	clue = {}
	for pt in story.world.points(story.case, story.state):
		if bool(CaseState.clue(story.case, String(pt["clue"])).get("required", false)):
			clue = pt
			break
	check(not clue.is_empty() and story.quests_offered().has("q_street"), "beat 9: a required clue open and q_street on offer")
	check(_keeper_put(k, String(clue["space"]), clue["cell"]), "Clay on the clue's point")
	check(bot.goal()["kind"] == "quest", "an urgent promise comes before a clue underfoot (%s)" % [bot.goal()])
	_keeper_free(k)

	# (c) the accusation waits for a promise with a route.
	k = _keeper_world(15)
	story = k["story"]
	bot = k["bot"]
	runner = k["runner"]
	for e in (k["combat"] as CombatSystem).enemies:
		e["alive"] = false
	story.apply_command("mark", "want_tam")
	check(story.state.beat == 14 and bot.accusation_ready() and story.quests_offered().has("q_marguerite"),
		"beat 14: the accusation is ready and q_marguerite is on offer")
	bot.reset()
	check(bot.goal()["kind"] == "quest" and bot.goal()["id"] == "q_marguerite", "the promise before the accusation (%s)" % [bot.goal()])
	bot.bind_people(func() -> Array:
		return runner.people_rows_now().filter(func(r: Dictionary) -> bool: return String(r["person"]) != "tam"))
	bot.reset()
	var g := bot.goal()
	check(g["kind"] == "case" and Array(g.get("command", [])).size() == 2 and g["command"][0] == "accuse", "with Tam nowhere, the accusation (%s)" % [g])
	_keeper_free(k)


## The cached promise-keeping Canon run (tests 5, 7, 8, 10 share it).
var _keeper := {}


func _keeper_run() -> Dictionary:
	if _keeper.is_empty():
		var t := Time.get_ticks_msec()
		_keeper = _bot_case(SEED, {"quests": true})
		print("  BOT canon keeper: ticks=%d deaths=%d kept=%d broken=%d hash=%d (%d ms)" % [_keeper["ticks"], _keeper["deaths"],
			_keeper["quests"]["kept"].size(), _keeper["quests"]["broken"].size(), _keeper["state_hash"], Time.get_ticks_msec() - t])
	return _keeper


func test_bot_keeps_promises_canon() -> void:
	var r := _keeper_run()
	var all := Quests.ids(Quests.load_slate())
	check(r["result"] == "done" and int(r["beat"]) == 15, "the keeper closes the Canon Case (%s, beat %d)" % [r["result"], r["beat"]])
	check(r["accused"] == "lin" and r["outcome"] == "proven", "it names Lin and proves it (%s, %s)" % [r["accused"], r["outcome"]])
	check(int(r["deaths"]) == 0 and int(r["ticks"]) < BotRunner.CASE_MAX_TICKS, "no deaths, inside the tick limit (%d, %d)" % [r["deaths"], r["ticks"]])
	check(r["quests"]["kept"] == all and r["quests"]["broken"].is_empty() and r["quests"]["open"].is_empty(),
		"all nine promises kept (%s)" % [r["quests"]])
	check(r["quest_breaks"].is_empty() and int(r["quest_unreached"]) == 0, "nothing broke and the audit stopped nothing (%s, %d)" % [r["quest_breaks"], r["quest_unreached"]])
	var counts := {"mark": 0, "quest": 0, "step": 0, "quest_take": 0}
	for row in r["replay"]["story"]:
		var c := String(row[1])
		if c == "quest":
			counts["step" if String(row[2]).contains(":") else "quest"] += 1
		elif counts.has(c):
			counts[c] += 1
	check(counts == {"mark": 9, "quest": 9, "step": 16, "quest_take": 5}, "nine wants, nine promises, sixteen talk steps, five pickups (%s)" % [counts])


func test_bot_keeps_promises_new_seeds() -> void:
	var all := Quests.ids(Quests.load_slate())
	for i in range(1, 4):
		var seed := "WG-KEEP-%d" % i
		var t := Time.get_ticks_msec()
		var r := _bot_case(seed, {"quests": true})
		var story := _bound_story(seed)
		var culprit := String(story.case["truth"]["culprit"])  # the test may read the truth; the bot may not
		story.free()
		print("  BOT keeper %s: %s ticks=%d deaths=%d kept=%d broken=%s (%d ms)" % [seed, r["result"], r["ticks"], r["deaths"],
			r["quests"]["kept"].size(), r["quest_breaks"], Time.get_ticks_msec() - t])
		check(r["result"] == "done" and r["outcome"] == "proven" and r["accused"] == culprit,
			"%s closes proven on the culprit (%s, %s, %s / %s)" % [seed, r["result"], r["outcome"], r["accused"], culprit])
		check(r["quests"]["kept"] == all, "%s keeps all nine (%s)" % [seed, r["quests"]])
		check(int(r["quest_unreached"]) == 0, "%s: the audit stopped nothing" % seed)


func test_bot_quests_deterministic() -> void:
	var a := _keeper_run()
	var b := _bot_case(SEED, {"quests": true})
	check(a["state_hash"] == b["state_hash"] and a["ticks"] == b["ticks"], "two keeper runs agree (%d/%d, %d/%d)" % [a["ticks"], b["ticks"], a["state_hash"], b["state_hash"]])


func test_bot_quests_replay_reproduces() -> void:
	var a := _keeper_run()
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	replay["story"] = ReplayCodec.story_rows(replay["story"])
	check(bool(replay.get("quests", false)), "the keeper's replay says so in its header")
	var b := BotRunner.run_headless("ignored", {"replay": replay})
	check(b["result"] == "done" and b["state_hash"] == a["state_hash"], "the replay reproduces the keeper run (%s)" % b["result"])
	check(b["quests"] == a["quests"] and b["replay"]["story"] == a["replay"]["story"], "same promises, same story rows")
	check(BotRunner.bot_line(b).ends_with(" kept=9 broken=0"), "the playback's line ends with the promises (%s)" % BotRunner.bot_line(b))


func test_bot_quests_off_changes_nothing() -> void:
	var plain := _canon_case_run()
	var r := _bot_case(SEED, {"quests": false})
	check(r["state_hash"] == plain["state_hash"] and r["ticks"] == plain["ticks"], "quests off is the plain case run (%d/%d)" % [r["ticks"], plain["ticks"]])
	check(not r["replay"].has("quests") and not BotRunner.bot_line(r).contains(" kept="), "no header key, no line field")
	check(r["quests"]["kept"].is_empty() and r["quests"]["broken"] == Quests.ids(Quests.load_slate()),
		"the plain bot keeps nothing and every promise breaks (%s)" % [r["quests"]])
	check(not bool(r["bot_quests"]) and int(r["quest_unreached"]) == 0, "and it is not a keeper run")
	var a := BotRunner.run_headless(SEED, {"quests": true})
	var b := BotRunner.run_headless(SEED)
	check(a["state_hash"] == b["state_hash"] and a["ticks"] == b["ticks"] and not bool(a["bot_quests"]),
		"the option does nothing outside case mode")


func test_bot_quest_lines() -> void:
	check(BotRunner.bot_line(_keeper_run()).ends_with(" kept=9 broken=0"), "the keeper's BOT line ends with its promises")
	check(not BotRunner.bot_line(_canon_case_run()).contains(" kept="), "the plain line is unchanged")
	check(BotRunner.quest_lines({"seed": "S", "bot_quests": true, "quest_breaks": [["q_x", 11]]}) == ["QUEST S q_x broken at beat 11"],
		"one QUEST line per break")
	check(BotRunner.quest_lines({"seed": "S", "quest_breaks": [["q_x", 11]]}).is_empty(), "none unless the run kept promises")
	var all := Quests.ids(Quests.load_slate())
	var rs := [{"result": "done", "ticks": 7, "quests": {"kept": all}}, {"result": "done", "ticks": 3, "quests": {"kept": all.slice(1)}}]
	check(BotRunner.sweep_line(rs, false) == "SWEEP done=2 of 2 worst_ticks=7", "the plain SWEEP line (%s)" % BotRunner.sweep_line(rs, false))
	check(BotRunner.sweep_line(rs, true) == "SWEEP done=2 of 2 worst_ticks=7 kept_all=1 of 2", "with promises (%s)" % BotRunner.sweep_line(rs, true))


# --- M3-14: promises on screen ------------------------------------------------------

func _row(state: String, step: int, at: String = "") -> Dictionary:
	return {"state": state, "step": step, "targets": [], "at": at}


func test_promise_urgency() -> void:
	var q := {"deadline": 11}
	for b in range(1, 9):
		check(Quests.urgency(q, b) == "", "deadline 11, beat %d: no word" % b)
	check(Quests.urgency(q, 9) == "soon" and Quests.urgency(q, 10) == "last", "beat 9 soon, beat 10 last")
	check(Quests.urgency(q, 11) == "" and Quests.urgency(q, 12) == "", "the deadline reached: no word")
	for b in range(1, 16):
		check(Quests.urgency({"deadline": 0}, b) == "", "deadline 0, beat %d: never" % b)
	check(Quests.urgency({"deadline": 2}, 1) == "last", "deadline 2 at beat 1 is last")


func test_people_wanted() -> void:
	var slate := Quests.load_slate()
	check(Quests.people_wanted(slate, {}, []) == {}, "nothing: nobody")
	check(Quests.people_wanted(slate, {}, ["q_licence"]) == {"seo": "offer"}, "an offer marks the giver")
	var ask := {"q_licence": _row("active", 0, "s_ask")}
	check(Quests.people_wanted(slate, ask, []) == {"greaves": "step"}, "a talk step marks its person (%s)" % [Quests.people_wanted(slate, ask, [])])
	check(Quests.people_wanted(slate, ask, ["q_room"]) == {"greaves": "step"}, "step wins over offer")
	check(Quests.people_wanted(slate, {"q_licence": _row("active", 1, "s_drawer")}, []) == {}, "a fetch step: nobody")
	var done := {"q_licence": _row("kept", 3), "q_room": _row("broken", 0), "q_street": _row("active", 2)}
	check(Quests.people_wanted(slate, done, []) == {}, "kept, broken and past the last step: nobody")
	var mixed := Quests.people_wanted(slate, ask, ["q_street"])
	var only_strings := true
	for k in mixed:
		only_strings = only_strings and k is String and mixed[k] is String
	check(only_strings and mixed == {"greaves": "step", "dragan": "offer"}, "only strings (%s)" % [mixed])


func test_promise_notices() -> void:
	var seen0 := ["a"]
	var sn := Quests.seen_now(seen0, 4)
	seen0.append("b")
	check(sn == {"offered": ["a"], "beat": 4}, "seen_now is a copy (%s)" % [sn])
	var slate := Quests.load_slate()
	var seen := Quests.seen_now([], 6)
	check(Quests.notices(slate, {}, ["q_licence"], 6, seen) == [{"kind": "offer", "id": "q_licence"}], "a new offer: one notice")
	check(Quests.notices(slate, {}, ["q_licence"], 6, seen).is_empty(), "the same again: none")
	check(Quests.notices(slate, {}, ["q_licence", "q_street"], 6, seen) == [{"kind": "offer", "id": "q_street"}], "only the new one")
	var two := Quests.seen_now([], 6)
	check(Quests.notices(slate, {}, ["q_street", "q_licence"], 6, two) == [{"kind": "offer", "id": "q_licence"}, {"kind": "offer", "id": "q_street"}],
		"two at once: slate order")
	var active := {"q_licence": _row("active", 1, "s_drawer")}
	seen = Quests.seen_now([], 6)
	check(Quests.notices(slate, active, [], 10, seen) == [{"kind": "warning", "id": ""}], "beat 6 to 10 with q_licence on its last beat: a warning")
	check(Quests.notices(slate, active, [], 10, seen).is_empty(), "none again on the same beat")
	seen = Quests.seen_now(["q_licence"], 6)
	check(Quests.notices(slate, {}, ["q_licence"], 10, seen) == [{"kind": "warning", "id": ""}], "an offer on its last beat warns too")
	seen = Quests.seen_now([], 6)
	check(Quests.notices(slate, active, [], 8, seen).is_empty() and int(seen["beat"]) == 8, "nothing on last: no warning, the beat still moves")
	seen = Quests.seen_now([], 10)
	check(Quests.notices(slate, {"q_licence": _row("broken", 1)}, [], 11, seen).is_empty(), "beat 11, broken: none")
	var fix := _quest_slate()
	var fseen := Quests.seen_now([], 9)
	check(Quests.notices(fix, {}, ["q_test_supplies"], 9, fseen) == [{"kind": "offer", "id": "q_test_supplies"}], "the fixture slate gives notices too")
	var offered := ["q_licence", "q_street"]
	var s2 := Quests.seen_now(offered, 10)
	check(Quests.notices(slate, active, offered, 10, s2).is_empty(), "seen_now then notices with the same arguments: nothing")


func test_promise_most_urgent() -> void:
	var slate := Quests.load_slate()
	var st := {"q_supplies": _row("active", 0, "s_morgue"), "q_licence": _row("active", 0, "s_ask"), "q_street": _row("active", 0, "s_clear")}
	check(Quests.most_urgent(slate, st, 9) == "q_street", "the fewest beats left (%s)" % Quests.most_urgent(slate, st, 9))
	st.erase("q_street")
	check(Quests.most_urgent(slate, st, 9) == "q_licence", "then q_licence")
	var tie := {"q_licence": _row("active", 0, "s_ask"), "q_room": _row("active", 0, "s_clear")}
	check(Quests.most_urgent(slate, tie, 9) == "q_room", "a tie: slate order")
	var fix := _quest_slate()
	var f := {"q_test_supplies": _row("active", 0, "s_fetch"), "q_test_alley": _row("active", 0, "s_clear")}
	check(Quests.most_urgent(fix, f, 9) == "q_test_alley", "deadline 0 loses to any deadline")
	f.erase("q_test_alley")
	check(Quests.most_urgent(fix, f, 9) == "q_test_supplies", "and wins alone")
	var dead := {"q_licence": _row("kept", 3), "q_room": _row("broken", 0), "q_street": _row("active", 2)}
	check(Quests.most_urgent(slate, dead, 9) == "", "kept, broken and past the end: never")
	check(Quests.most_urgent(slate, {}, 9) == "", "no rows: nothing")


func test_promise_text_table() -> void:
	var t := CaseText.load_table(CaseText.PROMISES_PATH)
	var keys: Array = t.keys()
	keys.sort()
	var want: Array = Quests.PROMISE_KEYS.duplicate()
	want.sort()
	check(keys == want, "exactly the promise keys (%s)" % [keys])
	var most := {"soon": 24, "last": 24, "offer_tag": 12, "step_tag": 12, "warning": 80}
	for k in Quests.PROMISE_KEYS:
		var v = t.get(k, null)
		check(v is String and String(v).strip_edges() != "" and String(v).length() <= int(most[k]) and not String(v).contains("truth:"),
			"%s is a short line (%s)" % [k, v])
	check(CaseText.promise_word("nope") == "", "an unknown key is empty")
	var slate := Quests.load_slate()
	check(Quests.notice_text(slate, {"kind": "warning", "id": ""}) == CaseText.promise_word("warning"), "the warning line")
	check(Quests.notice_text(slate, {"kind": "offer", "id": "q_licence"}) == String(Quests.quest(slate, "q_licence")["hint"]), "an offer reads its hint")
	check(Quests.notice_text(_quest_slate(), {"kind": "offer", "id": "q_test_alley"}) == "", "no hint: no line")


func test_quest_hints_checked() -> void:
	var cast := _cast()
	var places := _case_world().quest_places()
	var good := _quest_slate()
	good["quests"][0]["hint"] = "x".repeat(80)
	check(Quests.check(good, cast, places).is_empty(), "an 80-character hint is sound")
	for bad in ["x".repeat(81), "", 7, "Ask about truth:culprit."]:
		var s := _quest_slate()
		s["quests"][0]["hint"] = bad
		check(not Quests.check(s, cast, places).is_empty(), "a bad hint is an error (%s)" % [bad])
	check(Quests.check(_quest_slate(), cast, places).is_empty(), "no hint is sound")
	var live := Quests.load_slate()
	var hints := {}
	for q in live["quests"]:
		var h = q.get("hint", null)
		var ok: bool = h is String and String(h).length() <= Quests.MAX_HINT and String(h).ends_with(".")
		var name := Dialogue.person_name(cast, String(q["giver"]))
		var named := false
		if ok:
			for word in name.replace("\"", " ").split(" ", false):
				if word.length() >= 3 and String(h).contains(word):
					named = true
		check(ok and named and not hints.has(h), "%s has its own hint naming the giver (%s)" % [q["id"], h])
		hints[h] = true
	check(hints.size() == 9, "nine hints")


func test_hud_promise_line() -> void:
	var slate := Quests.load_slate()
	var step := func(id: String, i: int) -> String: return String(Quests.quest(slate, id)["steps"][i]["text"])
	check(Hud.promise_text(slate, {}, 9) == "", "no rows: no line")
	var sup := {"q_supplies": _row("active", 0, "s_morgue")}
	check(Hud.promise_text(slate, sup, 9) == "Promise: " + step.call("q_supplies", 0), "a calm promise: the tag and its step (%s)" % Hud.promise_text(slate, sup, 9))
	var lic := {"q_licence": _row("active", 0, "s_ask")}
	check(Hud.promise_text(slate, lic, 9) == "Promise: Running short. " + step.call("q_licence", 0), "two beats left: running short")
	var both := {"q_licence": _row("active", 0, "s_ask"), "q_street": _row("active", 0, "s_clear")}
	var line := Hud.promise_text(slate, both, 9)
	check(line == "Promise: Now or not at all. " + step.call("q_street", 0), "the most urgent, on its last beat (%s)" % line)
	for t in [line, Hud.promise_text(slate, lic, 9)]:
		check(not t.contains("9") and not t.contains("10") and not t.contains("11"), "never a beat or deadline number (%s)" % t)
	check(Hud.promise_fit("Promise: short.", 1.0) == "Promise: short.", "a short text is unchanged")
	var long_step := ("abcdefg " .repeat(20)).strip_edges()
	check(long_step.length() >= 159, "a step of about 160 characters")
	var long_line := "Promise: Now or not at all. " + long_step
	for scale in [1.0, 1.5]:
		var cut := Hud.promise_fit(long_line, scale)
		var bare := cut.trim_suffix(Hud.ELLIPSIS)
		var whole_words := long_line.begins_with(bare) and (long_line.length() == bare.length() or long_line[bare.length()] == " ")
		if cut != long_line:
			check(cut.ends_with(Hud.ELLIPSIS) and whole_words, "cut on whole words, ending with the ellipsis at %.1f (%s)" % [scale, cut])
		check(cut.begins_with("Promise: Now or not at all."), "the tag and the word survive the cut at %.1f" % scale)
	check(Hud.promise_fit(long_line + " " + long_step, 1.0) != long_line + " " + long_step, "a line longer than two rows is cut")


func test_notebook_urgency() -> void:
	var fslate := _quest_slate()
	var fq := {"q_test_alley": _row("active", 1, "s_tell"), "q_test_supplies": _row("kept", 2)}
	var plain := NotebookScreen.promise_rows(fslate, fq, _cast())
	check(plain.all(func(r: Dictionary) -> bool: return String(r["urgency"]) == ""), "no beat: no urgency")
	check(NotebookScreen.promise_line(plain[0]) == "OPEN    The alley behind the Lantern  (Vesna Dragan)"
		and NotebookScreen.promise_line(plain[1]) == "KEPT    A cupboard of cough sweets  (Sister Amparo Reyes)", "the line is what it was on main")
	var slate := Quests.load_slate()
	var quests := {"q_street": _row("active", 0, "s_clear"), "q_licence": _row("active", 0, "s_ask"), "q_room": _row("kept", 2)}
	var rows := NotebookScreen.promise_rows(slate, quests, _cast(), 9)
	var by := {}
	for r in rows:
		by[r["id"]] = NotebookScreen.promise_line(r)
	check(by["q_street"] == "OPEN    Now or not at all.  An audience that doesn't breathe", "the street row (%s)" % by["q_street"])
	check(String(by["q_licence"]).contains("Running short."), "the licence row runs short (%s)" % by["q_licence"])
	check(not String(by["q_room"]).contains("Running") and not String(by["q_room"]).contains("Now or"), "a kept row has no word")
	var font := ThemeDB.fallback_font
	var room := CasePanel.panel_width(1.5) - 2.0 * CasePanel.PAD
	var longer := CaseText.promise_word("last") if CaseText.promise_word("last").length() >= CaseText.promise_word("soon").length() else CaseText.promise_word("soon")
	for q in slate["quests"]:
		var l := "> %-7s %s  %s" % ["OPEN", longer, q["title"]]
		var w := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * 1.5)).x
		check(w <= room, "the urgent row for '%s' fits at 1.5 (%d of %d)" % [q["title"], w, room])


func test_people_view_marks() -> void:
	var w := _spaces_world()
	var story: StoryDirector = w["story"]
	var sp: WorldSpaces = w["spaces"]
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	for id in ["c_call", "c_evidence_kit"]:
		story.find_clue(id)
	var c: CombatSystem = w["combat"]
	var pv := PeopleView.new()
	pv.setup(story, cw)
	var car := cw.place_cell("precinct_row", "car_pool")
	var pos := Iso.cell_center(car["cell"]) + Vector2(0, 2)
	var office := Iso.cell_center(cw.place_cell("clay_office", "greaves_desk")["cell"])
	pv.sync("", pos)
	check(pv.marked_people() == {}, "nobody wanted: no mark")
	check(pv.has_phone("castellan"), "the street has a handset")
	pv.wanted = {"brandt": "offer", "castellan": "step"}
	pv.sync("", pos)
	check(pv.marked_people() == {"castellan": "step"}, "on the street only the handset is marked (%s)" % [pv.marked_people()])
	var mp: Node3D = pv._marks.get("castellan")
	var hp: Node3D = pv._phones["castellan"]
	if mp != null:
		check(absf(mp.position.y - hp.position.y - PeopleView.MARK_HEIGHT_PHONE) <= PeopleView.MARK_BOB + 0.001, "the height over a handset")
		check((mp.get_node("Band") as Node3D).visible, "a step mark has its band")
	pos = office
	pv.sync("clay_office", pos)
	var body := "brandt"
	check(pv.shown_people().has(body) and pv.marked_people() == {"brandt": "offer"}, "inside: Brandt's body is marked, the street's handset is not (%s)" % [pv.marked_people()])
	check(mp == null or not is_instance_valid(mp) or mp.is_queued_for_deletion(), "the handset's mark went with it")
	var mb: Node3D = pv._marks.get(body)
	var hb: Node3D = pv._bodies[body]
	if mb != null:
		check(absf(mb.position.y - hb.position.y - PeopleView.MARK_HEIGHT) <= PeopleView.MARK_BOB + 0.001, "the height over a body")
		check(not (mb.get_node("Band") as Node3D).visible, "an offer mark has no band")
	pv.wanted = {body: "offer", "greaves": "step"}
	pv.sync("clay_office", pos)
	var two := pv.marked_people()
	pv.wanted = {body: "offer"}
	pv.sync("clay_office", pos)
	check(two == {body: "offer", "greaves": "step"} and pv.marked_people() == {body: "offer"}, "a removed key frees its mark (%s)" % [two])
	pv.wanted = {body: "offer"}
	pv.sync("clay_office", pos, 0.2)
	var y1: float = pv._marks[body].position.y
	pv.sync("clay_office", pos, 0.2)
	var y2: float = pv._marks[body].position.y
	check(not is_equal_approx(y1, y2), "with motion the mark bobs (%f, %f)" % [y1, y2])
	pv.reduced_motion = true
	pv.sync("clay_office", pos, 0.2)
	var g := pv._marks[body].get_node("Mark") as Node3D
	var r1 := g.rotation.y
	var z1: float = pv._marks[body].position.y
	pv.sync("clay_office", pos, 0.2)
	check(is_equal_approx(z1, hb.position.y + PeopleView.MARK_HEIGHT) and is_equal_approx(pv._marks[body].position.y, z1) and is_equal_approx(g.rotation.y, r1),
		"reduced motion: the plain height, no turn")
	pv.reduced_motion = false
	pv.wanted = {body: "step", "castellan": "offer"}
	var before := JSON.stringify([c.to_save(), story.to_save()])
	for i in 120:
		pv.sync("clay_office", pos, 1.0 / 60.0)
	check(JSON.stringify([c.to_save(), story.to_save()]) == before, "120 synced frames with marks changed nothing")
	var bad := 0
	for n in pv.find_children("*", "", true, false):
		if n is CollisionObject3D or n is Light3D:
			bad += 1
	check(bad == 0, "no collider and no light under the view (%d)" % bad)
	var spawned := AssetTable.spawn("prop.promise_mark")
	check(spawned != null and spawned.get_node_or_null("Mark") != null and spawned.get_node_or_null("Band") != null, "the role has Mark and Band")
	if spawned != null:
		spawned.free()
	pv.clear()
	check(pv.marked_people() == {}, "clear frees the marks")
	pv.free()
	story.free()


## _quest_run()["hash"] on main before M3-14 (recorded 2026-12-13, Build C).
const QUEST_RUN_HASH := 1641330321


func test_promises_change_nothing() -> void:
	var plain := _quest_run()
	check(int(plain["hash"]) == QUEST_RUN_HASH, "the quest run keeps its hash (%d)" % plain["hash"])
	var on := _quest_run({}, true, true)
	var off := _quest_run({}, true, false)
	var offer: Array = on["notices"].filter(func(n: Array) -> bool: return n[1] == "offer" and n[2] == "q_test_believed")
	check(offer.size() == 1, "notes on: one offer for the believed quest (%s)" % [on["notices"]])
	check(off["notices"].is_empty(), "notes off: none")
	check(on["hash"] == off["hash"] and on["story_save"] == off["story_save"], "the same state either way")
	for r in [on, off]:
		var text := JSON.stringify(r["replay"])
		check(not text.contains("offer") and not text.contains("warning") and not text.contains("notice"), "no notice in the replay")
		check(not r["result_keys"].has("promise_notices"), "and none in the result")
	var a: Array = on["flag_keys"].duplicate()
	var b: Array = off["flag_keys"].duplicate()
	a.sort()
	b.sort()
	check(a == b, "the save's flags have the same keys (%s)" % [a])


func test_promise_prompt_words() -> void:
	var font := ThemeDB.fallback_font
	for key in ["offer_tag", "step_tag"]:
		var tag := CaseText.promise_word(key)
		check(tag != "", "%s is in the table" % key)
		for said in ["answer the phone", "talk to Odalys"]:
			var line := Hud.prompt_text(said + "  [%s]" % tag, true)
			var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.PROMPT_SIZE).x
			check(w <= 1280.0 - 2.0 * Hud.MARGIN, "'%s' fits 1280 wide (%d)" % [line, w])


# --- M3-15: the city shows its mood ---------------------------------------------

func test_city_looks_table() -> void:
	var keys: Array = CityData.LOOKS.keys()
	keys.sort()
	check(keys == ["", "afraid", "fallen", "hopeful"], "LOOKS has exactly the four looks (%s)" % [keys])
	var fields := ["flicker", "fog", "sign_dim", "tint", "window_lit"]
	for id in CityData.LOOKS:
		var row: Dictionary = CityData.LOOKS[id]
		var rk: Array = row.keys()
		rk.sort()
		check(rk == fields, "%s: exactly the five fields (%s)" % [id, rk])
		for f in ["sign_dim", "window_lit", "flicker"]:
			check(float(row[f]) >= 0.0 and float(row[f]) <= 1.0, "%s.%s in 0..1" % [id, f])
		check(float(row["fog"]) >= CityData.LOOK_FOG_MIN and float(row["fog"]) <= CityData.LOOK_FOG_MAX, "%s.fog in range" % id)
		var tint := String(row["tint"])
		check(tint == "" or Palette.BY_NAME.has(tint), "%s.tint is a Palette name (%s)" % [id, tint])
	var st: Dictionary = CityData.LOOKS[""]
	var af: Dictionary = CityData.LOOKS["afraid"]
	var ho: Dictionary = CityData.LOOKS["hopeful"]
	var fa: Dictionary = CityData.LOOKS["fallen"]
	check(af["sign_dim"] < st["sign_dim"] and af["window_lit"] < st["window_lit"] and af["fog"] > st["fog"] and af["flicker"] > st["flicker"], "afraid: dimmer, darker, thicker, jumpier")
	check(ho["window_lit"] > st["window_lit"] and ho["fog"] < st["fog"], "hopeful: more windows, thinner air")
	var lowest := true
	var thickest := true
	for id in ["", "afraid", "hopeful"]:
		if CityData.LOOKS[id]["window_lit"] <= fa["window_lit"]:
			lowest = false
		if CityData.LOOKS[id]["fog"] >= fa["fog"]:
			thickest = false
	check(fa["sign_dim"] == 0.0 and lowest and thickest and fa["flicker"] == 0.0, "fallen: dead signs, fewest windows, thickest air, no flicker")
	check(CityData.look_id("afraid", true) == "fallen" and CityData.look_id("", true) == "fallen", "failed outranks the mood")
	check(CityData.look_id("nonsense", false) == "" and CityData.look_id("hopeful", false) == "hopeful", "unknown moods are steady")
	var row := CityData.look_of("afraid", false)
	row["sign_dim"] = 9.0
	check(CityData.LOOKS["afraid"]["sign_dim"] == 0.55, "look_of returns a copy")
	check(CityData.look_of("", true) == CityData.look_of("afraid", true), "the fallen row either way")
	check(is_equal_approx(float(CityData.LOOKS[""]["window_lit"]), MaterialLibrary.LOOK_WINDOW_NEUTRAL)
		and is_equal_approx(MaterialLibrary.LOOK_WINDOW_NEUTRAL, float(MaterialLibrary.STYLES["city_night"]["windows"]["lit"])),
		"the steady window share is the city style's")


func test_city_line_text() -> void:
	var t := CaseText.load_table(CaseText.CITY_PATH)
	var zones := ["precinct_row", "helix_plaza", "neon_arcade", "the_stacks", "canal_edge"]
	var looks := ["afraid", "hopeful", "fallen"]
	var tk: Array = t.keys()
	tk.sort()
	check(tk == ["lines", "version"], "the file holds version and lines (%s)" % [tk])
	var lz: Array = (t.get("lines", {}) as Dictionary).keys()
	lz.sort()
	var want := zones.duplicate()
	want.sort()
	check(lz == want, "a block per zone, nothing else (%s)" % [lz])
	var banned := ["cold", "I", "you"]
	var cast: Dictionary = _cast()
	for group in ["core", "side"]:
		for p in cast[group]:
			var parts := String(p["name"]).split(" ", false)
			banned.append(parts[parts.size() - 1].replace("\"", ""))
	var font := ThemeDB.fallback_font
	var seen := {}
	for z in zones:
		var lk: Array = (t["lines"][z] as Dictionary).keys()
		lk.sort()
		check(lk == ["afraid", "fallen", "hopeful"], "%s: the three looks only" % z)
		for l in looks:
			var line := CaseText.city_line(z, l)
			check(line.length() >= 20 and line.length() <= 70 and line.ends_with("."), "%s %s: 20 to 70 characters, a full stop (%s)" % [z, l, line])
			var digit := RegEx.create_from_string("[0-9]")
			check(digit.search(line) == null, "%s %s: no digit" % [z, l])
			for w in banned:
				var re := RegEx.create_from_string("\\b" + w + "\\b")
				check(re.search(line) == null, "%s %s: never the word %s" % [z, l, w])
			var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.BANNER_LINE_SIZE).x
			check(wide <= Hud.BANNER_LINE_RECT.size.x, "%s %s fits the banner (%.0f px)" % [z, l, wide])
			check(not seen.has(line), "%s %s is its own line" % [z, l])
			seen[line] = true
	check(seen.size() == 15, "fifteen lines")
	check(CaseText.city_line("neon_arcade", "") == "" and CaseText.city_line("nowhere", "afraid") == "" and CaseText.city_line("paper_lantern", "afraid") == "", "steady, unknown and a room: nothing")
	check(CaseText.city_line("neon_arcade", "afraid") == "Half the signs are dark. The rest buzz like they want to leave.", "the spec's Arcade line")


func test_hud_banner() -> void:
	var screen := Rect2(0, 0, 1280, 800)
	var hp_rect := Rect2(Hud.MARGIN, Hud.MARGIN, Hud.hp_bar_width(float(CombatData.STAT_CLAMPS["max_hp"][1])), 12)
	var st_rect := Rect2(Hud.MARGIN, 44, Hud.BAR_W, 12)
	var stats := Rect2(24, 62, 560, 44)
	var toast_rect := Rect2(Hud.MARGIN, Hud.TOAST_TOP, Hud.TOAST_W, 80)
	for r in [Hud.BANNER_NAME_RECT, Hud.BANNER_LINE_RECT]:
		check(screen.encloses(r) and r.position.y >= 14.0, "the banner is inside the screen, 14 px down (%s)" % [r])
		check(not r.intersects(hp_rect) and not r.intersects(st_rect) and not r.intersects(stats) and not r.intersects(toast_rect), "clear of the bars, stats and toasts (%s)" % [r])
		check(is_equal_approx(r.position.x + r.size.x / 2.0, 640.0), "centred on x 640")
	var names: Array = []
	for n in CaseText.ZONE_NAMES.values():
		names.append(String(n).capitalize())
	var region := Region.downtown()
	for z in region.zone_ids():
		names.append(region.zone_name(z))
	var font := ThemeDB.fallback_font
	for n in names:
		var wide := font.get_string_size(String(n), HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.BANNER_NAME_SIZE).x
		check(wide <= Hud.BANNER_NAME_RECT.size.x, "%s fits the name rect (%.0f px)" % [n, wide])
	var hud := Hud.new()
	hud.setup(null)
	hud.banner("Neon Arcade", "x")
	check(hud.banner_shown() == ["Neon Arcade", "x"], "the banner shows both (%s)" % [hud.banner_shown()])
	for i in 130:
		hud._process(1.0 / 60.0)
	check(hud.banner_shown() == ["", ""], "gone after BANNER_SECONDS (%s)" % [hud.banner_shown()])
	hud.banner("Precinct Row")
	check(hud.banner_shown() == ["Precinct Row", ""], "a name alone")
	hud.banner("The Stacks", "y")
	check(hud.banner_shown() == ["The Stacks", "y"], "a second banner replaces the first")
	hud.banner("Canal Edge", "z", true)
	for i in 300:
		hud._process(1.0 / 60.0)
	check(hud.banner_shown() == ["Canal Edge", "z"], "hold keeps it up")
	hud._boss_root.visible = true
	hud._process(0.0)
	check(hud.banner_shown() == ["", ""], "not while the boss bar shows")
	hud._boss_root.visible = false
	hud._process(0.0)
	check(hud.banner_shown() == ["Canal Edge", "z"], "back once the bar is gone")
	hud.free()


func _built_zone(zone: String) -> ZoneView:
	MaterialLibrary.forget_look(zone)
	var zv := ZoneView.new()
	zv.setup(Region.downtown(), zone, SEED)
	while not zv.build_step(1000):
		pass
	return zv


func test_look_groups_register() -> void:
	var arcade := _built_zone("neon_arcade")
	var c := MaterialLibrary.look_counts("neon_arcade")
	print("  LOOK neon_arcade: %s" % [c])
	for k in ["sign", "lit", "window", "fog"]:
		check(int(c[k]) > 0, "the Arcade registers %s materials (%d)" % [k, int(c[k])])
	arcade.free()
	var stacks := _built_zone("the_stacks")
	check(int(MaterialLibrary.look_counts("the_stacks")["pane"]) > 0, "the Stacks register lit panes (%s)" % [MaterialLibrary.look_counts("the_stacks")])
	stacks.free()
	var helix := _built_zone("helix_plaza")
	check(int(MaterialLibrary.look_counts("helix_plaza")["window"]) > 0, "Helix registers the tower's windows")
	helix.free()
	check(MaterialLibrary.look_group == "", "no group is left open")
	var before := MaterialLibrary.look_counts("")
	MaterialLibrary.neon(Palette.CYAN, 2.2)
	MaterialLibrary.detail_lit()
	MaterialLibrary.fog_card(Palette.LAMP_LIGHT, 0.2)
	var a := AssetTable.spawn("building.block_c")
	var b := AssetTable.spawn("building.block_c")
	MaterialLibrary.restyle(a, "city_night", 1)
	MaterialLibrary.restyle(b, "city_night", 1)
	check(MaterialLibrary.look_counts("") == before and not MaterialLibrary._look_mats.has(""), "with no group open nothing registers")
	check(_first_override(a) == _first_override(b), "two ungrouped restyles share one material")
	arcade = _built_zone("neon_arcade")
	var grouped: Array = MaterialLibrary.look_materials("neon_arcade", "window")
	check(not grouped.has(_first_override(a)), "the Arcade's window materials are its own")
	MaterialLibrary.forget_look("neon_arcade")
	var zero := true
	for k in MaterialLibrary.LOOK_KINDS:
		if int(MaterialLibrary.look_counts("neon_arcade")[k]) != 0:
			zero = false
	check(zero, "forget_look leaves every count 0")
	arcade.free()
	a.free()
	b.free()


func test_set_look_moves_only_its_group() -> void:
	var g := "test:look"
	MaterialLibrary.forget_look(g)
	MaterialLibrary.forget_look("test:other")
	MaterialLibrary.open_look_group(g)
	var sign := MaterialLibrary.neon(Palette.CYAN, 2.2)
	var lit := MaterialLibrary.detail_lit()
	var tower := MaterialLibrary.grimy(Palette.FACADE, 0.8, 0.5, "panel", {"mode": "grid", "glow": 1.0, "lit": 0.3})
	var pane_on := MaterialLibrary.window_glow(Palette.WINDOW_WARM, 0.6, 0.4)
	var pane_off := MaterialLibrary.window_glow(Palette.WINDOW_WARM, 0.6, 0.6)
	var mist := MaterialLibrary.fog_card(Palette.LAMP_LIGHT, 0.3)
	MaterialLibrary.close_look_group()
	MaterialLibrary.open_look_group("test:other")
	var other := MaterialLibrary.neon(Palette.CYAN, 2.2)
	MaterialLibrary.close_look_group()
	var loose := MaterialLibrary.neon(Palette.CYAN, 2.2)
	var twin := MaterialLibrary.faded(tower, 0.3)
	check(is_equal_approx(MaterialLibrary.look_value(sign, "energy"), 2.2), "a sign reads its energy")
	MaterialLibrary.set_look(g, 0.55, 0.20, 1.5, 0.7)
	check(is_equal_approx(MaterialLibrary.look_value(sign, "energy"), 1.21) and is_equal_approx(MaterialLibrary.look_value(sign, "unrest"), 0.7), "afraid: 1.21 and unrest 0.7")
	MaterialLibrary.set_fade(lit, true, 0.4)
	check(is_equal_approx(MaterialLibrary.look_value(lit, "energy"), 0.88) and is_equal_approx((lit as StandardMaterial3D).albedo_color.a, 0.4), "lit clutter 0.88, its alpha kept")
	MaterialLibrary.set_look(g, 0.55, 0.20, 1.5, 0.7)
	check(is_equal_approx((lit as StandardMaterial3D).albedo_color.a, 0.4), "set_look never touches the fade's alpha")
	MaterialLibrary.set_fade(lit, false, 1.0)
	check(absf(MaterialLibrary.look_value(tower, "window_lit") - 0.158) < 0.001, "the tower's windows 0.158 (%.4f)" % MaterialLibrary.look_value(tower, "window_lit"))
	check(absf(MaterialLibrary.look_value(twin, "window_lit") - 0.158) < 0.001, "and its faded twin")
	check(is_equal_approx(MaterialLibrary.look_value(pane_on, "energy"), 0.6) and MaterialLibrary.look_value(pane_off, "energy") == 0.0, "ratio 0.526: roll 0.4 on, 0.6 off")
	check(is_equal_approx(MaterialLibrary.look_value(mist, "density"), 0.45), "mist 0.45")
	check(is_equal_approx(MaterialLibrary.look_value(other, "energy"), 2.2) and MaterialLibrary.look_value(other, "unrest") == 0.0, "another group never moves")
	check(is_equal_approx(MaterialLibrary.look_value(loose, "energy"), 2.2), "an ungrouped sign never moves")
	MaterialLibrary.set_look(g, -1.0, 9.0, 9.0, 9.0)
	check(MaterialLibrary.look_value(sign, "energy") == 0.0 and MaterialLibrary.look_value(sign, "unrest") == 1.0, "sign_dim and flicker clamp")
	check(MaterialLibrary.look_value(tower, "window_lit") <= 1.0 and is_equal_approx(MaterialLibrary.look_value(mist, "density"), 0.6), "window share and fog clamp (fog at 2.0)")
	MaterialLibrary.set_look(g, 1.0, MaterialLibrary.LOOK_WINDOW_NEUTRAL, 1.0, 0.0)
	check(MaterialLibrary.look_value(sign, "energy") == 2.2 and MaterialLibrary.look_value(sign, "unrest") == 0.0, "neutral restores the sign exactly")
	check(is_equal_approx(MaterialLibrary.look_value(lit, "energy"), 1.6), "and the lit clutter")
	check(MaterialLibrary.look_value(tower, "window_lit") == float(0.3) and MaterialLibrary.look_value(twin, "window_lit") == float(0.3), "and the windows (%f)" % MaterialLibrary.look_value(tower, "window_lit"))
	check(is_equal_approx(MaterialLibrary.look_value(pane_off, "energy"), 0.6) and is_equal_approx(MaterialLibrary.look_value(mist, "density"), 0.3), "and panes and mist")
	MaterialLibrary.forget_look(g)
	MaterialLibrary.forget_look("test:other")


func test_neon_unrest_uniform() -> void:
	var src := _shader_source("neon_sign")
	check(src.contains("uniform float unrest") and src.contains("= 0.0;   // M3-15"), "the sign include declares unrest, default 0")
	check(src.contains("flicker * wg_motion"), "the stutter is still scaled by flicker and the motion global")
	var mat := MaterialLibrary.neon(Palette.CYAN, 2.2)
	check((mat.get_meta("wg_params", []) as Array).has("unrest"), "neon passes unrest to shader_material")


func test_zone_look_snaps_then_eases() -> void:
	var zv := _built_zone("neon_arcade")
	var energies := {}
	var colors := {}
	var mods := {}
	for l in zv.sign_lights:
		energies[l] = l.light_energy
	for l in zv.lamp_lights:
		colors[l] = l.light_color
		energies[l] = l.light_energy
	for t in zv.find_children("Text", "Label3D", true, false):
		mods[t] = t.modulate
	check(not zv.sign_lights.is_empty() and not zv.lamp_lights.is_empty() and not mods.is_empty(), "the Arcade has sign lights, lamps and sign text")
	zv.sync_look("afraid", 0.016)
	var af := CityData.look_of("afraid", false)
	var now := zv.look_now()
	check(is_equal_approx(float(now["sign_dim"]), af["sign_dim"]) and is_equal_approx(float(now["fog"]), af["fog"]), "the first sync shows the afraid row at once")
	zv.sync_look("hopeful", 1.0)
	now = zv.look_now()
	check(float(now["window_lit"]) > 0.20 and float(now["window_lit"]) < 0.62 and float(now["fog"]) < 1.5 and float(now["fog"]) > 0.7, "half way: between the rows (%s)" % [now])
	zv.sync_look("hopeful", 1.0)
	now = zv.look_now()
	check(float(now["window_lit"]) == float(0.62) and float(now["fog"]) == float(0.7) and float(now["sign_dim"]) == 1.0, "after two seconds: hopeful exactly")
	zv.sync_look("fallen", 0.0, true)
	check(float(zv.look_now()["sign_dim"]) == 0.0, "a snap is immediate")
	var ok := true
	for l in zv.sign_lights:
		if l.light_energy != 0.0:
			ok = false
	check(ok, "fallen: every sign light at 0")
	ok = true
	for l in zv.lamp_lights:
		if l.light_energy != energies[l]:
			ok = false
	check(ok, "lamps keep their energy")
	ok = true
	for t in mods:
		var base: Color = mods[t]
		if t.modulate.r < base.r * ZoneView.SIGN_TEXT_FLOOR - 0.0001 or t.modulate.a != base.a:
			ok = false
	check(ok, "sign text keeps its floor")
	zv.apply_quality(QualityPresets.get_preset("deck"))
	var vis := _visible_count(zv.budget_lights)
	zv.sync_look("afraid", 0.0, true)
	check(_visible_count(zv.budget_lights) == vis, "a look never shows or hides a light")
	zv.sync_look("", 0.0, true)
	ok = true
	for l in energies:
		if l.light_energy != energies[l]:
			ok = false
	for l in colors:
		if l.light_color != colors[l]:
			ok = false
	for t in mods:
		if t.modulate != mods[t]:
			ok = false
	check(ok, "steady again: every light and label exactly as before any look")
	zv.free()
	MaterialLibrary.forget_look("neon_arcade")
	var late := ZoneView.new()
	late.setup(Region.downtown(), "the_stacks", SEED)
	late.build_step(5)
	late.sync_look("fallen", 0.016)
	while not late.build_step(1000):
		pass
	late.sync_look("fallen", 0.016)
	check(float(late.look_now()["sign_dim"]) == 0.0 and late.look_id == "fallen", "a zone still building arrives in its look")
	late.free()
	MaterialLibrary.forget_look("the_stacks")


func test_zone_perf_budget_looks() -> void:
	var r := Region.downtown()
	var keys := ["nodes", "draw_items", "multimeshes", "labels", "shadow_casters", "particles", "lights", "lights_visible", "budget_lights"]
	for preset in ["deck", "pc"]:
		for zone in DRESSED_ZONES:
			var steady := PerfProbe.zone_report(r, zone, SEED, QualityPresets.get_preset(preset))
			if preset == "deck":
				print("  LOOK_MATS %s: %s" % [zone, steady["look_mats"]])
			for look in ["afraid", "hopeful", "fallen"]:
				var rep := PerfProbe.zone_report(r, zone, SEED, QualityPresets.get_preset(preset), look)
				var same := true
				for k in keys:
					if rep[k] != steady[k]:
						same = false
				check(same, "%s %s %s costs what steady costs" % [preset, zone, look])


func test_look_air_follows_clays_zone() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var r: Region = w["region"]
	var sp: WorldSpaces = w["spaces"]
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], c, w["story"], rig, r, sp)
	c.player["pos"] = Iso.cell_center(r.landmark("arcade_court")["cell"])
	view.snap_streaming()
	view.sync(0.0)
	var mood: Dictionary = r.zone("neon_arcade")["mood"]
	check(is_equal_approx(view.env.fog_density, 0.008) and view.env.ambient_light_color == Palette.get_color(String(mood["ambient"])), "steady Arcade: today's air exactly")
	view.set_city({"neon_arcade": "afraid"}, [])
	view.snap_streaming()
	view.sync(0.0)
	var want := Palette.get_color(String(mood["ambient"])).lerp(Palette.LOOK_AFRAID, WorldView3D.LOOK_AMBIENT_TINT)
	check(is_equal_approx(view.env.fog_density, 0.012) and view.env.ambient_light_color.is_equal_approx(want), "afraid Arcade: 0.012 and a steel-blue air (%f)" % view.env.fog_density)
	var arcade: ZoneView = view.region_view.zones["neon_arcade"]
	check(arcade.look_id == "afraid" and float(arcade.look_now()["sign_dim"]) == 0.55, "the zone's signs follow")
	c.player["pos"] = Iso.cell_center(r.landmark("container_yard")["cell"])
	view.set_city({}, ["the_stacks"])
	view.snap_streaming()
	view.sync(0.0)
	check(is_equal_approx(view.env.fog_density, 0.016), "the fallen Stacks are capped at 0.016 (%f)" % view.env.fog_density)
	# Inside the Paper Lantern with the Arcade fallen.
	c.player["pos"] = Iso.cell_center(r.landmark("paper_lantern")["cell"])
	view.snap_streaming()
	view.set_city({}, ["neon_arcade"])
	sp.enter(c, "paper_lantern")
	view.sync(0.016)
	view.sync(0.016)
	var room: Dictionary = sp.interior("paper_lantern").layout["mood"]
	var amb := Palette.get_color(String(room["ambient"])).lerp(Palette.LOOK_FALLEN, WorldView3D.LOOK_AMBIENT_TINT)
	check(is_equal_approx(view.env.fog_density, float(room["fog_density"])) and view.env.ambient_light_color.is_equal_approx(amb), "the room keeps its fog and takes the tint")
	var strip := view.interior_view("paper_lantern").find_child("Strip", true, false) as MeshInstance3D
	var strip_mat: Material = strip.get_surface_override_material(0) if strip != null and strip.get_surface_override_material(0) != null else (strip.material_override if strip != null else null)
	if strip_mat == null and strip != null and strip.mesh != null:
		strip_mat = strip.mesh.surface_get_material(0)
	check(strip_mat != null and MaterialLibrary.look_value(strip_mat, "energy") == 0.0, "the stage strip is dark")
	view.set_city({}, [])
	view.sync(0.016)
	check(strip_mat != null and is_equal_approx(MaterialLibrary.look_value(strip_mat, "energy"), 1.6), "and lit at 1.6 when the Arcade is steady")
	sp.leave(c)
	view.set_reduced_motion(true)
	view.sync(0.016)
	c.player["pos"] = Iso.cell_center(r.landmark("arcade_court")["cell"])
	view.set_city({}, [])
	view.snap_streaming()
	view.sync(0.0)
	view.set_city({"neon_arcade": "hopeful"}, [])
	view.sync(0.016)
	arcade = view.region_view.zones["neon_arcade"]
	check(is_equal_approx(view.env.fog_density, 0.0056) and float(arcade.look_now()["window_lit"]) == float(0.62), "reduced motion: done after one sync (%f)" % view.env.fog_density)
	view.free()
	rig.free()
	w["story"].free()
	for z in DRESSED_ZONES:
		MaterialLibrary.forget_look(z)


func test_look_group_forgotten_on_unload() -> void:
	MaterialLibrary.forget_look("neon_arcade")
	var r := Region.downtown()
	var rv := RegionView.new()
	rv.setup(r)
	rv.load_now(Iso.cell_center(r.landmark("arcade_court")["cell"]))
	var first := MaterialLibrary.look_counts("neon_arcade")
	check(int(first["sign"]) > 0, "loaded: the Arcade's group is filled")
	rv.load_now(Vector2(5.5, 115.5))
	check(not rv.zones.has("neon_arcade"), "far in the Row the Arcade is freed")
	var zero := true
	for k in MaterialLibrary.LOOK_KINDS:
		if int(MaterialLibrary.look_counts("neon_arcade")[k]) != 0:
			zero = false
	check(zero, "its group is forgotten")
	rv.load_now(Iso.cell_center(r.landmark("arcade_court")["cell"]))
	check(MaterialLibrary.look_counts("neon_arcade") == first, "loaded again: the same counts (%s)" % [MaterialLibrary.look_counts("neon_arcade")])
	rv.free()
	for z in DRESSED_ZONES:
		MaterialLibrary.forget_look(z)


## main.gd has no class_name and needs the autoloads, so this reads the three
## banner sites in its source and proves the words they choose.
func test_zone_change_shows_banner() -> void:
	var src := FileAccess.get_file_as_string("res://engine/main.gd")
	check(src.count("hud.banner(region.zone_name(id), CaseText.city_line(id, zone_look(id)))") == 1, "_enter_zone shows the zone banner with its line")
	check(src.count("hud.banner(region.zone_name(zone_id), CaseText.city_line(zone_id, zone_look(zone_id)))") == 1, "_space_changed does the same on the street")
	check(src.contains("hud.banner(spaces.interior(spaces.current).display_name().capitalize())"), "a room shows its name alone")
	check(not src.contains("hud.toast(region.zone_name") and not src.contains("hud.toast(spaces.interior(spaces.current).display_name"), "a place name is no longer a toast")
	check(CaseText.city_line("neon_arcade", CityData.look_id("afraid", false)) == "Half the signs are dark. The rest buzz like they want to leave.", "an afraid Arcade: its afraid line")
	check(CaseText.city_line("precinct_row", CityData.look_id("", false)) == "", "a steady zone: no line")
	check(CaseText.city_line("the_stacks", CityData.look_id("afraid", true)) == CaseText.city_line("the_stacks", "fallen"), "a failed zone: its fallen line")
	var hud := Hud.new()
	hud.setup(null)
	hud.banner("Neon Arcade", CaseText.city_line("neon_arcade", "afraid"))
	check(hud.banner_shown()[1] != "" and hud.toast_left() == 0.0, "the banner, not a toast")
	hud.free()


func test_city_look_changes_no_state() -> void:
	var city := LivingCity.new()
	city.setup(SEED, DRESSED_ZONES, {}, 2)
	for z in DRESSED_ZONES:
		city.set_roster(z, 10, 10)
		city.set_gate(z, "open")
	for i in 260:
		city._turn()
	check(city.mood_of("neon_arcade") == "afraid" and not city.failed_zones().is_empty(), "the city is driven afraid and fallen (%s, %s)" % [city.mood_of("neon_arcade"), city.failed_zones()])
	var before := JSON.stringify(city.to_save())
	for z in DRESSED_ZONES:
		CityData.look_of(city.mood_of(z), city.failed_zones().has(z))
		CityData.look_id(city.mood_of(z), true)
	var zv := _built_zone("canal_edge")
	for look in ["afraid", "hopeful", "fallen", ""]:
		zv.sync_look(look, 0.5)
		zv.sync_look(look, 3.0)
	zv.free()
	MaterialLibrary.forget_look("canal_edge")
	var w := make_region_world()
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], w["combat"], w["story"], rig, w["region"])
	var moods := {}
	for z in DRESSED_ZONES:
		moods[z] = city.mood_of(z)
	view.set_city(moods, city.failed_zones())
	view.sync(0.016)
	check(JSON.stringify(city.to_save()) == before, "the city's save is the same after every look call")
	view.free()
	rig.free()
	w["story"].free()
	for z in DRESSED_ZONES:
		MaterialLibrary.forget_look(z)
	var run := BotRunner.run_headless("REGION-0", {"generation_version": 2})
	check(run["state_hash"] == BOT_HASHES["REGION-0"][1], "REGION-0 keeps its recorded hash (%s)" % run["state_hash"])


# --- M4-2: tutorial, settings, accessibility ----------------------------------

## A snapshot where nothing but what is given holds: no case, calm, on the street.
func _tut_snap(extra: Dictionary = {}) -> Dictionary:
	var s := {"has_case": false, "beat": 0, "clues": 0, "level": 1, "aggro": false, "weapon": "pulse", "hurt": false,
		"pickup_near": false, "hack_ok": false, "inside": true, "point": "", "present_near": false, "prompt": false,
		"screen": "", "card": false}
	s.merge(extra, true)
	return s


func test_lessons_well_formed() -> void:
	var rows: Array = TutorialData.LESSONS
	check(rows.size() >= 12 and rows.size() <= 16, "12 to 16 lessons (%d)" % rows.size())
	var keys := ["id", "text", "when", "after", "done", "timeout"]
	var seen_ids: Array = []
	var done_used := {}
	var slot_re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for row in rows:
		check(row.size() == 6 and keys.all(func(k: String) -> bool: return row.has(k)), "%s has exactly the six keys" % row.get("id"))
		check(not seen_ids.has(row["id"]), "%s is unique" % row["id"])
		for k in row["when"]:
			var base := String(k).trim_suffix("_min")
			check(TutorialData.WHEN_KEYS.has(k), "%s: when key %s is known" % [row["id"], k])
			check(not (base in ["screen", "card"]), "%s: never writes screen or card" % row["id"])
		check(TutorialData.DONE_EVENTS.has(row["done"]), "%s: done %s is an event" % [row["id"], row["done"]])
		for a in row["after"]:
			check(seen_ids.has(a), "%s: after %s is an earlier row" % [row["id"], a])
		check(float(row["timeout"]) >= 10.0 and float(row["timeout"]) <= 60.0, "%s: timeout in 10..60" % row["id"])
		for m in slot_re.search_all(String(row["text"])):
			var slot := m.get_string(1)
			check(Hud.DEFAULT_LABELS.has(slot) or slot == "hold_sprint", "%s: slot {%s} is known" % [row["id"], slot])
		seen_ids.append(row["id"])
		done_used[row["done"]] = true
	for e in TutorialData.DONE_EVENTS:
		check(done_used.has(e), "event %s completes some lesson" % e)
	check(TutorialData.ids() == seen_ids, "ids() in LESSONS order")
	check(TutorialData.lesson("dash")["done"] == "dash" and TutorialData.lesson("nope").is_empty(), "lesson() by id, {} when unknown")
	check(TutorialData.clean_seen(["dash", "move", "nope", "move", 3]) == ["move", "dash"], "clean_seen: known strings once, in LESSONS order")
	check(TutorialData.clean_seen("move") == null and TutorialData.clean_seen(null) == null, "clean_seen: not an Array gives null")


func test_lesson_text_fits_one_line() -> void:
	var font := ThemeDB.fallback_font
	var room := 1280.0 - 2.0 * Hud.MARGIN
	for row in TutorialData.LESSONS:
		for pad in [true, false]:
			for mode in ["hold", "toggle"]:
				var line := Tutorial.render(row["text"], pad, mode)
				check(not line.contains("{"), "%s renders every slot (%s)" % [row["id"], line])
				check(line.length() <= 70, "%s at most 70 characters (%d: %s)" % [row["id"], line.length(), line])
				var w := font.get_string_size("> " + line, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(Hud.LESSON_SIZE * 1.5)).x + 32.0
				check(w <= room, "%s fits one line at 1.5 (%d of %d, pad=%s)" % [row["id"], w, room, pad])
	check(Tutorial.render("{interact} x", true) == "B x", "render fills the short pad label")
	check(Tutorial.render("{hold_sprint}", false, "toggle") == "Press Ctrl", "hold_sprint in toggle mode on keys")
	check(Tutorial.render("{hold_sprint}", true) == "Hold LT", "hold_sprint in hold mode on a pad")
	check(Tutorial.render("{nope} y", true) == "{nope} y", "an unknown slot is left as written")


func test_tutorial_shows_once() -> void:
	var t := Tutorial.new()
	t.setup([], true)
	var snap := _tut_snap()  # inside, calm, no prompt: only move can show
	check(t.tick(snap, [], 0.1) == "move", "move shows first")
	t.tick(snap, ["move"], 0.1)
	check(t.current == "" and t.seen == ["move"], "doing it ends it and marks it seen (%s)" % [t.seen])
	check(t.take_new() == ["move"] and t.take_new().is_empty(), "take_new gives it once")
	var shown_again := false
	for i in 100:
		if t.tick(snap, [], 0.1) == "move":
			shown_again = true
	check(not shown_again, "never shown again")
	var t2 := Tutorial.new()
	t2.setup(t.seen, true)
	var any := false
	for i in 100:
		if t2.tick(snap, [], 0.1) == "move":
			any = true
	check(not any, "a new Tutorial set up with that seen list never shows it")


func test_tutorial_done_and_timeout() -> void:
	var t := Tutorial.new()
	t.setup([], true)
	var snap := _tut_snap()
	var timeout := float(TutorialData.lesson("move")["timeout"])
	check(t.tick(snap, [], 0.0) == "move", "move up")
	var steps := int(round(timeout / 0.5))
	for i in steps:
		t.tick(snap, [], 0.5)
	check(t.seen == ["move"] and t.current == "", "timed out into seen")
	# Next: interact needs a prompt and after move. It waits for the gap.
	var p := _tut_snap({"prompt": true})
	check(t.tick(p, [], 1.0) == "", "gap holds the next lesson (1 s)")
	check(t.tick(p, [], 1.0) == "interact", "after GAP_SECONDS the next shows (%s)" % t.current)
	# Hidden and back: clock kept.
	var t2 := Tutorial.new()
	t2.setup(["move"], true)
	var tl := float(TutorialData.lesson("interact")["timeout"])
	check(t2.tick(p, [], 0.0) == "interact", "interact up")
	for i in 20:
		t2.tick(p, [], 0.5)  # 10 s shown
	check(t2.tick(_tut_snap({"prompt": false}), [], 0.5) == "" and not t2.seen.has("interact"), "its moment gone: hidden, not seen")
	check(t2.tick(p, [], 0.0) == "interact", "back with no gap when it holds again")
	var n := int(round((tl - 10.0) / 0.5))
	for i in n - 1:
		t2.tick(p, [], 0.5)
	check(not t2.seen.has("interact"), "still up just before timeout - 10 more seconds")
	t2.tick(p, [], 0.5)
	check(t2.seen.has("interact"), "seen after timeout - 10 more seconds (clock kept)")


func test_tutorial_early_action_skips() -> void:
	var t := Tutorial.new()
	t.setup([], true)
	check(t.tick(_tut_snap({"card": true}), ["move"], 0.1) == "", "nothing shows under the card")
	check(t.seen.has("move"), "moving under the card marks move seen without showing it")
	t.tick(_tut_snap({"card": true}), ["dash"], 0.1)
	check(not t.seen.has("dash"), "a dash with no aggro does not mark dash")
	t.tick(_tut_snap({"card": true, "aggro": true}), ["dash"], 0.1)
	check(t.seen.has("dash"), "a dash in a fight does, before pulse is seen (early rule ignores after)")


func test_tutorial_waits_for_card_and_screens() -> void:
	var t := Tutorial.new()
	t.setup([], true)
	var under_card := ""
	for i in 50:
		under_card += t.tick(_tut_snap({"card": true}), [], 1.0)
	check(under_card == "", "card: nothing for 50 s")
	check(t.tick(_tut_snap({"screen": "board"}), [], 1.0) == "", "a screen: nothing")
	check(t.tick(_tut_snap(), [], 0.0) == "move", "move shows when clear")
	# The clock did not run under the card: still up after 19 s.
	for i in 19:
		t.tick(_tut_snap(), [], 1.0)
	check(t.current == "move", "no clock ran while it could not show")
	var t2 := Tutorial.new()
	t2.setup([], true)
	check(t2.tick(_tut_snap({"aggro": true, "inside": false}), [], 0.0) == "move", "with move, pulse and others showable the first row (move) wins")
	var t3 := Tutorial.new()
	t3.setup(["move", "sprint", "zoom", "interact"], true)
	check(t3.tick(_tut_snap({"aggro": true}), [], 0.0) == "pulse", "pulse in a fight")
	t3.tick(_tut_snap({"aggro": true}), ["pulse"], 0.0)
	check(t3.tick(_tut_snap({"aggro": true}), [], 2.0) == "dash", "dash only after pulse is seen")
	var t4 := Tutorial.new()
	t4.setup(["move"], true)
	check(t4.tick(_tut_snap({"aggro": true, "weapon": "katana"}), [], 0.0) == "", "dash waits for pulse (after)")


func test_tutorial_off_shows_nothing() -> void:
	var t := Tutorial.new()
	t.setup([], false)
	var snaps := [_tut_snap(), _tut_snap({"aggro": true}), _tut_snap({"prompt": true}), _tut_snap({"inside": false}),
		_tut_snap({"hurt": true, "pickup_near": true}), _tut_snap({"has_case": true, "clues": 3, "beat": 6})]
	var any := false
	for i in 1000:
		if t.tick(snaps[i % snaps.size()], TutorialData.DONE_EVENTS.duplicate(), 0.1) != "":
			any = true
	check(not any and t.seen.is_empty(), "off: nothing shown, nothing seen")


func test_action_labels_cover_every_action() -> void:
	var grouped := {}
	for g in Hud.ACTION_GROUPS:
		for a in Hud.ACTION_GROUPS[g]:
			grouped[a] = true
	for a in InputSetup.ACTIONS:
		check(Hud.DEFAULT_LABELS.has(a) or grouped.has(a), "%s has a label" % a)
	# M4-8: the controls list is ControlsScreen's, one row per action.
	for a in InputSetup.ACTIONS:
		check(ControlsScreen.row_ids().has(a), "%s is on the controls list" % a)
	for id in Hud.DEFAULT_LABELS:
		for pad in [true, false]:
			var l := Hud.action_label(id, pad)
			check(l != "" and not l.contains("/"), "%s short label has no slash (%s)" % [id, l])
	check(Hud.action_label("nope", true) == "", "unknown id gives empty")
	check(Hud.action_label("attack", true, {}, false) == "X / RT", "long form keeps both")
	check(Hud.prompt_text("leave", true) == "B: leave" and Hud.prompt_text("leave", false) == "E: leave", "prompt_text unchanged")


func test_tutorial_settings_roundtrip() -> void:
	var path := "user://test_settings_m42.json"
	_remove(path)
	var s := SettingsStore.new()
	s.path = path
	s.load_settings()
	check(s.get_value("tutorial") == true and s.get_value("tutorial_seen") == [] and s.get_value("sprint_mode") == "hold", "defaults true, [], hold")
	var given := ["dash", "move", "nope", "move", 3]
	s.set_value("tutorial_seen", given)
	check(s.get_value("tutorial_seen") == ["move", "dash"], "stored cleaned (%s)" % [s.get_value("tutorial_seen")])
	check(given.size() == 5, "the caller's array is not touched")
	var s2 := SettingsStore.new()
	s2.path = path
	s2.load_settings()
	check(s2.get_value("tutorial_seen") == ["move", "dash"], "survives a new store")
	s2.set_value("tutorial_seen", "move")
	s2.set_value("tutorial", "maybe")
	s2.set_value("sprint_mode", "run")
	check(s2.get_value("tutorial_seen") == ["move", "dash"] and s2.get_value("tutorial") == true and s2.get_value("sprint_mode") == "hold", "bad values ignored")
	s2.set_value("sprint_mode", "toggle")
	s2.set_value("tutorial", false)
	check(s2.get_value("sprint_mode") == "toggle" and s2.get_value("tutorial") == false, "good values kept")
	check(SettingsStore.TEXT_SCALES == [0.8, 1.0, 1.25, 1.5] and SettingsStore.SPRINT_MODES == ["hold", "toggle"], "the steps")
	# A file from an older build: none of the keys.
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"settings_version": 1, "quality": "pc"}))
	f.close()
	var s3 := SettingsStore.new()
	s3.path = path
	s3.load_settings()
	check(s3.get_value("tutorial") == true and s3.get_value("tutorial_seen") == [] and s3.get_value("sprint_mode") == "hold" and s3.get_value("quality") == "pc", "an older file loads the new keys at their defaults")
	# A file from a newer build: unknown keys survive a save.
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"settings_version": 1, "quality": "deck", "future_key": 7, "bindings": {"pad": {}}}))
	f.close()
	var s4 := SettingsStore.new()
	s4.path = path
	s4.load_settings()
	s4.set_value("quality", "pc")
	var s5 := SettingsStore.new()
	s5.path = path
	s5.load_settings()
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(raw is Dictionary and int(raw.get("future_key", 0)) == 7 and raw.get("bindings") is Dictionary and raw["bindings"].has("pad"), "unknown keys kept after a save (%s)" % [raw])
	check(s5.get_value("quality") == "pc", "the known key was written")
	s5.set_value("tutorial", false)
	raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(int(raw.get("future_key", 0)) == 7 and int(raw.get("settings_version", 0)) == SettingsStore.SETTINGS_VERSION, "and again after another store's save")
	_remove(path)
	for st in [s, s2, s3, s4, s5]:
		st.free()
	# Never in a save or a replay.
	var w := make_world()
	var payload := SaveStore.pack(SEED, w["story"].generation_version, "new", 0, SaveStore.DEFAULT_ZONE,
		w["combat"].to_save(), w["story"].to_save(), {})
	var ptext := JSON.stringify(payload)
	check(not ptext.contains("tutorial") and not ptext.contains("sprint_mode"), "a save names neither")
	w["story"].free()
	var run := BotRunner.run_headless(SEED)
	var rtext := JSON.stringify(run["replay"])
	check(not rtext.contains("tutorial") and not rtext.contains("sprint_mode"), "a replay names neither")


func test_sprint_toggle() -> void:
	var t := SprintToggle.new()
	var p := {"stamina": 100.0, "sprint_lock": false, "sprinting": false}
	check(t.resolve("hold", true, true, true, false, p) and not t.resolve("hold", false, false, true, false, p), "hold: the button as held")
	check(not t.resolve("hold", false, true, false, false, p), "hold ignores presses")
	check(not t.latched, "hold clears the latch")
	check(t.resolve("toggle", true, true, true, false, p), "toggle: a press latches")
	p["sprinting"] = true
	check(t.resolve("toggle", false, false, true, false, p), "it stays on with the button up")
	check(not t.resolve("toggle", true, true, true, false, p), "a second press ends it")
	p["sprinting"] = false
	t.resolve("toggle", true, true, true, false, p)
	check(not t.resolve("toggle", false, false, true, true, p) and not t.latched, "a dash ends it")
	t.resolve("toggle", true, true, true, false, p)
	p["sprint_lock"] = true
	check(not t.resolve("toggle", false, false, true, false, p) and not t.latched, "sprint_lock ends it")
	check(not t.resolve("toggle", false, false, true, false, p), "and the next tick is false")
	p["sprint_lock"] = false
	t.resolve("toggle", true, true, true, false, p)
	var kept := true
	for i in 5:
		kept = kept and t.resolve("toggle", false, false, false, false, p)
	check(kept, "five still ticks keep it")
	check(not t.resolve("toggle", false, false, false, false, p), "the sixth ends it")
	var low := {"stamina": 10.0, "sprint_lock": false, "sprinting": false}
	check(not t.resolve("toggle", true, true, true, false, low) and not t.latched, "a press with too little stamina does not latch")
	t.resolve("toggle", true, true, true, false, p)
	t.reset()
	check(not t.latched, "reset clears it")
	# Through a real CombatSystem.
	var w := make_world()
	var c: CombatSystem = w["combat"]
	for e in c.enemies:
		e["hp"] = 0
		e["state"] = "defeated"
	var tog := SprintToggle.new()
	var dir := Vector2.ZERO
	for cand in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var probe_pos: Vector2 = w["grid"].move_and_slide(c.player["pos"], cand * 0.5, 0.3)
		if probe_pos.distance_to(c.player["pos"]) > 0.4:
			dir = cand
			break
	var first := true
	var sprinted_released := false
	var lock_seen_at := -1
	var cleared_after := false
	for i in 600:
		var s := tog.resolve("toggle", first, first, true, false, c.player)
		first = false
		c.step({"move": dir, "attack": false, "dash": false, "swap": false, "sprint": s})
		if c.is_sprinting() and i > 2:
			sprinted_released = true
		if lock_seen_at < 0 and bool(c.player["sprint_lock"]):
			lock_seen_at = i
		elif lock_seen_at >= 0 and i == lock_seen_at + 1:
			cleared_after = not bool(c.player["sprint_lock"]) and not tog.latched
			break
		var ahead: Vector2 = w["grid"].move_and_slide(c.player["pos"], dir * 0.5, 0.3)
		if ahead.distance_to(c.player["pos"]) <= 0.2:
			dir = -dir
	check(sprinted_released, "Clay sprints with the button released")
	check(lock_seen_at >= 0, "a run to empty stamina locks sprint (tick %d)" % lock_seen_at)
	check(cleared_after, "latch off and sprint_lock cleared one tick later")
	w["story"].free()


func test_settings_menu_rows() -> void:
	check(SettingsMenu.ROWS == ["difficulty", "health", "quality", "text_scale", "reduced_motion", "tutorial", "sprint_mode",
		"volume_master", "volume_sfx", "volume_ambience", "controls", "back"], "the twelve rows in order (M4-3: three volumes)")
	for id in SettingsMenu.VALUE_ROWS:
		check(SettingsMenu.ROWS.has(id), "%s is a row" % id)
	check(SettingsMenu.row_label("difficulty", {"difficulty": "normal"}) == "Difficulty   < Normal >", "difficulty label")
	check(SettingsMenu.row_label("health", {"health_steps": 0}) == "Clay's health   < Standard >", "health label")
	check(SettingsMenu.row_label("quality", {"quality": "deck"}) == "Quality   < %s >" % QualityPresets.LABELS["deck"], "quality label")
	for i in SettingsStore.TEXT_SCALES.size():
		check(SettingsMenu.row_label("text_scale", {"text_scale": SettingsStore.TEXT_SCALES[i]}) == "Text size   < %s >" % SettingsMenu.TEXT_SCALE_LABELS[i], "text size %s" % SettingsMenu.TEXT_SCALE_LABELS[i])
	check(SettingsMenu.row_label("reduced_motion", {"reduced_motion": false}) == "Reduced motion   < Off >", "reduced motion label")
	check(SettingsMenu.row_label("tutorial", {"tutorial": true}) == "Tutorial hints   < On >" and SettingsMenu.row_label("tutorial", {"tutorial": false}) == "Tutorial hints   < Off >"
		and SettingsMenu.row_label("tutorial", {"tutorial": false}, true) == "Tutorial hints   < Show again >", "tutorial labels")
	check(SettingsMenu.row_label("sprint_mode", {"sprint_mode": "hold"}) == "Sprint   < Hold >" and SettingsMenu.row_label("sprint_mode", {"sprint_mode": "toggle"}) == "Sprint   < Toggle >", "sprint labels")
	check(SettingsMenu.row_label("controls", {}) == "Controls" and SettingsMenu.row_label("back", {}) == "Back", "plain rows")
	check(SettingsMenu.text_scale_index(1.1) == 1 and SettingsMenu.text_scale_index(1.5) == 3 and SettingsMenu.text_scale_index(0.8) == 0, "text_scale_index")
	var m := SettingsMenu.new()
	var got: Array = []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.open({"text_scale": 1.5}, 1.0, "text_scale")
	m.handle_action("right")
	check(got.is_empty(), "right at Largest emits nothing")
	m.handle_action("accept")
	check(got == [["text_scale", 0.8]], "accept at Largest goes to Small (%s)" % [got])
	got.clear()
	m.handle_action("left")
	check(got.is_empty(), "left at Small emits nothing")
	m.handle_action("right")
	check(got == [["text_scale", 1.0]], "right from Small: Standard (%s)" % [got])
	got.clear()
	m.select_row(SettingsMenu.ROWS.find("sprint_mode"))
	m.handle_action("right")
	m.handle_action("right")
	check(got == [["sprint_mode", "toggle"], ["sprint_mode", "hold"]], "sprint toggles between hold and toggle (%s)" % [got])
	m.free()
	check(SettingsMenu.note_text({"difficulty": "story"}) == CaseText.hint("menu_note") and SettingsMenu.note_text({"difficulty": "normal"}) == SettingsMenu.NOTE, "note_text")


func test_settings_menu_navigation() -> void:
	var m := SettingsMenu.new()
	var got: Array = []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.controls_requested.connect(func(): got.append(["controls"]))
	m.closed.connect(func(): got.append(["closed"]))
	m.open({"quality": "deck", "tutorial": true})
	check(m.row_id() == "difficulty", "opens on difficulty")
	for id in SettingsMenu.ROWS:
		var guard := 0
		while m.row_id() != id and guard < 20:
			m.handle_action("down")
			guard += 1
		check(m.row_id() == id, "down reaches %s" % id)
	m.open({"quality": "deck", "tutorial": true})
	m.select_row(SettingsMenu.ROWS.find("quality"))
	m.handle_action("right")
	check(got == [["quality", QualityPresets.cycle("deck", 1)]], "right on quality (%s)" % [got])
	got.clear()
	var ti := SettingsMenu.ROWS.find("tutorial")
	m.select_row(ti)
	m.handle_action("right")
	check(got == [["tutorial", false]], "right from On: Off (%s)" % [got])
	got.clear()
	m.handle_action("right")
	check(got.is_empty() and m.rows_shown()[ti].contains("Show again"), "right again shows Show again and emits nothing")
	m.handle_action("accept")
	check(got == [["tutorial_seen", []], ["tutorial", true]], "accept resets then turns on (%s)" % [got])
	check(m.rows_shown()[ti].contains("< On >"), "the row reads On (%s)" % m.rows_shown()[ti])
	check(m.footer_shown().contains(SettingsMenu.AGAIN_NOTE), "the note says so")
	got.clear()
	m.handle_action("right")
	m.handle_action("right")
	got.clear()
	m.handle_action("down")
	check(got.is_empty() and not m.rows_shown()[ti].contains("Show again"), "moving off while Show again shows emits nothing and drops it")
	m.select_row(ti)
	m.handle_action("right")
	check(m.rows_shown()[ti].contains("Show again"), "Off -> Show again")
	m.handle_action("left")
	check(got.is_empty() and m.rows_shown()[ti].contains("< Off >"), "left drops back to the stored value")
	m.select_row(SettingsMenu.ROWS.find("controls"))
	m.handle_action("accept")
	check(got == [["controls"]], "accept on controls emits controls_requested (%s)" % [got])
	got.clear()
	check(m.row_id() == "controls", "the page stays on Controls (M4-8: main opens ControlsScreen)")
	m.handle_action("cancel")
	check(got == [["closed"]], "cancel on the page closes it")
	got.clear()
	m.select_row(SettingsMenu.ROWS.find("back"))
	m.handle_action("accept")
	check(got == [["closed"]], "accept on Back closes it")
	m.free()


func test_settings_menu_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var font := ThemeDB.fallback_font
	var states := [
		{"difficulty": "story", "health_steps": CombatData.HEALTH_STEPS_MAX, "text_scale": 1.5, "tutorial": false, "sprint_mode": "toggle", "quality": "deck", "reduced_motion": true,
			"volume_master": 10, "volume_sfx": 10, "volume_ambience": 10},
		{"difficulty": "normal", "health_steps": 0, "text_scale": 1.0, "tutorial": true, "sprint_mode": "hold", "quality": "pc",
			"volume_master": 0, "volume_sfx": 0, "volume_ambience": 0},
	]
	for mode in ["page"]:  # M4-8: the controls list is ControlsScreen's (test_controls_screen_fits_1280x800)
		for pad in [false, true]:
			for sc in [0.8, 1.0, 1.5]:
				for st in states:
					for again in [false, true]:
						var content := SettingsMenu.content_for(st, pad, again)
						var size := CasePanel.panel_size(content, sc, pad)
						check(size.x <= room.x and size.y <= room.y, "%s fits at %.1f (pad=%s): %s" % [mode, sc, pad, size])
			var c15 := SettingsMenu.content_for(states[0], pad, true)
			for r in c15["rows"]:
				var w := font.get_string_size("> " + String(r), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * 1.5)).x
				check(w <= CasePanel.panel_width(1.5) - 2.0 * CasePanel.PAD, "%s row '%s' fits at 1.5 (%d)" % [mode, r, w])
			var hw := font.get_string_size(CasePanel.hint_text(c15["hints"], pad) + "      1-9 of 13", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * 1.5)).x
			check(hw <= CasePanel.panel_width(1.5) - 2.0 * CasePanel.PAD, "%s hints fit at 1.5" % mode)
			check(CasePanel.body_fits(c15, 1.5), "%s body fits at 1.5" % mode)


func test_pause_menu_top_level() -> void:
	check(PauseMenu.ITEMS == ["resume", "board", "notebook", "map", "sheet", "settings", "save", "load", "title", "quit"], "the rows in order (%s)" % [PauseMenu.ITEMS])
	var m := PauseMenu.new()
	var got: Array = []
	m.settings_requested.connect(func(): got.append("settings"))
	m.save_requested.connect(func(): got.append("save"))
	m.resume_requested.connect(func(): got.append("resume"))
	m.open({})
	m.select(PauseMenu.ITEMS.find("settings"))
	m.handle_action("accept")
	check(got == ["settings"], "accept on Settings emits settings_requested")
	got.clear()
	m.select(PauseMenu.ITEMS.find("save"))
	m.handle_action("accept")
	check(got == ["save"] and m.visible, "accept on Save emits save_requested and stays open")
	m.set_note(PauseMenu.SAVED_NOTE)
	check(m.note_shown() == "Case file saved.", "the note shows")
	m.handle_action("down")
	check(m.note_shown() == "", "a cursor move clears it")
	got.clear()
	m.handle_action("left")
	m.handle_action("right")
	check(got.is_empty(), "left and right do nothing")
	m.handle_action("cancel")
	check(got == ["resume"], "cancel resumes")
	m.free()
	var room := Vector2(1280.0 - 2.0 * PauseMenu.MARGIN, 800.0 - 2.0 * PauseMenu.MARGIN)
	for sc in [0.8, 1.0, 1.5]:
		for pad in [false, true]:
			var size := PauseMenu.layout_size({"case_label": "New Case  YARROW-CULVERT-88"}, sc, pad)
			check(size.x <= room.x and size.y <= room.y, "fits at %.1f (pad=%s): %s" % [sc, pad, size])
	check(PauseMenu.layout_size({}, 1.5, true).x > PauseMenu.layout_size({}, 1.0, true).x, "it grows with the text")
	check(TitleScreen.row_ids("root", {}) == ["canon", "new", "settings", "quit"], "the title's root rows")
	var t := _title_open({})
	var tg: Array = []
	t.settings_requested.connect(func(): tg.append("settings"))
	t.select_row(TitleScreen.row_ids("root", {}).find("settings"))
	t.handle_action("ui_accept")
	check(tg == ["settings"], "accept on the title's Settings emits settings_requested")
	t.hide_panel()
	t.reopen()
	check(t.visible and TitleScreen.row_ids("root", {})[t.index] == "settings", "reopen: back on the settings row")
	t.free()


func test_hud_layout_fits_every_text_scale() -> void:
	var font := ThemeDB.fallback_font
	var screen := Rect2(0, 0, 1280, 800)
	var cast := StoryDirector.load_cast()
	var longest_first := ""
	for group in ["core", "side"]:
		for c in cast.get(group, []):
			var first := String(c.get("name", "")).trim_prefix("Dr. ").get_slice(" ", 0)
			if first.length() > longest_first.length():
				longest_first = first
	var objectives: Array = []
	var cards: Array = []
	for b in BeatSheet.BEATS:
		var t := CaseText.beat(String(b["id"]))
		objectives.append("%s   Evidence 99/99" % String(t["objective"]))
		cards.append([String(t["title"]), String(t["card"])])
	for sc in [0.8, 1.0, 1.25, 1.5]:
		var L := Hud.layout(sc)
		for key in ["stats", "objective", "promise", "toast", "boss", "lesson", "prompt", "hint", "center"]:
			check(screen.encloses(L[key]), "%s inside 1280x800 at %.2f (%s)" % [key, sc, L[key]])
		var names := ["stats", "objective", "toast", "boss", "lesson", "prompt", "hint"]
		for a in names.size():
			for b in range(a + 1, names.size()):
				var ra: Rect2 = L[names[a]]
				var rb: Rect2 = L[names[b]]
				if (names[a] == "stats" and names[b] == "boss") or (names[a] == "boss" and names[b] == "stats"):
					check(rb.end.y <= ra.position.y if names[b] == "boss" else ra.end.y <= rb.position.y, "the boss block ends above the stats top at %.2f" % sc)
					continue
				check(not ra.intersects(rb), "%s and %s do not overlap at %.2f (%s, %s)" % [names[a], names[b], sc, ra, rb])
		check(Hud.toast_top(true, sc) >= (L["promise"] as Rect2).end.y and (L["objective"] as Rect2).end.y <= (L["promise"] as Rect2).position.y, "the promise line sits between the objective and the moved toast at %.2f" % sc)
		var s16 := roundi(16 * sc)
		var sw := font.get_string_size("PLASMA KATANA   HACK 12s   LVL 6   XP 1000   99999 cr", HORIZONTAL_ALIGNMENT_LEFT, -1, s16).x
		check(sw <= (L["stats"] as Rect2).size.x, "the widest stats line fits at %.2f" % sc)
		for o in objectives:
			var ow := font.get_string_size(o, HORIZONTAL_ALIGNMENT_LEFT, -1, s16).x
			check(ow <= (L["objective"] as Rect2).size.x, "objective fits at %.2f: %s" % [sc, o])
		var pw := font.get_string_size("B: talk to %s" % longest_first, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(Hud.PROMPT_SIZE * sc)).x
		check(pw <= (L["prompt"] as Rect2).size.x, "the widest prompt fits at %.2f" % sc)
	var L1 := Hud.layout(1.0)
	check((L1["stats"] as Rect2).position.y == 62.0 and (L1["objective"] as Rect2).position.y == 112.0 and (L1["toast"] as Rect2).position.y == Hud.TOAST_TOP, "scale 1: today's top stack")
	check((L1["card"] as Rect2).position.y == BeatCard.TOP and BeatCard.top_for(1.0) == BeatCard.TOP, "scale 1: today's card top")
	check(Hud.boss_rect(1.0) == Rect2(Hud.BOSS_X, Hud.BOSS_TOP, Hud.boss_rect().size.x, Hud.BOSS_NAME_SIZE + 8.0 + Hud.BOSS_BAR_H), "scale 1: today's boss block")
	check(is_equal_approx((L1["hint"] as Rect2).position.y, 770.0) and is_equal_approx((L1["prompt"] as Rect2).position.y, 800.0 - Hud.PROMPT_BOTTOM), "scale 1: today's bottom stack")
	var top15 := BeatCard.top_for(1.5)
	var lesson15: Rect2 = Hud.layout(1.5)["lesson"]
	for c in cards:
		var size := CasePanel.panel_size({"title": c[0], "body": c[1], "rows": [], "hints": []}, 1.5, true)
		check(top15 + size.y < lesson15.position.y, "the card '%s' ends above the lesson strip at 1.5" % c[0])
	# A built Hud follows set_text_scale.
	var hud := Hud.new()
	hud.setup(null)
	hud.set_text_scale(1.5)
	var L15 := Hud.layout(1.5)
	for key in ["stats", "objective", "hint", "prompt"]:
		check(absf(hud.label_pos(key).y - (L15[key] as Rect2).position.y) < 0.5 and (key == "prompt" or absf(hud.label_pos(key).x - (L15[key] as Rect2).position.x) < 0.5), "built %s sits at its layout place (%s vs %s)" % [key, hud.label_pos(key), (L15[key] as Rect2).position])
	check(hud.label_font_size("stats") == 24 and hud.label_font_size("hint") == roundi(Hud.HINT_SIZE * 1.5) and hud.label_font_size("lesson") == 27, "built sizes follow the scale")
	hud.set_lesson("WASD to walk. The rain will wait for you.")
	var lr := hud.lesson_rect()
	check(hud.lesson_shown() != "" and is_equal_approx(lr.position.y, lesson15.position.y) and lr.end.y <= (L15["prompt"] as Rect2).position.y, "the strip sits over the prompt (%s)" % lr)
	hud.set_lesson("")
	check(hud.lesson_shown() == "", "set_lesson('') hides it")
	hud.set_text_scale(9.0)
	check(is_equal_approx(hud.text_scale_now(), SettingsStore.TEXT_SCALE_MAX), "clamped")
	hud.free()


## M4-2 tests 10 and 11: a run built as BotRunner.run_headless builds it.
func _tutorial_run(seed: String, opts: Dictionary) -> Dictionary:
	var gen := int(opts.get("generation_version", 1))
	var world := Region.world_for(gen)
	var spaces: WorldSpaces = null
	var case_world: CaseWorld = null
	if world.get("region") != null:
		spaces = WorldSpaces.new()
		spaces.setup(world["region"], DowntownRegion.interiors())
		case_world = CaseWorld.new()
		case_world.setup(world["region"], spaces.interiors)
	var story := StoryDirector.new()
	story.bind_world(case_world)
	story.generate(seed, world["district"], gen)
	var combat := CombatSystem.new()
	combat.set_tuning(CombatData.DIFFICULTY_DEFAULT, 0)
	combat.setup(world["grid"], Iso.cell_center(world["district"]["player_spawn"]), seed)
	Region.spawn_world(world, combat, story.rng)
	combat.set_boss_shields(0)
	var runner := BotRunner.new()
	runner.attach(seed, world["district"], world["grid"], combat, story, BotPlayer.new(combat, world["grid"], story, opts), opts, spaces)
	return {"runner": runner, "combat": combat, "story": story, "case_world": case_world, "spaces": spaces}


## The DONE_EVENTS a tick's recorded input (and the sprint it caused) stand for, as main notes them.
func _tutorial_events(input: Dictionary, combat: CombatSystem, weapon_before: String) -> Array:
	var did: Array = []
	if (input.get("move", Vector2.ZERO) as Vector2).length_squared() > 0.01:
		did.append("move")
	if bool(input.get("attack", false)) and weapon_before == "pulse":
		did.append("pulse")
	for pair in [["dash", "dash"], ["swap", "swap"], ["hack", "hack"], ["interact", "interact"]]:
		if bool(input.get(pair[0], false)):
			did.append(pair[1])
	if combat.is_sprinting():
		did.append("sprint")
	return did


func test_lessons_occur_in_canon_case() -> void:
	var r := _tutorial_run(SEED, {"case": true, "gated": true, "generation_version": 2, "max_ticks": BotRunner.CASE_MAX_TICKS})
	var runner: BotRunner = r["runner"]
	var story_keyed := ["move", "interact", "sprint", "zoom", "clue", "examine", "board", "theory", "present", "pause"]
	var first := {}  # lesson id -> first tick it held
	var last := {}  # lesson id -> last tick it held
	var res := ""
	var t := 0
	while res == "":
		res = runner.tick()
		t += 1
		var snap := TutorialProbe.snapshot(r["combat"], r["story"], r["case_world"], r["spaces"])
		snap["screen"] = ""
		snap["card"] = false
		for row in TutorialData.LESSONS:
			if Tutorial.holds(row, snap):
				if not first.has(row["id"]):
					first[row["id"]] = t
				last[row["id"]] = t
	check(res == "done", "the canon run ends done (%s)" % res)
	for id in story_keyed:
		check(first.has(id), "%s holds on some tick of the Canon Case" % id)
		if first.has(id):
			# Some tick where it holds comes on or after the first tick of each after id.
			for a in TutorialData.lesson(id)["after"]:
				check(first.has(a) and int(first[a]) <= int(last[id]), "%s: its after %s held by then" % [id, a])
	r["story"].free()
	# The fight lessons and the sheet on a built slice state.
	var w := duel("bruiser", Vector2(3, 0))
	var c: CombatSystem = w["combat"]
	w["enemy"]["aggro"] = true
	c.player["hp"] = c.player["max_hp"] * 0.5
	c.pickups.append({"id": "tut_cell", "kind": "health_small", "pos": c.player["pos"] + Vector2(2, 0), "zone": ""})
	c.grant_xp(100)
	var snap2 := TutorialProbe.snapshot(c, null, null, null)
	snap2["screen"] = ""
	snap2["card"] = false
	for id in ["pulse", "dash", "katana", "hack", "heal"]:
		check(Tutorial.holds(TutorialData.lesson(id), snap2), "%s holds on the built fight (%s)" % [id, snap2])
	var calm := snap2.duplicate()
	calm["aggro"] = false
	check(int(snap2["level"]) >= 2 and Tutorial.holds(TutorialData.lesson("sheet"), calm), "sheet holds at level 2, calm (level %d)" % int(snap2["level"]))
	w["story"].free()


func test_tutorial_changes_no_hash() -> void:
	for pair in [["HELIX-ALPHA-2049", {}], ["REGION-0", {"generation_version": 2}]]:
		var r := _tutorial_run(pair[0], pair[1])
		var runner: BotRunner = r["runner"]
		var combat: CombatSystem = r["combat"]
		var tut := Tutorial.new()
		tut.setup([], true)
		var res := ""
		var shown := {}
		while res == "":
			var weapon := String(combat.player["weapon"])
			res = runner.tick()
			var input: Dictionary = runner._inputs.back() if not runner._inputs.is_empty() else {}
			var snap := TutorialProbe.snapshot(combat, r["story"], r["case_world"], r["spaces"])
			snap["screen"] = ""
			snap["card"] = false
			var up := tut.tick(snap, _tutorial_events(input, combat, weapon), 1.0 / 60.0)
			if up != "":
				shown[up] = true
		var out := runner.result()
		check(int(out["state_hash"]) == int(BOT_HASHES[pair[0]][1]), "%s keeps its recorded hash with the tutorial watching (%s)" % [pair[0], out["state_hash"]])
		# The slice run is 664 ticks: too short for a third lesson to time out, so shown counts too.
		for id in tut.seen:
			shown[id] = true
		check(shown.size() >= 3, "%s: at least three lessons were shown or seen (%s; seen %s)" % [pair[0], shown.keys(), tut.seen])
		r["story"].free()


## M4-2 test 19: the least a Hud needs from its game.
class _HudGame:
	extends RefCounted
	var combat: CombatSystem
	var seed_text := "HELIX-ALPHA-2049"
	func get_story():
		return null


func test_reduced_motion_audit() -> void:
	for reduced in [true, false]:
		var w := _fx_view()
		var view: WorldView3D = w["view"]
		var c: CombatSystem = w["combat"]
		view.set_reduced_motion(reduced)
		view.sync(0.0)
		view.sync(0.5)
		var gem: Node3D = null
		for id in view.evidence_views:
			var n: Node3D = view.evidence_views[id]
			if n.visible and n.get_node_or_null("Gem") != null:
				gem = n.get_node("Gem")
				break
		check(gem != null, "a visible evidence gem on the slice")
		if gem != null:
			var r1 := gem.rotation.y
			var y1 := gem.position.y
			view.sync(0.5)
			if reduced:
				check(gem.rotation.y == 0.0 and is_equal_approx(gem.position.y, 0.7), "reduced: the gem is still (%.3f, %.3f)" % [gem.rotation.y, gem.position.y])
			else:
				check(gem.rotation.y != r1 or gem.position.y != y1, "motion on: the gem spins")
		var hovering := 0
		for e in c.enemies:
			if not (e["role"] in ["swarm", "drifter"]) or not e["alive"]:
				continue
			var v: ActorView = view.enemy_views[e["id"]]
			if v.anim != null:
				continue  # a rig never hovers
			hovering += 1
			var ya := v.position.y
			view.sync(0.37)
			if reduced:
				check(is_equal_approx(v.position.y, 0.0) and is_equal_approx(ya, 0.0), "reduced: %s sits at hover 0" % e["id"])
			else:
				check(not is_equal_approx(v.position.y, ya), "motion on: %s hovers" % e["id"])
		if hovering == 0:
			check(true, "every swarm and drifter is a rig here (no hover to test)")
		_free_view(w)
	# The Hud.
	for reduced in [true, false]:
		var game := _HudGame.new()
		var w2 := make_world()
		game.combat = w2["combat"]
		var hud := Hud.new()
		hud.setup(game)
		hud.reduced_motion = reduced
		hud.hurt()
		hud._process(0.0)
		var peak := hud._vignette.color.a
		if reduced:
			check(peak <= Hud.VIGNETTE_PEAK_REDUCED + 0.0001, "reduced: the hurt vignette peaks at %.2f (%.3f)" % [Hud.VIGNETTE_PEAK_REDUCED, peak])
		else:
			check(is_equal_approx(peak, Hud.VIGNETTE_PEAK), "motion on: the vignette peaks at %.2f (%.3f)" % [Hud.VIGNETTE_PEAK, peak])
		hud.toast("Case file saved.")
		hud._process(3.5)
		if reduced:
			check(is_equal_approx(hud._toast.modulate.a, 1.0), "reduced: a toast 0.5 s from its end is fully lit (%.2f)" % hud._toast.modulate.a)
		else:
			check(hud._toast.modulate.a < 1.0, "motion on: it fades")
		hud._process(1.0)
		check(hud._toast.modulate.a == 0.0, "gone when its time is up")
		hud.free()
		w2["story"].free()


# --- M4-8 button remapping ---------------------------------------------------------

## A plain description of a bound event, independent of InputBindings.
func _m48_desc(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return "k:%d" % ev.physical_keycode
	if ev is InputEventMouseButton:
		return "m:%d" % ev.button_index
	if ev is InputEventJoypadButton:
		return "j:%d" % ev.button_index
	if ev is InputEventJoypadMotion:
		return "a:%d:%d" % [ev.axis, int(signf(ev.axis_value))]
	return "?"


func _m48_events(action: String) -> Array:
	var out: Array = []
	for ev in InputMap.action_get_events(action):
		out.append(_m48_desc(ev))
	out.sort()
	return out


func _m48_press(ev: InputEvent, pressed: bool = true) -> InputEvent:
	var e: InputEvent = ev.duplicate()
	if e is InputEventJoypadMotion:
		e.axis_value = e.axis_value if pressed else 0.0
	else:
		e.pressed = pressed
	return e


func test_input_defaults_match_the_old_map() -> void:
	InputSetup.register({})
	var k := func(c): return "k:%d" % c
	var m := func(c): return "m:%d" % c
	var j := func(c): return "j:%d" % c
	var a := func(x, sg): return "a:%d:%d" % [x, sg]
	var old := {
		"move_left": [k.call(KEY_A), k.call(KEY_LEFT), a.call(JOY_AXIS_LEFT_X, -1), j.call(JOY_BUTTON_DPAD_LEFT)],
		"move_right": [k.call(KEY_D), k.call(KEY_RIGHT), a.call(JOY_AXIS_LEFT_X, 1), j.call(JOY_BUTTON_DPAD_RIGHT)],
		"move_up": [k.call(KEY_W), k.call(KEY_UP), a.call(JOY_AXIS_LEFT_Y, -1), j.call(JOY_BUTTON_DPAD_UP)],
		"move_down": [k.call(KEY_S), k.call(KEY_DOWN), a.call(JOY_AXIS_LEFT_Y, 1), j.call(JOY_BUTTON_DPAD_DOWN)],
		"attack": [k.call(KEY_J), m.call(MOUSE_BUTTON_LEFT), j.call(JOY_BUTTON_X), a.call(JOY_AXIS_TRIGGER_RIGHT, 1)],
		"dash": [k.call(KEY_SPACE), k.call(KEY_SHIFT), j.call(JOY_BUTTON_A)],
		"sprint": [k.call(KEY_CTRL), a.call(JOY_AXIS_TRIGGER_LEFT, 1)],
		"swap_weapon": [k.call(KEY_Q), j.call(JOY_BUTTON_Y)],
		"interact": [k.call(KEY_E), j.call(JOY_BUTTON_B)],
		"pause": [k.call(KEY_ESCAPE), j.call(JOY_BUTTON_START)],
		"zoom_in": [m.call(MOUSE_BUTTON_WHEEL_UP), a.call(JOY_AXIS_RIGHT_Y, -1)],
		"zoom_out": [m.call(MOUSE_BUTTON_WHEEL_DOWN), a.call(JOY_AXIS_RIGHT_Y, 1)],
		"quick_save": [k.call(KEY_F5), j.call(JOY_BUTTON_BACK)],
		"quick_load": [k.call(KEY_F9)],
		"restart": [k.call(KEY_R), j.call(JOY_BUTTON_BACK)],
		"board": [k.call(KEY_TAB), j.call(JOY_BUTTON_RIGHT_STICK)],
		"hack": [k.call(KEY_K), m.call(MOUSE_BUTTON_RIGHT), j.call(JOY_BUTTON_LEFT_SHOULDER)],
		"map": [k.call(KEY_M), j.call(JOY_BUTTON_RIGHT_SHOULDER)],  # M4-10, after the old register()
	}
	check(old.size() == InputSetup.ACTIONS.size(), "the old map covers every action")
	for action in old:
		var want: Array = old[action].duplicate()
		want.sort()
		check(_m48_events(action) == want, "%s: same events as the old register() (%s vs %s)" % [action, _m48_events(action), want])
		var dz := InputSetup.TRIGGER_DEADZONE if action in ["sprint", "zoom_in", "zoom_out"] else InputSetup.DEADZONE
		check(_near(InputMap.action_get_deadzone(action), dz), "%s keeps its deadzone" % action)
	# Calling it again replaces rather than stacks.
	InputSetup.register({})
	check(InputMap.action_get_events("dash").size() == 3, "register twice: no duplicate events")


func test_input_tables_agree() -> void:
	var labels: Array = []
	for row in InputSetup.LABELS:
		labels.append(row[0])
		check(String(row[1]) != "", "%s has a screen name" % row[0])
	var a := InputSetup.ACTIONS.duplicate()
	var d := InputSetup.DEFAULTS.keys()
	a.sort()
	d.sort()
	labels.sort()
	check(a == d and a == labels, "ACTIONS, DEFAULTS and LABELS name the same actions")
	for action in InputSetup.ACTIONS:
		check(not (InputSetup.DEFAULTS[action]["keys"] as Array).is_empty(), "%s has a keyboard token" % action)
		if not InputSetup.KEYBOARD_ONLY.has(action):
			check(not (InputSetup.DEFAULTS[action]["pad"] as Array).is_empty(), "%s has a pad token" % action)
		for dev in ["pad", "keys"]:
			for t in InputSetup.DEFAULTS[action][dev]:
				check(InputBindings.device_of(t) == dev, "%s %s token %s is on its device" % [action, dev, t])


func test_binding_tokens_roundtrip() -> void:
	var all: Array = []
	for action in InputSetup.DEFAULTS:
		for dev in ["pad", "keys"]:
			for t in InputSetup.DEFAULTS[action][dev]:
				if not all.has(t):
					all.append(t)
	for n in InputBindings.JOY:
		all.append("joy:" + n)
	for n in InputBindings.MOUSE:
		all.append("mouse:" + n)
	for n in InputBindings.AXES:
		all.append("axis:" + n)
	for t in all:
		var ev := InputBindings.event_of(t)
		check(ev != null, "%s makes an event" % t)
		check(InputBindings.label(t) != "?", "%s has a label" % t)
		if InputBindings.is_stick(t):
			continue  # sticks are never captured
		var press := _m48_press(ev)
		check(InputBindings.token_of(press) == t, "%s round-trips (%s)" % [t, InputBindings.token_of(press)])
		check(InputBindings.token_of(_m48_press(ev, false)) == "", "%s: a release gives nothing" % t)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	check(InputBindings.token_of(stick) == "", "a stick push is not bindable")
	var light := InputEventJoypadMotion.new()
	light.axis = JOY_AXIS_TRIGGER_LEFT
	light.axis_value = 0.2
	check(InputBindings.token_of(light) == "", "a light trigger touch is not a press")
	var echo := InputEventKey.new()
	echo.physical_keycode = KEY_J
	echo.pressed = true
	echo.echo = true
	check(InputBindings.token_of(echo) == "", "a key echo gives nothing")
	check(InputBindings.token_of(InputEventMouseMotion.new()) == "", "mouse motion gives nothing")
	check(InputBindings.event_of("joy:zz") == null and InputBindings.event_of("nope") == null and InputBindings.label("key:") == "?", "unknown tokens")
	check(InputBindings.label("joy:x") == "X" and InputBindings.label("axis:lt") == "LT" and InputBindings.label("key:Space") == "Space" \
		and InputBindings.label("mouse:left") == "Left click" and InputBindings.label("joy:left") == "D-pad Left" and InputBindings.label("key:Escape") == "Esc", "labels read as the spec says")


func test_rebind_free_button() -> void:
	var r := InputBindings.rebind({}, "dash", "joy:l3")
	var o: Dictionary = r["overrides"]
	check(r["swapped_with"] == "", "L3 was free: no swap")
	check(InputBindings.tokens("dash", "pad", o) == ["joy:l3"], "dash is on L3")
	check(o["pad"].size() == 1 and o["keys"].is_empty(), "nothing else moved (%s)" % [o])
	check(InputBindings.users("joy:a", o, "") == [], "A now does nothing")
	InputBindings.apply(o)
	check(not _has_pad_button("dash", JOY_BUTTON_A) and _has_pad_button("dash", JOY_BUTTON_LEFT_STICK), "the InputMap follows")
	InputSetup.register()


func test_rebind_swaps_on_conflict() -> void:
	var r := InputBindings.rebind({}, "dash", "joy:x")
	var o: Dictionary = r["overrides"]
	check(r["swapped_with"] == "attack", "X belonged to attack (%s)" % r["swapped_with"])
	check(InputBindings.tokens("dash", "pad", o) == ["joy:x"] and InputBindings.tokens("attack", "pad", o) == ["joy:a"], "dash on X, attack on A (%s)" % [o])
	for action in InputSetup.ACTIONS:
		if not InputSetup.KEYBOARD_ONLY.has(action):
			check(not InputBindings.tokens(action, "pad", o).is_empty(), "%s still has a pad button" % action)
	InputBindings.apply(o)
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	Input.parse_input_event(x)
	Input.flush_buffered_events()
	check(Input.is_action_pressed("dash") and not Input.is_action_pressed("attack"), "X dashes now")
	x = x.duplicate()
	x.pressed = false
	Input.parse_input_event(x)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	Input.parse_input_event(b)
	Input.flush_buffered_events()
	check(Input.is_action_pressed("attack") and not Input.is_action_pressed("dash"), "A attacks now")
	b = b.duplicate()
	b.pressed = false
	Input.parse_input_event(b)
	Input.flush_buffered_events()
	InputSetup.register()
	# Back again: swapping the same pair twice is the defaults.
	var back := InputBindings.rebind(o, "dash", "joy:a")
	check(back["overrides"] == {"pad": {}, "keys": {}}, "swapping back clears the overrides (%s)" % [back["overrides"]])


func test_rebind_keeps_devices_apart() -> void:
	var r := InputBindings.rebind({}, "interact", "key:J")
	var o: Dictionary = r["overrides"]
	check(o["pad"].is_empty() and InputBindings.tokens("interact", "pad", o) == ["joy:b"], "a key never changes a pad slot")
	check(r["swapped_with"] == "attack" and InputBindings.tokens("attack", "keys", o) == ["key:E"], "the key swap stays on keys")
	check(InputBindings.tokens("interact", "keys", o) == ["key:J"] and InputBindings.tokens("interact", "pad", o) == ["joy:b"], "interact sits on J and B at once")
	var o2: Dictionary = InputBindings.rebind({}, "interact", "joy:y")["overrides"]
	check(o2["keys"].is_empty() and InputBindings.tokens("interact", "keys", o2) == ["key:E"], "a pad button never changes a key slot")
	check(InputBindings.rebind({}, "interact", "bogus")["overrides"] == {"pad": {}, "keys": {}}, "an unknown token changes nothing")
	check(InputBindings.rebind({}, "nobody", "joy:y")["overrides"] == {"pad": {}, "keys": {}}, "an unknown action changes nothing")


func test_rebind_followers() -> void:
	check(InputBindings.rebind({}, "restart", "joy:l3")["overrides"] == {"pad": {}, "keys": {}}, "restart cannot be rebound on pad")
	var rk: Dictionary = InputBindings.rebind({}, "restart", "key:L")["overrides"]
	check(InputBindings.tokens("restart", "keys", rk) == ["key:L"], "restart's key is its own")
	var r := InputBindings.rebind({}, "quick_save", "joy:y")
	var o: Dictionary = r["overrides"]
	check(InputBindings.tokens("quick_save", "pad", o) == ["joy:y"] and InputBindings.tokens("restart", "pad", o) == ["joy:y"], "restart follows quick_save to Y")
	check(r["swapped_with"] == "swap_weapon" and InputBindings.tokens("swap_weapon", "pad", o) == ["joy:back"], "swap weapon takes Back (a swap, as ever)")
	check(InputBindings.users("joy:y", o, "") == ["quick_save"], "the pair counts as one user")
	InputBindings.apply(o)
	check(_has_pad_button("restart", JOY_BUTTON_Y) and _has_pad_button("quick_save", JOY_BUTTON_Y) and not _has_pad_button("restart", JOY_BUTTON_BACK), "the map follows")
	check(InputSetup.system_command("restart", true, false) == "load" and InputSetup.system_command("quick_save", false, false) == "save", "Y still loads when paused and saves in play")
	InputSetup.register()
	# A keyboard-only action takes a free pad button, but never strands another.
	check(InputBindings.rebind({}, "quick_load", "joy:x")["overrides"] == {"pad": {}, "keys": {}}, "quick_load cannot take a used pad button")
	# M4-10: RB is the map's now; L3 is still free.
	var ql: Dictionary = InputBindings.rebind({}, "quick_load", "joy:l3")["overrides"]
	check(InputBindings.tokens("quick_load", "pad", ql) == ["joy:l3"], "quick_load can take a free pad button")


func test_bindings_cleaned() -> void:
	var empty := {"pad": {}, "keys": {}}
	check(InputBindings.cleaned(null) == empty and InputBindings.cleaned([1, 2]) == empty and InputBindings.cleaned("x") == empty, "a non-dictionary is all defaults")
	check(InputBindings.cleaned({"pad": {"nobody": "joy:x"}}) == empty, "unknown action dropped")
	check(InputBindings.cleaned({"pad": {"dash": "joy:zz"}}) == empty, "unknown token dropped")
	check(InputBindings.cleaned({"pad": {"dash": "key:J"}, "keys": {"dash": "joy:x"}}) == empty, "wrong-device tokens dropped")
	check(InputBindings.cleaned({"pad": {"restart": "joy:l3"}}) == empty, "a follower's slot dropped")
	check(InputBindings.cleaned({"pad": {"dash": 7}, "keys": 3}) == empty, "non-string tokens dropped")
	var dup := InputBindings.cleaned({"pad": {"dash": "joy:x"}})
	check(dup == empty, "dash on X with attack still there would share a button: dropped (%s)" % [dup])
	var two := InputBindings.cleaned({"pad": {"dash": "joy:l3", "attack": "joy:l3"}})
	check(two["pad"].size() == 1, "two actions on one token: one kept (%s)" % [two])
	var good := {"pad": {"dash": "joy:x", "attack": "joy:a"}, "keys": {"interact": "key:J", "attack": "key:E"}}
	var c := InputBindings.cleaned(good)
	check(c == good, "a valid swap survives (%s)" % [c])
	for x in [good, two, dup, {"pad": {"dash": "joy:a"}}]:
		check(InputBindings.cleaned(InputBindings.cleaned(x)) == InputBindings.cleaned(x), "cleaned is stable")
	check(InputBindings.cleaned({"pad": {"dash": "joy:a"}}) == empty, "a slot on its own default is not stored")


func test_settings_bindings_roundtrip() -> void:
	var path := "user://m48_settings_test.json"
	var st := SettingsStore.new()
	st.path = path
	st.load_settings()
	check(st.get_value("bindings") == {"pad": {}, "keys": {}} and st.get_value("move_stick") == "left", "defaults")
	var o: Dictionary = InputBindings.rebind({}, "dash", "joy:x")["overrides"]
	st.set_value("bindings", o)
	st.set_value("move_stick", "right")
	var st2 := SettingsStore.new()
	st2.path = path
	st2.load_settings()
	check(st2.get_value("bindings") == o and st2.get_value("move_stick") == "right", "set, save, load: equal (%s)" % [st2.get_value("bindings")])
	st2.set_value("move_stick", "up")
	check(st2.get_value("move_stick") == "right", "an unknown stick is ignored")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"settings_version": 1, "bindings": "garbage", "move_stick": 5}))
	f.close()
	st2.load_settings()
	check(st2.get_value("bindings") == {"pad": {}, "keys": {}} and st2.get_value("move_stick") == "left", "a corrupt value loads as defaults")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"settings_version": 1, "quality": ""}))
	f.close()
	st2.load_settings()
	check(st2.get_value("bindings") == {"pad": {}, "keys": {}}, "an old file with no key loads as defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	st.free()
	st2.free()


func test_move_stick_setting() -> void:
	InputSetup.register({}, "right")
	for pair in [["move_left", JOY_AXIS_RIGHT_X, -1], ["move_right", JOY_AXIS_RIGHT_X, 1], ["move_up", JOY_AXIS_RIGHT_Y, -1], ["move_down", JOY_AXIS_RIGHT_Y, 1]]:
		var ev := _m48_events(pair[0])
		check(ev.has("a:%d:%d" % [pair[1], pair[2]]) and not ev.has("a:%d:%d" % [JOY_AXIS_LEFT_X, pair[2]]) and not ev.has("a:%d:%d" % [JOY_AXIS_LEFT_Y, pair[2]]), "%s on the right stick (%s)" % [pair[0], ev])
	check(_has_pad_button("move_left", JOY_BUTTON_DPAD_LEFT) and _m48_events("move_left").has("k:%d" % KEY_A), "D-pad and keys stay")
	# Correction (M4-8 as built): zoom sat on the right stick since M3-7, so it
	# moves to the left stick rather than share it with movement.
	check(_m48_events("zoom_in").has("a:%d:-1" % JOY_AXIS_LEFT_Y) and _m48_events("zoom_out").has("a:%d:1" % JOY_AXIS_LEFT_Y), "zoom moves to the left stick")
	check(_m48_events("attack").has("a:%d:1" % JOY_AXIS_TRIGGER_RIGHT) and _has_pad_button("dash", JOY_BUTTON_A), "buttons and triggers untouched")
	check(Hud.action_label("move", true, {"move_stick": "right"}) == "R-stick" and Hud.action_label("zoom", true, {"move_stick": "right"}) == "L-stick", "the labels follow")
	InputSetup.register()
	check(_m48_events("move_left").has("a:%d:-1" % JOY_AXIS_LEFT_X), "left again by default")


func test_controls_screen_capture() -> void:
	var s := ControlsScreen.new()
	get_root().add_child(s)
	var got: Array = []
	s.bindings_changed.connect(func(o): got.append(o))
	s.open({}, true)
	s.select_row(ControlsScreen.row_ids().find("dash"))
	check(s.row_id() == "dash", "on Dash")
	s.handle_action("accept")
	check(s.is_capturing() and s.footer_shown().begins_with("Press the new button for Dash"), "waiting for a button (%s)" % s.footer_shown())
	s.handle_action("down")
	check(s.row_id() == "dash", "navigation is ignored while waiting")
	var l3 := InputEventJoypadButton.new()
	l3.button_index = JOY_BUTTON_LEFT_STICK
	l3.pressed = true
	s.capture(l3)
	check(got.size() == 1 and InputBindings.tokens("dash", "pad", got[0]) == ["joy:l3"], "bindings_changed with dash on L3 (%s)" % [got])
	check(not s.is_capturing(), "done waiting")
	var row := String(s.rows_shown()[ControlsScreen.row_ids().find("dash")])
	check(row.contains("L3") and row.contains("Space"), "the row shows L3 (%s)" % row)
	got.clear()
	s.handle_action("accept")
	s.capture(l3)
	check(got.is_empty() and not s.is_capturing(), "the current button changes nothing")
	s.handle_action("accept")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	s.capture(stick)
	check(s.is_capturing() and got.is_empty(), "a stick push is not taken")
	for i in 5:
		s._process(1.01)
	check(not s.is_capturing() and got.is_empty() and s.footer_shown().begins_with(ControlsScreen.CANCEL_NOTE), "five seconds cancel")
	# A swap says who moved.
	s.select_row(ControlsScreen.row_ids().find("interact"))
	s.handle_action("accept")
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	y.pressed = true
	s.capture(y)
	check(got.size() == 1 and s.footer_shown().begins_with("Interact: Y. Swap weapon is now B."), "the swap note (%s)" % s.footer_shown())
	# The move stick row.
	var sticks: Array = []
	s.move_stick_changed.connect(func(v): sticks.append(v))
	s.select_row(0)
	s.handle_action("right")
	check(sticks == ["right"] and String(s.rows_shown()[0]).contains("Right"), "the move stick row flips")
	s.queue_free()


func test_controls_screen_reset() -> void:
	var s := ControlsScreen.new()
	get_root().add_child(s)
	var got: Array = []
	var sticks: Array = []
	s.bindings_changed.connect(func(o): got.append(o))
	s.move_stick_changed.connect(func(v): sticks.append(v))
	s.open({}, false)
	var defaults := s.rows_shown().duplicate()
	for pair in [["dash", JOY_BUTTON_LEFT_STICK], ["attack", JOY_BUTTON_RIGHT_SHOULDER]]:
		s.select_row(ControlsScreen.row_ids().find(pair[0]))
		s.handle_action("accept")
		var ev := InputEventJoypadButton.new()
		ev.button_index = pair[1]
		ev.pressed = true
		s.capture(ev)
	s.select_row(0)
	s.handle_action("accept")
	check(got.size() == 2 and sticks == ["right"] and s.rows_shown() != defaults, "two changes and the stick")
	s.select_row(ControlsScreen.row_ids().find("reset"))
	s.handle_action("accept")
	check(s.footer_shown().begins_with(ControlsScreen.RESET_NOTE) and got.size() == 2, "it asks once first")
	s.handle_action("cancel")
	check(got.size() == 2 and not s.footer_shown().begins_with(ControlsScreen.RESET_NOTE), "no: nothing changes")
	s.handle_action("accept")
	s.handle_action("accept")
	check(got.size() == 3 and got[2] == {"pad": {}, "keys": {}} and sticks.back() == "left", "yes: empty overrides and the left stick")
	check(s.rows_shown() == defaults, "the rows show the defaults")
	var closed := [false]
	s.closed.connect(func(): closed[0] = true)
	s.handle_action("cancel")
	check(closed[0], "B goes back")
	s.queue_free()


func test_controls_screen_fits_1280x800() -> void:
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var font := ThemeDB.fallback_font
	var wide := {"pad": {"dash": "joy:l3"}, "keys": {"interact": "mouse:middle", "board": "key:Backspace"}}
	for pad in [false, true]:
		for sc in [1.0, 1.5]:
			for o in [{}, wide]:
				var content := ControlsScreen.content_for(o, pad, "right")
				var size := CasePanel.panel_size(content, sc, pad)
				check(size.x <= room.x and size.y <= room.y, "fits at %.1f (pad=%s): %s" % [sc, pad, size])
				for r in content["rows"]:
					var w := font.get_string_size("> " + String(r), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * sc)).x
					check(w <= CasePanel.panel_width(sc) - 2.0 * CasePanel.PAD, "row '%s' fits at %.1f (%d)" % [r, sc, w])
				check(CasePanel.body_fits(content, sc), "body fits at %.1f" % sc)
				var notes := [ControlsScreen.CAPTURE_NOTE % "Load last save (paused)", "Save / load last save: Right click. Load last save (paused) is now Middle click."]
				for n in notes:
					var hw := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * sc)).x
					check(hw <= CasePanel.panel_width(sc) - 2.0 * CasePanel.PAD, "note '%s' fits at %.1f (%d)" % [n, sc, hw])
				var fw := font.get_string_size(CasePanel.hint_text(content["hints"], pad) + "      10-18 of 20", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * sc)).x
				check(fw <= CasePanel.panel_width(sc) - 2.0 * CasePanel.PAD, "hints and scroll mark fit at %.1f (%d)" % [sc, fw])
	check(ControlsScreen.row_ids().size() == InputSetup.LABELS.size() + 3, "every action has a row")


func test_prompts_follow_bindings() -> void:
	var o: Dictionary = InputBindings.rebind({}, "interact", "joy:y")["overrides"]
	check(Hud.prompt_text("enter the precinct", true, o).begins_with("Y:"), "the prompt names Y (%s)" % Hud.prompt_text("enter the precinct", true, o))
	check(Hud.prompt_text("enter the precinct", false, o).begins_with("E:"), "the keyboard prompt is unchanged")
	check(Hud.action_label("interact", true, o) == "Y" and Hud.action_label("swap_weapon", true, o) == "B", "action_label follows")
	var fight := Hud.hint_text("fight", true, true, o)
	check(fight.contains("Swap B") and not fight.contains("Swap Y"), "the hint line names B for Swap (%s)" % fight)
	var od: Dictionary = InputBindings.rebind({}, "dash", "joy:x")["overrides"]
	var f2 := Hud.hint_text("fight", true, true, od)
	check(f2.contains("Dash X") and f2.contains("Attack A"), "dash and attack swapped on the hint line (%s)" % f2)
	check(Hud.hint_text("fight", true, true, {}).contains("Dash A"), "defaults unchanged")
	var ok: Dictionary = InputBindings.rebind({}, "move_up", "key:I")["overrides"]
	check(Hud.action_label("move", false, ok) == "A / D / I / S", "a remapped move names its keys (%s)" % Hud.action_label("move", false, ok))
	check(Hud.action_label("move", false, {}) == "WASD", "the default move label")
	var line := Tutorial.render("Talk with {interact}.", true, "hold", o)
	check(line.contains("Y") and not line.contains("B"), "the tutorial follows (%s)" % line)
	check(PauseMenu.footer_text(true, InputBindings.rebind({}, "quick_save", "joy:rb")["overrides"]).contains("RB  load last save"), "the pause footer's load button follows")
	check(PauseMenu.footer_text(false).contains("R  load last save") and PauseMenu.footer_text(true).contains("Back  load last save"), "the footer's defaults")


func test_pause_menu_controls_row() -> void:
	check(SettingsMenu.ROWS.has("controls"), "Settings has the Controls row")
	var m := SettingsMenu.new()
	get_root().add_child(m)
	var got := [0]
	m.controls_requested.connect(func(): got[0] += 1)
	m.open({}, 1.0, "controls")
	check(m.row_id() == "controls", "opens on Controls")
	m.handle_action("accept")
	check(got[0] == 1, "accept asks for the Controls page")
	m.queue_free()
	check(PauseMenu.ITEMS.has("settings"), "the pause menu reaches Settings")


# --- M4-15 checkpoints and the downed screen -----------------------------------

## A SaveStore on its own test paths, with nothing left at either.
func _slot_store() -> SaveStore:
	var store := SaveStore.new()
	store.save_path = "user://test_m415_save.json"
	store.auto_path = "user://test_m415_auto.json"
	for slot in SaveStore.SLOTS:
		_remove(store.path_of(slot))
		_remove(store.path_of(slot) + ".tmp")
		_remove(store.backup_path(1, slot))
	return store


func _slot_done(store: SaveStore) -> void:
	for slot in SaveStore.SLOTS:
		store.delete(slot)
		_remove(store.backup_path(1, slot))
	store.free()


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_save_slots_are_separate() -> void:
	var store := _slot_store()
	check(not store.has_save() and not store.has_save("auto"), "nothing on file at first")
	check(store.read().is_empty() and store.read("auto").is_empty(), "both read as {}")
	check(store.write({"seed": "A"}), "the manual slot writes")
	check(store.write({"seed": "B"}, "auto"), "the checkpoint slot writes")
	check(FileAccess.file_exists("user://test_m415_save.json") and FileAccess.file_exists("user://test_m415_auto.json"), "two files at the two paths")
	var a := store.read()
	check(String(a.get("seed", "")) == "A" and int(a.get("save_version", 0)) == 2 and store.last_error() == "", "read() is the manual save")
	var b := store.read("auto")
	check(String(b.get("seed", "")) == "B" and int(b.get("save_version", 0)) == 2 and store.last_error() == "", "read(auto) is the checkpoint")
	check(not FileAccess.file_exists("user://test_m415_save.json.tmp") and not FileAccess.file_exists("user://test_m415_auto.json.tmp"), "no .tmp file left")
	store.delete("auto")
	check(not store.has_save("auto") and String(store.read().get("seed", "")) == "A", "deleting the checkpoint leaves the manual save")
	store.delete()
	check(not store.has_save() and not store.has_save("auto"), "delete() leaves nothing")
	check(store.path_of("save") == store.save_path and store.path_of("auto") == store.auto_path, "path_of names the two paths")
	check(store.path_of() == store.save_path, "path_of defaults to the manual slot")
	check(store.path_of("nope") == "", "an unknown slot has no path")
	check(not store.write({}, "nope"), "an unknown slot does not write")
	check(store.read("nope").is_empty() and store.last_error() == "", "an unknown slot reads {}")
	check(not store.has_save("nope") and store.modified_time("nope") == 0, "an unknown slot has no file")
	# Migration and backups per slot.
	var v1 := FileAccess.get_file_as_string(V1_FIXTURE)
	_write_text(store.auto_path, v1)
	var m := store.read("auto")
	check(int(m.get("save_version", 0)) == 2, "a v1 checkpoint reads as v2")
	check(FileAccess.get_file_as_string(store.backup_path(1, "auto")) == v1, "its backup holds the original text")
	check(not FileAccess.file_exists(store.backup_path(1, "save")), "no manual backup made")
	check(store.backup_path(1, "auto").ends_with("test_m415_auto.v1.bak.json"), "backup_path(1, auto) is beside the checkpoint")
	check(store.backup_path(1) == store.backup_path(1, "save"), "backup_path defaults to the manual slot")
	# A newer checkpoint is refused and left alone; the manual slot still reads.
	store.write({"seed": "A"})
	var newer := '{"save_version": 99}'
	_write_text(store.auto_path, newer)
	check(store.read("auto").is_empty() and store.last_error() == "newer_save", "a newer checkpoint is refused")
	check(FileAccess.get_file_as_string(store.auto_path) == newer, "and untouched")
	check(String(store.read().get("seed", "")) == "A", "the manual slot still reads")
	check(SaveStore.SAVE_VERSION == 2, "save version unchanged")
	var fresh := SaveStore.new()
	check(fresh.save_path == "user://wraith_gate_save.json" and fresh.auto_path == "user://wraith_gate_autosave.json", "the default paths")
	fresh.free()
	_slot_done(store)


func test_newest_slot() -> void:
	check(SaveStore.newer(0, 0) == "", "newer: nothing")
	check(SaveStore.newer(5, 0) == "save", "newer: only the manual save")
	check(SaveStore.newer(0, 5) == "auto", "newer: only the checkpoint")
	check(SaveStore.newer(5, 5) == "auto", "newer: a tie goes to the checkpoint")
	check(SaveStore.newer(6, 5) == "save", "newer: the manual save is later")
	check(SaveStore.newer(5, 6) == "auto", "newer: the checkpoint is later")
	var store := _slot_store()
	check(store.newest_slot() == "" and store.modified_time("save") == 0 and store.modified_time("auto") == 0, "nothing on file")
	store.write({"seed": "A"})
	check(store.newest_slot() == "save" and store.modified_time("save") >= 1, "only the manual file")
	store.delete()
	store.write({"seed": "B"}, "auto")
	check(store.newest_slot() == "auto", "only the checkpoint")
	store.write({"seed": "A"})
	store.write({"seed": "B"}, "auto")
	check(store.newest_slot() == "auto", "manual, then checkpoint: the checkpoint")
	OS.delay_msec(1100)
	store.write({"seed": "A"})
	check(store.newest_slot() == "save", "the manual file written again a second later: the manual save")
	_slot_done(store)


func test_checkpoint_due_table() -> void:
	for reason in Checkpoint.REASONS:
		for calm in [false, true]:
			for ticks in [0, 1, 3599, 3600, 3601, 100000]:
				var want: bool = calm if Checkpoint.HELD.has(reason) else (calm and ticks >= 3600)
				check(Checkpoint.due(reason, calm, ticks) == want, "due(%s, %s, %d) is %s" % [reason, calm, ticks, want])
	check(not Checkpoint.due("", true, 99999) and not Checkpoint.due("nope", true, 99999), "an unknown reason is never due")
	check(Checkpoint.MIN_GAP_TICKS == 3600 and Checkpoint.DOWN_HOLD_TICKS == 45, "the gap and the hold")
	check(Checkpoint.REASONS == ["start", "beat", "door", "zone", "closed"], "the five reasons")
	check(Checkpoint.HELD.all(func(r): return Checkpoint.REASONS.has(r)), "HELD is a subset of REASONS")
	check(Checkpoint.SLOT == "auto" and SaveStore.SLOTS.has(Checkpoint.SLOT), "the checkpoint slot is a store slot")
	var trues := 0
	for downed in [false, true]:
		for boss in [false, true]:
			for hunted in [false, true]:
				for screen in ["", "dialogue"]:
					for title in [false, true]:
						var c := Checkpoint.calm(downed, boss, hunted, screen, title)
						var want: bool = not downed and not boss and not hunted and screen == "" and not title
						check(c == want, "calm(%s, %s, %s, %s, %s)" % [downed, boss, hunted, screen, title])
						if c:
							trues += 1
	check(trues == 1, "calm only when all five facts are quiet")


func _ticks(cp: Checkpoint, n: int, is_calm: bool) -> Array:
	var out := []
	for i in n:
		var r := cp.tick(is_calm)
		if r != "":
			out.append(r)
	return out


func test_checkpoint_pending_waits_for_calm() -> void:
	var cp := Checkpoint.new()
	cp.reset(true)
	check(cp.pending == "start", "a new game is pending start")
	check(_ticks(cp, 200, false).is_empty() and cp.pending == "start", "start waits through 200 hunted ticks")
	check(cp.tick(true) == "start", "start on the first calm tick")
	check(cp.pending == "" and cp.ticks_since_last == 0, "then nothing pending and the gap restarts")
	check(cp.tick(true) == "", "and nothing more")
	cp = Checkpoint.new()
	cp.reset(false)
	check(cp.pending == "" and cp.tick(true) == "", "a load pends nothing")
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("beat")
	var got := _ticks(cp, 10, false)
	got.append_array(_ticks(cp, 1, true))
	check(got == ["beat"], "a beat waits for calm and is written once (%s)" % [got])
	# A door is dropped, not held.
	cp = Checkpoint.new()
	cp.reset(false)
	check(_ticks(cp, 3600, true).is_empty(), "nothing in a quiet minute")
	cp.note("door")
	check(cp.tick(false) == "", "a door while hunted is not written")
	check(_ticks(cp, 10, true).is_empty(), "nor later: it was dropped")
	# The gap.
	for short in [0, 1]:
		cp = Checkpoint.new()
		cp.reset(false)
		_ticks(cp, 3599 - short, true)
		cp.note("zone")
		var z := cp.tick(true)
		if short == 0:
			check(z == "zone", "a zone on the 3600th tick is written")
			cp.note("door")
			check(cp.tick(true) == "", "a door right after it is not")
			_ticks(cp, 3598, true)
			cp.note("door")
			check(cp.tick(true) == "door", "a door 3600 ticks after the zone is written")
		else:
			check(z == "", "a zone on the 3599th tick is not")
	cp = Checkpoint.new()
	cp.reset(false)
	_ticks(cp, 3599, true)
	cp.note("zone")
	cp.tick(true)
	_ticks(cp, 3598, true)
	cp.note("door")
	check(cp.tick(true) == "", "a door one tick short of the gap is not written")
	# A held reason is not lost to a door.
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("beat")
	cp.tick(false)
	cp.note("door")
	check(cp.tick(true) == "beat", "the beat wins over a later door")
	check(cp.tick(true) == "", "then nothing")
	# A later held reason replaces an earlier one.
	cp = Checkpoint.new()
	cp.reset(true)
	cp.note("closed")
	check(cp.tick(true) == "closed", "closed replaces start")
	check(cp.tick(true) == "", "once")
	# The must door.
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("door", true)
	check(_ticks(cp, 50, false).is_empty(), "the must door waits through a fight")
	check(cp.tick(true) == "door", "and is written though only 51 ticks passed")
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("beat")
	cp.note("door", true)
	check(cp.tick(true) == "beat", "a must door does not replace a pending beat")
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("zone", true)
	check(_ticks(cp, 50, false).is_empty() and cp.tick(true) == "zone", "a must zone behaves as the must door")
	# Unknown reasons.
	cp = Checkpoint.new()
	cp.reset(false)
	cp.note("nope")
	cp.note("")
	check(cp.pending == "" and cp.tick(true) == "", "an unknown reason changes nothing")
	_ticks(cp, 10000, true)
	check(cp.ticks_since_last == Checkpoint.MIN_GAP_TICKS, "the counter stops at the gap")


func test_retry_hp_floor() -> void:
	check(is_equal_approx(CombatData.retry_hp_floor(), 0.5), "the floor is half")
	check(CombatData.retry_hp_floor() >= CombatData.RETRY_HP_FLOOR_MIN and CombatData.retry_hp_floor() <= CombatData.RETRY_HP_FLOOR_MAX, "inside its clamp")
	var w := make_world()
	var c: CombatSystem = w["combat"]
	check(is_equal_approx(float(c.player["max_hp"]), 100.0), "max 100")
	c.player["hp"] = 12.0
	var before := c.to_save()
	c.raise_hp_floor(0.5)
	check(is_equal_approx(float(c.player["hp"]), 50.0), "12 -> 50")
	var after := c.to_save()
	for k in after["player"].keys():
		if not k in ["hp", "hp_frac"]:
			check(JSON.stringify(after["player"][k]) == JSON.stringify(before["player"][k]), "player.%s unchanged" % k)
	for k in after.keys():
		if k != "player":
			check(JSON.stringify(after[k]) == JSON.stringify(before[k]), "%s unchanged" % k)
	c.player["hp"] = 80.0
	c.raise_hp_floor(0.5)
	check(is_equal_approx(float(c.player["hp"]), 80.0), "never lowered")
	c.player["hp"] = 100.0
	c.raise_hp_floor(0.5)
	check(is_equal_approx(float(c.player["hp"]), 100.0), "full stays full")
	c.raise_hp_floor(7.0)
	check(is_equal_approx(float(c.player["hp"]), 100.0), "clamped to max")
	c.player["hp"] = 12.0
	c.raise_hp_floor(-1.0)
	check(is_equal_approx(float(c.player["hp"]), 12.0), "a negative floor does nothing")
	c.set_tuning("normal", 4)
	check(is_equal_approx(float(c.player["max_hp"]), 300.0), "max 300 with four health steps")
	c.player["hp"] = 30.0
	c.raise_hp_floor(0.5)
	check(is_equal_approx(float(c.player["hp"]), 150.0), "30 -> 150 of 300")
	var w2 := make_world()
	var c2: CombatSystem = w2["combat"]
	c2.player["level_choices"] = ["vital"]
	c2._recompute_stats()
	check(is_equal_approx(float(c2.player["max_hp"]), 115.0), "Stubborn: max 115")
	c2.player["hp"] = 10.0
	c2.raise_hp_floor(0.5)
	check(is_equal_approx(float(c2.player["hp"]), 57.5), "10 -> 57.5 of 115")
	var w3 := make_world()
	var c3: CombatSystem = w3["combat"]
	c3.player["hp"] = 12.0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c3.to_save()))
	var w4 := make_world()
	var c4: CombatSystem = w4["combat"]
	c4.apply_save(saved)
	check(is_equal_approx(float(c4.player["hp"]), 12.0), "a load restores 12 exactly (no floor in the load)")
	for x in [w, w2, w3, w4]:
		x["story"].free()


const M415_SYSTEM := {
	"checkpoint": "Checkpoint.",
	"down_title": "Clay Is Down",
	"down_body": "The rain keeps falling without you. The city does not wait long.",
	"down_retry": "Get back up",
	"down_retry_note": "From the last checkpoint.",
	"down_load": "Open the saved case file",
	"down_load_note": "The save you made yourself.",
	"down_restart": "Start the case again",
	"down_title_row": "Quit to title",
}


func test_system_text_shape() -> void:
	var t := CaseText.load_table(CaseText.SYSTEM_PATH)
	check(t.size() == 9, "nine lines (%d)" % t.size())
	var button := RegEx.create_from_string("\\b[ABXYERJKQ]\\b")
	for k in M415_SYSTEM.keys():
		var v = t.get(k)
		check(v is String and v != "" and String(v).length() <= 80, "%s: a short line" % k)
		check(v == M415_SYSTEM[k], "%s: the decided text" % k)
		if not (v is String):
			continue
		check(button.search(v) == null, "%s names no button letter" % k)
		for w in ["esc", "enter", "f5", "f9", "d-pad", "stick", "press", "button", "key", " / "]:
			check(not String(v).to_lower().contains(w), "%s does not say %s" % [k, w])
	check(CaseText.system("checkpoint") == "Checkpoint." and CaseText.system("nope") == "", "CaseText.system")
	var used := ["down_title", "down_body"]
	for m in [DownedScreen.LABEL_KEYS, DownedScreen.NOTE_KEYS]:
		for id in m.keys():
			check(t.has(m[id]), "%s is a key of the table" % m[id])
			used.append(m[id])
	for k in t.keys():
		if String(k).begins_with("down_"):
			check(used.has(k), "%s is used by DownedScreen" % k)


func test_bot_writes_no_checkpoint() -> void:
	for a in [{}, {"seed": "X"}, {"load": true}, {"gen": "1"}, {"beat": "3"}, {"difficulty": "hard"}]:
		check(LaunchArgs.checkpoints(a), "checkpoints on for %s" % [a])
	for k in LaunchArgs.NO_CHECKPOINTS:
		check(not LaunchArgs.checkpoints({k: true}), "checkpoints off for --%s" % k)
	check(not LaunchArgs.checkpoints({"seed": "X", "bot": true}), "off for a seeded bot")
	var store := SaveStore.new()
	var paths := [store.auto_path, store.save_path]
	store.free()
	var before := []
	for p in paths:
		before.append([FileAccess.file_exists(p), FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""])
	BotRunner.run_headless(SEED, {"max_ticks": 600, "record": false})
	BotRunner.run_headless("REGION-0", {"generation_version": 2, "max_ticks": 600, "record": false})
	for i in paths.size():
		var p: String = paths[i]
		var now := [FileAccess.file_exists(p), FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""]
		check(now == before[i], "%s is as it was" % p)
	for src in ["res://tools/bot_runner.gd", "res://tools/bot_player.gd"]:
		var text := FileAccess.get_file_as_string(src)
		for w in ["Checkpoint", "SaveSystem", "raise_hp_floor", "autosave"]:
			check(not text.contains(w), "%s does not name %s" % [src, w])


func test_downed_rows_table() -> void:
	var table := {
		[false, false, false]: ["restart", "title"], [false, false, true]: ["restart", "title"],
		[true, false, false]: ["retry", "title"], [true, false, true]: ["retry", "title"],
		[false, true, false]: ["retry", "title"], [false, true, true]: ["retry", "title"],
		[true, true, true]: ["retry", "title"], [true, true, false]: ["retry", "load", "title"],
	}
	for k in table.keys():
		var got := DownedScreen.rows(k[0], k[1], k[2])
		check(got == table[k], "rows%s == %s (%s)" % [k, table[k], got])
		check(got[-1] == "title", "title last %s" % [k])
		var seen := {}
		for id in got:
			check(not seen.has(id) and DownedScreen.ROW_IDS.has(id), "%s once and known" % id)
			seen[id] = true
		check(not (got.has("retry") and got.has("restart")), "never retry and restart")
		check(got != ["title"], "never the title alone")
		check(DownedScreen.default_id(got) in ["retry", "restart"], "the old button is retry or restart")
	check(DownedScreen.default_id([]) == "title", "default_id of nothing")
	check(DownedScreen.row_ids(["retry", "load", "title"]) == ["retry", "", "load", "", "title"], "row_ids with notes")
	check(DownedScreen.row_ids(["restart", "title"]) == ["restart", "title"], "row_ids without notes")
	for ids in [["retry", "load", "title"], ["restart", "title"], ["retry", "title"]]:
		var r := DownedScreen.row_ids(ids)
		for i in r.size():
			check(DownedScreen.id_at(ids, i) == r[i], "id_at %d of %s" % [i, ids])
		check(DownedScreen.id_at(ids, -1) == "" and DownedScreen.id_at(ids, r.size()) == "", "id_at out of range")
	var c := DownedScreen.content_for(["retry", "load", "title"])
	check(c["title"] == "Clay Is Down" and c["body"] == M415_SYSTEM["down_body"], "title and body")
	var rows: Array = c["rows"]
	check(rows.size() == 5, "five rows")
	check(rows[0] == "Get back up" and rows[2] == "Open the saved case file" and rows[4] == "Quit to title", "the three labels")
	check(rows[1] is Dictionary and rows[1]["header"] == true and rows[1]["text"] == DownedScreen.NOTE_INDENT + "From the last checkpoint.", "the retry note")
	check(rows[3] is Dictionary and rows[3]["header"] == true and rows[3]["text"] == DownedScreen.NOTE_INDENT + "The save you made yourself.", "the load note")
	check(c["hints"] == DownedScreen.HINTS, "the hints")
	check(not c["hints"].any(func(h): return h[0] == "cancel"), "no cancel hint")
	var got: Array = []
	var s := DownedScreen.new()
	s.chosen.connect(func(id): got.append(id))
	s.open(["retry", "load", "title"])
	check(s.index == 0 and s.is_open(), "opens on the first row")
	s.handle_action("down")
	check(s.index == 2, "down skips the note")
	s.handle_action("down")
	check(s.index == 4, "down again")
	s.handle_action("down")
	check(s.index == 0, "wraps to the top")
	s.handle_action("down")
	s.handle_action("cancel")
	check(got.is_empty() and s.is_open(), "cancel does nothing")
	s.handle_action("ui_accept")
	check(got == ["load"] and not s.is_open(), "accept on row 2 chooses load once and closes")
	var s2 := DownedScreen.new()
	var got2: Array = []
	s2.chosen.connect(func(id): got2.append(id))
	s2.open(["restart", "title"])
	s2.handle_action("accept")
	check(got2 == ["restart"], "restart chosen")
	s2.open(["nope", "title"])
	check(s2.shown_ids() == ["title"], "unknown ids dropped")
	s.free()
	s2.free()


func test_downed_screen_fits_1280x800() -> void:
	var room := Vector2(1280 - 2 * CasePanel.MARGIN, 800 - 2 * CasePanel.MARGIN)
	var font := ThemeDB.fallback_font
	for ids in [["retry", "title"], ["retry", "load", "title"], ["restart", "title"]]:
		var content := DownedScreen.content_for(ids)
		for s in [1.0, 1.5]:
			for pad in [false, true]:
				var size := CasePanel.panel_size(content, s, pad)
				check(size.x <= room.x and size.y <= room.y, "%s at %s pad %s fits (%s)" % [ids, s, pad, size])
				check(CasePanel.body_fits(content, s), "%s at %s: the body fits" % [ids, s])
				var hint := CasePanel.hint_text(content["hints"], pad)
				var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.FOOTER_SIZE * s)).x
				check(hw <= size.x - 2 * CasePanel.PAD, "%s at %s pad %s: the hint line fits" % [ids, s, pad])
				for r in content["rows"]:
					var text: String = r if r is String else String(r["text"])
					var w := font.get_string_size("> " + text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * s)).x
					check(w <= CasePanel.panel_width(s) - 2 * CasePanel.PAD, "%s at %s: %s fits" % [ids, s, text])
				check(content["rows"].size() <= CasePanel.MAX_ROWS, "nothing scrolls")


func test_checkpoint_roundtrip_is_a_save() -> void:
	var w := _spaces_world()
	var c: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	c.player["pos"] = Iso.cell_center(PRECINCT_DOOR)
	sp.step(c, {"interact": true})
	check(sp.current == "clay_office", "inside the precinct")
	var at: Vector2 = c.player["pos"]
	check(not c.enemies.is_empty(), "there is an enemy to clear")
	var dead_id = c.enemies[0]["id"]
	c.enemies[0]["alive"] = false
	c.defeated.append(dead_id)
	c.player["hp"] = 40.0
	var parsed := _save_payload(w, sp.current)
	var store := _slot_store()
	check(store.write(parsed) and store.write(parsed, "auto"), "both slots write")
	check(FileAccess.get_file_as_string(store.save_path) == FileAccess.get_file_as_string(store.auto_path), "the two files are the same bytes")
	var manual := store.read()
	var auto := store.read("auto")
	check(JSON.stringify(manual) == JSON.stringify(auto), "and read the same")
	var loaded := []
	for data in [manual, auto]:
		var w2 := _load_payload(data)
		w2["story"].apply_save(data["story"])
		loaded.append(w2)
	var a: Dictionary = loaded[0]
	var b: Dictionary = loaded[1]
	check(JSON.stringify(a["combat"].to_save()) == JSON.stringify(b["combat"].to_save()), "combat the same")
	check(JSON.stringify(a["combat"].zones_to_save()) == JSON.stringify(b["combat"].zones_to_save()), "zones the same")
	check(JSON.stringify(a["spaces"].to_save()) == JSON.stringify(b["spaces"].to_save()), "spaces the same")
	check(JSON.stringify(a["story"].to_save()) == JSON.stringify(b["story"].to_save()), "story the same")
	var cb: CombatSystem = b["combat"]
	check(b["spaces"].current == "clay_office" and cb.space == "clay_office", "the checkpoint loads inside")
	check(cb.player["pos"] == at, "at the saved spot")
	check(is_equal_approx(float(cb.player["hp"]), 40.0), "hp 40")
	var e0 = null
	for e in cb.enemies:
		if e["id"] == dead_id:
			e0 = e
	check(e0 != null and not e0["alive"] and e0["rewarded"], "the cleared enemy stays dead and paid")
	var player: Dictionary = c.to_save()["player"]
	player.merge(sp.to_save(), true)
	var p1 := SaveStore.pack_region(SEED, 2, "new", 10, sp.current, player, c.zones_to_save(), w["story"].to_save(), {}, auto)
	var p2 := SaveStore.pack_region(SEED, 2, "new", 10, sp.current, player, c.zones_to_save(), w["story"].to_save(), {}, manual)
	check(JSON.stringify(p1) == JSON.stringify(p2), "one _last_save serves both files")
	_slot_done(store)
	for x in [w, a, b]:
		x["story"].free()


# --- M4-14 The Finale in order ---------------------------------------------------------

## The three questions main._finale_stage asks, on a director and a combat that
## do not know each other (as in the game).
func _finale_stage_of(story: StoryDirector, c: CombatSystem) -> String:
	return CaseFlow.finale_stage(story.is_case_closed(), bool(story.flags.get("epilogue_seen", false)),
		c == null or c.warden() == null or c.boss_defeated())


## The real win path (test_boss_pays_once): pylons, then the Warden.
func _win_boss(w: Dictionary) -> void:
	var c: CombatSystem = w["combat"]
	_tough(c)
	_start_boss(w)
	_break_pylons(c, 3)
	c._damage_enemy(_room(c, "e00_warden"), 5000.0)
	check(c.boss_defeated(), "the Warden is in the ledger")


func _regex_escape(text: String) -> String:
	var out := ""
	for ch in text:
		out += ("\\" + ch) if ".^$*+?()[]{}|\\/-".contains(ch) else ch
	return out


func test_finale_stage_table() -> void:
	for ep in [false, true]:
		for bd in [false, true]:
			check(CaseFlow.finale_stage(false, ep, bd) == "", "not closed: \"\" (%s %s)" % [ep, bd])
	check(CaseFlow.finale_stage(true, false, false) == "aperture", "closed, unread, Warden standing: aperture")
	check(CaseFlow.finale_stage(true, false, true) == "epilogue", "closed, unread, Warden down: epilogue")
	check(CaseFlow.finale_stage(true, true, false) == "done", "read, Warden standing: done")
	check(CaseFlow.finale_stage(true, true, true) == "done", "read, Warden down: done")
	var rows := [
		["", {}, 0, ""], ["aperture", {}, 0, "aperture"], ["aperture", {"aperture_page_seen": true}, 0, ""],
		["aperture", {"aperture_page_seen": false}, 0, "aperture"], ["aperture", {}, 99, "aperture"],
		["epilogue", {}, CaseFlow.EPILOGUE_HOLD_TICKS, "hold"], ["epilogue", {}, 1, "hold"],
		["epilogue", {}, 0, "epilogue"], ["epilogue", {}, -3, "epilogue"],
		["epilogue", {"aperture_page_seen": true}, 0, "epilogue"],
		["done", {}, 0, ""], ["done", {}, 50, ""], ["nonsense", {}, 0, ""],
	]
	for r in rows:
		var got := CaseFlow.finale_due(r[0], r[1], r[2])
		check(got == r[3], "finale_due(%s, %s, %d) is %s (%s)" % [r[0], r[1], r[2], r[3], got])
	check(CaseFlow.EPILOGUE_HOLD_TICKS == 150, "the hold is 150 ticks")
	check(CaseFlow.APERTURE_FLAG == "aperture_page_seen", "the flag's name")


func test_finale_text_shape() -> void:
	CaseText.clear_cache()
	var table := CaseText.load_table(CaseText.FINALE_PATH)
	var keys := table.keys()
	keys.sort()
	check(keys == ["aperture", "lock_toast", "objective_open", "sealed_toast"], "finale.json has the four keys (%s)" % [keys])
	var page := CaseText.finale("aperture")
	check(page["tag"] == "Sublevel Seven" and page["title"] == "The Aperture Answers" and page["body"] != "", "the page (%s)" % [page])
	var empty := {"tag": "", "title": "", "body": ""}
	check(CaseText.finale("nope") == empty and CaseText.finale("objective_open") == empty, "no page for an unknown key or a line")
	var lines: Array = []
	for k in ["objective_open", "sealed_toast", "lock_toast"]:
		var l := CaseText.finale_line(k)
		check(l != "", "a line for %s" % k)
		check(l.length() <= 80, "%s at most 80 characters" % k)
		lines.append(l)
	check(CaseText.finale_line("nope") == "" and CaseText.finale_line("aperture") == "", "no line for an unknown key or the page")
	var texts: Array = [page["title"], page["body"]] + lines
	var cast := _cast()
	var ids: Array = [String(cast["player"]["id"]), String(cast["victim"]["id"])]
	for group in ["core", "side"]:
		for p in cast[group]:
			ids.append(String(p["id"]))
	var labels: Array = []
	for id in Hud.DEFAULT_LABELS:
		for pad in [true, false]:
			var lab := Hud.action_label(id, pad)
			if lab.length() >= 2:
				labels.append(lab)
	for text in texts:
		for id in ids:
			check(not _has_word(text, _surname(cast, id)), "%s does not name %s" % [text, id])
			var first := CaseText.person_name(cast, id).split(" ")[0]
			if first.length() > 3:
				check(not _has_word(text, first), "%s does not name %s" % [text, first])
		for word in ["right", "wrong", "proven", "guilty", "innocent", "press", "button", "stick", "Interact"]:
			check(not _has_word(text, word), "%s has no %s" % [text, word])
		check(not text.to_lower().contains("truth"), "%s says nothing of the truth" % text)
		for lab in labels:
			var re := RegEx.new()
			re.compile("\\b%s\\b" % _regex_escape(lab))
			check(re.search(text) == null, "%s names no button (%s)" % [text, lab])
	check(page["body"].length() <= 520 and page["title"].length() <= 40, "the epilogue's limits")
	var shown := {"tag": page["tag"], "title": page["title"], "body": page["body"], "hints": [["accept", "Close"]]}
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	for sc in [1.0, SettingsStore.TEXT_SCALE_MAX]:
		var size := CasePanel.panel_size(shown, sc, true)
		check(CasePanel.body_fits(shown, sc) and size.x <= room.x and size.y <= room.y, "the page shows whole at %.1f (%s)" % [sc, size])
	CaseText.clear_cache()


## Text between `func <name>` and the next top-level func.
func _func_body(src: String, name: String) -> String:
	var at := src.find("func " + name)
	if at < 0:
		return ""
	var end := src.find("\nfunc ", at + 5)
	return src.substr(at, (end if end >= 0 else src.length()) - at)


func test_epilogue_waits_for_the_warden() -> void:
	var story := _bound_story()
	_story_at_finale(story)
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	check(_finale_stage_of(story, c) == "", "before the accusation: no stage")
	check(CaseFlow.finale_due(_finale_stage_of(story, c), story.flags, 0) == "", "and nothing due")
	var beats: Array = []
	story.beat_changed.connect(func(b): beats.append([b, _finale_stage_of(story, c)]))
	var res := story.accuse("lin", CaseFlow.best_links(story.case, story.state, "lin"))
	check(not res.is_empty(), "the accusation is taken")
	check(not beats.is_empty() and beats[beats.size() - 1] == [BeatSheet.COUNT, "aperture"], "inside beat_changed(15) the stage is aperture (%s)" % [beats])
	var stage := _finale_stage_of(story, c)
	check(stage == "aperture", "after the accusation, the Warden standing: aperture")
	check(CaseFlow.finale_due(stage, story.flags, 0) == "aperture", "the page is due, not the epilogue")
	var open := CaseText.finale_line("objective_open")
	check(Hud.objective_text(story, open) == open, "the case line points through the lock")
	check(Hud.objective_text(story) == "Case closed." and Hud.objective_text(story, "") == "Case closed.", "with no line: Case closed.")
	var other := _bound_story()
	check(not Hud.objective_text(other, "anything").contains("anything"), "an open case ignores the line")
	other.free()
	story.flags[CaseFlow.APERTURE_FLAG] = true
	check(CaseFlow.finale_due(_finale_stage_of(story, c), story.flags, 0) == "", "page read: nothing due")
	check(_finale_stage_of(story, c) == "aperture", "still aperture")
	var ended: Array = []
	c.boss_ended.connect(func(_id, won): ended.append([won, _finale_stage_of(story, c)]))
	_win_boss(w)
	check(ended == [[true, "epilogue"]], "inside boss_ended the stage is epilogue (%s)" % [ended])
	stage = _finale_stage_of(story, c)
	var hold := CaseFlow.EPILOGUE_HOLD_TICKS
	var count := 0
	while CaseFlow.finale_due(stage, story.flags, hold) == "hold" and count < 1000:
		hold -= 1
		count += 1
	check(count == 150, "the hold counts 150 ticks (%d)" % count)
	check(CaseFlow.finale_due(stage, story.flags, hold) == "epilogue", "then the epilogue")
	story.flags["epilogue_seen"] = true
	check(_finale_stage_of(story, c) == "done" and CaseFlow.finale_due("done", story.flags, 0) == "", "read: done")
	check(Hud.objective_text(story) == "Case closed.", "Case closed.")
	# main asks the pure functions.
	var src := FileAccess.get_file_as_string("res://engine/main.gd")
	check(src.count("CaseFlow.finale_due(_finale_stage(), Story.flags, _epilogue_hold)") == 1, "_physics_process asks finale_due with the hold")
	check(src.count("CaseFlow.finale_due(_finale_stage(), Story.flags, 0)") == 1, "_open_finale asks finale_due")
	check(not src.contains("Story.is_case_closed() and not bool(Story.flags.get(\"epilogue_seen\", false))"), "the old epilogue check is gone")
	check(src.count("Story.flags[\"epilogue_seen\"] = true") == 1, "epilogue_seen is set once")
	check(src.count("Story.flags[CaseFlow.APERTURE_FLAG] = true") == 1, "the page flag is set once")
	check(src.count("_open_epilogue()") == 4, "_open_epilogue() four times (%d)" % src.count("_open_epilogue()"))
	check(src.count("_epilogue_hold = CaseFlow.EPILOGUE_HOLD_TICKS") == 1, "the hold is armed once")
	var boss := _func_body(src, "_on_boss_ended")
	check(boss.contains("_epilogue_hold = CaseFlow.EPILOGUE_HOLD_TICKS") and boss.contains("_bot == null") and boss.contains("CaseText.finale_line(\"sealed_toast\")"), "armed in _on_boss_ended, never for a bot")
	check(_func_body(src, "_on_beat_changed").contains("_bot == null and beat == BeatSheet.COUNT and _finale_stage() == \"aperture\""), "the card is held in _on_beat_changed")
	var fo := _func_body(src, "finale_objective")
	check(fo.contains("_bot == null") and fo.contains("\"aperture\""), "finale_objective is for a person at the aperture")
	check(not src.contains("\"The aperture closes.\"") and not src.contains("\"The lock seals.\""), "the old toasts are gone")
	story.free()
	w["story"].free()


func test_warden_first_then_accuse_is_unchanged() -> void:
	var w := _boss_world()
	var c: CombatSystem = w["combat"]
	_win_boss(w)
	for pair in [["lin", true], ["", false]]:
		var story := _bound_story()
		_story_at_finale(story)
		check(_finale_stage_of(story, c) == "", "not accused: no stage")
		check(CaseFlow.finale_due("", story.flags, 99) == "", "nothing due")
		var who: String = pair[0]
		var links := {}
		if pair[1]:
			links = CaseFlow.best_links(story.case, story.state, who)
		else:
			var viable: Array = story.state.viable(story.case)
			for s in CaseData.SUSPECTS:
				if not viable.has(s):
					who = s
					break
		var stages: Array = []
		story.beat_changed.connect(func(b): stages.append([b, _finale_stage_of(story, c)]))
		check(not story.accuse(who, links).is_empty(), "accused %s" % who)
		check(not stages.is_empty() and stages[stages.size() - 1] == [BeatSheet.COUNT, "epilogue"], "the card is not held (%s)" % [stages])
		for st in stages:
			check(st[1] != "aperture", "never aperture (%s)" % [st])
		var stage := _finale_stage_of(story, c)
		check(stage == "epilogue" and CaseFlow.finale_due(stage, story.flags, 0) == "epilogue", "the epilogue at once (%s)" % who)
		check(not story.flags.has(CaseFlow.APERTURE_FLAG), "no page flag")
		check(Hud.objective_text(story) == "Case closed.", "Case closed.")
		if pair[1]:
			# No Warden at all: the slice, or no combat.
			var sw := make_world()
			var sc: CombatSystem = sw["combat"]
			check(sc.warden() == null, "the slice has no Warden")
			check(_finale_stage_of(story, sc) == "epilogue" and _finale_stage_of(story, null) == "epilogue", "a world with no Warden counts as down")
			check(_finale_stage_of(sw["story"], sc) == "", "the slice is never closed")
			sw["story"].free()
		story.free()
	w["story"].free()


func test_finale_load_states() -> void:
	# [aperture flag, Warden fallen, epilogue_seen, stage, due]
	var rows := [
		[true, false, false, "aperture", ""],
		[false, false, false, "aperture", "aperture"],
		[true, true, false, "epilogue", "epilogue"],
		[false, false, true, "done", ""],
		[false, true, true, "done", ""],
	]
	for r in rows:
		var story := _bound_story()
		_story_at_finale(story)
		story.accuse("lin", CaseFlow.best_links(story.case, story.state, "lin"))
		if r[0]:
			story.flags[CaseFlow.APERTURE_FLAG] = true
		if r[2]:
			story.flags["epilogue_seen"] = true
		var w := _boss_world()
		var c: CombatSystem = w["combat"]
		if r[1]:
			_win_boss(w)
		var saved := JSON.stringify(story.to_save())
		var zones := JSON.stringify(c.zones_to_save())
		var back := _bound_story()
		back.apply_save(JSON.parse_string(saved))
		var w2 := _spaces_world()
		var c2: CombatSystem = w2["combat"]
		c2.apply_zones(JSON.parse_string(zones))
		check(c2.boss_defeated() == r[1], "the room's ledger came back (%s)" % [r])
		check(bool(back.flags.get(CaseFlow.APERTURE_FLAG, false)) == r[0], "the page flag came back (%s)" % [r])
		var stage := _finale_stage_of(back, c2)
		check(stage == r[3], "stage %s (%s, got %s)" % [r[3], r, stage])
		check(CaseFlow.finale_due(stage, back.flags, 0) == r[4], "due %s (%s)" % [r[4], r])
		if r[3] == "done":
			check(Hud.objective_text(back) == "Case closed.", "Case closed. (%s)" % [r])
		check(JSON.stringify(back.to_save()) == saved, "the reloaded save is the save (%s)" % [r])
		story.free()
		back.free()
		w["story"].free()
		w2["story"].free()


func test_finale_changes_nothing() -> void:
	var run := _accuse_run()
	var flags: Dictionary = run["flags"]
	check(not flags.has("aperture_page_seen") and not flags.has("epilogue_seen"), "the runner's accusation sets no page flag (%s)" % [flags.keys()])
	var rep := JSON.stringify(run["replay"])
	check(not rep.contains("aperture") and not rep.contains("finale"), "the replay knows nothing of the finale")
	var story := _bound_story()
	_story_at_finale(story)
	story.accuse("lin", CaseFlow.best_links(story.case, story.state, "lin"))
	var before := JSON.stringify([story.to_save(), story.flags])
	var given := story.flags.duplicate(true)
	var stage := CaseFlow.finale_stage(story.is_case_closed(), false, false)
	CaseFlow.finale_due(stage, story.flags, 0)
	CaseFlow.finale_due("epilogue", story.flags, 5)
	CaseText.finale("aperture")
	CaseText.finale_line("objective_open")
	check(JSON.stringify([story.to_save(), story.flags]) == before, "the four readers change nothing")
	check(story.flags == given, "finale_due leaves its flags alone")
	story.free()
	var dir := DirAccess.open("res://tools")
	for f in dir.get_files():
		if f.ends_with(".gd"):
			var t := FileAccess.get_file_as_string("res://tools/" + f)
			for word in ["aperture_page_seen", "APERTURE_FLAG", "finale_due", "finale_stage"]:
				check(not t.contains(word), "tools/%s does not name %s" % [f, word])


# --- M4-3: audio ----------------------------------------------------------------

func _audio_ctx(zone: String = "precinct_row", extra: Dictionary = {}) -> Dictionary:
	var ctx := {"listener": Vector2.ZERO, "yaw": Iso.YAW_DEG, "zone": zone, "inside": false, "wet": 1.0,
		"katana": false, "screen": "", "drones": []}
	ctx.merge(extra, true)
	return ctx


func _quiet_director() -> AudioDirector:
	var d := AudioDirector.new()
	d.setup(true)
	return d


func _logged(d: AudioDirector) -> Array:
	var out: Array = []
	for e in d.log:
		out.append(String(e[0]))
	return out


func test_sound_tables_sound() -> void:
	var keys := ["streams", "bus", "db", "pitch", "jitter", "poly", "cooldown_ms", "prio", "placed"]
	for ev in SoundData.EVENTS:
		var row: Dictionary = SoundData.EVENTS[ev]
		var ks: Array = row.keys()
		ks.sort()
		var want := keys.duplicate()
		want.sort()
		check(ks == want, "%s has exactly the nine keys" % ev)
		check(row["bus"] in ["SFX", "UI"], "%s bus" % ev)
		check(not (row["bus"] == "UI" and bool(row["placed"])), "%s: a UI row is not placed" % ev)
		check(int(row["poly"]) >= 1 and int(row["poly"]) <= 4 and int(row["cooldown_ms"]) >= 0 and float(row["db"]) <= 0.0, "%s poly, cooldown, db" % ev)
		check(float(row["jitter"]) >= 0.0 and float(row["jitter"]) <= 0.12 and float(row["pitch"]) >= 0.5 and float(row["pitch"]) <= 2.0, "%s jitter and pitch" % ev)
		for role in row["streams"]:
			var in_table := AssetTable.has("audio", role)
			check(in_table != SoundSynth.has(role), "%s: %s is a file or a recipe, exactly one" % [ev, role])
			check(not SoundSynth.is_loop(role), "%s: %s is not a loop" % [ev, role])
	for table in [SoundData.HIT_EVENTS, SoundData.SHOT_EVENTS, SoundData.PROJECTILE_EVENTS, SoundData.UI_EVENTS]:
		for k in table:
			check(SoundData.EVENTS.has(table[k]), "%s -> %s is a row" % [k, table[k]])
	for role in SoundData.LOOPS:
		var l: Dictionary = SoundData.LOOPS[role]
		check(SoundSynth.is_loop(role) and l.has("db") and l.has("bus") and l.has("fade"), "%s is a loop recipe with db, bus, fade" % role)
	for z in DowntownRegion.REGION["zones"]:
		var id := String(z["id"]) if z is Dictionary else String(z)
		check(SoundData.LOOPS.has(SoundData.bed_for(id, false)), "zone %s has a bed" % id)
	for id in DowntownRegion.interiors():
		check(SoundData.LOOPS.has(SoundData.bed_for(id, true)), "interior %s has a bed" % id)
	check(SoundData.LOOPS.has(SoundData.bed_for("", false)), "the slice street has a bed")
	check(AssetTable.roles("audio").size() == 15, "fifteen sound files (%d)" % AssetTable.roles("audio").size())
	for role in AssetTable.roles("audio"):
		var s := AssetTable.stream(role)
		check(s is AudioStream and s.get_length() > 0.0 and s.get_length() <= 1.5, "%s loads, 0 to 1.5 s (%s)" % [role, s.get_length() if s != null else -1.0])
	check(AssetTable.stream("sfx.no_such_role") == null, "an unknown role is null")


func test_synth_is_deterministic() -> void:
	for role in ["amb.rain", "sfx.clue", "sfx.katana_swing"]:
		var a := SoundSynth.samples(role)
		var b := SoundSynth.samples(role)
		check(a == b, "%s: the same floats twice" % role)
		var r: Dictionary = SoundSynth.RECIPES[role]
		var w := SoundSynth.to_wav(SoundSynth.samples(role), int(r["rate"]), bool(r["loop"]))
		check(hash(SoundSynth.build(role).data) == hash(w.data), "%s: the cached build is the uncached one" % role)
	check(SoundSynth.samples("amb.rain") != SoundSynth.samples("amb.rain_in"), "two noise roles differ")


func test_synth_shape() -> void:
	for role in SoundSynth.RECIPES:
		var r: Dictionary = SoundSynth.RECIPES[role]
		var s := SoundSynth.samples(role)
		var n := roundi(float(r["seconds"]) * int(r["rate"]))
		check(s.size() == n, "%s: %d samples" % [role, n])
		var peak := 0.0
		var mean := 0.0
		for v in s:
			peak = maxf(peak, absf(v))
			mean += v
		mean /= float(s.size())
		check(peak >= 0.5 and peak <= 0.9, "%s: peak %.3f" % [role, peak])
		check(absf(mean) < 0.01, "%s: mean %.4f" % [role, mean])
		var w := SoundSynth.build(role)
		check(w.format == AudioStreamWAV.FORMAT_16_BITS and not w.stereo and w.mix_rate == int(r["rate"]) and w.data.size() == 2 * n, "%s: 16-bit mono at its rate" % role)
		if not bool(r["loop"]):
			check(float(r["seconds"]) <= 1.5 and r.has("env"), "%s: a one-shot of at most 1.5 s with env" % role)
			check(absf(s[0]) < 0.02 and absf(s[n - 1]) < 0.02, "%s: starts and ends at rest (%.3f, %.3f)" % [role, s[0], s[n - 1]])
	check(SoundSynth.seconds_total() <= 45.0, "at most 45 s generated (%.2f)" % SoundSynth.seconds_total())


func test_synth_loops_are_seamless() -> void:
	for role in SoundSynth.RECIPES:
		var r: Dictionary = SoundSynth.RECIPES[role]
		if not bool(r["loop"]):
			continue
		var sec := float(r["seconds"])
		check(sec >= 2.0 and sec <= 6.0 and not r.has("env"), "%s: 2 to 6 s, no env" % role)
		var s := SoundSynth.samples(role)
		var n := s.size()
		var step := 0.0
		for i in range(1, n):
			step = maxf(step, absf(s[i] - s[i - 1]))
		check(absf(s[n - 1] - s[0]) <= 1.5 * step, "%s: the seam (%.4f) is no bigger than a step (%.4f)" % [role, absf(s[n - 1] - s[0]), step])
		var w := SoundSynth.build(role)
		check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_end == n and w.loop_begin == 0, "%s: loops forward over every sample" % role)
		for layer in r["layers"]:
			check(not layer.has("to"), "%s: no glide in a loop" % role)
			for hz in ([layer["hz"]] if layer.has("hz") else []) + ([layer["trem"][0]] if layer.has("trem") else []):
				var snapped := SoundSynth._snap(float(hz), sec)
				check(is_equal_approx(snapped * sec, roundf(snapped * sec)), "%s: %.2f Hz is whole over the loop" % [role, hz])


func test_sound_place() -> void:
	var z := SoundMix.place(Vector2.ZERO)
	check(z["audible"] and is_zero_approx(float(z["pan"])) and is_zero_approx(float(z["db"])) and int(z["lane"]) == 2, "zero offset: centre, full level (%s)" % [z])
	var r := SoundMix.place(Vector2(6, -6), 45.0)
	var l := SoundMix.place(Vector2(-6, 6), 45.0)
	check(float(r["pan"]) > 0.0 and int(r["lane"]) >= 3, "(6, -6) pans right (%s)" % [r])
	check(is_equal_approx(float(l["pan"]), -float(r["pan"])) and int(l["lane"]) == 4 - int(r["lane"]), "(-6, 6) mirrors it (%s)" % [l])
	check(is_zero_approx(float(SoundMix.place(Vector2(-6, -6), 45.0)["pan"])), "straight up the screen has no pan")
	var last := 1.0
	var ok := true
	for i in 60:
		var p := SoundMix.place(Vector2(i * 0.5, i * 0.3))
		ok = ok and float(p["pan"]) >= -1.0 and float(p["pan"]) <= 1.0 and float(p["db"]) <= 0.0 and float(p["db"]) <= last + 0.0001
		last = float(p["db"])
	check(ok, "pan stays in -1..1, db never rises with distance and never passes 0")
	check(not SoundMix.place(Vector2(SoundData.EARSHOT + 1.0, 0.0))["audible"], "past earshot is not audible")


func test_voice_ledger_limits() -> void:
	var m := SoundMix.new()
	for i in SoundData.VOICES:
		var row := {"poly": 1, "cooldown_ms": 0, "prio": 5}
		check(m.claim("ev%d" % i, row, 0, 1000 + i * 10) == i, "claim %d gets voice %d" % [i, i])
	check(m.busy(0) == 16, "sixteen busy")
	check(m.claim("late", {"poly": 1, "cooldown_ms": 0, "prio": 5}, 0, 100) == -1, "a 17th of equal prio is refused")
	check(m.claim("low", {"poly": 1, "cooldown_ms": 0, "prio": 1}, 0, 100) == -1, "a 17th of lower prio is refused")
	m.reset()
	for i in SoundData.VOICES:
		m.claim("ev%d" % i, {"poly": 1, "cooldown_ms": 0, "prio": 3 if i == 5 or i == 9 else 6}, i, 1000)
	check(m.claim("loud", {"poly": 1, "cooldown_ms": 0, "prio": 9}, 20, 100) == 5, "a higher prio takes the lowest prio, oldest voice")
	check(m.busy(5000) == 0, "after the longest end nothing is busy")
	check(m.claim("again", {"poly": 1, "cooldown_ms": 0, "prio": 1}, 5000, 10) == 0, "and a claim gets voice 0")


func test_voice_ledger_swarm() -> void:
	var row: Dictionary = SoundData.EVENTS["enemy.down"]
	var m := SoundMix.new()
	var got := 0
	for i in 9:
		if m.claim("enemy.down", row, 100, 1000) >= 0:
			got += 1
	check(got == 1, "nine on one ms start one (%d)" % got)
	m.reset()
	var most := 0
	for i in 9:
		m.claim("enemy.down", row, i * 90, 1000)
		most = maxi(most, m.holders("enemy.down", i * 90))
	check(most <= int(row["poly"]), "spaced claims never hold more than poly (%d)" % most)
	check(m.claim("hit.katana", SoundData.EVENTS["hit.katana"], 800, 300) >= 0, "another event is not held back")


func test_variation_is_hash_driven() -> void:
	var row: Dictionary = SoundData.EVENTS["pickup.drop"]
	check(SoundMix.variation("pickup.drop", row, 7) == SoundMix.variation("pickup.drop", row, 7), "same (event, n), same result")
	var seen := {}
	var ok := true
	for n in 64:
		var v := SoundMix.variation("pickup.drop", row, n)
		seen[int(v["variant"])] = true
		ok = ok and absf(float(v["pitch"]) - 1.0) <= float(row["jitter"]) + 0.00001
	check(ok, "pitch stays inside pitch * (1 +- jitter)")
	check(seen.size() == row["streams"].size(), "every variant appears over 64 plays (%d)" % seen.size())
	var flat: Dictionary = SoundData.EVENTS["story.accuse"]
	check(is_equal_approx(float(SoundMix.variation("story.accuse", flat, 3)["pitch"]), float(flat["pitch"])), "a zero-jitter row keeps its pitch")


func test_loop_targets() -> void:
	for z in ["precinct_row", "helix_plaza", "neon_arcade", "the_stacks", "canal_edge"]:
		var t := SoundMix.loop_targets(_audio_ctx(z, {"wet": 0.6}))
		check(is_equal_approx(float(t.get(SoundData.BEDS[z], 0.0)), 1.0) and is_equal_approx(float(t.get("amb.rain", 0.0)), 0.6), "%s: its bed and the rain (%s)" % [z, t])
	check(SoundMix.loop_targets(_audio_ctx("")).has("amb.row"), "the slice street: the Row's bed")
	check(SoundMix.loop_targets(_audio_ctx("nowhere")).has("amb.row"), "an unknown zone: the Row's bed")
	var drone := [Vector2(6, 0)]
	var inside := SoundMix.loop_targets(_audio_ctx("clay_office", {"inside": true, "wet": 0.8, "drones": drone}))
	check(inside.has("amb.room") and is_equal_approx(float(inside.get("amb.rain_in", 0.0)), 0.8 * SoundData.RAIN_INSIDE)
		and not inside.has("amb.rain") and not inside.has("amb.gate"), "inside: room tone, muffled rain, no Gate (%s)" % [inside])
	check(not SoundMix.loop_targets(_audio_ctx("precinct_row", {"wet": 0.0})).has("amb.rain"), "dry: no rain")
	var near := SoundMix.loop_targets(_audio_ctx("the_stacks", {"drones": drone}))
	check(is_equal_approx(float(near.get("amb.gate", 0.0)), 0.75), "a Gate 6 tiles off drones at 0.75 (%s)" % [near])
	check(not SoundMix.loop_targets(_audio_ctx("the_stacks", {"drones": [Vector2(SoundData.DRONE_RADIUS + 1.0, 0)]})).has("amb.gate"), "past the radius: no drone")
	check(SoundMix.loop_targets(_audio_ctx("precinct_row", {"katana": true})).has("loop.katana_hum"), "the katana hums")


func test_director_crossfades() -> void:
	var d := _quiet_director()
	d.bind(null)
	d.sync(1.0 / 60.0, _audio_ctx("precinct_row"))
	check(is_equal_approx(float(d.loops["amb.row"]["gain"]), 1.0), "the first sync snaps the Row's bed in")
	var most := d.loops.size()
	for i in 45:
		d.sync(1.0 / 60.0, _audio_ctx("neon_arcade"))
		most = maxi(most, d.loops.size())
	check(absf(float(d.loops["amb.row"]["gain"]) - 0.5) < 0.05 and absf(float(d.loops["amb.arcade"]["gain"]) - 0.5) < 0.05, "after 0.75 s both beds near half (%s)" % [d.loops])
	for i in 46:
		d.sync(1.0 / 60.0, _audio_ctx("neon_arcade"))
		most = maxi(most, d.loops.size())
	check(not d.loops.has("amb.row") and is_equal_approx(float(d.loops["amb.arcade"]["gain"]), 1.0), "after 1.5 s only the Arcade (%s)" % [d.loops])
	for i in 91:
		d.sync(1.0 / 60.0, _audio_ctx("clay_office", {"inside": true}))
		most = maxi(most, d.loops.size())
	check(not d.loops.has("amb.rain") and d.loops.has("amb.rain_in") and d.loops.has("amb.room"), "inside: rain swapped for muffled rain (%s)" % [d.loops])
	check(most <= SoundData.LOOP_LAYERS, "never more than %d layers (%d)" % [SoundData.LOOP_LAYERS, most])
	d.free()


func test_director_wires_combat() -> void:
	var w := make_world()
	var c: CombatSystem = w["combat"]
	var d := _quiet_director()
	d.bind(c)
	d.sync(1.0 / 60.0, _audio_ctx())
	var p: Vector2 = c.player["pos"]
	c.enemies[0]["pos"] = p + Vector2(1, 1)
	var cases := [
		[func(): c.hit_landed.emit(p, Vector2.RIGHT, "pulse", false), "hit.pulse"],
		[func(): c.hit_landed.emit(p, Vector2.RIGHT, "katana", false), "hit.katana"],
		[func(): c.hit_landed.emit(p, Vector2.RIGHT, "enemy_melee", false), "hit.clay"],
		[func(): c.shot_fired.emit("player"), "shot.player"],
		[func(): c.projectile_ended.emit(p, Vector2.RIGHT, "wall"), "wall.shot"],
		[func(): c.enemy_defeated.emit(String(c.enemies[0]["id"]), 1, 1), "enemy.down"],
		[func(): c.pickup_dropped.emit("pk", "health_small", p), "pickup.drop"],
		[func(): c.pickup_collected.emit("pk", "health_small", p, 5.0), "pickup.collect"],
		[func(): c.player_died.emit(), "clay.down"],
		[func(): c.boss_started.emit("w"), "boss.start"],
		[func(): c.boss_phase_changed.emit(2, 1), "boss.phase"],
		[func(): c.boss_ended.emit("w", true), "boss.end"],
	]
	for pair in cases:
		d.ledger.reset()
		d.log.clear()
		pair[0].call()
		check(_logged(d) == [pair[1]], "%s is logged (%s)" % [pair[1], _logged(d)])
	d.ledger.reset()
	d.log.clear()
	c.projectile_ended.emit(p, Vector2.RIGHT, "expired")
	c.hit_landed.emit(p + Vector2(40, 0), Vector2.RIGHT, "pulse", false)
	c.boss_ended.emit("w", false)
	check(d.log.is_empty(), "an expired shot, a far hit and a lost boss fight log nothing (%s)" % [_logged(d)])
	var bruiser: Dictionary = {}
	var sniper: Dictionary = {}
	for e in c.enemies:
		if e["role"] == "bruiser" and bruiser.is_empty():
			bruiser = e
		elif e["role"] == "sniper" and sniper.is_empty():
			sniper = e
	bruiser["pos"] = p + Vector2(2, 0)
	sniper["pos"] = p + Vector2(-3, 0)
	d.sync(1.0 / 60.0, _audio_ctx())
	d.log.clear()
	bruiser["state"] = "windup"
	d.sync(0.2, _audio_ctx())
	check(_logged(d) == ["state.windup.melee"], "a Bruiser's wind-up (%s)" % [_logged(d)])
	d.log.clear()
	d.sync(0.2, _audio_ctx())
	check(d.log.is_empty(), "and not again")
	sniper["state"] = "windup"
	d.sync(0.2, _audio_ctx())
	check(_logged(d) == ["state.windup.ranged"], "a Sniper's wind-up (%s)" % [_logged(d)])
	d.log.clear()
	c.player["dash_frames"] = 5
	d.sync(0.2, _audio_ctx())
	check(_logged(d) == ["clay.dash"], "a dash (%s)" % [_logged(d)])
	d.log.clear()
	c.player["weapon"] = "pulse" if String(c.player["weapon"]) == "katana" else "katana"
	d.sync(0.2, _audio_ctx())
	check(_logged(d) == ["clay.swap"], "a swap (%s)" % [_logged(d)])
	d.log.clear()
	c.player["action"] = {"verb": "katana", "frame": 0, "dir": Vector2.RIGHT, "hit_ids": []}
	d.sync(0.2, _audio_ctx())
	check(_logged(d) == ["verb.katana"], "a new katana swing (%s)" % [_logged(d)])
	d.log.clear()
	c.player["dash_frames"] = 0
	d.bind(c)
	c.player["dash_frames"] = 4
	bruiser["state"] = "recover"
	d.sync(0.2, _audio_ctx("precinct_row", {"screen": "board", "drones": [p]}))
	check(d.log.is_empty(), "the first sync after a second bind logs nothing (%s)" % [_logged(d)])
	c.enemy_defeated.emit(String(bruiser["id"]), 1, 1)
	check(_logged(d) == ["enemy.down"], "the old connections were dropped: one sound, not two (%s)" % [_logged(d)])
	# A combat without the optional signals binds without an error.
	var stub_script := GDScript.new()
	stub_script.source_code = "extends RefCounted\nsignal hit_landed(pos, dir, kind, lethal)\nvar player := {\"pos\": Vector2.ZERO}\nvar enemies := []\nvar projectiles := []\n"
	stub_script.reload()
	var stub = stub_script.new()
	d.bind(stub)
	d.sync(0.1, _audio_ctx())
	check(d._bound.size() == 1, "only the stub's one signal is connected (%d)" % d._bound.size())
	d.bind(null)
	d.free()
	w["story"].free()


func test_director_story_and_screens() -> void:
	var d := _quiet_director()
	var story := StoryDirector.new()
	d.watch_story(story)
	story.evidence_collected.emit("e1")
	story.emit_signal("lie_caught", "kade", "c1")  # a test stands in for find_clue (the only emitter in play)
	story.beat_changed.emit(3)
	story.theory_checked.emit({"holds": true})
	story.theory_checked.emit({"holds": false})
	story.accusation_made.emit({})
	check(_logged(d) == ["story.clue", "story.lie", "story.beat", "story.theory_holds", "story.theory_fails", "story.accuse"], "story stings (%s)" % [_logged(d)])
	d.log.clear()
	d.sync(0.5, _audio_ctx())
	d.sync(0.5, _audio_ctx("precinct_row", {"screen": "board"}))
	d.sync(0.5, _audio_ctx("precinct_row", {"screen": "dialogue"}))
	d.sync(0.5, _audio_ctx("precinct_row", {"screen": ""}))
	check(_logged(d) == ["ui.open", "ui.close"], "a screen opens and closes (%s)" % [_logged(d)])
	d.log.clear()
	d.sync(0.5, _audio_ctx("the_stacks", {"drones": [Vector2(5, 5)]}))
	d.sync(6.0, _audio_ctx("the_stacks", {"drones": [Vector2(5, 5)]}))
	check(_logged(d) == ["story.gate"], "a Gate opening tears once (%s)" % [_logged(d)])
	d.log.clear()
	d.snap()
	story.beat_changed.emit(4)
	d.sync(0.5, _audio_ctx("the_stacks", {"drones": [Vector2(5, 5), Vector2(9, 9)]}))
	check(d.log.is_empty(), "a snap is not news: no sting, no tear (%s)" % [_logged(d)])
	story.free()
	d.free()


func test_panels_emit_feedback() -> void:
	var panels: Array = []
	var cp := CasePanel.new()
	cp.show_panel({"title": "T", "rows": ["a", "b", "c"], "hints": []})
	panels.append(cp)
	panels.append(_title_open({}))
	var acc := AccusationScreen.new()
	var story := _bound_story()
	_story_at_finale(story)
	var names := {}
	for id in CaseData.SUSPECTS:
		names[id] = id
	acc.open(story.case, story.state, names, 1.0)
	panels.append(acc)
	var sm := SettingsMenu.new()
	sm.open({})
	panels.append(sm)
	var pm := PauseMenu.new()
	pm.open({})
	panels.append(pm)
	for panel in panels:
		for pair in [["up", "move"], ["accept", "accept"], ["cancel", "cancel"], ["right", "move"]]:
			if panel is AccusationScreen and pair[0] != "up":
				acc.open(story.case, story.state, names, 1.0)
			if panel is TitleScreen and pair[0] == "accept":
				continue  # the title's accept opens other modes; covered by "cancel" and "right"
			var got: Array = []
			var f := func(k: String) -> void: got.append(k)
			panel.feedback.connect(f)
			panel.handle_action(pair[0])
			panel.feedback.disconnect(f)
			check(got == [pair[1]], "%s: %s gives one %s (%s)" % [panel.get_class() if panel.get_script() == null else panel.get_script().get_global_name(), pair[0], pair[1], got])
	var d := _quiet_director()
	d.watch_panel(cp)
	cp.handle_action("up")
	check(_logged(d) == ["ui.move"], "a watched panel ticks (%s)" % [_logged(d)])
	d.free()
	for panel in panels:
		panel.free()
	story.free()


func test_settings_volume_roundtrip() -> void:
	var path := "user://test_settings_volume.json"
	_remove(path)
	var s := SettingsStore.new()
	s.path = path
	s.load_settings()
	check(int(s.get_value("volume_master")) == 8 and int(s.get_value("volume_sfx")) == 8 and int(s.get_value("volume_ambience")) == 8, "defaults are 8")
	s.set_value("volume_sfx", 3)
	var s2 := SettingsStore.new()
	s2.path = path
	s2.load_settings()
	check(int(s2.get_value("volume_sfx")) == 3, "a volume survives a new store")
	s2.set_value("volume_master", 99)
	check(int(s2.get_value("volume_master")) == 10, "99 stores 10")
	s2.set_value("volume_master", -4)
	check(int(s2.get_value("volume_master")) == 0, "-4 stores 0")
	s2.set_value("volume_ambience", 2.5)
	s2.set_value("volume_ambience", "loud")
	check(int(s2.get_value("volume_ambience")) == 8, "2.5 and \"loud\" are ignored")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"settings_version": 1, "quality": "pc"}))
	f.close()
	var s3 := SettingsStore.new()
	s3.path = path
	s3.load_settings()
	check(int(s3.get_value("volume_sfx")) == 8, "a file without the keys loads 8")
	var w := make_world()
	var payload := SaveStore.pack(SEED, w["story"].generation_version, "new", 10, SaveStore.DEFAULT_ZONE,
		w["combat"].to_save(), w["story"].to_save(), {"turn": 0, "accum": 0.0, "districts": {}})
	check(not JSON.stringify(payload).contains("volume"), "a save holds no volume")
	var r := BotRunner.run_headless(SEED)
	check(not JSON.stringify(r.get("replay", {})).contains("volume"), "a replay holds no volume")
	w["story"].free()
	_remove(path)
	s.free()
	s2.free()
	s3.free()


func test_settings_volume_rows() -> void:
	var ri := SettingsMenu.ROWS.find("reduced_motion")
	var li := SettingsMenu.ROWS.find("controls")
	for id in ["volume_master", "volume_sfx", "volume_ambience"]:
		var i := SettingsMenu.ROWS.find(id)
		check(i > ri and i < li and SettingsMenu.VALUE_ROWS.has(id), "%s sits between the other values and Controls" % id)
	check(SettingsMenu.row_label("volume_master", {"volume_master": 8}) == "Master volume   < 8 >", "master label")
	check(SettingsMenu.row_label("volume_sfx", {"volume_sfx": 8}) == "Effects volume   < 8 >", "effects label")
	check(SettingsMenu.row_label("volume_ambience", {"volume_ambience": 0}) == "Ambience volume   < Off >", "step 0 reads Off")
	var m := SettingsMenu.new()
	var got: Array = []
	m.setting_changed.connect(func(k, v): got.append([k, v]))
	m.open({"volume_sfx": 8}, 1.0, "volume_sfx")
	check(m.row_id() == "volume_sfx", "opens on the row")
	m.handle_action("right")
	check(got == [["volume_sfx", 9]], "right at 8: 9 (%s)" % [got])
	got.clear()
	m.handle_action("accept")
	check(got == [["volume_sfx", 10]], "accept steps up (%s)" % [got])
	got.clear()
	m.handle_action("right")
	m.handle_action("accept")
	check(got.is_empty(), "at 10 right and accept emit nothing")
	m.open({"volume_sfx": 0}, 1.0, "volume_sfx")
	m.handle_action("left")
	check(got.is_empty(), "at 0 left emits nothing")
	m.free()


func test_volume_buses() -> void:
	check(SoundData.step_db(0) <= -60.0 and is_zero_approx(SoundData.step_db(10)), "0 is silence, 10 is 0 dB")
	var ok := true
	for i in range(1, 11):
		ok = ok and SoundData.step_db(i) > SoundData.step_db(i - 1)
	check(ok, "every step is louder")
	AudioDirector.ensure_buses()
	var count := AudioServer.bus_count
	AudioDirector.ensure_buses()
	check(AudioServer.bus_count == count, "ensure_buses twice adds nothing (%d)" % count)
	for lane in SoundData.LANES:
		var idx := AudioServer.get_bus_index(String(lane[0]))
		check(idx >= 0, "%s exists" % lane[0])
		if String(lane[0]) == "SFX":
			continue
		check(AudioServer.get_bus_send(idx) == &"SFX" and AudioServer.get_bus_effect_count(idx) == 1
			and is_equal_approx((AudioServer.get_bus_effect(idx, 0) as AudioEffectPanner).pan, float(lane[1])), "%s sends to SFX with its pan" % lane[0])
	var d := _quiet_director()
	d.set_volumes(10, 5, 0)
	var bus := func(n: String) -> int: return AudioServer.get_bus_index(n)
	check(is_zero_approx(AudioServer.get_bus_volume_db(bus.call("Master"))), "Master at 0 dB")
	check(is_equal_approx(AudioServer.get_bus_volume_db(bus.call("SFX")), SoundData.step_db(5)) and is_equal_approx(AudioServer.get_bus_volume_db(bus.call("UI")), SoundData.step_db(5)), "SFX and UI at step 5")
	check(AudioServer.is_bus_mute(bus.call("Ambience")), "Ambience muted at 0")
	d.set_volumes(99, -3, 8)
	check(is_zero_approx(AudioServer.get_bus_volume_db(bus.call("Master"))) and AudioServer.is_bus_mute(bus.call("SFX")) and not AudioServer.is_bus_mute(bus.call("Ambience")), "out of range values clamp")
	d.set_volumes(8, 8, 8)
	d.free()


# --- M4-10: the city map ---------------------------------------------------------

func _m410_near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= 1.5 / 255.0 and absf(a.g - b.g) <= 1.5 / 255.0 and absf(a.b - b.b) <= 1.5 / 255.0


func _m410_info(story: StoryDirector, hints: bool, looks: Dictionary = {}, space: String = "", pos: Vector2 = Vector2(22.5, 82.5)) -> Dictionary:
	return {"beat": story.state.beat, "looks": looks, "rooms": DowntownRegion.interiors().keys(), "space": space, "pos": pos,
		"rows": story.world.people_rows(story.case, story.state),
		"wanted": Quests.people_wanted(story.quest_slate, story.quests, story.quests_offered()),
		"points": story.world.points(story.case, story.state), "clues": story.case.get("clues", []), "hints": hints}


func test_map_text_table() -> void:
	var t := CaseText.load_table(CaseText.MAP_PATH)
	var keys: Array = t.keys()
	var want: Array = CityMap.WORD_KEYS.duplicate()
	keys.sort()
	want.sort()
	check(keys == want, "map.json has exactly the word keys (%s)" % [keys])
	for k in CityMap.WORD_KEYS:
		var w := CaseText.map_word(k)
		check(w != "" and w.length() <= 12, "%s is a word of at most 12 characters (%s)" % [k, w])
	check(CaseText.map_word("nope") == "", "an unknown key gives empty")
	for look in CityData.LOOKS:
		if look != "":
			check(t.has(look), "the look %s has a word" % look)


func test_city_map_base_image() -> void:
	var r := Region.downtown()
	var img := CityMap.base_image(r)
	check(img.get_width() == 160 and img.get_height() == 120, "160x120 (%dx%d)" % [img.get_width(), img.get_height()])
	for zid in r.zone_ids():
		var g := CityMap.cell_color(r, zid, "ground")
		var b := CityMap.cell_color(r, zid, "blocked")
		var wc := CityMap.cell_color(r, zid, "water")
		check(not g.is_equal_approx(b) and not g.is_equal_approx(wc) and not b.is_equal_approx(wc), "%s: ground, blocked and water differ" % zid)
		for name in r.landmark_names(zid):
			var cell: Vector2i = r.landmark(name)["cell"]
			check(_m410_near(img.get_pixelv(cell), g), "%s: the landmark %s stands on ground" % [zid, name])
		var rows: Array = r.layout(zid).get("buildings", [])
		if not rows.is_empty():
			var c := Vector2i(int(rows[0][0]), int(rows[0][1]))
			check(_m410_near(img.get_pixelv(c), b), "%s: the first building cell is blocked" % zid)
	var wrow: Array = r.layout("canal_edge")["water"][0]
	check(_m410_near(img.get_pixel(int(wrow[0]), int(wrow[1])), CityMap.cell_color(r, "canal_edge", "water")), "the canal is water")
	check(_m410_near(img.get_pixel(10, 50), CityMap.cell_color(r, r.zone_at(Vector2i(10, 50)), "blocked")), "the Overline is blocked")
	check(_m410_near(img.get_pixel(31, 50), CityMap.cell_color(r, r.zone_at(Vector2i(31, 50)), "ground")), "a gate cell is a gap")
	check(CityMap.base_image(Region.downtown(1)).get_data() == CityMap.base_image(Region.downtown(13)).get_data(), "the beat does not change the picture")


func test_city_map_zones_follow_the_beat() -> void:
	var r := Region.downtown()
	var first := CityMap.zones(r, 1, {})
	for beat in range(1, BeatSheet.COUNT + 1):
		var z := CityMap.zones(r, beat, {})
		var ids: Array = []
		var ok := true
		for i in z.size():
			var e: Dictionary = z[i]
			ids.append(e["id"])
			ok = ok and e["name"] == r.zone_name(e["id"]) and e["name"] == first[i]["name"]
			ok = ok and e["open"] == BeatSheet.is_open(e["id"], beat) and (e["word"] == "Closed") == (not e["open"])
		check(ids == r.zone_ids() and ok, "beat %d: five zones, names, open and Closed agree" % beat)
		var g := CityMap.gates(r, beat)
		var gok := g.size() == 6
		for e in g:
			gok = gok and e["open"] == Region.gate_open_at(r.gate(e["id"]), beat) and e["rect"] == r.gate(e["id"])["cells"]
		check(gok, "beat %d: the six gates follow gate_open_at" % beat)
		var want: Array = []
		for zid in r.zone_ids():
			if BeatSheet.is_open(zid, beat):
				want.append_array(r.landmark_names(zid))
		var got: Array = []
		var nok := true
		for l in CityMap.landmarks(r, beat):
			got.append(l["id"])
			nok = nok and l["name"] == CaseText.place_name(l["id"], l["zone"])
		check(got == want and nok, "beat %d: the landmarks of open zones, named as the UI names them" % beat)
	var b1 := CityMap.landmarks(r, 1)
	var all_row := true
	for l in b1:
		all_row = all_row and l["zone"] == "precinct_row"
	check(b1.size() == 4 and all_row, "beat 1: four landmarks, all on the Row (%d)" % b1.size())
	var in_plaza := false
	for l in CityMap.landmarks(r, 11):
		in_plaza = in_plaza or l["zone"] == "helix_plaza"
	check(not in_plaza, "beat 11: none on the Plaza")
	check(CityMap.zones(r, 0, {}) == CityMap.zones(r, 1, {}) and CityMap.zones(r, 99, {}) == CityMap.zones(r, 15, {}), "beat 0 and 99 clamp")
	check(CityMap.landmarks(r, 0) == b1 and CityMap.gates(r, 99) == CityMap.gates(r, 15), "clamped everywhere")


func test_city_map_look_words() -> void:
	var r := Region.downtown()
	var looks := {"precinct_row": "fallen", "helix_plaza": "hopeful", "neon_arcade": "afraid", "the_stacks": "fallen"}
	var words := {}
	for e in CityMap.zones(r, 6, looks):
		words[e["id"]] = e["word"]
	check(words["precinct_row"] == "Lost" and words["helix_plaza"] == "Hopeful" and words["neon_arcade"] == "Afraid", "the three look words (%s)" % [words])
	check(words["the_stacks"] == "Closed" and words["canal_edge"] == "Closed", "closed wins")
	for e in CityMap.zones(r, 6, {"precinct_row": "nope", "helix_plaza": ""}):
		if e["id"] in ["precinct_row", "helix_plaza"]:
			check(e["word"] == "", "%s: an unknown or steady look has no word" % e["id"])


func test_city_map_doors() -> void:
	var r := Region.downtown()
	var rooms: Array = DowntownRegion.interiors().keys()
	var ids := func(beat: int, rm: Array) -> Array:
		var out: Array = []
		for d in CityMap.doors(r, beat, rm):
			out.append(d["id"])
		return out
	check(ids.call(1, rooms) == ["clay_office"], "beat 1: the precinct only")
	check(not CityMap.doors(r, 1, rooms)[0]["label"], "its landmark already says it")
	check(ids.call(6, rooms) == ["clay_office", "paper_lantern"], "beat 6: the Lantern too")
	check(not CityMap.doors(r, 6, rooms)[1]["label"], "the Lantern needs no label")
	check(not ids.call(13, rooms).has("sublevel_seven"), "beat 13: no Sublevel Seven")
	var s7 := {}
	for d in CityMap.doors(r, 14, rooms):
		if d["id"] == "sublevel_seven":
			s7 = d
	check(not s7.is_empty() and s7["name"] == "Sublevel Seven" and s7["label"], "beat 14: Sublevel Seven, labelled (%s)" % [s7])
	var none := true
	for beat in range(1, 16):
		none = none and CityMap.doors(r, beat, []).is_empty()
	check(none, "no rooms: no doors")
	for d in CityMap.doors(r, 14, rooms):
		var want := {}
		for row in DowntownRegion.REGION["doors"]:
			if row["id"] == d["id"]:
				want = row
		check(d["cell"] == want.get("cell", CityMap.NONE), "%s at its door cell" % d["id"])


func test_city_map_clay_in_a_room_is_at_the_door() -> void:
	var r := Region.downtown()
	var c := CityMap.clay(r, "", Vector2(22.5, 82.5))
	check(c.get("cell") == Vector2i(22, 82) and c.get("zone") == "precinct_row", "on the street: his cell (%s)" % [c])
	var lan := CityMap.clay(r, "paper_lantern", Vector2(3.5, 4.5))
	check(lan.get("cell") == r.door("paper_lantern")["cell"] and lan.get("zone") == "neon_arcade", "in the Lantern: at its door (%s)" % [lan])
	for room in ["clay_office", "sublevel_seven"]:
		var e := CityMap.clay(r, room, Vector2(2.5, 2.5))
		check(e.get("cell") == r.door(room)["cell"] and e.get("zone") == r.door(room)["zone"], "%s: at its door" % room)
	check(CityMap.clay(r, "no_such_room", Vector2(1, 1)).is_empty(), "an unknown room: nowhere")
	check(CityMap.street_cell(r, "no_such_room", Vector2i(1, 1)) == CityMap.NONE, "street_cell: NONE")


func test_city_map_people_marks() -> void:
	var r := Region.downtown()
	var rows := [{"person": "seo", "space": "", "cell": Vector2i(66, 85)}, {"person": "greaves", "space": "clay_office", "cell": Vector2i(11, 13)},
		{"person": "pim", "space": "", "cell": Vector2i(61, 57)}]
	var p := CityMap.people(r, rows, {"seo": "offer", "greaves": "step", "tam": "offer"})
	check(p.size() == 2, "two marks (%s)" % [p])
	if p.size() == 2:
		check(p[0]["person"] == "seo" and p[0]["cell"] == Vector2i(66, 85) and p[0]["kind"] == "offer", "Seo at her cell, asking")
		check(p[1]["person"] == "greaves" and p[1]["cell"] == r.door("clay_office")["cell"] and p[1]["kind"] == "step", "Greaves at the precinct door, a promise step")
	check(CityMap.people(r, rows, {}).is_empty(), "nobody wanted: no marks")
	var story := _bound_story()
	_story_played_to(story, 9)
	var wanted := Quests.people_wanted(story.quest_slate, story.quests, story.quests_offered())
	var ok := true
	for e in CityMap.people(r, story.world.people_rows(story.case, story.state), wanted):
		ok = ok and wanted.has(e["person"])
	check(ok, "every mark is someone people_wanted returns")
	story.free()


func test_city_map_leads_only_with_hints() -> void:
	var r := Region.downtown()
	var story := _bound_story()
	_story_played_to(story, 6)
	var pts := story.world.points(story.case, story.state)
	check(CityMap.leads(r, pts, story.case["clues"], false).is_empty(), "hints off: no leads")
	check(not CityMap.leads(r, pts, story.case["clues"], true).is_empty(), "hints on: leads")
	var v := CityMap.view(r, _m410_info(story, false))
	var has_lead_row := false
	for row in v["legend"]:
		has_lead_row = has_lead_row or row[0] == "lead"
	check(v["leads"].is_empty() and not has_lead_row, "a view with hints off has no ring and no Lead row")
	var vs := CityMap.view(r, _m410_info(story, true))
	has_lead_row = false
	for row in vs["legend"]:
		has_lead_row = has_lead_row or row[0] == "lead"
	check(not vs["leads"].is_empty() and has_lead_row, "with hints on: rings and a Lead row")
	for id in CombatData.DIFFICULTY:
		check(CaseHints.enabled(id) == (id == "story"), "%s: hints only on Story" % id)
	story.free()


func _m410_lead_cells(leads: Array) -> Dictionary:
	var out := {}
	for e in leads:
		out[e["cell"]] = int(e["count"])
	return out


func test_city_map_leads_are_available_required_clues() -> void:
	var r := Region.downtown()
	var story := _bound_story()
	var steps := 0
	var ok := true
	var count_ok := true
	var beat_ok := true
	var differs := false
	while steps < 200:
		var pts := story.world.points(story.case, story.state)
		var leads := CityMap.leads(r, pts, story.case["clues"], true)
		var want := {}
		var n := 0
		for pt in pts:
			var c := CaseState.clue(story.case, pt["clue"])
			if bool(c.get("required", false)) and story.state.is_available(story.case, c) and not story.state.found.has(c["id"]):
				want[CityMap.street_cell(r, pt["space"], pt["cell"])] = true
				n += 1
				beat_ok = beat_ok and int(c["beat"]) <= story.state.beat
		var got := _m410_lead_cells(leads)
		var total := 0
		for k in got:
			total += got[k]
		ok = ok and got.keys().size() == want.keys().size() and got.keys().all(func(k): return want.has(k))
		count_ok = count_ok and total == n
		var wrong := CityMap.leads(r, story.world.all_points(story.case), story.case["clues"], true)
		differs = differs or _m410_lead_cells(wrong) != got
		var avail := story.state.available(story.case)
		if avail.is_empty():
			break
		var before := got.duplicate()
		var pick: Dictionary = avail[0]
		var pick_pt := story.world.point(pick)
		check(story.find_clue(pick["id"]), "found %s" % pick["id"])
		if bool(pick.get("required", false)) and not pick_pt.is_empty():
			var cell := CityMap.street_cell(r, pick_pt["space"], pick_pt["cell"])
			var after := _m410_lead_cells(CityMap.leads(r, story.world.points(story.case, story.state), story.case["clues"], true))
			if before.get(cell, 0) == 1 and after.has(cell):
				# another required clue may have opened on the same cell with this find
				var shared := false
				for pt in story.world.points(story.case, story.state):
					var c2 := CaseState.clue(story.case, pt["clue"])
					shared = shared or (bool(c2.get("required", false)) and CityMap.street_cell(r, pt["space"], pt["cell"]) == cell)
				ok = ok and shared
		steps += 1
	check(steps > 20, "walked the case (%d finds, beat %d)" % [steps, story.state.beat])
	check(ok, "lead cells are exactly the available required clues' cells, and a found clue's ring goes")
	check(count_ok, "the counts add up to the clues")
	check(beat_ok, "no lead from a later beat")
	check(differs, "all_points would give other rings")
	story.free()


func test_city_map_never_reads_truth() -> void:
	var r := Region.downtown()
	var story := _bound_story()
	_story_played_to(story, 9)
	var info := _m410_info(story, true)
	var a := CityMap.view(r, info)
	var info2 := info.duplicate()
	info2["points"] = story.world.points({"clues": story.case["clues"]}, story.state)
	check(var_to_str(a) == var_to_str(CityMap.view(r, info2)), "a case with only its clues gives the same map")
	var text := var_to_str(a)
	var leak: Array = []
	for c in story.case["clues"]:
		if text.contains(String(c["id"])):
			leak.append(c["id"])
		for f in c.get("reveals", []) + c.get("requires", []):
			if text.contains(String(f)):
				leak.append(f)
	check(leak.is_empty(), "no clue id or fact on the map (%s)" % [leak])
	check(not text.contains("truth"), "no truth in the view")
	var src := FileAccess.get_file_as_string("res://engine/city_map.gd")
	check(src != "" and not src.contains("truth"), "city_map.gd never names it")
	story.free()


## Views at beats 1, 6, 10, 11 and 15: every zone fallen, marks of both kinds, hints on.
func _m410_views() -> Array:
	var r := Region.downtown()
	var out: Array = []
	var looks := {}
	for z in r.zone_ids():
		looks[z] = "fallen"
	for beat in [1, 6, 10, 11, 15]:
		var story := _bound_story()
		_story_played_to(story, beat)
		var info := _m410_info(story, true, looks)
		info["beat"] = beat
		var rows: Array = info["rows"]
		var wanted := {}
		for i in rows.size():
			wanted[rows[i]["person"]] = "offer" if i % 2 == 0 else "step"
		info["wanted"] = wanted
		out.append(CityMap.view(r, info))
		story.free()
	return out


func test_map_screen_fits_1280x800() -> void:
	var screen_room := Rect2(24, 24, 1232, 752)
	for sc in [0.8, 1.0, 1.5]:
		var lay := MapScreen.layout(Vector2i(160, 120), sc)
		check(int(lay["px"]) == 6, "six pixels a tile at %.1f" % sc)
		check(screen_room.encloses(lay["map"]) and screen_room.encloses(lay["side"]) and not (lay["map"] as Rect2).intersects(lay["side"]), "picture and column inside the screen and apart at %.1f (%s %s)" % [sc, lay["map"], lay["side"]])
	check(MapScreen.layout(Vector2i(160, 120), 1.0)["map"] == Rect2(24, 40, 960, 720) and MapScreen.layout(Vector2i(160, 120), 1.0)["side"] == Rect2(1000, 40, 256, 720), "the layout of the spec")
	var font := ThemeDB.fallback_font
	for view in _m410_views():
		for sc in [0.8, 1.0, 1.5]:
			var lay := MapScreen.layout(view["size"], sc)
			for pad in [true, false]:
				var total := 0.0
				var rows := MapScreen.side_rows(view, pad)
				for row in rows:
					var fs := roundi(int(row[1]) * sc)
					var w := font.get_string_size(String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					if row.size() > 2:
						w += MapScreen.legend_box(sc)
					check(w <= MapScreen.SIDE_W, "'%s' fits the column at %.1f (%.0f)" % [row[0], sc, w])
					total += font.get_height(fs) + MapScreen.ROW_GAP * sc
				check(total <= (lay["map"] as Rect2).size.y, "the column's rows fit its height at %.1f" % sc)
			var blocks := MapScreen.zone_blocks(view, lay, sc)
			for i in blocks.size():
				var z: Dictionary = view["zones"][i]
				var zr := Rect2((lay["map"] as Rect2).position + Vector2(z["rect"].position) * 6.0, Vector2(z["rect"].size) * 6.0)
				check(zr.encloses(blocks[i]["name_rect"]) and zr.encloses(blocks[i]["word_rect"]), "%s: its name block inside the zone at %.1f" % [z["id"], sc])


func test_map_labels_do_not_collide() -> void:
	for view in _m410_views():
		for sc in [0.8, 1.0, 1.5]:
			var lay := MapScreen.layout(view["size"], sc)
			var labels := MapScreen.place_labels(view, lay, sc)
			var want: int = view["landmarks"].size()
			for d in view["doors"]:
				if d["label"]:
					want += 1
			check(labels.size() == want, "one label per landmark and labelled door (%d of %d)" % [labels.size(), want])
			var blocks := MapScreen.zone_blocks(view, lay, sc)
			for i in labels.size():
				var a: Dictionary = labels[i]
				check(not a["crowded"], "%s is not crowded at %.1f" % [a["id"], sc])
				check((lay["map"] as Rect2).encloses(a["rect"]), "%s inside the picture" % a["id"])
				for j in range(i + 1, labels.size()):
					check(not (a["rect"] as Rect2).intersects(labels[j]["rect"]), "%s and %s apart at %.1f" % [a["id"], labels[j]["id"], sc])
				for b in blocks:
					check(not (a["rect"] as Rect2).intersects(b["name_rect"]) and not (a["rect"] as Rect2).intersects(b["word_rect"]), "%s clear of %s's name at %.1f" % [a["id"], b["id"], sc])


func test_map_screen_draws_what_it_is_handed() -> void:
	var r := Region.downtown()
	var story := _bound_story()
	_story_played_to(story, 6)
	var view := CityMap.view(r, _m410_info(story, true))
	var screen := MapScreen.new()
	get_root().add_child(screen)
	screen.set_base(CityMap.base_image(r))
	var closed := [0]
	var fb: Array = []
	screen.closed.connect(func() -> void: closed[0] += 1)
	screen.feedback.connect(func(k: String) -> void: fb.append(k))
	screen.open(view, 1.0)
	check(screen.is_open() and screen.shown() == view, "open shows the view it was handed")
	for a in ["accept", "up", "left"]:
		screen.handle_action(a)
	check(screen.is_open() and closed[0] == 0 and fb.is_empty(), "accept, up and left do nothing")
	screen.handle_action("cancel")
	check(not screen.is_open() and closed[0] == 1 and fb == ["cancel"], "cancel closes it, emits closed once and a cancel feedback")
	screen.open(view, 1.5)
	screen.close()
	check(not screen.is_open() and closed[0] == 1, "close() emits nothing")
	screen.open({"zones": [], "size": Vector2i(160, 120)}, 1.0)
	check(screen.is_open(), "a minimal view opens")
	screen.queue_free()
	story.free()


func test_map_action_registered() -> void:
	InputSetup.register()
	check(InputSetup.ACTIONS.has("map"), "map is an action")
	var key := false
	for ev in InputMap.action_get_events("map"):
		if ev is InputEventKey and ev.physical_keycode == KEY_M:
			key = true
	check(key, "M opens the map")
	check(_has_pad_button("map", JOY_BUTTON_RIGHT_SHOULDER), "RB opens the map")
	var shared: Array = []
	for action in InputSetup.ACTIONS:
		if action == "map":
			continue
		if _has_pad_button(action, JOY_BUTTON_RIGHT_SHOULDER):
			shared.append(action)
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and ev.physical_keycode == KEY_M:
				shared.append(action)
	check(shared.is_empty(), "RB and M are on no other action (%s)" % [shared])
	# M4-2 replaced Hud.hint_text(pad) with three prompts by context (unchanged here);
	# the map's button is named through action_label like every other.
	check(Hud.action_label("map", true) == "RB" and Hud.action_label("map", false) == "M", "the map's button is named (%s / %s)" % [Hud.action_label("map", true), Hud.action_label("map", false)])
	check(InputSetup.label_of("map") == "Map", "the Controls screen calls it Map")


func test_pause_map_row() -> void:
	check(PauseMenu.ITEMS.find("map") == PauseMenu.ITEMS.find("notebook") + 1, "Map directly after the Notebook (%s)" % [PauseMenu.ITEMS])
	check(PauseMenu.item_label("map", {}) == "Map", "its label")
	var m := PauseMenu.new()
	var got: Array = []
	m.map_requested.connect(func() -> void: got.append("map"))
	m.open({"has_case": false})
	m.select(PauseMenu.ITEMS.find("map"))
	m.handle_action("accept")
	check(got.is_empty(), "dim and inert with no case")
	m.open({"has_case": true})
	m.select(PauseMenu.ITEMS.find("map"))
	m.handle_action("accept")
	check(got == ["map"], "accepting it emits map_requested once")
	m.free()


## M4-10 test 17: opens and closes the map on the runner's own objects.
func _m410_open_map_in_run(r: Region, story: StoryDirector, cw: CaseWorld, sp: WorldSpaces, combat: CombatSystem) -> void:
	var looks := {}
	for z in r.zone_ids():
		looks[z] = ""
	var info := {"beat": story.state.beat, "looks": looks, "rooms": sp.interiors.keys(), "space": sp.current,
		"pos": combat.player["pos"], "rows": cw.people_rows(story.case, story.state),
		"wanted": Quests.people_wanted(story.quest_slate, story.quests, story.quests_offered()),
		"points": cw.points(story.case, story.state), "clues": story.case.get("clues", []), "hints": true}
	var v := CityMap.view(r, info)
	var screen := MapScreen.new()
	screen.set_base(CityMap.base_image(r))
	screen.open(v, 1.0)
	screen.handle_action("cancel")
	check(not screen.is_open(), "the map opened and closed inside the run")
	screen.free()


func test_map_refused_under_aggro() -> void:
	var w := make_region_world()
	var c: CombatSystem = w["combat"]
	var story := _bound_story()
	check(CaseWorld.can_open_board(story, c, false, false, false, ""), "calm: the map may open")
	c.enemies[0]["aggro"] = true
	check(not CaseWorld.can_open_board(story, c, false, false, false, ""), "not with an aggro enemy")
	c.enemies[0]["aggro"] = false
	check(not CaseWorld.can_open_board(story, c, false, false, false, "map"), "not over the map itself (a story screen)")
	var src := FileAccess.get_file_as_string("res://engine/main.gd")
	var at := src.find("func _try_open_map")
	var end := src.find("\nfunc ", at + 1)
	var body := src.substr(at, end - at) if at >= 0 else ""
	check(body.contains("CaseWorld.can_open_board(Story, combat, paused, downed, _bot != null, story_screen)"), "main refuses the map by the board's rule")
	check(body.contains("\"Not now.\""), "and says Not now.")
	story.free()
	w["story"].free()


func test_map_changes_nothing() -> void:
	var plain := _quest_run()
	check(int(plain["hash"]) == QUEST_RUN_HASH, "the plain run keeps its hash (%d)" % plain["hash"])
	var mapped := _quest_run({}, false, true, 10)
	check(mapped["hash"] == plain["hash"], "opening the map changes no hash")
	check(mapped["story_save"] == plain["story_save"], "nor the story's save")
	check(JSON.stringify(mapped["replay"]) == JSON.stringify(plain["replay"]), "nor the replay")
	check(mapped["result_keys"] == plain["result_keys"] and mapped["flag_keys"] == plain["flag_keys"], "nor the result's keys or the flags")
	check(not JSON.stringify(mapped["replay"]).contains("map"), "the replay never names the map")


# --- M4-11: the case file -------------------------------------------------------

## Recorded on main aaebfe9 before M4-11 (spec section 4): the accusation run's
## hash and the bot's whole Canon Case.
const CASE_FILE_RUN_HASH := 2773614743
const CASE_FILE_BOT_HASH := 1035802174


## A bound director at the Finale, accused with the outcome asked for. The test
## may read the case's answer to choose whom to name; the game never does.
func _closed_story(outcome: String, seed: String = SEED) -> StoryDirector:
	var story := _bound_story(seed)
	_story_at_finale(story)
	var culprit := String(story.case["truth"]["culprit"])
	match outcome:
		"proven":
			story.accuse(culprit, CaseFlow.best_links(story.case, story.state, culprit))
		"unproven":
			story.accuse(culprit, {})
		_:
			var other := ""
			for s in CaseData.SUSPECTS:
				if String(s) != culprit:
					other = String(s)
					break
			story.accuse(other, {})
	check(story.is_case_closed(), "%s: the case closes on %s (beat %d)" % [seed, outcome, story.state.beat])
	return story


func _file_more() -> Dictionary:
	return {"defeated": 12, "enemies": 40, "level": 5, "zones_lost": [], "difficulty": "Normal"}


func _file_rows(story: StoryDirector, more: Dictionary = {}) -> Array:
	return CaseFile.rows(story.case, story.to_save(), story.quest_slate, _cast(), _file_more() if more.is_empty() else more)


func _file_labels(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(String(r["label"]))
	return out


func _file_value(rows: Array, label: String) -> String:
	for r in rows:
		if String(r["label"]) == label:
			return String(r["value"])
	return "<none>"


func test_case_file_rows_proven() -> void:
	var story := _closed_story("proven")
	var rows := _file_rows(story)
	var want := ["Verdict", "Named", "Evidence found", "Lies caught", "Promises", "Streets", "Level", "Case code", ""]
	check(_file_labels(rows) == want, "the proven page's labels in order (%s)" % [_file_labels(rows)])
	if rows.size() == want.size():
		check(rows[0]["value"] == CaseText.casefile_line("verdict_proven"), "row 1 is the proven line (%s)" % rows[0]["value"])
		check(rows[1]["value"] == "Dr. Imogen Lin", "row 2 names Lin (%s)" % rows[1]["value"])
		check(_file_value(rows, "Streets") == "12 of 40 put down", "streets (%s)" % _file_value(rows, "Streets"))
		check(_file_value(rows, "Level") == "5, Normal", "level (%s)" % _file_value(rows, "Level"))
		check(_file_value(rows, "Case code") == "Canon Case", "the code (%s)" % _file_value(rows, "Case code"))
		check(rows[rows.size() - 1]["value"] == CaseText.casefile_line("share_canon"), "the canon share line last")
	for r in rows:
		check(r["label"] is String and r["value"] is String, "every label and value is a String (%s)" % [r])
	var open := _bound_story()
	_story_at_finale(open)
	check(_file_rows(open).is_empty(), "a story that has not accused has no page")
	check(CaseFile.rows({}, {}, {}, {}, {}).is_empty(), "empty dictionaries give no page")
	open.free()
	story.free()


func test_case_file_wrong_names_only_the_accused() -> void:
	var cast := _cast()
	for seed in [SEED, "M23-NEW", "THEORY-0", "THEORY-1", "THEORY-2", "THEORY-3", "THEORY-4"]:
		for outcome in ["wrong", "unproven", "proven"]:
			var story := _closed_story(outcome, seed)
			var accused := String(story.flags["accusation"]["suspect"])
			var culprit := String(story.case["truth"]["culprit"])
			var rows := _file_rows(story)
			check(rows.size() >= 8 and rows[0]["value"] == CaseText.casefile_line("verdict_" + outcome) \
				and rows[1]["value"] == CaseText.person_name(cast, accused), "%s %s: the verdict and the accused (%s)" % [seed, outcome, rows.slice(0, 2)])
			var text := ""
			for r in rows:
				text += String(r["label"]) + " " + String(r["value"]) + "\n"
			for s in CaseData.SUSPECTS:
				if String(s) == accused:
					continue
				check(not text.contains(CaseText.person_name(cast, s)) and not _has_word(text, _surname(cast, s)),
					"%s %s: the page does not name %s%s" % [seed, outcome, s, " (the culprit)" if s == culprit else ""])
			if story.case["mode"] == "new":
				check(_file_value(rows, "Case code") == String(story.case["seed"]) and rows[rows.size() - 1]["value"] == CaseText.casefile_line("share"),
					"%s: the code is the seed and the share line follows" % seed)
			story.free()


func test_case_file_never_reads_truth() -> void:
	var src := FileAccess.get_file_as_string("res://story/case_file.gd")
	check(src != "" and not src.to_lower().contains("truth"), "case_file.gd never names the answer")
	var cast := _cast()
	for outcome in ["proven", "unproven", "wrong"]:
		var story := _closed_story(outcome)
		var save := story.to_save()
		var base := CaseFile.rows(story.case, save, story.quest_slate, cast, _file_more())
		var culprit := String(story.case["truth"]["culprit"])
		var other := ""
		for s in CaseData.SUSPECTS:
			if String(s) != culprit:
				other = String(s)
				break
		var swapped: Dictionary = story.case.duplicate(true)
		swapped["truth"]["culprit"] = other
		var emptied: Dictionary = story.case.duplicate(true)
		emptied["truth"] = {}
		var stripped: Dictionary = story.case.duplicate(true)
		stripped.erase("truth")
		stripped.erase("truth_facts")
		for pair in [["swapped", swapped], ["emptied", emptied], ["stripped", stripped]]:
			check(CaseFile.rows(pair[1], save, story.quest_slate, cast, _file_more()) == base, "%s: the page is the same with the answer %s" % [outcome, pair[0]])
		check(CaseFile.counts(stripped, save) == CaseFile.counts(story.case, save), "%s: counts are the same without the answer" % outcome)
		story.free()


func test_case_file_counts_lies_and_evidence() -> void:
	var case := _case()
	var save := {"collected": ["c_call", "c_catch_first", "c_call", "zz_unknown"], "beat": 15, "accused": "lin",
		"flags": {"accusation": {"suspect": "lin", "outcome": "proven"}}}
	var n := CaseFile.counts(case, save)
	check(n == {"found": 2, "clues": 38, "caught": 1, "lies": 2}, "the hand-built save counts (%s)" % [n])
	var rows := CaseFile.rows(case, save, {}, _cast(), {})
	check(_file_value(rows, "Evidence found") == "2 of 38" and _file_value(rows, "Lies caught") == "1 of 2", "the rows read 2 of 38 and 1 of 2 (%s)" % [rows])
	var story := _closed_story("proven")
	var s2 := story.to_save()
	var n2 := CaseFile.counts(story.case, s2)
	var caught := 0
	for id in s2["collected"]:
		if String(CaseState.clue(story.case, String(id)).get("source", "")).begins_with("interview:"):
			caught += 1
	check(int(n2["found"]) == (s2["collected"] as Array).size() and int(n2["caught"]) == caught, "the director's save counts (%s, %d)" % [n2, caught])
	story.free()
	for seed in ["THEORY-0", "THEORY-1", "THEORY-2", "M23-NEW", "WG-SWEEP-1"]:
		var c := _case(seed)
		var lies := 0
		for cl in c["clues"]:
			if String(cl["source"]).begins_with("interview:"):
				lies += 1
		check(int(CaseFile.counts(c, {})["lies"]) == lies and int(CaseFile.counts(c, {})["clues"]) == (c["clues"] as Array).size(), "%s: lies %d" % [seed, lies])


func test_case_file_promises_and_gone() -> void:
	var slate := Quests.load_slate(CaseText.QUESTS_PATH)
	var cast := _cast()
	var case := _case()
	var acc := {"suspect": "lin", "outcome": "proven"}
	var quests := {
		"q_room": {"state": "kept", "step": 2, "targets": [], "at": ""},
		"q_licence": {"state": "broken", "step": 0, "targets": [], "at": ""},
		"q_street": {"state": "broken", "step": 0, "targets": [], "at": ""},
		"q_supplies": {"state": "active", "step": 0, "targets": [], "at": "s_morgue"},
		"q_nope": {"state": "broken", "step": 0, "targets": [], "at": ""},
	}
	var save := {"collected": [], "beat": 15, "accused": "lin", "flags": {"accusation": acc, "quests": quests,
		"fates": {"seo": "gone", "dragan": "gone"}}}
	var p := CaseFile.promises(save, slate)
	check(p == {"kept": 1, "broken": 2, "gone": ["seo", "dragan"]}, "promises and gone (%s)" % [p])
	var rows := CaseFile.rows(case, save, slate, cast, {})
	var at := _file_labels(rows).find("Promises")
	check(at != -1 and rows[at]["value"] == "1 kept, 2 broken", "the promises row (%s)" % [rows])
	check(at != -1 and at + 1 < rows.size() and rows[at + 1]["label"] == "Gone" and rows[at + 1]["value"] == "Mama Jun Seo, Vesna Dragan",
		"Gone directly after it (%s)" % [rows])
	save["flags"]["fates"] = {}
	check(not _file_labels(CaseFile.rows(case, save, slate, cast, {})).has("Gone"), "no fates: no Gone row")
	save["flags"]["fates"] = {"seo": "stayed", "ruk": "gone"}
	check(_file_value(CaseFile.rows(case, save, slate, cast, {}), "Gone") == CaseText.person_name(cast, "ruk"), "a fate that is not gone is not listed")
	for empty in [{"version": 1, "quests": []}, {}]:
		check(not _file_labels(CaseFile.rows(case, save, empty, cast, {})).has("Promises"), "an empty slate: no Promises row (%s)" % [empty])
	save["flags"].erase("quests")
	check(_file_value(CaseFile.rows(case, save, slate, cast, {}), "Promises") == "0 kept, 0 broken", "no quest rows at all: 0 kept, 0 broken")


func test_case_file_text_table() -> void:
	var t := CaseText.load_table(CaseText.CASEFILE_PATH)
	var keys: Array = t.keys()
	var want: Array = CaseFile.KEYS.duplicate()
	keys.sort()
	want.sort()
	check(keys == want, "casefile.json has exactly CaseFile.KEYS (%s)" % [keys])
	var cast := _cast()
	var surnames: Array = []
	for group in ["core", "side"]:
		for p in cast.get(group, []):
			surnames.append(_surname(cast, String(p["id"])))
	for single in ["player", "victim"]:
		if cast.get(single, null) is Dictionary:
			surnames.append(_surname(cast, String(cast[single]["id"])))
	var labels := ["verdict", "named", "evidence", "lies", "promises", "gone", "streets", "lost", "level", "code", "keep_walking", "title_screen"]
	var formats := ["count", "promises_value", "streets_value", "level_value"]
	for k in t:
		var v = t[k]
		check(v is String and String(v).length() <= 80, "%s is a String of at most 80 characters" % k)
		var s := String(v)
		check(not s.to_lower().contains("truth"), "%s never says truth" % k)
		for sn in surnames:
			check(not _has_word(s, sn), "%s names nobody of the cast (%s)" % [k, sn])
		if not formats.has(k):
			check(not s.contains("%"), "%s holds no %%" % k)
		if labels.has(k):
			check(s.length() <= 16, "the label %s is at most 16 characters" % k)
	check(String(t["title"]).length() <= 40, "the title is at most 40 characters")
	for k in ["verdict_proven", "verdict_unproven", "verdict_wrong"]:
		check(String(t[k]).contains("You named") and not _has_word(String(t[k]), "I"), "%s says You named and never I" % k)
	for k in ["count", "promises_value", "streets_value"]:
		var s := String(t[k])
		check(s.count("%d") == 2 and s.count("%") == 2, "%s holds %%d twice and no other %%" % k)
	var lv := String(t["level_value"])
	check(lv.count("%") == 2 and lv.find("%d") != -1 and lv.find("%s") > lv.find("%d"), "level_value holds %%d then %%s")
	check(CaseText.casefile_line("nope") == "", "an unknown key gives empty")
	check(CaseText.casefile_line("canon") == NewGame.case_label(SEED, cast), "the canon code reads as the title's case label (%s)" % NewGame.case_label(SEED, cast))


func test_case_file_streets_and_lost() -> void:
	var story := _closed_story("proven")
	var more := _file_more()
	more["zones_lost"] = ["The Stacks", "Canal Edge"]
	var rows := _file_rows(story, more)
	var at := _file_labels(rows).find("Streets")
	check(at != -1 and rows[at + 1]["label"] == "Lost" and rows[at + 1]["value"] == "The Stacks, Canal Edge", "Lost directly after Streets (%s)" % [rows])
	more["defeated"] = 50
	check(_file_value(_file_rows(story, more), "Streets") == "40 of 40 put down", "more defeated than the roster reads 40 of 40")
	more["enemies"] = 0
	check(not _file_labels(_file_rows(story, more)).has("Streets"), "no roster: no Streets row")
	var bare := CaseFile.rows(story.case, story.to_save(), story.quest_slate, _cast(), {})
	check(not _file_labels(bare).has("Streets") and not _file_labels(bare).has("Lost") and _file_value(bare, "Level") == "1", "more = {}: no Streets, no Lost, Level 1 (%s)" % [bare])
	var zero := {"level": 0, "difficulty": "Hard"}
	check(_file_value(CaseFile.rows(story.case, story.to_save(), story.quest_slate, _cast(), zero), "Level") == "1, Hard", "level 0 reads 1")
	story.free()
	var w := Region.world_for(2)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(SEED)
	Region.spawn_world(w, combat, rng)
	var t := combat.roster_tally()
	check(int(t["enemies"]) == combat.enemies.size() and combat.enemies.size() > 0 and int(t["defeated"]) == 0, "the tally of a fresh roster (%s)" % [t])
	var before := JSON.stringify(combat.to_save())
	combat.defeated.append(combat.enemies[0]["id"])
	combat.defeated.append(combat.enemies[1]["id"])
	combat.defeated.append("ghost/e99_x")
	var after := JSON.stringify(combat.to_save())
	check(int(combat.roster_tally()["defeated"]) == 2, "two roster ids count, the ghost does not (%s)" % [combat.roster_tally()])
	check(JSON.stringify(combat.to_save()) == after and before != after, "the tally changes nothing in the save")


func test_notebook_file_page_only_when_closed() -> void:
	var story := _closed_story("proven")
	var cast := _cast()
	var nb := NotebookScreen.new()
	nb.open(story.case, story.state.beat, story.quest_slate, story.quests, cast, 1.0, "promises")
	check(nb.pages() == NotebookScreen.PAGES, "without file rows the pages are PAGES (%s)" % [nb.pages()])
	nb.handle_action("right")
	check(nb.page == "case", "Right from promises wraps to case (%s)" % nb.page)
	var tag := String(nb.shown()["tag"])
	check(tag == NotebookScreen.tabs_text("case") and not tag.contains("File"), "the tag is as on main (%s)" % tag)
	var pages := NotebookScreen.case_pages(story.case, story.state.beat)
	var prow := NotebookScreen.promise_rows(story.quest_slate, story.quests, cast, story.state.beat)
	check(NotebookScreen.case_content(pages, 0) == NotebookScreen.case_content(pages, 0, false), "case_content's default is without the file")
	check(NotebookScreen.promises_content(prow, 0) == NotebookScreen.promises_content(prow, 0, false), "promises_content's default is without the file")
	check(NotebookScreen.tabs_text("case") == "NOTEBOOK      [ Case ]   Promises", "the two-tab line is unchanged (%s)" % NotebookScreen.tabs_text("case"))
	var rows := _file_rows(story)
	var closed := [0]
	nb.closed.connect(func() -> void: closed[0] += 1)
	nb.open(story.case, story.state.beat, story.quest_slate, story.quests, cast, 1.0, "file", rows)
	check(nb.pages().size() == 3 and nb.page == "file", "with file rows: three pages, on file (%s, %s)" % [nb.pages(), nb.page])
	var c := nb.shown()
	check(String(c["tag"]).contains("[ File ]"), "the tag shows the File tab (%s)" % c["tag"])
	check(String(c["body"]).split("\n")[0] == rows[0]["value"], "the body starts with the verdict line")
	var all_headers := true
	for r in c["rows"]:
		all_headers = all_headers and r is Dictionary and bool(r.get("header", false))
	check(all_headers and (c["rows"] as Array).size() == rows.size() - 2, "every row is a header, no choice row (%d)" % (c["rows"] as Array).size())
	check(NotebookScreen.file_choice(c, (c["rows"] as Array).size() - 1) == "", "the Notebook's page offers no choice")
	nb.handle_action("right")
	check(nb.page == "case", "Right from file goes to case (%s)" % nb.page)
	nb.handle_action("left")
	check(nb.page == "file", "Left goes back to file (%s)" % nb.page)
	var before := nb.shown()
	for a in ["up", "down", "accept"]:
		nb.handle_action(a)
		check(nb.page == "file" and nb.shown() == before and nb.is_open(), "%s changes nothing on the file page" % a)
	nb.handle_action("cancel")
	check(not nb.is_open() and closed[0] == 1, "cancel closes it and emits closed once (%d)" % closed[0])
	nb.open(story.case, story.state.beat, story.quest_slate, story.quests, cast, 1.0, "file", [])
	check(nb.page == "case", "file with no rows opens case (%s)" % nb.page)
	nb.free()
	story.free()


func test_case_file_content_and_choices() -> void:
	var story := _closed_story("proven")
	var rows := _file_rows(story)
	var c := NotebookScreen.file_content(rows, true)
	check(c["tag"] == "" and c["title"] == "Case file", "no tag, the title (%s, %s)" % [c["tag"], c["title"]])
	check(c["body"] == String(rows[0]["value"]) + "\n" + "Named: Dr. Imogen Lin", "the body is the verdict and the name (%s)" % c["body"])
	var list: Array = c["rows"]
	check(list.size() == rows.size(), "every later row and the two choices (%d of %d)" % [list.size(), rows.size()])
	for i in range(0, list.size() - 2):
		check(list[i] is Dictionary and bool(list[i]["header"]) and list[i]["text"] == NotebookScreen.file_line(rows[i + 2]), "row %d is a header (%s)" % [i, list[i]])
	check(list[list.size() - 2] is String and list[list.size() - 2] == "Keep walking" and list[list.size() - 1] == "Title screen", "the two choices last")
	check(int(c["max_rows"]) == CasePanel.MAX_ROWS_TALL, "max_rows is MAX_ROWS_TALL")
	check(NotebookScreen.file_line({"label": "", "value": "x"}) == "x" and NotebookScreen.file_line({"label": "A", "value": "b"}) == "A: b", "file_line")
	for i in range(-1, list.size() + 1):
		var want := ""
		if i == list.size() - 2:
			want = "walk"
		elif i == list.size() - 1:
			want = "title"
		check(NotebookScreen.file_choice(c, i) == want, "file_choice(%d) is '%s'" % [i, want])
		check(NotebookScreen.file_choice(NotebookScreen.file_content(rows, false), i) == "", "no choice without choices (%d)" % i)
	var panel := CasePanel.new()
	panel.show_panel(c, 1.0)
	check(panel.index == list.size() - 2, "the cursor starts on Keep walking (%d)" % panel.index)
	panel.handle_action("down")
	check(panel.index == list.size() - 1, "Down moves to Title screen (%d)" % panel.index)
	panel.handle_action("down")
	check(panel.index == list.size() - 2, "Down again wraps to Keep walking (%d)" % panel.index)
	check(panel.scroll_mark() == "", "no scroll mark (%s)" % panel.scroll_mark())
	panel.free()
	check(CasePanel.visible_rows({}) == 9 and CasePanel.visible_rows({"max_rows": 12}) == 12 and CasePanel.visible_rows({"max_rows": 40}) == 12,
		"visible_rows: 9 by default, at most 12")
	story.free()


func test_case_file_fits_1280x800() -> void:
	var cast := _cast()
	var room := Vector2(1280.0 - 2.0 * CasePanel.MARGIN, 800.0 - 2.0 * CasePanel.MARGIN)
	var base := _closed_story("unproven")
	var case: Dictionary = base.case.duplicate(true)
	case["mode"] = "new"
	case["seed"] = "STATIC-CULVERT-88"
	var slate := base.quest_slate
	var quests := {}
	var fates := {}
	for id in Quests.ids(slate):
		quests[id] = {"state": "broken", "step": 0, "targets": [], "at": ""}
		var q := Quests.quest(slate, id)
		for end in ["kept", "broken"]:
			for e in q.get(end, {}).get("effects", []):
				if String(e).begins_with("fate:"):
					fates[String(e).split(":")[1]] = "gone"
	var r := Region.downtown()
	var zones: Array = []
	for z in r.zone_ids():
		zones.append(r.zone_name(z))
	var more := {"defeated": 999, "enemies": 999, "level": 99, "zones_lost": zones, "difficulty": "Normal"}
	check(fates.size() == 4 and zones.size() == 5, "the fullest page: four gone, five zones (%s, %s)" % [fates.keys(), zones])
	var font := ThemeDB.fallback_font
	for accused in CaseData.SUSPECTS:
		var save := {"collected": [], "beat": BeatSheet.COUNT, "accused": accused,
			"flags": {"accusation": {"suspect": accused, "outcome": "unproven"}, "quests": quests, "fates": fates}}
		var rows := CaseFile.rows(case, save, slate, cast, more)
		check(rows.size() == 11, "%s: eleven rows (%d)" % [accused, rows.size()])
		for scale in [1.0, 1.5]:
			for choices in [true, false]:
				var c := NotebookScreen.file_content(rows, choices)
				var size := CasePanel.panel_size(c, scale, true)
				check(size.x <= room.x and size.y <= room.y and CasePanel.body_fits(c, scale),
					"%s at %.1f%s: the page fits (%s)" % [accused, scale, " with choices" if choices else "", size])
				check((c["rows"] as Array).size() <= CasePanel.MAX_ROWS_TALL, "at most MAX_ROWS_TALL rows (%d)" % (c["rows"] as Array).size())
				for row in c["rows"]:
					var text := String(row["text"]) if row is Dictionary else String(row)
					var lw := font.get_string_size("> " + text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(CasePanel.ROW_SIZE * scale)).x
					check(lw <= CasePanel.panel_width(scale) - 2.0 * CasePanel.PAD, "the row '%s' fits at %.1f (%d)" % [text, scale, lw])
		check(font_fits(NotebookScreen.tabs_text("file", true), CasePanel.TAG_SIZE, 1.0) and font_fits(NotebookScreen.tabs_text("file", true), CasePanel.TAG_SIZE, 1.5), "the three tabs fit")
	base.free()


func test_case_file_shown_once() -> void:
	check(CaseFile.closing_screen({}, false) == "" and CaseFile.closing_screen({"epilogue_seen": true}, false) == "", "not closed: nothing")
	check(CaseFile.closing_screen({}, true) == "epilogue", "closed, nothing read: the epilogue")
	check(CaseFile.closing_screen({"epilogue_seen": true}, true) == "casefile", "the epilogue read: the case file")
	check(CaseFile.closing_screen({"epilogue_seen": true, "case_file_seen": true}, true) == "", "both read: nothing")
	check(CaseFile.closing_screen({"case_file_seen": true}, true) == "epilogue", "only the case file flag: the epilogue first")
	var story := _closed_story("wrong")
	story.flags["epilogue_seen"] = true
	story.flags[CaseFile.SEEN_FLAG] = true
	var first := _file_rows(story)
	var text := JSON.stringify(story.to_save())
	var again := StoryDirector.new()
	again.bind_world(story.world)
	again.generate(SEED, Region.world_for(2)["district"], 2)
	again.apply_save(JSON.parse_string(text))
	check(bool(again.flags.get(CaseFile.SEEN_FLAG, false)), "the flag survives a save and a load")
	check(CaseFile.closing_screen(again.flags, again.is_case_closed()) == "", "a reloaded closed case shows neither page")
	check(_file_rows(again) == first, "the reloaded page is the same page")
	again.free()
	story.free()
	var src := FileAccess.get_file_as_string("res://engine/main.gd")
	var sets := RegEx.new()
	sets.compile("Story\\.flags\\[CaseFile\\.SEEN_FLAG\\]\\s*=")
	var close_body := _func_body(src, "_close_case_file")
	check(sets.search_all(src).size() == 1 and sets.search_all(close_body).size() == 1, "main sets case_file_seen once, in _close_case_file")
	var lines := src.split("\n")
	var found := false
	for i in lines.size():
		if lines[i].contains("CaseFile.closing_screen(") and not lines[i].strip_edges().begins_with("if _bot != null"):
			found = true
			var ok := false
			var indent := lines[i].length() - lines[i].strip_edges(true, false).length()
			for j in range(i - 1, -1, -1):
				var l: String = lines[j]
				if l.strip_edges() == "":
					continue
				var ind := l.length() - l.strip_edges(true, false).length()
				if ind < indent and l.strip_edges().begins_with("if ") and l.contains("_bot == null"):
					ok = true
					break
				if l.begins_with("func "):
					break
			check(ok, "the closing_screen call at line %d sits inside a condition holding _bot == null" % (i + 1))
	check(found, "main asks CaseFile.closing_screen")
	check(_func_body(src, "_open_case_file").contains("_bot != null"), "_open_case_file refuses the bot itself")
	check(close_body.find("save_game()") != -1 and close_body.find("save_game()") < close_body.find("quit_to_title()"), "Title screen saves before it quits")
	for f in _files_under("res://tools"):
		check(not FileAccess.get_file_as_string(f).contains("case_file_seen"), "%s never names case_file_seen" % f)


func _files_under(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_files_under(dir.path_join(sub)))
	return out


func test_case_file_changes_nothing() -> void:
	var run := _accuse_run()
	check(int(run["hash"]) == CASE_FILE_RUN_HASH, "the accusation run keeps its hash (%s)" % run["hash"])
	check(not run["flags"].has("case_file_seen") and not run["flags"].has("epilogue_seen"), "its flags hold neither page (%s)" % [run["flags"].keys()])
	var text := JSON.stringify(run["replay"]).to_lower()
	check(not text.contains("casefile") and not text.contains("case_file"), "the replay names nothing of the case file")
	check(int(_canon_case_run()["state_hash"]) == CASE_FILE_BOT_HASH, "the bot's Canon Case keeps its hash (%s)" % _canon_case_run()["state_hash"])
	var story := _closed_story("wrong")
	var cast := _cast()
	var state := JSON.stringify([story.to_save(), story.flags, story.quests, story.fates])
	var save := story.to_save()
	var more := _file_more()
	var handed := JSON.stringify([story.case, save, story.quest_slate, more])
	var rows := CaseFile.rows(story.case, save, story.quest_slate, cast, more)
	CaseFile.counts(story.case, save)
	CaseFile.promises(save, story.quest_slate)
	NotebookScreen.file_content(rows, true)
	NotebookScreen.file_content(rows, false)
	check(JSON.stringify([story.to_save(), story.flags, story.quests, story.fates]) == state, "the director is unchanged")
	check(JSON.stringify([story.case, save, story.quest_slate, more]) == handed, "what was handed in is unchanged")
	story.free()


# --- M4-12: credits buy a meal ----------------------------------------------------

## make_region_world()["combat"].to_save()["player"].keys() on main before M4-12.
const PLAYER_SAVE_KEYS := ["pos", "facing", "hp", "hp_frac", "stamina", "xp", "credits", "weapon", "damage_taken_mult"]
var _m412_region0 := {}


func _m412_meal_counter(combat: CombatSystem) -> Array:
	var got: Array = []
	combat.meal_bought.connect(func(id: String, price: int, healed: float) -> void: got.append([id, price, healed]))
	return got


func test_vendors_table() -> void:
	var keys: Array = CombatData.VENDORS.keys()
	check(keys == ["seo_cart", "lantern_bar"], "exactly the two sellers, cart first (%s)" % [keys])
	var side := {}
	for c in _cast()["side"]:
		side[String(c["id"])] = c
	for id in CombatData.VENDORS:
		var V: Dictionary = CombatData.VENDORS[id]
		for k in ["keeper", "space", "place", "price", "heal_frac", "item", "offset"]:
			check(V.has(k), "%s has %s" % [id, k])
		var off = V.get("offset", null)
		check(off is Array and off.size() == 2 and typeof(off[0]) == TYPE_INT and typeof(off[1]) == TYPE_INT, "%s: offset is two ints" % id)
		var keeper := String(V["keeper"])
		check(side.has(keeper), "%s: the keeper %s is a side character" % [id, keeper])
		var posted := false
		for part in side.get(keeper, {}).get("routine", {}).values():
			var inside: Dictionary = part.get("inside", {})
			if (String(part.get("zone", "")) == V["space"] and String(part.get("place", "")) == V["place"]) \
					or (String(inside.get("room", "")) == V["space"] and String(inside.get("place", "")) == V["place"]):
				posted = true
		check(posted, "%s: the keeper's routine names its space and place" % id)
	var cw := _case_world()
	var cart := cw.vendor_point("seo_cart")
	check(cart == {"id": "seo_cart", "space": "", "cell": Vector2i(66, 87)}, "the cart's point is (66, 87) on the street (%s)" % [cart])
	var bar := cw.vendor_point("lantern_bar")
	check(bar.get("space", "") == "paper_lantern" and bar.get("cell", Vector2i.ZERO) == Vector2i(3, 9), "the bar's point is (3, 9) in the Lantern (%s)" % [bar])
	var street_doors := {}
	for d in cw.region.data.get("doors", []):
		street_doors[Vector2i(d["cell"])] = true
	for pt in [cart, bar]:
		if pt.is_empty():
			continue
		var V: Dictionary = CombatData.VENDORS[pt["id"]]
		var room: Interior = cw.interiors.get(pt["space"], null)
		var grid: WorldGrid = cw.region.grid if pt["space"] == "" else room.grid
		check(grid.is_walkable(pt["cell"]), "%s: the point is walkable" % pt["id"])
		check(not street_doors.has(pt["cell"]) and (room == null or not room.is_exit(pt["cell"])), "%s: not a door or an exit" % pt["id"])
		var mark: Dictionary = cw.region.landmark(V["place"]) if pt["space"] == "" else room.landmark(V["place"])
		var d := Iso.cell_center(pt["cell"]).distance_to(Iso.cell_center(mark["cell"]))
		check(d > CaseWorld.REACH and d <= 2.0 * CaseWorld.REACH, "%s: %.2f tiles from the keeper's tile" % [pt["id"], d])
	check(cw.vendor_points().map(func(p: Dictionary) -> String: return p["id"]) == ["seo_cart", "lantern_bar"], "vendor_points in table order")
	var bare := CaseWorld.new()
	bare.setup(Region.downtown(), {})
	check(bare.vendor_point("lantern_bar").is_empty(), "no room built: no bar point")
	check(cw.vendor_point("nope").is_empty(), "an unknown seller has no point")


func test_vendor_numbers_clamped() -> void:
	var t := {"a": {"price": 0, "heal_frac": 0.0}, "b": {"price": -3, "heal_frac": 7.0}, "c": {"price": 5000, "heal_frac": 0.5},
		"d": {"price": 40, "heal_frac": 0.5}}
	check(CombatData.vendor_price("a", t) == 1 and CombatData.vendor_price("b", t) == 1, "price 0 and -3 give 1")
	check(CombatData.vendor_price("c", t) == 999 and CombatData.vendor_price("d", t) == 40, "5000 gives 999, 40 stays")
	check(is_equal_approx(CombatData.vendor_heal_frac("a", t), 0.1) and CombatData.vendor_heal_frac("b", t) == 1.0, "heal 0.0 gives 0.1, 7.0 gives 1.0")
	check(CombatData.vendor_price("x", t) == 0 and CombatData.vendor_heal_frac("x", t) == 0.0, "an unknown id gives 0 and 0.0")
	check(CombatData.vendor_price("seo_cart") == 40, "the cart's price is 40")
	check(CombatData.meal_heal("seo_cart", 100.0) == 50.0 and CombatData.meal_heal("seo_cart", 300.0) == 150.0, "half of 100 and of 300")


func test_buy_meal_heals_and_charges() -> void:
	var w := make_world()
	var combat: CombatSystem = w["combat"]
	var got := _m412_meal_counter(combat)
	combat.player["hp"] = 30.0
	combat.player["credits"] = 115
	var before := JSON.stringify(combat.to_save())
	check(bool(combat.meal_check("seo_cart", true)["ok"]), "the check is ok")
	check(JSON.stringify(combat.to_save()) == before and got.is_empty(), "the check changes nothing")
	var r := combat.buy_meal("seo_cart", true)
	check(r == {"ok": true, "why": "", "price": 40, "healed": 50.0}, "a meal (%s)" % [r])
	check(combat.player["hp"] == 80.0 and int(combat.player["credits"]) == 75, "hp 80, credits 75 (%s, %s)" % [combat.player["hp"], combat.player["credits"]])
	check(got == [["seo_cart", 40, 50.0]], "meal_bought once (%s)" % [got])
	r = combat.buy_meal("seo_cart", true)
	check(r["healed"] == 20.0 and combat.player["hp"] == 100.0 and int(combat.player["credits"]) == 35, "again: 20 healed, full, 35 credits")
	combat.set_tuning("normal", 4)
	combat.player["hp"] = 100.0
	combat.player["credits"] = 40
	r = combat.buy_meal("seo_cart", true)
	check(float(combat.player["max_hp"]) == 300.0 and r["healed"] == 150.0 and int(combat.player["credits"]) == 0, "at 300 max: 150 healed, 0 credits (%s)" % [r])
	w["story"].free()


func test_buy_meal_refusals() -> void:
	var w := make_world()
	var combat: CombatSystem = w["combat"]
	var got := _m412_meal_counter(combat)
	var cases := [
		["nope", true, 30.0, 500, "unknown", 0],
		["seo_cart", false, 30.0, 500, "closed", 40],
		["seo_cart", true, 100.0, 0, "full", 40],
		["seo_cart", true, 30.0, 39, "credits", 40],
		["seo_cart", true, 0.0, 500, "closed", 40],
	]
	for c in cases:
		combat.player["hp"] = c[2]
		combat.player["credits"] = c[3]
		var before := JSON.stringify(combat.to_save())
		var r := combat.buy_meal(c[0], c[1])
		check(not bool(r["ok"]) and r["why"] == c[4] and int(r["price"]) == c[5] and r["healed"] == 0.0, "%s: %s (%s)" % [c[0], c[4], r])
		check(JSON.stringify(combat.to_save()) == before, "%s: nothing changed" % c[4])
	check(got.is_empty(), "meal_bought never fired")
	w["story"].free()


func test_buy_meal_clamps() -> void:
	var w := make_world()
	var combat: CombatSystem = w["combat"]
	var mx := float(combat.player["max_hp"])
	combat.player["hp"] = mx - 1.0
	combat.player["credits"] = 100
	var r := combat.buy_meal("seo_cart", true)
	check(r["healed"] == 1.0 and combat.player["hp"] == mx and int(combat.player["credits"]) == 60, "one hp short: 1 healed, the full price paid")
	combat.player["hp"] = 10.0
	combat.player["credits"] = -5
	check(combat.buy_meal("seo_cart", true)["why"] == "credits", "credits of -5: not enough")
	var t := {"big": {"price": 100000, "heal_frac": 9.0}, "free": {"price": 0, "heal_frac": 0.0}}
	combat.player["credits"] = 1000
	combat.player["hp"] = 10.0
	r = combat.buy_meal("big", true, t)
	check(int(r["price"]) == 999 and int(combat.player["credits"]) == 1 and combat.player["hp"] == mx, "price 100000 charges 999; heal 9.0 ends at max (%s)" % [r])
	combat.player["hp"] = 10.0
	r = combat.buy_meal("free", true, t)
	check(int(r["price"]) == 1 and int(combat.player["credits"]) == 0 and is_equal_approx(float(r["healed"]), 0.1 * mx), "price 0 charges 1; heal 0.0 heals a tenth (%s)" % [r])
	check(int(combat.player["credits"]) >= 0, "credits never negative")
	w["story"].free()


func _m412_rows(cw: CaseWorld, case: Dictionary, state: CaseState, more: Dictionary = {}) -> Array:
	var m := {"rooms": cw.interiors.keys()}
	m.merge(more, true)
	return cw.people_rows(case, state, _cast()["side"], m)


func test_vendor_open_follows_the_keeper() -> void:
	check(CaseWorld.vendor_open("seo_cart", [{"person": "seo", "zone": "neon_arcade", "place": "seo_cart"}]), "Seo at her cart opens it")
	check(not CaseWorld.vendor_open("seo_cart", [{"person": "seo", "zone": "neon_arcade", "place": "stacks_shelter"}]), "another place: shut")
	check(not CaseWorld.vendor_open("seo_cart", [{"person": "pim", "zone": "neon_arcade", "place": "seo_cart"}]), "another person: shut")
	check(not CaseWorld.vendor_open("seo_cart", [{"person": "seo", "zone": "the_stacks", "place": "seo_cart"}]), "another zone: shut")
	check(CaseWorld.vendor_open("seo_cart", [{"person": "seo", "zone": "neon_arcade", "place": "seo_cart", "stand": true, "cell": Vector2i(60, 80)}]), "moved to a stand cell: still open")
	check(not CaseWorld.vendor_open("seo_cart", []) and not CaseWorld.vendor_open("lantern_bar", []), "no rows: both shut")
	var cw := _case_world()
	var story := _bound_story()
	var case: Dictionary = story.case
	var both := func(rows: Array) -> Array: return [CaseWorld.vendor_open("seo_cart", rows), CaseWorld.vendor_open("lantern_bar", rows)]
	check(both.call(_m412_rows(cw, case, _case_reaching(case, 5))) == [false, false], "beat 5: both shut (the Arcade is not open)")
	for b in [6, 9, 13]:
		check(both.call(_m412_rows(cw, case, _case_reaching(case, b))) == [true, true], "beat %d: both open (%s)" % [b, both.call(_m412_rows(cw, case, _case_reaching(case, b)))])
	check(both.call(_m412_rows(cw, case, _case_reaching(case, 9), {"rooms": []}))[1] == false, "no rooms: the bar is shut")
	var morning := _case_reaching(case, 9)
	morning.beat = 15
	check(both.call(_m412_rows(cw, case, morning)) == [false, false], "a morning: both shut")
	check(both.call(_m412_rows(cw, case, _case_reaching(case, 9), {"moods": {"neon_arcade": "afraid"}})) == [true, true], "an afraid Arcade: both still open (their post is work)")
	story.free()


func test_vendor_shut_when_keeper_gone() -> void:
	var cw := _case_world()
	var story := _bound_story()
	_story_played_to(story, 9)
	var rows9 := _m412_rows(cw, story.case, story.state, {"gone": story.gone_people()})
	check(CaseWorld.vendor_open("seo_cart", rows9), "beat 9: the cart is open")
	var failed := _m412_rows(cw, story.case, story.state, {"failed": ["neon_arcade"]})
	check(not CaseWorld.vendor_open("seo_cart", failed) and not CaseWorld.vendor_open("lantern_bar", failed), "the Arcade fallen: both shut")
	_story_played_to(story, 11)
	story.quests_tick({})
	check(story.fate_of("seo") == "gone", "q_licence broke: Seo is gone (%s)" % story.fate_of("seo"))
	var rows := _m412_rows(cw, story.case, story.state, {"gone": story.gone_people()})
	check(not CaseWorld.vendor_open("seo_cart", rows) and CaseWorld.vendor_open("lantern_bar", rows), "the cart shut, the bar open")
	var w := make_region_world()
	var combat: CombatSystem = w["combat"]
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
	combat.player["pos"] = Iso.cell_center(cw.vendor_point("seo_cart")["cell"])
	combat.player["hp"] = 40.0
	combat.player["credits"] = 100
	var before := JSON.stringify(combat.to_save())
	check(CaseWorld.buy(cw, combat, rows, "", "seo_cart")["why"] == "closed", "a buy at the gone keeper's cart is refused as closed")
	check(JSON.stringify(combat.to_save()) == before, "and changes nothing")
	w["story"].free()
	story.free()


## Test 8's world: a spaces world, its own bound story at beat 9, the roster parked.
func _m412_world() -> Dictionary:
	var w := _spaces_world()
	w["story"].free()
	var cw := CaseWorld.new()
	cw.setup(w["region"], w["spaces"].interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	_story_played_to(story, 9)
	w["story"] = story
	w["cw"] = cw
	var combat: CombatSystem = w["combat"]
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
	combat.player["hp"] = 40.0
	combat.player["credits"] = 100
	w["rows"] = func() -> Array: return _m412_rows(cw, story.case, story.state, {"gone": story.gone_people()})
	return w


func test_buy_needs_reach() -> void:
	var w := _m412_world()
	var cw: CaseWorld = w["cw"]
	var combat: CombatSystem = w["combat"]
	var sp: WorldSpaces = w["spaces"]
	var rows: Array = w["rows"].call()
	var cart := Iso.cell_center(cw.vendor_point("seo_cart")["cell"])
	var refusals := [["east", "", cart + Vector2(3, 0), "seo_cart", "reach"], ["inside", "paper_lantern", cart, "seo_cart", "reach"],
		["nope", "", cart, "nope", "unknown"]]
	for c in refusals:
		combat.player["pos"] = c[2]
		var before := JSON.stringify(combat.to_save())
		var r := CaseWorld.buy(cw, combat, rows, c[1], c[3])
		check(r["why"] == c[4] and not bool(r["ok"]), "%s: %s (%s)" % [c[0], c[4], r])
		check(JSON.stringify(combat.to_save()) == before, "%s: nothing changed" % c[0])
	combat.player["pos"] = cart
	var foe: Dictionary = combat.enemies[0]
	foe["alive"] = true
	foe["aggro"] = true
	var before2 := JSON.stringify(combat.to_save())
	check(CaseWorld.buy(cw, combat, rows, "", "seo_cart")["why"] == "busy", "an enemy with aggro: busy")
	check(JSON.stringify(combat.to_save()) == before2, "busy changes nothing")
	foe["alive"] = false
	foe["aggro"] = false
	check(CaseWorld.buy(null, combat, rows, "", "seo_cart")["why"] == "unknown", "no world: unknown")
	check(bool(CaseWorld.buy(cw, combat, rows, "", "seo_cart")["ok"]), "on the cart point: a meal")
	combat.player["hp"] = 40.0
	sp.enter(combat, "paper_lantern")
	combat.player["pos"] = Iso.cell_center(cw.vendor_point("lantern_bar")["cell"])
	check(bool(CaseWorld.buy(cw, combat, rows, "paper_lantern", "lantern_bar")["ok"]), "at the bar point: a meal")
	combat.player["hp"] = 40.0
	check(CaseWorld.buy(cw, combat, rows, "paper_lantern", "seo_cart")["why"] == "reach", "the cart from inside: reach")
	w["story"].free()


func test_vend_interact_choice() -> void:
	var clue := {"person": "seo", "clue": "c_x"}
	var plain := {"person": "seo", "clue": ""}
	check(CaseWorld.has_for_clay(clue, {}), "a clue: something for Clay")
	check(CaseWorld.has_for_clay(plain, {"seo": "offer"}), "wanted: something for Clay")
	check(not CaseWorld.has_for_clay(plain, {}) and not CaseWorld.has_for_clay({}, {}), "neither: nothing")
	var open := {"id": "seo_cart", "open": true}
	var shut := {"id": "seo_cart", "open": false}
	check(CaseWorld.interact_choice({}, {}, open) == "vend", "no row, open point: vend")
	check(CaseWorld.interact_choice({}, {}, shut) == "", "no row, shut point: nothing")
	check(CaseWorld.interact_choice(clue, {}, open) == "talk", "a keeper with a clue: talk")
	check(CaseWorld.interact_choice(plain, {"seo": "step"}, open) == "talk", "a wanted keeper: talk")
	check(CaseWorld.interact_choice(plain, {}, open) == "vend", "a keeper with nothing, open: vend")
	check(CaseWorld.interact_choice(plain, {}, shut) == "talk", "a keeper with nothing, shut: talk")
	check(CaseWorld.interact_choice(plain, {}, {}) == "talk", "a row and no point: talk")
	check(CaseWorld.interact_choice({}, {}, {}) == "", "nothing: nothing")


func _m412_run(replay: Dictionary = {}, away: bool = false) -> Dictionary:
	var w := Region.world_for(2)
	var sp := WorldSpaces.new()
	sp.setup(w["region"], DowntownRegion.interiors())
	var cw := CaseWorld.new()
	cw.setup(w["region"], sp.interiors)
	var story := StoryDirector.new()
	story.bind_world(cw)
	story.generate(SEED, w["district"], 2)
	_story_played_to(story, 9)
	var combat := CombatSystem.new()
	combat.setup(w["grid"], Iso.cell_center(w["district"]["player_spawn"]))
	Region.spawn_world(w, combat, story.rng)
	for e in combat.enemies:
		e["alive"] = false
		e["aggro"] = false
	combat.player["pos"] = Iso.cell_center(cw.vendor_point("seo_cart")["cell"]) + (Vector2(3, 0) if away else Vector2.ZERO)
	combat.player["hp"] = 40.0
	combat.player["credits"] = 100
	var inputs: Array = []
	for i in 20:
		inputs.append({"move": Vector2.ZERO, "attack": false, "dash": false, "swap": false, "sprint": false, "interact": false})
	var src = BotRunner.ReplaySource.new(ReplayCodec.decode(replay["inputs"])) if not replay.is_empty() else BotRunner.ReplaySource.new(inputs)
	var opts := {"replay": replay} if not replay.is_empty() else {"record": true}
	var runner := BotRunner.new()
	runner.attach(SEED, w["district"], w["grid"], combat, story, src, opts, sp)
	var res := ""
	var t := 0
	var said := []
	while res == "" and t < 30:
		res = runner.tick()
		t += 1
		if replay.is_empty() and t == 3:
			said.append(runner.story_command("buy", "seo_cart"))
		if replay.is_empty() and t == 5:
			said.append(runner.story_command("buy", "lantern_bar"))
	var out := {"hash": runner.state_hash(), "result": res, "replay": runner.result()["replay"], "said": said,
		"hp": float(combat.player["hp"]), "credits": int(combat.player["credits"])}
	story.free()
	return out


func test_buy_command_replays() -> void:
	var a := _m412_run()
	check(a["said"] == [true, false], "the cart sells at tick 3, the bar refuses from the street (%s)" % [a["said"]])
	var rows: Array = a["replay"]["story"]
	check(rows.size() == 1 and rows[0][1] == "buy" and rows[0][2] == "seo_cart", "one buy row recorded (%s)" % [rows])
	check(a["hp"] == 90.0 and a["credits"] == 60, "hp 90, credits 60 (%s, %s)" % [a["hp"], a["credits"]])
	check(int(a["replay"]["replay_version"]) == ReplayCodec.REPLAY_VERSION and ReplayCodec.REPLAY_VERSION == 4, "replay version 4")
	check(BotRunner.refusal(a["replay"]) == "", "the replay is not refused")
	var replay: Dictionary = ReplayCodec._ints(JSON.parse_string(JSON.stringify(a["replay"])))
	var b := _m412_run(replay)
	check(b["result"] == "done" and b["hash"] == a["hash"], "played back: done, same hash (%s, %s / %s)" % [b["result"], b["hash"], a["hash"]])
	var c := _m412_run(replay, true)
	check(c["result"] == "diverged" and c["credits"] == 100, "played back out of reach: refused, diverged (%s)" % c["result"])


func _m412_region0_run() -> Dictionary:
	if _m412_region0.is_empty():
		_m412_region0 = BotRunner.run_headless("REGION-0", {"generation_version": 2})
	return _m412_region0


func test_bot_never_buys() -> void:
	for rows in [_canon_case_run()["replay"]["story"], _m412_region0_run()["replay"]["story"]]:
		check(not rows.any(func(r) -> bool: return String(r[1]) == "buy"), "no buy row in the bot's replay")


func test_vendors_change_nothing() -> void:
	var r := _m412_region0_run()
	check(int(r["state_hash"]) == int(BOT_HASHES["REGION-0"][1]), "REGION-0 keeps its hash (%d)" % r["state_hash"])
	check(int(_quest_run()["hash"]) == QUEST_RUN_HASH, "the quest run keeps its hash")
	var w := make_region_world()
	check(w["combat"].to_save()["player"].keys() == PLAYER_SAVE_KEYS, "the save's player keys are the same (%s)" % [w["combat"].to_save()["player"].keys()])
	w["story"].free()


func test_vendor_text_table() -> void:
	var t := CaseText.load_table(CaseText.VENDORS_PATH)
	var tk: Array = t.keys()
	check(tk == CombatData.VENDORS.keys(), "the table has the sellers' keys (%s)" % [tk])
	var clock := RegEx.create_from_string("\\d")
	for id in t:
		var row: Dictionary = t[id]
		check(row.keys() == CaseText.VENDOR_KEYS, "%s: exactly the six keys (%s)" % [id, row.keys()])
		for k in row:
			var v = row[k]
			check(v is String and v != "" and clock.search(v) == null and not String(v).contains("truth:"), "%s.%s: a line with no digit" % [id, k])
			var filled := CaseText.vendor_line(id, k, {"price": 999, "credits": 99999})
			check(filled.length() <= 60, "%s.%s fits 60 characters filled (%d)" % [id, k, filled.length()])
		var offer := String(row["offer"])
		check(offer.contains("{price}") and offer.contains("{credits}") and offer.begins_with(String(row["item"])), "%s: offer holds both slots and starts with the item" % id)
		check(String(row["bought"]).contains("{price}"), "%s: bought holds the price" % id)
		for k in ["shut", "bought", "credits", "full"]:
			check(String(row[k]).ends_with("."), "%s.%s ends with a full stop" % [id, k])
		var item := String(row["item"])
		check(item == item.to_lower() and not item.contains(" ") and item.length() <= 12, "%s: the item is one lower-case word" % id)
	check(CaseText.vendor_line("seo_cart", "offer", {"price": 40, "credits": 115}) == "broth, 40 credits (you have 115)", "the cart's offer filled")
	check(CaseText.vendor_line("seo_cart", "bought", {"price": 40}) == "Broth. 40 credits.", "the cart's bought line")
	check(CaseText.vendor_line("nope", "offer") == "" and CaseText.vendor_line("seo_cart", "nope") == "", "unknown: empty")


func test_vend_prompt_words() -> void:
	check(Hud.vend_text("seo_cart", 115) == "broth, 40 credits (you have 115)", "the cart's offer (%s)" % Hud.vend_text("seo_cart", 115))
	check(Hud.prompt_line("enter", "x", false) == "E: enter", "an action wins over a note")
	check(Hud.prompt_line("", "The cart is shuttered.", true) == "The cart is shuttered.", "a note with no key")
	check(Hud.prompt_line("", "", true) == "", "nothing")
	var font := ThemeDB.fallback_font
	for id in CombatData.VENDORS:
		for line in [Hud.prompt_text(CaseText.vendor_line(id, "offer", {"price": 999, "credits": 99999}), true), CaseText.vendor_line(id, "shut")]:
			var wd := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.PROMPT_SIZE).x
			check(wd <= 1280.0 - 2.0 * Hud.MARGIN, "'%s' fits 1280 wide (%d)" % [line, wd])


func test_vend_marks() -> void:
	var w := _m412_world()
	var cw: CaseWorld = w["cw"]
	var combat: CombatSystem = w["combat"]
	var story: StoryDirector = w["story"]
	var rows: Array = w["rows"].call()
	var ids := func(marks: Array) -> Array: return marks.map(func(m: Dictionary) -> String: return m["id"])
	check(ids.call(cw.vend_marks(combat, rows)) == ["seo_cart", "lantern_bar"], "hurt and able to pay: both marked")
	combat.player["hp"] = combat.player["max_hp"]
	check(cw.vend_marks(combat, rows).is_empty(), "full health: none")
	combat.player["hp"] = 40.0
	combat.player["credits"] = 39
	check(cw.vend_marks(combat, rows).is_empty(), "39 credits: none")
	combat.player["credits"] = 100
	var gone := rows.filter(func(r: Dictionary) -> bool: return r["person"] != "seo")
	check(ids.call(cw.vend_marks(combat, gone)) == ["lantern_bar"], "Seo gone: only the bar")
	var marks := cw.vend_marks(combat, rows)
	var view := WorldView3D.new()
	var rig := CameraRig.new()
	view.build(w["district"], combat, story, rig, w["region"])
	var state := JSON.stringify([combat.to_save(), story.to_save()])
	view.set_vend_marks([marks[0]])
	view.sync(0.016)
	check(view.vend_views.size() == 1, "the cart's mark on the street: one marker")
	view.set_vend_marks([marks[1]])
	view.sync(0.016)
	check(view.vend_views.size() == 0, "the bar's mark from the street: none (another space)")
	view.set_vend_marks([])
	view.sync(0.016)
	check(view.vend_views.size() == 0, "no marks: none")
	view.set_vend_marks(marks)
	for i in 60:
		view.sync(0.016)
	check(JSON.stringify([combat.to_save(), story.to_save()]) == state, "sixty frames change nothing")
	view.free()
	rig.free()
	story.free()


func test_meal_budget() -> void:
	var total := 0
	for z in CombatData.ZONE_ROSTERS:
		for tok in CombatData.ZONE_ROSTERS[z]:
			if tok == "swarm_pack":
				total += 3 * int(CombatData.ROLES["swarm"]["credits"])
			else:
				total += int(CombatData.ROLES[tok]["credits"])
	check(total == 522, "the rosters pay 522 (%d)" % total)
	var all := total + int(CombatData.ROLES["warden"]["credits"])
	check(all == 672, "with the Warden 672 (%d)" % all)
	check(all / CombatData.vendor_price("seo_cart") == 16, "sixteen meals at the cart")
	for id in CombatData.VENDORS:
		var meals := all / CombatData.vendor_price(id)
		check(meals >= 8 and meals <= 24, "%s: %d meals, inside 8 to 24" % [id, meals])
