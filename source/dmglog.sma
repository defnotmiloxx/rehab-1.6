#include <amxmodx>
#include <engine>

#define VERSION "1.0"
#define DIRECTOR_HUD_MESSAGE 0
#define NORMAL_HUD_MESSAGE   1
#define TASK_ACCUM_BASE      999666000

new pCvar_VictimC, pCvar_OurselfC, pCvar_AttackerC, pCvar_BulletMode, pCvar_Bullet_Distance, pCvar_Bullet_Walls,
	pCvar_Bullet_ShowSpec, pCvar_Bullet_Hs_Mode, pCvar_Bullet_Text_Mode, pCvar_Bullet_Show_Mode, pCvar_Accumulated_Damage;

new Float:Yv[33], Float:Xv[33], Float:Ya[33], Float:Xa[33];
new bool:ShowMeThisHud[33], MyCurrentDamages[33], iSyncObj;

new const Float:g_CircleAttX[] = { -0.70, -0.575, -0.50, -0.425, -0.30 };
new const Float:g_CircleAttY[] = { -0.50, -0.60, -0.625, -0.60, -0.50 };
new const Float:g_CircleVicX[] = { -0.30, -0.425, -0.50, -0.575, -0.70 };
new const Float:g_CircleVicY[] = { -0.45, -0.35, -0.30, -0.35, -0.45 };
new g_PosStep[33][2];

public plugin_init()
{
	register_plugin("Bullet Damage", VERSION, "Bboy Grun");
	register_cvar("Director_bullet_dmg", VERSION, FCVAR_SERVER | FCVAR_SPONLY);
	set_cvar_string("Director_bullet_dmg", VERSION);

	register_event("Damage", "Event_Damage", "b", "2!0", "3=0", "4!0");
	register_clcmd("say /showsebz", "Say_showbd");
	register_clcmd("say showsebz", "Say_showbd");

	iSyncObj = CreateHudSyncObj();

	pCvar_BulletMode         = register_cvar("Bullet_Damage_Mode", "0");
	pCvar_Bullet_Distance    = register_cvar("Bullet_Damage_Distance", "600");
	pCvar_Bullet_Walls       = register_cvar("Bullet_Damage_NoShowWalls", "0");
	pCvar_Bullet_ShowSpec    = register_cvar("Bullet_Show_Spec", "1");
	pCvar_Bullet_Hs_Mode     = register_cvar("Bullet_Hs_Mode", "2");
	pCvar_Bullet_Text_Mode   = register_cvar("Bullet_Text_Mode", "0");
	pCvar_Bullet_Show_Mode   = register_cvar("Bullet_Show_Mode", "3");
	pCvar_Accumulated_Damage = register_cvar("Show_Accumulated_Damage", "1");

	pCvar_VictimC   = register_cvar("Color_RGB_Victim", "255000000");
	pCvar_AttackerC = register_cvar("Color_RGB_Attacker", "000255000");
	pCvar_OurselfC  = register_cvar("Color_RGB_Ourself_Teammate", "255102021");
}

public plugin_natives()
{
	register_native("bd_show_damage", "native_bd_show_damage", 0);
	register_native("bd_show_text", "native_bd_show_text", 0);
}

public native_bd_show_text(iPlugin, iParams)
{
	new id = get_param(1);
	if (!is_user_connected(id)) return 0;

	new szText[128], iAttacker = get_param(2), iSize = get_param(3);
	get_string(3, szText, charsmax(szText));
	ShowClientHud(id, 0, szText, true, iAttacker, iSize);
	CheckPosition(id, iAttacker ? 1 : 0);
	return 1;
}

public native_bd_show_damage(iPlugin, iParams)
{
	new id = get_param(1);
	if (!is_user_connected(id)) return 0;

	new iDmg = get_param(2), iStyle = get_param(3), iAttacker = get_param(4);
	ShowClientHud(id, iDmg, "", false, iAttacker, iStyle);
	CheckPosition(id, iAttacker ? 1 : 0);
	return 1;
}

