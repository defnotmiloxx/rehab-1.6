
#include <amxmodx>
#include <sqlx>

#include "server_core.inc"
#include "database_api.inc"
#include "database_config.inc"
#include "identity_manager.inc"
#include "identity_api.inc"

#define PLUGIN_NAME    "Identity Manager"
#define PLUGIN_VERSION "1.0.0"
#define PLUGIN_AUTHOR  "Server Development"

#define TASK_DATABASE_WAIT 8123

#define IDENTITY_QUERY_PROFILE 1
#define IDENTITY_QUERY_LINK    2

new Handle:g_DatabaseTuple = Empty_Handle;

new bool:g_DatabaseInitialized = false;

new bool:g_IdentityReady[MAX_PLAYERS + 1];

new g_ProfileID[MAX_PLAYERS + 1];
new g_IdentityType[MAX_PLAYERS + 1];

new g_IdentityValue[MAX_PLAYERS + 1][IDENTITY_MAX_LENGTH];
new g_IdentityTypeName[MAX_PLAYERS + 1][16];

new g_PlayerGeneration[MAX_PLAYERS + 1];
new g_IdentityForward = -1;
new g_ForwardResult;


// ==========================================
// NATIVES
// ==========================================

public plugin_natives()
{
    register_native(
        "server_identity_is_ready",
        "native_identity_is_ready"
    );

    register_native(
        "server_identity_get_profile_id",
        "native_identity_get_profile_id"
    );

    register_native(
        "server_identity_get_type",
        "native_identity_get_type"
    );

    register_native(
        "server_identity_get_value",
        "native_identity_get_value"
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

    set_task(
        1.0,
        "database_wait_for_ready",
        TASK_DATABASE_WAIT,
        "",
        0,
        "b"
    );
}

public plugin_end()
{
    remove_task(TASK_DATABASE_WAIT);

    if (g_DatabaseTuple != Empty_Handle)
    {
        SQL_FreeHandle(g_DatabaseTuple);
        g_DatabaseTuple = Empty_Handle;
    }
}

// ==========================================
// DATABASE CONNECTION
// ==========================================

public database_wait_for_ready()
{
    if (!server_database_is_ready())
        return;

    remove_task(TASK_DATABASE_WAIT);

    if (!SQL_SetAffinity("sqlite"))
    {
        set_fail_state("[IDENTITY] SQLite nem erheto el!");
        return;
    }

    g_DatabaseTuple = SQL_MakeDbTuple(
        "",
        "",
        "",
        DATABASE_NAME
    );

    if (g_DatabaseTuple == Empty_Handle)
    {
        set_fail_state("[IDENTITY] Adatbazis-kapcsolat sikertelen!");
        return;
    }

    g_DatabaseInitialized = true;

    server_print("[IDENTITY] Adatbazis-kapcsolat kesz.");
}

// ==========================================
// PLAYER CONNECTION
// ==========================================

public SC_OnPlayerConnected(id, player_name[])
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    g_PlayerGeneration[id]++;

    g_IdentityReady[id] = false;
    g_ProfileID[id] = 0;
    g_IdentityType[id] = IDENTITY_TYPE_NONE;

    g_IdentityValue[id][0] = EOS;
    g_IdentityTypeName[id][0] = EOS;
}

// ==========================================
// PLAYER AUTHORIZATION
// ==========================================

public SC_OnPlayerAuthorized(id, auth_id[])
{
    if (!g_DatabaseInitialized)
        return;

    if (id < 1 || id > MAX_PLAYERS)
        return;

    if (!server_core_is_player_connected(id))
        return;

    new player_name[64];
    new player_ip[32];

    server_core_get_player_name(
        id,
        player_name,
        charsmax(player_name)
    );

    get_user_ip(
        id,
        player_ip,
        charsmax(player_ip),
        1
    );

    new identity[IDENTITY_MAX_LENGTH];
    new identity_type_name[16];

    new identity_type = identity_build(
        auth_id,
        player_name,
        player_ip,
        identity,
        charsmax(identity),
        identity_type_name
    );

    if (identity_type == IDENTITY_TYPE_NONE)
    {
        server_print(
            "[IDENTITY] %d nem rendelkezik hasznalhato azonositoival.",
            id
        );

        return;
    }

    copy(
        g_IdentityValue[id],
        charsmax(g_IdentityValue[]),
        identity
    );

    copy(
        g_IdentityTypeName[id],
        charsmax(g_IdentityTypeName[]),
        identity_type_name
    );

    g_IdentityType[id] = identity_type;

    database_find_or_create_profile(id);
}

// ==========================================
// PROFILE LOOKUP
// ==========================================

stock database_find_or_create_profile(id)
{
    new escaped_identity[320];
    new escaped_name[130];

    SQL_QuoteString(
        Empty_Handle,
        escaped_identity,
        charsmax(escaped_identity),
        g_IdentityValue[id]
    );

    new player_name[64];

    server_core_get_player_name(
        id,
        player_name,
        charsmax(player_name)
    );

    SQL_QuoteString(
        Empty_Handle,
        escaped_name,
        charsmax(escaped_name),
        player_name
    );

    new current_time = get_systime();

    new query[1024];

    formatex(
        query,
        charsmax(query),
        "INSERT OR IGNORE INTO `%s` \
        (`primary_identity`, `display_name`, `created_at`, `last_seen`) \
        VALUES ('%s', '%s', %d, %d);",
        DATABASE_TABLE_PLAYERS,
        escaped_identity,
        escaped_name,
        current_time,
        current_time
    );

    new data[3];

    data[0] = id;
    data[1] = g_PlayerGeneration[id];
    data[2] = IDENTITY_QUERY_PROFILE;

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "identity_query_handler",
        query,
        data,
        sizeof(data)
    );
}

