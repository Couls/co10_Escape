// Escape 2.0: the radio strip and the guard strip. Each has its own layer, so they never replace each other
class EOT_StripText
{
	type = 0;
	idc = -1;
	style = 0;
	font = "RobotoCondensedBold";
	sizeEx = "0.022 * safezoneH";
	colorText[] = {0.9, 0.9, 0.85, 1};
	colorBackground[] = {0, 0, 0, 0};
	shadow = 1;
	text = "";
	x = 0;
	y = 0;
	w = 0;
	h = "0.026 * safezoneH";
};
class EOT_StripMessage
{
	type = 13;
	idc = -1;
	style = 0;
	font = "RobotoCondensed";
	size = "0.026 * safezoneH";
	colorText[] = {1, 1, 1, 1};
	colorBackground[] = {0, 0, 0, 0};
	shadow = 1;
	text = "";
	x = 0;
	y = 0;
	w = 0;
	h = "0.06 * safezoneH";
	class Attributes
	{
		font = "RobotoCondensed";
		color = "#ffffff";
		align = "left";
		valign = "top";
		shadow = 1;
	};
};
class EOT_RadioStrip
{
	idd = -1;
	duration = 1e6;
	fadeIn = 0;
	fadeOut = 0.3;
	onLoad = "uiNamespace setVariable ['EOT_RadioStrip', _this select 0]";
	onUnload = "uiNamespace setVariable ['EOT_RadioStrip', displayNull]";
	class controls
	{
		class Background: EOT_StripText
		{
			x = "safezoneX + 0.01 * safezoneW";
			y = "safezoneY + 0.732 * safezoneH";
			w = "0.33 * safezoneW";
			h = "0.148 * safezoneH";
			colorBackground[] = {0.05, 0.07, 0.05, 0.65};
		};
		class Call: EOT_StripText
		{
			idc = 7001;
			x = "safezoneX + 0.015 * safezoneW";
			y = "safezoneY + 0.737 * safezoneH";
			w = "0.06 * safezoneW";
			colorText[] = {0.65, 0.9, 0.65, 1};
		};
		class NetName: Call
		{
			idc = 7002;
			x = "safezoneX + 0.075 * safezoneW";
			w = "0.10 * safezoneW";
			colorText[] = {0.9, 0.9, 0.85, 1};
		};
		class Mode: NetName
		{
			idc = 7003;
			x = "safezoneX + 0.175 * safezoneW";
			w = "0.06 * safezoneW";
			colorText[] = {0.7, 0.7, 0.7, 1};
		};
		class Source: NetName
		{
			idc = 7004;
			x = "safezoneX + 0.235 * safezoneW";
			w = "0.065 * safezoneW";
		};
		class Message: EOT_StripMessage
		{
			idc = 7005;
			x = "safezoneX + 0.015 * safezoneW";
			y = "safezoneY + 0.767 * safezoneH";
			w = "0.32 * safezoneW";
			// Four lines. EOT_fnc_pageLength has to fit this width and this size of text
			h = "0.108 * safezoneH";
		};
		class Bar1: EOT_StripText
		{
			idc = 7011;
			x = "safezoneX + 0.305 * safezoneW";
			y = "safezoneY + 0.755 * safezoneH";
			w = "0.004 * safezoneW";
			h = "0.006 * safezoneH";
		};
		class Bar2: Bar1
		{
			idc = 7012;
			x = "safezoneX + 0.311 * safezoneW";
			y = "safezoneY + 0.751 * safezoneH";
			h = "0.010 * safezoneH";
		};
		class Bar3: Bar1
		{
			idc = 7013;
			x = "safezoneX + 0.317 * safezoneW";
			y = "safezoneY + 0.747 * safezoneH";
			h = "0.014 * safezoneH";
		};
		class Bar4: Bar1
		{
			idc = 7014;
			x = "safezoneX + 0.323 * safezoneW";
			y = "safezoneY + 0.743 * safezoneH";
			h = "0.018 * safezoneH";
		};
		class Bar5: Bar1
		{
			idc = 7015;
			x = "safezoneX + 0.329 * safezoneW";
			y = "safezoneY + 0.739 * safezoneH";
			h = "0.022 * safezoneH";
		};
	};
};
class EOT_GuardStrip
{
	idd = -1;
	duration = 1e6;
	fadeIn = 0;
	fadeOut = 0.3;
	onLoad = "uiNamespace setVariable ['EOT_GuardStrip', _this select 0]";
	onUnload = "uiNamespace setVariable ['EOT_GuardStrip', displayNull]";
	class controls
	{
		class Background: EOT_StripText
		{
			x = "safezoneX + 0.35 * safezoneW";
			y = "safezoneY + 0.80 * safezoneH";
			w = "0.30 * safezoneW";
			h = "0.08 * safezoneH";
			colorBackground[] = {0.05, 0.04, 0.02, 0.7};
		};
		class Edge: Background
		{
			w = "0.003 * safezoneW";
			colorBackground[] = {1, 0.69, 0.1, 1};
		};
		class Speaker: EOT_StripText
		{
			idc = 7101;
			x = "safezoneX + 0.357 * safezoneW";
			y = "safezoneY + 0.805 * safezoneH";
			w = "0.28 * safezoneW";
			colorText[] = {1, 0.69, 0.1, 1};
		};
		class Caption: EOT_StripMessage
		{
			idc = 7102;
			x = "safezoneX + 0.357 * safezoneW";
			y = "safezoneY + 0.832 * safezoneH";
			w = "0.285 * safezoneW";
			h = "0.045 * safezoneH";
		};
	};
};
// The plate of a vehicle and what there is to say about it. The plate has the proportions of a real one, 520 to 112
class EOT_PlateCard
{
	idd = -1;
	duration = 1e6;
	fadeIn = 0.1;
	fadeOut = 0.3;
	onLoad = "uiNamespace setVariable ['EOT_PlateCard', _this select 0]";
	onUnload = "uiNamespace setVariable ['EOT_PlateCard', displayNull]";
	class controls
	{
		class Edge: EOT_StripText
		{
			x = "safezoneX + 0.958 * safezoneW - 0.328 * safezoneH";
			y = "safezoneY + 0.300 * safezoneH";
			w = "0.328 * safezoneH";
			h = "0.004 * safezoneH";
			colorBackground[] = {0.88, 0.69, 0.31, 1};
		};
		class Background: EOT_StripText
		{
			x = "safezoneX + 0.958 * safezoneW - 0.328 * safezoneH";
			y = "safezoneY + 0.304 * safezoneH";
			w = "0.328 * safezoneH";
			h = "0.252 * safezoneH";
			colorBackground[] = {0.051, 0.059, 0.047, 1};
		};
		class Title: EOT_StripText
		{
			x = "safezoneX + 0.958 * safezoneW - 0.317 * safezoneH";
			y = "safezoneY + 0.310 * safezoneH";
			w = "0.306 * safezoneH";
			colorText[] = {0.88, 0.69, 0.31, 1};
			text = "LICENCE PLATE";
		};
		class Plate: EOT_StripText
		{
			idc = 7401;
			style = 48;
			x = "safezoneX + 0.958 * safezoneW - 0.317 * safezoneH";
			y = "safezoneY + 0.342 * safezoneH";
			w = "0.306 * safezoneH";
			h = "0.088 * safezoneH";
			colorText[] = {1, 1, 1, 1};
			shadow = 0;
		};
		class CivilianNumber: EOT_StripText
		{
			idc = 7402;
			style = 2;
			font = "PuristaBold";
			sizeEx = "0.092 * safezoneH";
			x = "safezoneX + 0.958 * safezoneW - 0.289 * safezoneH";
			y = "safezoneY + 0.342 * safezoneH";
			w = "0.278 * safezoneH";
			h = "0.088 * safezoneH";
			colorText[] = {0.07, 0.07, 0.07, 1};
			shadow = 0;
		};
		class ArmyNumber: CivilianNumber
		{
			idc = 7403;
			x = "safezoneX + 0.958 * safezoneW - 0.317 * safezoneH";
			w = "0.306 * safezoneH";
			colorText[] = {0.91, 0.91, 0.84, 1};
		};
		class Facts: EOT_StripMessage
		{
			idc = 7404;
			size = "0.024 * safezoneH";
			x = "safezoneX + 0.958 * safezoneW - 0.317 * safezoneH";
			y = "safezoneY + 0.446 * safezoneH";
			w = "0.306 * safezoneH";
			h = "0.106 * safezoneH";
		};
	};
};