public client_putinserver(id)
{
	iRefreshHudPosition(id);
	ShowMeThisHud[id] = true;
	MyCurrentDamages[id] = is_user_bot(id) ? -1 : 0;
}

public Say_showbd(id)
{
	ShowMeThisHud[id] = !ShowMeThisHud[id];
	client_print(id, print_chat, "[ Sebzes kijelzo %s ] STATUS : %s", VERSION, ShowMeThisHud[id] ? "ON" : "OFF");
}

public Event_Damage(Victim)
{
	static Attacker, AttackerWpn, VictimBodyPart;
	Attacker = get_user_attacker(Victim, AttackerWpn, VictimBodyPart);

	if (!is_user_alive(Attacker) || (get_pcvar_num(pCvar_Bullet_Walls) && !is_visible(Attacker, Victim)))
		return;

	static damage, R, G, B, pCvar_H, pCvar_TMODE, AttOrigin[3], VicOrigin[3];
	damage = read_data(2);
	pCvar_H = get_pcvar_num(pCvar_Bullet_Hs_Mode);
	pCvar_TMODE = get_pcvar_num(pCvar_Bullet_Text_Mode);

	if (Attacker != Victim && get_user_team(Attacker) != get_user_team(Victim))
	{
		if (pCvar_H > 0 && VictimBodyPart == HIT_HEAD)
		{
			new bool:bText = (pCvar_H != 1);
			new iStyle = bText ? pCvar_TMODE : DIRECTOR_HUD_MESSAGE;
			ShowClientHud(Victim, damage, "HEADSHOT", bText, 0, iStyle);
			ShowClientHud(Attacker, damage, "HEADSHOT", bText, 1, iStyle);
		}
		else
		{
			new iStyle = DIRECTOR_HUD_MESSAGE;
			if (get_pcvar_num(pCvar_BulletMode))
			{
				get_user_origin(Attacker, AttOrigin);
				get_user_origin(Victim, VicOrigin);
				if (get_distance(AttOrigin, VicOrigin) > get_pcvar_num(pCvar_Bullet_Distance))
					iStyle = NORMAL_HUD_MESSAGE;
			}
			ShowClientHud(Victim, damage, "", false, 0, iStyle);
			ShowClientHud(Attacker, damage, "", false, 1, iStyle);
		}

		CheckPosition(Victim, 0);
		CheckPosition(Attacker, 1);

		if (MyCurrentDamages[Attacker] != -1 && get_pcvar_num(pCvar_Accumulated_Damage))
		{
			MyCurrentDamages[Attacker] += damage;
			UpdateDamages(Attacker);
		}
	}
	else
	{
		UnpackColor(get_pcvar_num(pCvar_OurselfC), R, G, B);
		set_dhudmessage(R, G, B, -1.0, -1.0, 2, 0.0, 2.0, 0.1, 0.1);
		show_dhudmessage(Victim, "%i", damage);
	}
}

UpdateDamages(id)
{
	if (!ShowMeThisHud[id]) return;

	set_hudmessage(0, 255, 0, -1.0, -0.50, 0, 0.0, 4.0, 0.0, 1.0, -1);
	ShowSyncHudMsg(id, iSyncObj, "%d", MyCurrentDamages[id]);

	remove_task(TASK_ACCUM_BASE + id);
	set_task(5.0, "ResetCurrentDamages", TASK_ACCUM_BASE + id);
}

public ResetCurrentDamages(TaskID)
{
	MyCurrentDamages[TaskID - TASK_ACCUM_BASE] = 0;
}

