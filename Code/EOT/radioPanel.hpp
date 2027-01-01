// Escape 2.0: the radio as a window, drawn as a handset at the right so that the world stays in view
class EOT_PanelText
{
	type = 0;
	idc = -1;
	style = 0;
	font = "RobotoCondensed";
	sizeEx = "0.022 * safezoneH";
	colorText[] = {0.9, 0.9, 0.85, 1};
	colorBackground[] = {0, 0, 0, 0};
	shadow = 0;
	text = "";
};
class EOT_PanelMessages
{
	type = 13;
	idc = -1;
	style = 0;
	size = "0.021 * safezoneH";
	colorText[] = {0.9, 0.9, 0.85, 1};
	colorBackground[] = {0.05, 0.06, 0.05, 1};
	shadow = 0;
	text = "";
	class Attributes
	{
		font = "RobotoCondensed";
		color = "#e6e6d9";
		align = "left";
		valign = "top";
	};
};
// Scrolls when its text is longer than the window
class EOT_PanelScroll
{
	type = 15;
	idc = -1;
	style = 16;
	shadow = 0;
	class VScrollbar
	{
		width = "0.008 * safezoneW";
		autoScrollEnabled = 0;
		autoScrollSpeed = -1;
		autoScrollDelay = 5;
		autoScrollRewind = 0;
		color[] = {1, 1, 1, 0.6};
		colorActive[] = {1, 1, 1, 1};
		colorDisabled[] = {1, 1, 1, 0.3};
		thumb = "\A3\ui_f\data\gui\cfg\scrollbar\thumb_ca.paa";
		arrowEmpty = "\A3\ui_f\data\gui\cfg\scrollbar\arrowEmpty_ca.paa";
		arrowFull = "\A3\ui_f\data\gui\cfg\scrollbar\arrowFull_ca.paa";
		border = "\A3\ui_f\data\gui\cfg\scrollbar\border_ca.paa";
		shadow = 0;
	};
	class HScrollbar: VScrollbar
	{
		width = 0;
		height = 0;
	};
};
class EOT_PanelButton
{
	type = 1;
	idc = -1;
	style = 2;
	font = "RobotoCondensedBold";
	sizeEx = "0.021 * safezoneH";
	text = "";
	colorText[] = {0.9, 0.9, 0.85, 1};
	colorDisabled[] = {0.9, 0.9, 0.85, 0.25};
	colorBackground[] = {0.16, 0.18, 0.15, 1};
	colorBackgroundDisabled[] = {0.10, 0.11, 0.10, 1};
	colorBackgroundActive[] = {0.30, 0.34, 0.27, 1};
	colorFocused[] = {0.22, 0.25, 0.20, 1};
	colorShadow[] = {0, 0, 0, 0};
	colorBorder[] = {0, 0, 0, 1};
	borderSize = 0;
	offsetX = 0;
	offsetY = 0;
	offsetPressedX = 0.001;
	offsetPressedY = 0.001;
	shadow = 0;
	soundEnter[] = {"", 0, 1};
	soundPush[] = {"", 0, 1};
	soundClick[] = {"\A3\ui_f\data\sound\RscButton\soundClick", 0.07, 1};
	soundEscape[] = {"", 0, 1};
};
class EOT_PanelList
{
	type = 5;
	idc = -1;
	style = 16;
	font = "RobotoCondensed";
	sizeEx = "0.023 * safezoneH";
	rowHeight = "0.027 * safezoneH";
	colorText[] = {0.9, 0.9, 0.85, 1};
	colorDisabled[] = {0.9, 0.9, 0.85, 0.25};
	colorBackground[] = {0.05, 0.06, 0.05, 1};
	colorSelect[] = {1, 1, 1, 1};
	colorSelect2[] = {1, 1, 1, 1};
	colorSelectBackground[] = {0.25, 0.32, 0.22, 1};
	colorSelectBackground2[] = {0.25, 0.32, 0.22, 1};
	colorTextRight[] = {0.62, 0.82, 0.56, 1};
	colorSelectRight[] = {0.62, 0.82, 0.56, 1};
	colorSelect2Right[] = {0.62, 0.82, 0.56, 1};
	colorPicture[] = {1, 1, 1, 1};
	colorPictureSelected[] = {1, 1, 1, 1};
	colorPictureDisabled[] = {1, 1, 1, 0.25};
	colorPictureRight[] = {1, 1, 1, 1};
	colorPictureRightSelected[] = {1, 1, 1, 1};
	colorPictureRightDisabled[] = {1, 1, 1, 0.25};
	soundSelect[] = {"\A3\ui_f\data\sound\RscListbox\soundSelect", 0.07, 1};
	autoScrollSpeed = -1;
	autoScrollDelay = 5;
	autoScrollRewind = 0;
	maxHistoryDelay = 1;
	shadow = 0;
	onLBDblClick = "call EOT_fnc_pressTune";
	class ListScrollBar
	{
		color[] = {1, 1, 1, 0.6};
		colorActive[] = {1, 1, 1, 1};
		colorDisabled[] = {1, 1, 1, 0.3};
		thumb = "\A3\ui_f\data\gui\cfg\scrollbar\thumb_ca.paa";
		arrowEmpty = "\A3\ui_f\data\gui\cfg\scrollbar\arrowEmpty_ca.paa";
		arrowFull = "\A3\ui_f\data\gui\cfg\scrollbar\arrowFull_ca.paa";
		border = "\A3\ui_f\data\gui\cfg\scrollbar\border_ca.paa";
	};
};
class EOT_RadioPanel
{
	idd = 7200;
	movingEnable = 0;
	enableSimulation = 1;
	onLoad = "uiNamespace setVariable ['EOT_RadioPanel', _this select 0]";
	onUnload = "uiNamespace setVariable ['EOT_RadioPanel', displayNull]";
	onKeyDown = "_this call EOT_fnc_onKeyDown";
	class controlsBackground
	{
		class Antenna: EOT_PanelText
		{
			x = "safezoneX + 0.715 * safezoneW";
			y = "safezoneY + 0.090 * safezoneH";
			w = "0.010 * safezoneW";
			h = "0.110 * safezoneH";
			colorBackground[] = {0.05, 0.05, 0.05, 1};
		};
		class Knob: EOT_PanelText
		{
			x = "safezoneX + 0.890 * safezoneW";
			y = "safezoneY + 0.178 * safezoneH";
			w = "0.022 * safezoneW";
			h = "0.022 * safezoneH";
			colorBackground[] = {0.10, 0.10, 0.09, 1};
		};
		class KnobSmall: EOT_PanelText
		{
			x = "safezoneX + 0.920 * safezoneW";
			y = "safezoneY + 0.184 * safezoneH";
			w = "0.014 * safezoneW";
			h = "0.016 * safezoneH";
			colorBackground[] = {0.10, 0.10, 0.09, 1};
		};
		class Edge: EOT_PanelText
		{
			x = "safezoneX + 0.697 * safezoneW";
			y = "safezoneY + 0.196 * safezoneH";
			w = "0.256 * safezoneW";
			h = "0.784 * safezoneH";
			colorBackground[] = {0.04, 0.05, 0.04, 1};
		};
		class Body: EOT_PanelText
		{
			x = "safezoneX + 0.700 * safezoneW";
			y = "safezoneY + 0.200 * safezoneH";
			w = "0.250 * safezoneW";
			h = "0.776 * safezoneH";
			colorBackground[] = {0.13, 0.15, 0.12, 1};
		};
		class Bezel: EOT_PanelText
		{
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.215 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.100 * safezoneH";
			colorBackground[] = {0.03, 0.03, 0.03, 1};
		};
		class Screen: EOT_PanelText
		{
			x = "safezoneX + 0.716 * safezoneW";
			y = "safezoneY + 0.221 * safezoneH";
			w = "0.218 * safezoneW";
			h = "0.088 * safezoneH";
			colorBackground[] = {0.55, 0.66, 0.45, 1};
		};
	};
	class controls
	{
		class Channel: EOT_PanelText
		{
			idc = 7201;
			x = "safezoneX + 0.720 * safezoneW";
			y = "safezoneY + 0.225 * safezoneH";
			w = "0.120 * safezoneW";
			h = "0.045 * safezoneH";
			sizeEx = "0.042 * safezoneH";
			font = "EtelkaMonospacePro";
			colorText[] = {0.08, 0.12, 0.06, 1};
		};
		class NetName: EOT_PanelText
		{
			idc = 7202;
			x = "safezoneX + 0.720 * safezoneW";
			y = "safezoneY + 0.272 * safezoneH";
			w = "0.200 * safezoneW";
			h = "0.030 * safezoneH";
			sizeEx = "0.024 * safezoneH";
			font = "EtelkaMonospacePro";
			colorText[] = {0.08, 0.12, 0.06, 1};
		};
		class Bar1: EOT_PanelText
		{
			idc = 7211;
			x = "safezoneX + 0.893 * safezoneW";
			y = "safezoneY + 0.256 * safezoneH";
			w = "0.005 * safezoneW";
			h = "0.012 * safezoneH";
		};
		class Bar2: EOT_PanelText
		{
			idc = 7212;
			x = "safezoneX + 0.901 * safezoneW";
			y = "safezoneY + 0.250 * safezoneH";
			w = "0.005 * safezoneW";
			h = "0.018 * safezoneH";
		};
		class Bar3: EOT_PanelText
		{
			idc = 7213;
			x = "safezoneX + 0.909 * safezoneW";
			y = "safezoneY + 0.244 * safezoneH";
			w = "0.005 * safezoneW";
			h = "0.024 * safezoneH";
		};
		class Bar4: EOT_PanelText
		{
			idc = 7214;
			x = "safezoneX + 0.917 * safezoneW";
			y = "safezoneY + 0.238 * safezoneH";
			w = "0.005 * safezoneW";
			h = "0.030 * safezoneH";
		};
		class Bar5: EOT_PanelText
		{
			idc = 7215;
			x = "safezoneX + 0.925 * safezoneW";
			y = "safezoneY + 0.232 * safezoneH";
			w = "0.005 * safezoneW";
			h = "0.036 * safezoneH";
		};
		class Channels: EOT_PanelList
		{
			idc = 7204;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.330 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.110 * safezoneH";
		};
		class Tune: EOT_PanelButton
		{
			idc = 7205;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.450 * safezoneH";
			w = "0.109 * safezoneW";
			h = "0.034 * safezoneH";
			text = "TUNE";
			action = "call EOT_fnc_pressTune";
		};
		class Scan: EOT_PanelButton
		{
			idc = 7206;
			x = "safezoneX + 0.829 * safezoneW";
			y = "safezoneY + 0.450 * safezoneH";
			w = "0.109 * safezoneW";
			h = "0.034 * safezoneH";
			text = "SCAN";
			action = "['scan', 'panel'] call EOT_fnc_useVerb";
		};
		class Earpiece: EOT_PanelButton
		{
			idc = 7221;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.492 * safezoneH";
			w = "0.070 * safezoneW";
			h = "0.034 * safezoneH";
			text = "EARPIECE";
			action = "['EARPIECE'] call EOT_fnc_pressMode";
		};
		class Speaker: EOT_PanelButton
		{
			idc = 7222;
			x = "safezoneX + 0.790 * safezoneW";
			y = "safezoneY + 0.492 * safezoneH";
			w = "0.070 * safezoneW";
			h = "0.034 * safezoneH";
			text = "SPEAKER";
			action = "['SPEAKER'] call EOT_fnc_pressMode";
		};
		class Off: EOT_PanelButton
		{
			idc = 7223;
			x = "safezoneX + 0.868 * safezoneW";
			y = "safezoneY + 0.492 * safezoneH";
			w = "0.070 * safezoneW";
			h = "0.034 * safezoneH";
			text = "OFF";
			action = "['OFF'] call EOT_fnc_pressMode";
		};
		class Recent: EOT_PanelScroll
		{
			idc = 7208;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.538 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.120 * safezoneH";
			class controls
			{
				class Messages: EOT_PanelMessages
				{
					idc = 7218;
					x = 0;
					y = 0;
					w = "0.217 * safezoneW";
					h = "0.120 * safezoneH";
				};
			};
		};
		class CallPickup: EOT_PanelButton
		{
			idc = 7207;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.668 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.034 * safezoneH";
			text = "CALL FOR PICKUP";
			action = "call EOT_fnc_pressCall";
			colorBackground[] = {0.15, 0.28, 0.14, 1};
		};
		class ZoneNear: EOT_PanelButton
		{
			idc = 7231;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.710 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.034 * safezoneH";
			text = "";
			action = "[0] call EOT_fnc_pressZone";
			colorBackground[] = {0.15, 0.28, 0.14, 1};
			sizeEx = "0.018 * safezoneH";
		};
		class ZoneFar: EOT_PanelButton
		{
			idc = 7232;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.752 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.034 * safezoneH";
			text = "";
			action = "[1] call EOT_fnc_pressZone";
			colorBackground[] = {0.15, 0.28, 0.14, 1};
			sizeEx = "0.018 * safezoneH";
		};
		class SpeakText: EOT_PanelMessages
		{
			idc = 7240;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.792 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.068 * safezoneH";
			size = "0.018 * safezoneH";
		};
		class Speak1: EOT_PanelButton
		{
			idc = 7241;
			x = "safezoneX + 0.712 * safezoneW";
			y = "safezoneY + 0.864 * safezoneH";
			w = "0.226 * safezoneW";
			h = "0.024 * safezoneH";
			sizeEx = "0.018 * safezoneH";
			action = "[0] call EOT_fnc_pressSpeak";
		};
		class Speak2: Speak1
		{
			idc = 7242;
			y = "safezoneY + 0.890 * safezoneH";
			action = "[1] call EOT_fnc_pressSpeak";
		};
		class Speak3: Speak1
		{
			idc = 7243;
			y = "safezoneY + 0.916 * safezoneH";
			action = "[2] call EOT_fnc_pressSpeak";
		};
		class Speak4: Speak1
		{
			idc = 7244;
			y = "safezoneY + 0.942 * safezoneH";
			h = "0.028 * safezoneH";
			action = "[3] call EOT_fnc_pressSpeak";
			colorBackground[] = {0.15, 0.28, 0.14, 1};
		};
		class Close: EOT_PanelButton
		{
			idc = 7209;
			x = "safezoneX + 0.928 * safezoneW";
			y = "safezoneY + 0.204 * safezoneH";
			w = "0.018 * safezoneW";
			h = "0.022 * safezoneH";
			text = "X";
			action = "closeDialog 0";
			colorBackground[] = {0, 0, 0, 0};
		};
	};
};
