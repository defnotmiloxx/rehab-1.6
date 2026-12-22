
#include <amxmodx>
#include <sqlx>

#include "database_config.inc"

#define PLUGIN_NAME    "Database Manager"
#define PLUGIN_VERSION "2.3.0"
#define PLUGIN_AUTHOR  "Server Development"

new Handle:g_DatabaseTuple = Empty_Handle;

new bool:g_DatabaseReady = false;
new g_DatabaseInitStep = 0;

new g_ForwardPlaytimeLoaded = -1;

// ==========================================
// NATIVES
// ==========================================

public plugin_natives()
{
    register_native(
        "server_database_is_ready",
        "native_database_is_ready"
    );

    register_native(
        "server_database_start_session",
        "native_database_start_session"
    );

    register_native(
        "server_database_end_session",
        "native_database_end_session"
    );

    register_native(
        "server_database_get_playtime",
        "native_database_get_playtime"
    );

    register_native(
        "server_database_add_player_stats",
        "native_database_add_player_stats"
    );
}

// ==========================================
// INITIALIZATION
// ==========================================

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    if (!SQL_SetAffinity("sqlite"))
    {
        set_fail_state("[ADATBAZIS] SQLite nem erheto el!");
        return;
    }

    g_DatabaseTuple = SQL_MakeDbTuple("", "", "", DATABASE_NAME);

    if (g_DatabaseTuple == Empty_Handle)
    {
        set_fail_state("[ADATBAZIS] Kapcsolat letrehozasa sikertelen!");
        return;
    }

    server_print("[ADATBAZIS] %s.sq3 inicializalasa.", DATABASE_NAME);

    database_create_players_table();
}

// ==========================================
// FORWARDS
// ==========================================

public plugin_cfg()
{
    g_ForwardPlaytimeLoaded = CreateMultiForward(
        "MS_OnPlayerPlaytimeLoaded",
        ET_IGNORE,
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL
    );
}

// ==========================================
// SHUTDOWN
// ==========================================

public plugin_end()
{
    g_DatabaseReady = false;

    if (g_ForwardPlaytimeLoaded >= 0)
    {
        DestroyForward(g_ForwardPlaytimeLoaded);
        g_ForwardPlaytimeLoaded = -1;
    }

    if (g_DatabaseTuple != Empty_Handle)
    {
        SQL_FreeHandle(g_DatabaseTuple);
        g_DatabaseTuple = Empty_Handle;
    }
}

// ==========================================
// TABLE 1: PLAYERS
// ==========================================

stock database_create_players_table()
{
    new query[1024];

    formatex(
        query,
        charsmax(query),
        "CREATE TABLE IF NOT EXISTS `%s` (\
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,\
        `primary_identity` VARCHAR(160) NOT NULL UNIQUE,\
        `display_name` VARCHAR(64) NOT NULL DEFAULT '',\
        `created_at` INTEGER NOT NULL,\
        `last_seen` INTEGER NOT NULL DEFAULT 0\
        );",
        DATABASE_TABLE_PLAYERS
    );

    database_execute_init_query(query);
}

// ==========================================
// TABLE 2: IDENTITIES
// ==========================================

stock database_create_identities_table()
{
    new query[1024];

    formatex(
        query,
        charsmax(query),
        "CREATE TABLE IF NOT EXISTS `%s` (\
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,\
        `player_id` INTEGER NOT NULL,\
        `identity_type` VARCHAR(16) NOT NULL,\
        `identity_value` VARCHAR(160) NOT NULL UNIQUE,\
        `created_at` INTEGER NOT NULL,\
        FOREIGN KEY (`player_id`) REFERENCES `%s`(`id`)\
        );",
        DATABASE_TABLE_IDENTITIES,
        DATABASE_TABLE_PLAYERS
    );

    database_execute_init_query(query);
}

// ==========================================
// TABLE 3: STATS
// ==========================================

stock database_create_stats_table()
{
    new query[1024];

    formatex(
        query,
        charsmax(query),
        "CREATE TABLE IF NOT EXISTS `%s` (\
        `player_id` INTEGER NOT NULL PRIMARY KEY,\
        `kills` INTEGER NOT NULL DEFAULT 0,\
        `deaths` INTEGER NOT NULL DEFAULT 0,\
        `suicides` INTEGER NOT NULL DEFAULT 0,\
        FOREIGN KEY (`player_id`) REFERENCES `%s`(`id`)\
        );",
        DATABASE_TABLE_STATS,
        DATABASE_TABLE_PLAYERS
    );

    database_execute_init_query(query);
}

// ==========================================
// TABLE 4: SESSIONS
// ==========================================

