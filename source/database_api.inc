#if defined _database_api_included
    #endinput
#endif
#define _database_api_included

native server_database_is_ready();

native server_database_start_session(
    player_id,
    session_start
);

native server_database_end_session(
    player_id,
    session_start,
    session_end,
    duration
);

native server_database_get_playtime(
    player_id,
    request_id
);

native server_database_add_player_stats(
    player_id,
    kills,
    deaths,
    suicides
);
