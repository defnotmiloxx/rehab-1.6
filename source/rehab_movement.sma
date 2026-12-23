#include <amxmodx>
#include <amxmisc>
#include <engine>
#include <fun>
#include <hamsandwich>

#define ADMINACCESS ADMIN_CHAT

new g_iJumps[33];
new g_iParaEnt[33];
new Float:g_fMaxFallVel[33];

new g_pBhopEnabled, g_pAutoJump, g_pBhopMaxSpeed;
new g_pMaxJumps, g_pMjAdminOnly;
new g_pParaEnabled, g_pParaSpeed, g_pParaStrafe, g_pParaDetach;

public plugin_precache()
{
precache_model("models/parachute.mdl");
}

public plugin_init()
{
register_plugin("REHAB Movement (Bhop + MultiJump + Parachute)", "3.0.0", "REHAB Development");

g_pBhopEnabled  = register_cvar("bh_enabled", "1");
g_pAutoJump     = register_cvar("bh_autojump", "1");
g_pBhopMaxSpeed = register_cvar("bh_maxspeed", "650.0");
g_pMaxJumps     = register_cvar("amx_maxjumps", "1");
g_pMjAdminOnly  = register_cvar("amx_mjadminonly", "0");

g_pParaEnabled  = register_cvar("sv_parachute", "1");
g_pParaSpeed    = register_cvar("parachute_fallspeed", "100");
g_pParaStrafe   = register_cvar("parachute_strafespeed", "260");
g_pParaDetach   = register_cvar("parachute_detach", "1");

RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn_Post", 1);
RegisterHam(Ham_Killed, "player", "fw_PlayerKilled_Post", 1);
}

public client_putinserver(id)
{
g_iJumps[id] = 0;
g_fMaxFallVel[id] = 0.0;
ResetParachute(id);
}

public client_disconnected(id) { ResetParachute(id); }

public fw_PlayerSpawn_Post(id)
{
g_iJumps[id] = 0;
g_fMaxFallVel[id] = 0.0;
ResetParachute(id);
}

public fw_PlayerKilled_Post(victim, attacker, shouldgib) { ResetParachute(victim); }

ResetParachute(id)
{
if (g_iParaEnt[id] > 0 && is_valid_ent(g_iParaEnt[id]))
remove_entity(g_iParaEnt[id]);

g_iParaEnt[id] = 0;
}