stock database_create_sessions_table()
{
    new query[1024];

    formatex(
        query,
        charsmax(query),
        "CREATE TABLE IF NOT EXISTS `%s` (\
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,\
        `player_id` INTEGER NOT NULL,\
        `session_start` INTEGER NOT NULL,\
        `session_end` INTEGER NOT NULL,\
        `duration` INTEGER NOT NULL DEFAULT 0,\
        FOREIGN KEY (`player_id`) REFERENCES `%s`(`id`)\
        );",
        DATABASE_TABLE_SESSIONS,
        DATABASE_TABLE_PLAYERS
    );

    database_execute_init_query(query);
}

// ==========================================
// INITIALIZATION QUERY
// ==========================================

stock database_execute_init_query(const query[])
{
    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_init_handler",
        query
    );
}

// ==========================================
// INITIALIZATION HANDLER
// ==========================================

public database_init_handler(
    failstate,
    Handle:query,
    error[],
    error_code,
    data[],
    data_size,
    Float:queue_time
)
{
    if (failstate != TQUERY_SUCCESS)
    {
        log_amx(
            "[ADATBAZIS] Inicializalasi hiba (%d): %s",
            error_code,
            error
        );

        g_DatabaseReady = false;
        return;
    }

    g_DatabaseInitStep++;

    switch (g_DatabaseInitStep)
    {
        case 1:
        {
            server_print("[ADATBAZIS] Players tabla kesz.");
            database_create_identities_table();
        }

        case 2:
        {
            server_print("[ADATBAZIS] Identities tabla kesz.");
            database_create_stats_table();
        }

        case 3:
        {
            server_print("[ADATBAZIS] Stats tabla kesz.");
            database_create_sessions_table();
        }

        case 4:
        {
            server_print("[ADATBAZIS] Sessions tabla kesz.");
            database_recover_sessions();
        }
    }
}

// ==========================================
// SESSION RECOVERY
// ==========================================

stock database_recover_sessions()
{
    new query[512];

    formatex(
        query,
        charsmax(query),
        "UPDATE `%s` SET \
        `session_end` = `session_start`, \
        `duration` = 0 \
        WHERE `session_end` = 0;",
        DATABASE_TABLE_SESSIONS
    );

    server_print("[ADATBAZIS] Korabbi munkamenetek ellenorzese.");

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_recovery_handler",
        query
    );
}

// ==========================================
// RECOVERY HANDLER
// ==========================================

public database_recovery_handler(
    failstate,
    Handle:query,
    error[],
    error_code,
    data[],
    data_size,
    Float:queue_time
)
{
    if (failstate != TQUERY_SUCCESS)
    {
        log_amx(
            "[ADATBAZIS] Munkamenet-helyreallitasi hiba (%d): %s",
            error_code,
            error
        );

        g_DatabaseReady = false;
        return;
    }

    server_print("[ADATBAZIS] Korabbi munkamenetek ellenorizve.");
    server_print("[ADATBAZIS] Adatbazis inicializalva.");

    g_DatabaseReady = true;

    server_print("[ADATBAZIS] Verzió: %d", DATABASE_VERSION);
}

// ==========================================
// SESSION START
// ==========================================

public native_database_start_session(plugin_id, params)
{
    if (!g_DatabaseReady || params < 2)
        return 0;

    new player_id = get_param(1);
    new session_start = get_param(2);

    if (player_id <= 0 || session_start <= 0)
        return 0;

    new query[512];

    formatex(
        query,
        charsmax(query),
        "INSERT INTO `%s` \
        (`player_id`, `session_start`, `session_end`, `duration`) \
        VALUES (%d, %d, 0, 0);",
        DATABASE_TABLE_SESSIONS,
        player_id,
        session_start
    );

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_session_query_handler",
        query
    );

    return 1;
}

// ==========================================
// SESSION END
// ==========================================

public native_database_end_session(plugin_id, params)
{
    if (!g_DatabaseReady || params < 4)
        return 0;

    new player_id = get_param(1);
    new session_start = get_param(2);
    new session_end = get_param(3);
    new duration = get_param(4);

    if (
        player_id <= 0 ||
        session_start <= 0 ||
        session_end <= 0 ||
        duration < 0
    )
    {
        return 0;
    }

    new query[512];

    formatex(
        query,
        charsmax(query),
        "UPDATE `%s` SET \
        `session_end` = %d, \
        `duration` = %d \
        WHERE `player_id` = %d \
        AND `session_start` = %d \
        AND `session_end` = 0;",
        DATABASE_TABLE_SESSIONS,
        session_end,
        duration,
        player_id,
        session_start
    );

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_session_query_handler",
        query
    );

    return 1;
}

