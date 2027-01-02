// Escape 2.0: the drawer for everything with choices. It stays at the right, so that the strips and the world
// remain in view. Uses the controls of radioPanel.hpp
class EOT_Drawer
{
	idd = 7300;
	movingEnable = 0;
	enableSimulation = 1;
	onLoad = "uiNamespace setVariable ['EOT_Drawer', _this select 0]";
	onUnload = "uiNamespace setVariable ['EOT_Drawer', displayNull]";
	onKeyDown = "_this call EOT_fnc_onKeyDown";
	class controlsBackground
	{
		class Edge: EOT_PanelText
		{
			x = "safezoneX + 0.677 * safezoneW";
			y = "safezoneY + 0.196 * safezoneH";
			w = "0.306 * safezoneW";
			h = "0.568 * safezoneH";
			colorBackground[] = {0.04, 0.05, 0.04, 1};
		};
		class Body: EOT_PanelText
		{
			x = "safezoneX + 0.680 * safezoneW";
			y = "safezoneY + 0.200 * safezoneH";
			w = "0.300 * safezoneW";
			h = "0.560 * safezoneH";
			colorBackground[] = {0.13, 0.15, 0.12, 0.95};
		};
	};
	class controls
	{
		class Title: EOT_PanelText
		{
			idc = 7301;
			x = "safezoneX + 0.690 * safezoneW";
			y = "safezoneY + 0.208 * safezoneH";
			w = "0.255 * safezoneW";
			h = "0.030 * safezoneH";
			font = "RobotoCondensedBold";
			colorText[] = {0.88, 0.69, 0.31, 1};
		};
		class Lines: EOT_PanelMessages
		{
			idc = 7302;
			x = "safezoneX + 0.690 * safezoneW";
			y = "safezoneY + 0.245 * safezoneH";
			w = "0.280 * safezoneW";
			h = "0.170 * safezoneH";
		};
		class Rows: EOT_PanelList
		{
			idc = 7303;
			x = "safezoneX + 0.690 * safezoneW";
			y = "safezoneY + 0.425 * safezoneH";
			w = "0.280 * safezoneW";
			h = "0.280 * safezoneH";
			onLBDblClick = "call EOT_fnc_pressRow";
		};
		class Pick: EOT_PanelButton
		{
			idc = 7304;
			x = "safezoneX + 0.690 * safezoneW";
			y = "safezoneY + 0.715 * safezoneH";
			w = "0.280 * safezoneW";
			h = "0.034 * safezoneH";
			text = "DO IT";
			action = "call EOT_fnc_pressRow";
			colorBackground[] = {0.15, 0.28, 0.14, 1};
		};
		class Close: EOT_PanelButton
		{
			idc = 7309;
			x = "safezoneX + 0.958 * safezoneW";
			y = "safezoneY + 0.204 * safezoneH";
			w = "0.018 * safezoneW";
			h = "0.022 * safezoneH";
			text = "X";
			action = "closeDialog 0";
			colorBackground[] = {0, 0, 0, 0};
		};
	};
};