public client_PreThink(id)
{
if (!is_user_alive(id))
return PLUGIN_CONTINUE;

new iBtn = get_user_button(id);
new iOld = get_user_oldbutton(id);
new iFlags = get_entity_flags(id);
new bool:bOnGround = bool:(iFlags & FL_ONGROUND);

new Float:fVel[3];
entity_get_vector(id, EV_VEC_velocity, fVel);

if (bOnGround)
{
g_iJumps[id] = 0;
}
else if (0.0 > fVel[2])
{
new Float:fDrop = -fVel[2];
if (fDrop > g_fMaxFallVel[id])
g_fMaxFallVel[id] = fDrop;
}

// 1. Progressive Bunny Hop (builds speed gradually, extra boost on elevated drops)
if (get_pcvar_num(g_pBhopEnabled))
{
entity_set_float(id, EV_FL_fuser2, 0.0);

if (get_pcvar_num(g_pAutoJump) && (iBtn & IN_JUMP) && bOnGround && !(iFlags & FL_WATERJUMP) && !(entity_get_int(id, EV_INT_waterlevel) >= 2))
{
new Float:fHoriz = floatsqroot(fVel[0] * fVel[0] + fVel[1] * fVel[1]);
new Float:fMaxSpd = get_pcvar_float(g_pBhopMaxSpeed);

if (fHoriz > 120.0 && fMaxSpd > fHoriz)
{
new Float:fBoost = 1.03;
if (g_fMaxFallVel[id] > 280.0)
{
new Float:fDropBonus = floatmin(0.11, (g_fMaxFallVel[id] - 280.0) / 3500.0);
fBoost += fDropBonus;
}

new Float:fNewHoriz = floatmin(fMaxSpd, fHoriz * fBoost);
new Float:fScale = fNewHoriz / fHoriz;
fVel[0] *= fScale;
fVel[1] *= fScale;
}

g_fMaxFallVel[id] = 0.0;
fVel[2] = 268.328157;
entity_set_vector(id, EV_VEC_velocity, fVel);
entity_set_int(id, EV_INT_flags, iFlags & ~FL_ONGROUND);
entity_set_int(id, EV_INT_gaitsequence, 6);
return PLUGIN_CONTINUE;
}
}

if (bOnGround)
g_fMaxFallVel[id] = 0.0;

// 2. MultiJump
if ((iBtn & IN_JUMP) && !bOnGround && !(iOld & IN_JUMP))
{
if (!get_pcvar_num(g_pMjAdminOnly) || access(id, ADMINACCESS))
{
if (!(g_iJumps[id] >= get_pcvar_num(g_pMaxJumps)))
{
fVel[2] = random_float(265.0, 285.0);
entity_set_vector(id, EV_VEC_velocity, fVel);
g_iJumps[id]++;
}
}
}

return PLUGIN_CONTINUE;
}
public client_PostThink(id)
{
if (!is_user_alive(id) || !get_pcvar_num(g_pParaEnabled))
return PLUGIN_CONTINUE;

new iBtn = get_user_button(id);
new iOld = get_user_oldbutton(id);
new bool:bOnGround = bool:(get_entity_flags(id) & FL_ONGROUND);
new iEnt = g_iParaEnt[id];

if (iEnt > 0 && bOnGround)
{
if (get_pcvar_num(g_pParaDetach))
{
if (entity_get_int(iEnt, EV_INT_sequence) != 2)
{
entity_set_int(iEnt, EV_INT_sequence, 2);
entity_set_int(iEnt, EV_INT_gaitsequence, 1);
entity_set_float(iEnt, EV_FL_frame, 0.0);
entity_set_float(iEnt, EV_FL_fuser1, 0.0);
entity_set_float(iEnt, EV_FL_animtime, 0.0);
entity_set_float(iEnt, EV_FL_framerate, 0.0);
return PLUGIN_CONTINUE;
}

new Float:fFrame = entity_get_float(iEnt, EV_FL_fuser1) + 2.0;
entity_set_float(iEnt, EV_FL_fuser1, fFrame);
entity_set_float(iEnt, EV_FL_frame, fFrame);

if (fFrame > 254.0)
ResetParachute(id);
}
else
{
ResetParachute(id);
}
return PLUGIN_CONTINUE;
}

if (iBtn & IN_USE)
{
new Float:fVel[3];
entity_get_vector(id, EV_VEC_velocity, fVel);

if (!(fVel[2] >= 0.0) && !bOnGround)
{
if (iEnt == 0)
{
iEnt = create_entity("info_target");
if (iEnt > 0)
{
g_iParaEnt[id] = iEnt;
entity_set_string(iEnt, EV_SZ_classname, "parachute");
entity_set_edict(iEnt, EV_ENT_aiment, id);
entity_set_edict(iEnt, EV_ENT_owner, id);
entity_set_int(iEnt, EV_INT_movetype, MOVETYPE_FOLLOW);
entity_set_model(iEnt, "models/parachute.mdl");
entity_set_int(iEnt, EV_INT_sequence, 0);
entity_set_int(iEnt, EV_INT_gaitsequence, 1);
entity_set_float(iEnt, EV_FL_frame, 0.0);
entity_set_float(iEnt, EV_FL_fuser1, 0.0);
}
}

if (iEnt > 0)
{
entity_set_int(id, EV_INT_sequence, 3);
entity_set_int(id, EV_INT_gaitsequence, 1);
entity_set_float(id, EV_FL_frame, 1.0);
entity_set_float(id, EV_FL_framerate, 1.0);

new Float:fFallSpeed = -floatabs(get_pcvar_float(g_pParaSpeed));
if (fFallSpeed > fVel[2])
fVel[2] = fFallSpeed;

// Sideways & Forward/Back Parachute Strafe Steering
new Float:fAngles[3], Float:fFwd[3], Float:fRight[3];
entity_get_vector(id, EV_VEC_v_angle, fAngles);
fAngles[0] = 0.0;
angle_vector(fAngles, ANGLEVECTOR_FORWARD, fFwd);
angle_vector(fAngles, ANGLEVECTOR_RIGHT, fRight);

new Float:fStrafeSpd = get_pcvar_float(g_pParaStrafe);
new Float:fMoveF = 0.0, Float:fMoveR = 0.0;
if (iBtn & IN_FORWARD)   fMoveF += 1.0;
if (iBtn & IN_BACK)      fMoveF -= 1.0;
if (iBtn & IN_MOVERIGHT) fMoveR += 1.0;
if (iBtn & IN_MOVELEFT)  fMoveR -= 1.0;

if (fMoveF != 0.0 || fMoveR != 0.0)
{
new Float:fWishX = fFwd[0] * fMoveF + fRight[0] * fMoveR;
new Float:fWishY = fFwd[1] * fMoveF + fRight[1] * fMoveR;
new Float:fLen = floatsqroot(fWishX * fWishX + fWishY * fWishY);
if (fLen > 0.0)
{
fVel[0] = (fWishX / fLen) * fStrafeSpd;
fVel[1] = (fWishY / fLen) * fStrafeSpd;
}
}

entity_set_vector(id, EV_VEC_velocity, fVel);

if (entity_get_int(iEnt, EV_INT_sequence) == 0)
{
new Float:fFrame = entity_get_float(iEnt, EV_FL_fuser1) + 1.0;
entity_set_float(iEnt, EV_FL_fuser1, fFrame);
entity_set_float(iEnt, EV_FL_frame, fFrame);

if (fFrame > 100.0)
{
entity_set_float(iEnt, EV_FL_animtime, 0.0);
entity_set_float(iEnt, EV_FL_framerate, 0.4);
entity_set_int(iEnt, EV_INT_sequence, 1);
entity_set_int(iEnt, EV_INT_gaitsequence, 1);
entity_set_float(iEnt, EV_FL_frame, 0.0);
entity_set_float(iEnt, EV_FL_fuser1, 0.0);
}
}
}
}
else if (iEnt > 0)
{
ResetParachute(id);
}
}
else if ((iOld & IN_USE) && iEnt > 0)
{
ResetParachute(id);
}

return PLUGIN_CONTINUE;
}