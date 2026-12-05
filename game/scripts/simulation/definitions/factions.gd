extends RefCounted

const DEFAULT_FACTION := "usa"
const DEFAULT_SKIRMISH := {1: "usa", 2: "usa"}

const FACTIONS := {
	"usa": {
		"display_name": "United States",
		"short_name": "USA",
		"start_building": "usa_command_center",
		"start_unit": "usa_builder",
		"build_order": ["usa_power_plant", "usa_supply_center", "usa_barracks", "usa_factory", "usa_heavy_factory"],
		"bot_collectors_per_supply_center": 3,
		"bot_vehicle_share": 70,
		"bot_after_first_wave": ["usa_heavy_factory"],
		"bot_line_per_heavy": 2,
		"units_for": {"usa_barracks": ["usa_rifle_infantry", "usa_rocket_infantry"], "usa_factory": ["usa_tank", "usa_light_vehicle"], "usa_heavy_factory": ["usa_heavy_tank"]},
	},
	"china": {
		"display_name": "China",
		"short_name": "China",
		"start_building": "china_command_center",
		"start_unit": "china_builder",
		"build_order": ["china_power_plant", "china_supply_center", "china_barracks", "china_factory", "china_heavy_factory"],
		"bot_collectors_per_supply_center": 4,
		"bot_vehicle_share": 70,
		"bot_after_first_wave": ["china_heavy_factory"],
		"bot_line_per_heavy": 2,
		"units_for": {"china_barracks": ["china_rifle_infantry", "china_rocket_infantry"], "china_factory": ["china_tank", "china_light_vehicle"], "china_heavy_factory": ["china_heavy_tank"]},
	},
	"frc": {
		"display_name": "Free Resistance Coalition",
		"short_name": "FRC",
		"start_building": "frc_command_center",
		"start_unit": "frc_builder",
		"build_order": ["frc_supply_center", "frc_barracks", "frc_factory", "frc_defence", "frc_heavy_factory"],
		"bot_collectors_per_supply_center": 6,
		"bot_vehicle_share": 70,
		"bot_after_first_wave": ["frc_heavy_factory"],
		"bot_line_per_heavy": 2,
		"units_for": {"frc_barracks": ["frc_rifle_infantry", "frc_rocket_infantry", "frc_suicide_infantry"], "frc_factory": ["frc_tank", "frc_light_vehicle"], "frc_heavy_factory": ["frc_heavy_tank"]},
	},
}