ShowClientHud(id, iDamage, const szText[], bool:bTextMode, Attacker, iStyle)
{
	if (!ShowMeThisHud[id]) return;

	static R, G, B;
	UnpackColor(get_pcvar_num(Attacker ? pCvar_AttackerC : pCvar_VictimC), R, G, B);
	new Float:X_Pos = Attacker ? Xa[id] : Xv[id];
	new Float:Y_Pos = Attacker ? Ya[id] : Yv[id];

	RenderHudItem(id, iDamage, szText, bTextMode, iStyle, X_Pos, Y_Pos, R, G, B);

	if (!get_pcvar_num(pCvar_Bullet_ShowSpec)) return;

	static iPlayers[32], iNum, iSpec;
	get_players(iPlayers, iNum, "bch");
	for (new i = 0; i != iNum; i++)
	{
		iSpec = iPlayers[i];
		if (ShowMeThisHud[iSpec] && entity_get_int(iSpec, EV_INT_iuser2) == id)
			RenderHudItem(iSpec, iDamage, szText, bTextMode, iStyle, X_Pos, Y_Pos, R, G, B);
	}
}

RenderHudItem(id, iDamage, const szText[], bool:bTextMode, iStyle, Float:X_Pos, Float:Y_Pos, R, G, B)
{
	if (!iStyle)
	{
		set_dhudmessage(R, G, B, X_Pos, Y_Pos, 2, 0.0, 1.0, 0.02, 0.02);
		bTextMode ? show_dhudmessage(id, "%s", szText) : show_dhudmessage(id, "%d", iDamage);
	}
	else
	{
		set_hudmessage(R, G, B, X_Pos, Y_Pos, 2, 0.0, 1.0, 0.02, 0.02, -1);
		bTextMode ? show_hudmessage(id, "%s", szText) : show_hudmessage(id, "%d", iDamage);
	}
}

UnpackColor(iColor, &R, &G, &B)
{
	R = iColor / 1000000;
	iColor %= 1000000;
	G = iColor / 1000;
	B = iColor % 1000;
}

iRefreshHudPosition(id)
{
	g_PosStep[id][0] = 0;
	g_PosStep[id][1] = 0;

	switch (get_pcvar_num(pCvar_Bullet_Show_Mode))
	{
		case 0: { Ya[id] = -0.50; Xa[id] = -0.70; Yv[id] = -0.45; Xv[id] = -0.30; }
		case 1: { Ya[id] = 0.55;  Xa[id] = 0.53;  Xv[id] = 0.45;  Yv[id] = 0.50;  }
		case 2: { Ya[id] = -0.35; Xa[id] = -0.70; Yv[id] = -0.20; Xv[id] = -0.70; }
		case 3: { Xv[id] = -0.80; Yv[id] = -0.90; Xa[id] = -0.20; Ya[id] = -0.90; }
	}
}

CheckPosition(id, Attacker)
{
	new idx = Attacker ? 1 : 0;
	new step = g_PosStep[id][idx];

	switch (get_pcvar_num(pCvar_Bullet_Show_Mode))
	{
		case 0:
		{
			step = (step + 1) % 5;
			g_PosStep[id][idx] = step;
			if (Attacker) { Xa[id] = g_CircleAttX[step]; Ya[id] = g_CircleAttY[step]; }
			else          { Xv[id] = g_CircleVicX[step]; Yv[id] = g_CircleVicY[step]; }
		}
		case 1:
		{
			if (Attacker) { Ya[id] += 0.05; if (Ya[id] >= 0.90) Ya[id] = 0.55; }
			else          { Yv[id] += 0.05; if (Yv[id] >= 0.85) Yv[id] = 0.50; }
		}
		case 2:
		{
			if (Attacker) { Xa[id] += 0.05; if (Xa[id] >= -0.35) Xa[id] = -0.70; }
			else          { Xv[id] += 0.05; if (Xv[id] >= -0.35) Xv[id] = -0.70; }
		}
		case 3:
		{
			step = (step + 1) % 7;
			g_PosStep[id][idx] = step;
			if (Attacker)
			{
				Xa[id] = (step == 0 || step == 6) ? -0.20 : -0.15;
				Ya[id] = (step == 6) ? -0.20 : (-0.90 + 0.10 * step);
			}
			else
			{
				Xv[id] = (step == 0 || step == 6) ? -0.80 : -0.85;
				Yv[id] = (step == 6) ? -0.20 : (-0.90 + 0.10 * step);
			}
		}
		default: iRefreshHudPosition(id);
	}
}
