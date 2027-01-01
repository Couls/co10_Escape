// Reports how far each kind of weapon is heard, with and without a suppressor
{
	_x params ["_weapon", "_suppressor"];
	if (isClass (configFile >> "CfgWeapons" >> _weapon)) then {
		private _magazine = (compatibleMagazines _weapon) param [0, ""];
		private _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
		private _openRange = [_weapon, _ammo] call DUO_fnc_hearingRange;
		private _suppressedRange = [_weapon, _ammo, _suppressor] call DUO_fnc_hearingRange;
		(format ["hearing %1: %2 m, with %3: %4 m", _weapon, round _openRange, _suppressor, round _suppressedRange]) call DUO_test_note;
	};
} forEach [
	["hgun_P07_F", "muzzle_snds_L"],
	["arifle_Mk20_F", "muzzle_snds_M"],
	["arifle_MX_F", "muzzle_snds_H"],
	["srifle_DMR_04_F", ""],
	["srifle_GM6_F", ""],
	["rhs_weap_makarov_pm", ""],
	["rhsusf_weap_glock17g4", "rhsusf_acc_omega9k"],
	["rhsusf_weap_m1911a1", ""],
	["rhs_weap_ak74m", "rhs_acc_dtk4short"],
	["rhs_weap_ak74m", "rhs_acc_dtk"],
	["rhs_weap_akm", "rhs_acc_pbs1"],
	["rhs_weap_m4a1", "rhsusf_acc_nt4_black"],
	["rhs_weap_pkp", ""],
	["rhs_weap_m240B", ""],
	["rhs_weap_asval", ""],
	["rhs_weap_vss", ""],
	["rhs_weap_M590_5RD", ""],
	["rhs_weap_m82a1", ""]
];
