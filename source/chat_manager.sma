
#include <amxmodx>
#include <server_core>

#define PLUGIN_NAME "Chat Manager"
#define PLUGIN_VERSION "0.4.0"
#define PLUGIN_AUTHOR "Server Development"

public plugin_init()
{
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    register_clcmd("say", "cmd_say");
    register_clcmd("say_team", "cmd_say_team");

    server_print("[CHATKEZELO] Chat Manager elindult.");
}

public plugin_natives()
{
    register_native("server_chat_send_all", "native_chat_send_all");
    register_native("server_chat_send_player", "native_chat_send_player");
    register_native("server_chat_send_team", "native_chat_send_team");
}

// ==========================================
// CHAT API
// ==========================================

public native_chat_send_all(plugin_id, params)
{
    new message[192];
    get_string(1, message, charsmax(message));

    if (!message[0])
        return 0;

    chat_send_all(message);

    return 1;
}

public native_chat_send_player(plugin_id, params)
{
    new player_id = get_param(1);

    if (!server_core_is_player_connected(player_id))
        return 0;

    new message[192];
    get_string(2, message, charsmax(message));

    if (!message[0])
        return 0;

    client_print(player_id, print_chat, "%s", message);

    return 1;
}

public native_chat_send_team(plugin_id, params)
{
    new player_id = get_param(1);

    if (!server_core_is_player_connected(player_id))
        return 0;

    new message[192];
    get_string(2, message, charsmax(message));

    if (!message[0])
        return 0;

    chat_send_team(player_id, message);

    return 1;
}

// ==========================================
// MESSAGE DELIVERY
// ==========================================

stock chat_send_all(const message[])
{
    new max_players = get_maxplayers();

    for (new player = 1; player <= max_players; player++)
    {
        if (!server_core_is_player_connected(player))
            continue;

        client_print(player, print_chat, "%s", message);
    }
}

stock chat_send_team(id, const message[])
{
    new player_team = get_user_team(id);
    new max_players = get_maxplayers();

    for (new player = 1; player <= max_players; player++)
    {
        if (!server_core_is_player_connected(player))
            continue;

        if (get_user_team(player) != player_team)
            continue;

        client_print(player, print_chat, "%s", message);
    }
}

// ==========================================
// GLOBAL CHAT
// ==========================================

public cmd_say(id)
{
    if (!server_core_is_player_connected(id))
        return PLUGIN_HANDLED;

    new message[192];

    read_args(message, charsmax(message));
    remove_quotes(message);

    if (!message[0])
        return PLUGIN_HANDLED;

    if (message[0] == '/')
        return PLUGIN_CONTINUE;

    new player_name[32];

    server_core_get_player_name(
        id,
        player_name,
        charsmax(player_name)
    );

    new formatted_message[256];

    formatex(
        formatted_message,
        charsmax(formatted_message),
        "[GLOBALIS] %s: %s",
        player_name,
        message
    );

    chat_send_all(formatted_message);

    return PLUGIN_HANDLED;
}

// ==========================================
// TEAM CHAT
// ==========================================

public cmd_say_team(id)
{
    if (!server_core_is_player_connected(id))
        return PLUGIN_HANDLED;

    new message[192];

    read_args(message, charsmax(message));
    remove_quotes(message);

    if (!message[0])
        return PLUGIN_HANDLED;

    if (message[0] == '/')
        return PLUGIN_CONTINUE;

    new player_name[32];

    server_core_get_player_name(
        id,
        player_name,
        charsmax(player_name)
    );

    new formatted_message[256];

    formatex(
        formatted_message,
        charsmax(formatted_message),
        "[CSAPAT] %s: %s",
        player_name,
        message
    );

    chat_send_team(id, formatted_message);

    return PLUGIN_HANDLED;
}
