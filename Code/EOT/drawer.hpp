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
		// The cover, note and document sleeve sit behind the same actions as every other drawer.
		class Wallet: EOT_PanelScroll
		{
			idc = 7310;
			x = "safezoneX + 0.677 * safezoneW";
			y = "safezoneY + 0.196 * safezoneH";
			w = "0.306 * safezoneW";
			h = "0.568 * safezoneH";
			class controls
			{
				class Leather: EOT_PanelText
				{
					x = 0;
					y = 0;
					w = "0.306 * safezoneW";
					h = "0.568 * safezoneH";
					colorBackground[] = {0.15, 0.07, 0.04, 1};
				};
				class Piping: Leather
				{
					x = "0.004 * safezoneW";
					y = "0.006 * safezoneH";
					w = "0.298 * safezoneW";
					h = "0.556 * safezoneH";
					colorBackground[] = {0.70, 0.46, 0.26, 1};
				};
				class Lining: Leather
				{
					x = "0.005 * safezoneW";
					y = "0.008 * safezoneH";
					w = "0.296 * safezoneW";
					h = "0.552 * safezoneH";
					colorBackground[] = {0.28, 0.14, 0.08, 1};
				};
				class NoteBehind: Leather
				{
					x = "0.164 * safezoneW";
					y = "0.015 * safezoneH";
					w = "0.108 * safezoneW";
					h = "0.049 * safezoneH";
					colorBackground[] = {0.71, 0.67, 0.47, 1};
				};
				class Cash: NoteBehind
				{
					idc = 7311;
					x = "0.158 * safezoneW";
					y = "0.022 * safezoneH";
					h = "0.035 * safezoneH";
					style = 2;
					font = "RobotoCondensedBold";
					colorBackground[] = {0.74, 0.84, 0.65, 1};
					colorText[] = {0.08, 0.20, 0.13, 1};
				};
				class Foil: Cash
				{
					idc = -1;
					x = "0.165 * safezoneW";
					w = "0.004 * safezoneW";
					colorBackground[] = {0.41, 0.63, 0.56, 1};
				};
				class Card: Leather
				{
					x = "0.017 * safezoneW";
					y = "0.057 * safezoneH";
					w = "0.272 * safezoneW";
					h = "0.161 * safezoneH";
					colorBackground[] = {0.94, 0.89, 0.75, 1};
				};
				class Sleeve: Leather
				{
					x = "0.008 * safezoneW";
					y = "0.194 * safezoneH";
					w = "0.290 * safezoneW";
					h = "0.035 * safezoneH";
					style = 2;
					font = "RobotoCondensedBold";
					sizeEx = "0.017 * safezoneH";
					text = "DOCUMENT POUCH";
					colorText[] = {0.98, 0.80, 0.53, 1};
					colorBackground[] = {0.38, 0.20, 0.11, 1};
				};
				class Stitch: Sleeve
				{
					text = "";
					h = "0.002 * safezoneH";
					colorBackground[] = {0.77, 0.56, 0.34, 1};
				};
			};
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
		class WalletScroll: EOT_PanelScroll
		{
			idc = 7312;
			x = "safezoneX + 0.699 * safezoneW";
			y = "safezoneY + 0.259 * safezoneH";
			w = "0.263 * safezoneW";
			h = "0.126 * safezoneH";
			class controls
			{
				class Details: EOT_PanelMessages
				{
					idc = 7313;
					x = 0;
					y = 0;
					w = "0.253 * safezoneW";
					h = "0.126 * safezoneH";
					colorBackground[] = {0, 0, 0, 0};
				};
			};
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
