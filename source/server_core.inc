
#if defined _server_core_included
    #endinput
#endif
#define _server_core_included

// ==========================================
// TEAM CONSTANTS
// ==========================================

#define SERVER_TEAM_UNASSIGNED 0
#define SERVER_TEAM_TERRORIST  1
#define SERVER_TEAM_CT         2
#define SERVER_TEAM_SPECTATOR  3

// ==========================================
// PLAYER STATE API
// ==========================================

native server_core_is_player_connected(id);
native server_core_is_player_authorized(id);
native server_core_is_player_alive(id);

// ==========================================
// PLAYER INFORMATION API
// ==========================================

native server_core_get_player_name(id, name[], len);
native server_core_get_player_auth_id(id, auth_id[], len);
native server_core_get_player_team(id);

// ==========================================
// PLAYER STATISTICS API
// ==========================================

native server_core_get_player_kills(id);
native server_core_get_player_deaths(id);
native server_core_get_player_suicides(id);

// ==========================================
// SESSION API
// ==========================================

native server_core_get_player_session_time(id);
native server_core_get_player_last_session_time(id);

// ==========================================
// PLAYTIME API
// ==========================================

// id = connected player index
// request_id = external plugin request identifier
//
// Returns:
// 1 = request started
// 0 = request rejected
//
// Callback:
// SC_OnPlayerPlaytimeLoaded(
//     request_id,
//     profile_id,
//     total_playtime,
//     session_count,
//     last_session
// );

native server_core_get_player_playtime(id, request_id);