// ==========================================
// SESSION QUERY HANDLER
// ==========================================

public database_session_query_handler(
    failstate,
    Handle:query,
    error[],
    error_code,
    data[],
    data_size,
    Float:queue_time
)
{
    if (failstate != TQUERY_SUCCESS)
    {
        log_amx(
            "[ADATBAZIS] Munkamenet SQL hiba (%d): %s",
            error_code,
            error
        );
    }
}

// ==========================================
// PLAYTIME QUERY
// ==========================================


public native_database_get_playtime(plugin_id, params)
{
    if (!g_DatabaseReady || params < 2)
        return 0;

    new player_id = get_param(1);
    new request_id = get_param(2);

    if (player_id <= 0)
        return 0;

    new query[1200];

    formatex(
        query,
        charsmax(query),
        "SELECT \
        COALESCE(SUM(\
            CASE \
                WHEN `session_end` = 0 \
                THEN MAX(0, CAST(strftime('%%s','now') AS INTEGER) - `session_start`) \
                ELSE `duration` \
            END\
        ), 0), \
        COUNT(*), \
        COALESCE((\
            SELECT CASE \
                WHEN `session_end` = 0 \
                THEN MAX(0, CAST(strftime('%%s','now') AS INTEGER) - `session_start`) \
                ELSE `duration` \
            END \
            FROM `%s` \
            WHERE `player_id` = %d \
            ORDER BY `session_start` DESC, `id` DESC \
            LIMIT 1\
        ), 0) \
        FROM `%s` \
        WHERE `player_id` = %d;",
        DATABASE_TABLE_SESSIONS,
        player_id,
        DATABASE_TABLE_SESSIONS,
        player_id
    );

    new data[2];

    data[0] = player_id;
    data[1] = request_id;

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_playtime_handler",
        query,
        data,
        sizeof(data)
    );

    return 1;
}


// ==========================================
// PLAYTIME HANDLER
// ==========================================

public database_playtime_handler(
    failstate,
    Handle:query,
    error[],
    error_code,
    data[],
    data_size,
    Float:queue_time
)
{
    if (failstate != TQUERY_SUCCESS)
    {
        log_amx(
            "[ADATBAZIS] Jatekido-lekerdezesi hiba (%d): %s",
            error_code,
            error
        );

        return;
    }

    if (data_size < 2)
        return;

    new player_id = data[0];
    new request_id = data[1];

    new total_playtime = SQL_ReadResult(query, 0);
    new session_count = SQL_ReadResult(query, 1);
    new last_session = SQL_ReadResult(query, 2);

    new result;

    if (g_ForwardPlaytimeLoaded >= 0)
    {
        ExecuteForward(
            g_ForwardPlaytimeLoaded,
            result,
            request_id,
            player_id,
            total_playtime,
            session_count,
            last_session
        );
    }
}

// ==========================================
// PLAYER STATS UPDATE
// ==========================================

public native_database_add_player_stats(plugin_id, params)
{
    if (!g_DatabaseReady || params < 4)
        return 0;

    new player_id = get_param(1);
    new kills = get_param(2);
    new deaths = get_param(3);
    new suicides = get_param(4);

    if (
        player_id <= 0 ||
        kills < 0 ||
        deaths < 0 ||
        suicides < 0
    )
    {
        return 0;
    }

    if (kills == 0 && deaths == 0 && suicides == 0)
        return 1;

    new query[768];

    formatex(
        query,
        charsmax(query),
        "INSERT INTO `%s` (`player_id`, `kills`, `deaths`, `suicides`) \
        VALUES (%d, %d, %d, %d) \
        ON CONFLICT(`player_id`) DO UPDATE SET \
        `kills` = `kills` + excluded.`kills`, \
        `deaths` = `deaths` + excluded.`deaths`, \
        `suicides` = `suicides` + excluded.`suicides`;",
        DATABASE_TABLE_STATS,
        player_id,
        kills,
        deaths,
        suicides
    );

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "database_stats_query_handler",
        query
    );

    return 1;
}

// ==========================================
// PLAYER STATS QUERY HANDLER
// ==========================================

public database_stats_query_handler(
    failstate,
    Handle:query,
    error[],
    error_code,
    data[],
    data_size,
    Float:queue_time
)
{
    if (failstate != TQUERY_SUCCESS)
    {
        log_amx(
            "[ADATBAZIS] Statisztika SQL hiba (%d): %s",
            error_code,
            error
        );
    }
}

// ==========================================
// DATABASE API
// ==========================================

public native_database_is_ready(plugin_id, params)
{
    return g_DatabaseReady;
}