// ==========================================
// QUERY HANDLER
// ==========================================

public identity_query_handler(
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
            "[IDENTITY] SQL hiba (%d): %s",
            error_code,
            error
        );

        return;
    }

    if (data_size < 3)
        return;

    new id = data[0];
    new generation = data[1];
    new query_type = data[2];

    if (id < 1 || id > MAX_PLAYERS)
        return;

    if (generation != g_PlayerGeneration[id])
        return;

    if (!server_core_is_player_connected(id))
        return;

    if (query_type == IDENTITY_QUERY_PROFILE)
    {
        database_select_profile(id, generation);
    }
    else if (query_type == IDENTITY_QUERY_LINK)
    {
        g_IdentityReady[id] = true;

        server_print(
            "[IDENTITY] Profil betoltve. Jatekos: %d | Profil: %d | Tipus: %s",
            id,
            g_ProfileID[id],
            g_IdentityTypeName[id]
        );

        ExecuteForward(
            g_IdentityForward,
            g_ForwardResult,
            id,
            g_ProfileID[id],
            g_IdentityType[id]
        );
    }
}

// ==========================================
// SELECT PROFILE
// ==========================================

stock database_select_profile(id, generation)
{
    new escaped_identity[320];

    SQL_QuoteString(
        Empty_Handle,
        escaped_identity,
        charsmax(escaped_identity),
        g_IdentityValue[id]
    );

    new query[512];

    formatex(
        query,
        charsmax(query),
        "SELECT `id` FROM `%s` WHERE `primary_identity` = '%s' LIMIT 1;",
        DATABASE_TABLE_PLAYERS,
        escaped_identity
    );

    new data[3];

    data[0] = id;
    data[1] = generation;
    data[2] = IDENTITY_QUERY_PROFILE + 10;

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "identity_profile_select_handler",
        query,
        data,
        sizeof(data)
    );
}

// ==========================================
// PROFILE SELECT HANDLER
// ==========================================

public identity_profile_select_handler(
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
        log_amx("[IDENTITY] Profil lekerdezesi hiba: %s", error);
        return;
    }

    if (data_size < 3)
        return;

    new id = data[0];
    new generation = data[1];

    if (id < 1 || id > MAX_PLAYERS)
        return;

    if (generation != g_PlayerGeneration[id])
        return;

    if (!server_core_is_player_connected(id))
        return;

    if (SQL_NumResults(query) < 1)
        return;

    g_ProfileID[id] = SQL_ReadResult(query, 0);

    if (g_ProfileID[id] <= 0)
        return;

    database_link_identity(id, generation);
}

// ==========================================
// LINK IDENTITY
// ==========================================

stock database_link_identity(id, generation)
{
    new escaped_identity[320];
    new query[768];

    SQL_QuoteString(
        Empty_Handle,
        escaped_identity,
        charsmax(escaped_identity),
        g_IdentityValue[id]
    );

    formatex(
        query,
        charsmax(query),
        "INSERT OR IGNORE INTO `%s` \
        (`player_id`, `identity_type`, `identity_value`, `created_at`) \
        VALUES (%d, '%s', '%s', %d);",
        DATABASE_TABLE_IDENTITIES,
        g_ProfileID[id],
        g_IdentityTypeName[id],
        escaped_identity,
        get_systime()
    );

    new data[3];

    data[0] = id;
    data[1] = generation;
    data[2] = IDENTITY_QUERY_LINK;

    SQL_ThreadQuery(
        g_DatabaseTuple,
        "identity_query_handler",
        query,
        data,
        sizeof(data)
    );
}

// ==========================================
// NATIVES: PLAYER STATE
// ==========================================

public native_identity_is_ready(plugin_id, params)
{
    new id = get_param(1);

    if (id < 1 || id > MAX_PLAYERS)
        return 0;

    return g_IdentityReady[id];
}

public native_identity_get_profile_id(plugin_id, params)
{
    new id = get_param(1);

    if (id < 1 || id > MAX_PLAYERS)
        return 0;

    if (!g_IdentityReady[id])
        return 0;

    return g_ProfileID[id];
}

public native_identity_get_type(plugin_id, params)
{
    new id = get_param(1);

    if (id < 1 || id > MAX_PLAYERS)
        return IDENTITY_TYPE_NONE;

    if (!g_IdentityReady[id])
        return IDENTITY_TYPE_NONE;

    return g_IdentityType[id];
}

public native_identity_get_value(plugin_id, params)
{
    new id = get_param(1);
    new max_length = get_param(3);

    if (id < 1 || id > MAX_PLAYERS || !g_IdentityReady[id])
    {
        set_string(2, "", max_length);
        return 0;
    }

    set_string(
        2,
        g_IdentityValue[id],
        max_length
    );

    return 1;
}

// ==========================================
// IDENTITY FORWARD
// ==========================================



public plugin_cfg()
{
    g_IdentityForward = CreateMultiForward(
        "MS_OnPlayerIdentityReady",
        ET_IGNORE,
        FP_CELL,
        FP_CELL,
        FP_CELL
    );
}
