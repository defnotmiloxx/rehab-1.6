#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>

#define PLUGIN_NAME "REHAB Player Menu"
#define PLUGIN_VERSION "1.3.0"
#define PLUGIN_AUTHOR "miloxx"

#define MAX_PLAYERS 32
#define MAX_PRIMARY_WEAPONS 5
#define MAX_SECONDARY_WEAPONS 3

#define PRIMARY_AK47 0
#define PRIMARY_M4A1 1
#define PRIMARY_AWP 2
#define PRIMARY_SCOUT 3
#define PRIMARY_MP5 4

#define SECONDARY_DEAGLE 0
#define SECONDARY_FIVESEVEN 1
#define SECONDARY_USP 2

#define TASK_LOADOUT 1000
#define TASK_BIND 2000

new g_Primary[MAX_PLAYERS + 1];
new g_Secondary[MAX_PLAYERS + 1];

new const g_PrimaryNames[MAX_PRIMARY_WEAPONS][] = {
    "AK-47",
    "M4A1",
    "AWP",
    "Scout",
    "MP5"
};

new const g_PrimaryWeapons[MAX_PRIMARY_WEAPONS][] = {
    "weapon_ak47",
    "weapon_m4a1",
    "weapon_awp",
    "weapon_scout",
    "weapon_mp5navy"
};

new const g_SecondaryNames[MAX_SECONDARY_WEAPONS][] = {
    "Desert Eagle",
    "Five-Seven",
    "USP"
};

new const g_SecondaryWeapons[MAX_SECONDARY_WEAPONS][] = {
    "weapon_deagle",
    "weapon_fiveseven",
    "weapon_usp"
};

// ==========================================
// INIT
// ==========================================

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    // Menu commands
    register_clcmd("rehab_menu", "cmd_main_menu");
    register_clcmd("rehab_weapon_menu", "cmd_weapon_menu");

    // Default CS buy commands
    register_clcmd("buy", "cmd_weapon_menu");
    register_clcmd("buyequip", "cmd_weapon_menu");

    // T button - spray impulse fallback
    register_forward(FM_CmdStart, "fw_cmd_start");

    // Block ammunition purchases
    register_clcmd("buyammo1", "cmd_block_buy");
    register_clcmd("buyammo2", "cmd_block_buy");
    register_clcmd("autobuy", "cmd_block_buy");
    register_clcmd("rebuy", "cmd_block_buy");
    register_clcmd("cl_autobuy", "cmd_block_buy");
    register_clcmd("cl_rebuy", "cmd_block_buy");

    // Block direct weapon purchases
    register_clcmd("ak47", "cmd_block_buy");
    register_clcmd("m4a1", "cmd_block_buy");
    register_clcmd("awp", "cmd_block_buy");
    register_clcmd("scout", "cmd_block_buy");
    register_clcmd("mp5", "cmd_block_buy");
    register_clcmd("mp5navy", "cmd_block_buy");

    register_clcmd("deagle", "cmd_block_buy");
    register_clcmd("fiveseven", "cmd_block_buy");
    register_clcmd("usp", "cmd_block_buy");

    // Block equipment purchases
    register_clcmd("primammo", "cmd_block_buy");
    register_clcmd("secammo", "cmd_block_buy");
    register_clcmd("vest", "cmd_block_buy");
    register_clcmd("vesthelm", "cmd_block_buy");
    register_clcmd("hegren", "cmd_block_buy");
    register_clcmd("flash", "cmd_block_buy");
    register_clcmd("sgren", "cmd_block_buy");
    register_clcmd("nvgs", "cmd_block_buy");
    register_clcmd("defuser", "cmd_block_buy");

    // Spawn event
    register_event("ResetHUD", "event_spawn", "be");
}

// ==========================================
// CLIENT
// ==========================================

public client_putinserver(id)
{
    g_Primary[id] = PRIMARY_AK47;
    g_Secondary[id] = SECONDARY_DEAGLE;

    remove_task(TASK_BIND + id);
    set_task(3.0, "task_set_binds", TASK_BIND + id);
}

public client_disconnected(id)
{
    remove_task(TASK_LOADOUT + id);
    remove_task(TASK_BIND + id);
}

public task_set_binds(taskid)
{
    new id = taskid - TASK_BIND;

    if (!is_user_connected(id))
        return;

    // B = Weapon Selection
    client_cmd(id, "bind ^"b^" ^"rehab_weapon_menu^"");

    // T = Player Menu
    client_cmd(id, "bind ^"t^" ^"rehab_menu^"");
}

// ==========================================
// T BUTTON - SPRAY IMPULSE 201
// ==========================================

public fw_cmd_start(id, uc_handle, seed)
{
    if (!is_user_connected(id))
        return FMRES_IGNORED;

    if (get_uc(uc_handle, UC_Impulse) != 201)
        return FMRES_IGNORED;

    // Prevent the original spray
    set_uc(uc_handle, UC_Impulse, 0);

    // Open REHAB Player Menu
    show_main_menu(id);

    return FMRES_HANDLED;
}

// ==========================================
// SPAWN
// ==========================================

public event_spawn(id)
{
    if (!is_user_alive(id))
        return;

    remove_task(TASK_LOADOUT + id);

    set_task(
        0.5,
        "task_apply_loadout",
        TASK_LOADOUT + id
    );
}

public task_apply_loadout(taskid)
{
    new id = taskid - TASK_LOADOUT;

    if (!is_user_alive(id))
        return;

    give_player_loadout(id);
}

// ==========================================
// MAIN MENU
// ==========================================

public cmd_main_menu(id)
{
    if (!is_user_connected(id))
        return PLUGIN_HANDLED;

    show_main_menu(id);

    return PLUGIN_HANDLED;
}

stock show_main_menu(id)
{
    new menu = menu_create(
        "\rR E H A B \w| \r M E N U",
        "main_menu_handler"
    );

    menu_additem(menu, "\y[Fegyvervalaszto]", "weapons");
    menu_additem(menu, "\y[Jatekosinfo]", "profile");
    menu_additem(menu, "\y[Statisztikak]", "stats");
    menu_additem(menu, "\y[Beallitasok]", "settings");

    menu_setprop(menu, MPROP_EXITNAME, "Kilepes");
    menu_display(id, menu);
}

public main_menu_handler(id, menu, item)
{
    if (item == MENU_EXIT)
    {
        menu_destroy(menu);
        return PLUGIN_HANDLED;
    }

    new info[32];

    menu_item_getinfo(
        menu,
        item,
        _,
        info,
        charsmax(info)
    );

    if (equal(info, "weapons"))
    {
        show_weapon_menu(id);
    }
    else
    {
        client_print(
            id,
            print_chat,
            "^1[^4REHAB^1] ^3Ez a funkcio hamarosan elerheto."
        );
    }

    menu_destroy(menu);

    return PLUGIN_HANDLED;
}

// ==========================================
// WEAPON MENU
// ==========================================

public cmd_weapon_menu(id)
{
    if (!is_user_connected(id))
        return PLUGIN_HANDLED;

    show_weapon_menu(id);

    return PLUGIN_HANDLED;
}

stock show_weapon_menu(id)
{
    new menu = menu_create(
        "\rR E H A B \w| \r F E G Y V E R",
        "weapon_menu_handler"
    );

    menu_additem(menu, "\wElsodleges fegyver", "primary");
    menu_additem(menu, "\wMasodlagos fegyver", "secondary");
    menu_additem(menu, "\yMentes", "apply");

    menu_setprop(menu, MPROP_EXITNAME, "Vissza");
    menu_display(id, menu);
}

public weapon_menu_handler(id, menu, item)
{
    if (item == MENU_EXIT)
    {
        menu_destroy(menu);
        return PLUGIN_HANDLED;
    }

    new info[32];

    menu_item_getinfo(
        menu,
        item,
        _,
        info,
        charsmax(info)
    );

    if (equal(info, "primary"))
    {
        show_primary_menu(id);
    }
    else if (equal(info, "secondary"))
    {
        show_secondary_menu(id);
    }
    else if (equal(info, "apply"))
    {
        if (is_user_alive(id))
        {
            give_player_loadout(id);

            client_print(
                id,
                print_chat,
                "^1[^4REHAB^1] ^3Felszereles frissitve!"
            );
        }
        else
        {
            client_print(
                id,
                print_chat,
                "^1[^4REHAB^1] ^3Eletben kell lenned a felszereleshez."
            );
        }
    }

    menu_destroy(menu);

    return PLUGIN_HANDLED;
}

// ==========================================
// PRIMARY WEAPON SELECTION
// ==========================================

stock show_primary_menu(id)
{
    new menu = menu_create(
        "\rR E H A B \w| \r M E N U",
        "primary_menu_handler"
    );

    for (new i = 0; i < MAX_PRIMARY_WEAPONS; i++)
    {
        new item[64];
        new info[8];

        if (g_Primary[id] == i)
        {
            formatex(
                item,
                charsmax(item),
                "\y%s \d[SELECTED]",
                g_PrimaryNames[i]
            );
        }
        else
        {
            formatex(
                item,
                charsmax(item),
                "\w%s",
                g_PrimaryNames[i]
            );
        }

        num_to_str(i, info, charsmax(info));
        menu_additem(menu, item, info);
    }

    menu_setprop(menu, MPROP_EXITNAME, "Vissza");
    menu_display(id, menu);
}

public primary_menu_handler(id, menu, item)
{
    if (item == MENU_EXIT)
    {
        menu_destroy(menu);
        show_weapon_menu(id);

        return PLUGIN_HANDLED;
    }

    new info[8];

    menu_item_getinfo(
        menu,
        item,
        _,
        info,
        charsmax(info)
    );

    new selection = str_to_num(info);

    if (selection >= 0 && selection < MAX_PRIMARY_WEAPONS)
    {
        g_Primary[id] = selection;

        client_print(
            id,
            print_chat,
            "^1[^4REHAB^1] ^3Elsodleges fegyver: %s",
            g_PrimaryNames[selection]
        );

        if (is_user_alive(id))
            give_player_loadout(id);
    }

    menu_destroy(menu);
    show_primary_menu(id);

    return PLUGIN_HANDLED;
}

// ==========================================
// SECONDARY WEAPON SELECTION
// ==========================================

stock show_secondary_menu(id)
{
    new menu = menu_create(
        "\rR E H A B \w| \r M E N U",
        "secondary_menu_handler"
    );

    for (new i = 0; i < MAX_SECONDARY_WEAPONS; i++)
    {
        new item[64];
        new info[8];

        if (g_Secondary[id] == i)
        {
            formatex(
                item,
                charsmax(item),
                "\y%s \d[SELECTED]",
                g_SecondaryNames[i]
            );
        }
        else
        {
            formatex(
                item,
                charsmax(item),
                "\w%s",
                g_SecondaryNames[i]
            );
        }

        num_to_str(i, info, charsmax(info));
        menu_additem(menu, item, info);
    }

    menu_setprop(menu, MPROP_EXITNAME, "Vissza");
    menu_display(id, menu);
}

public secondary_menu_handler(id, menu, item)
{
    if (item == MENU_EXIT)
    {
        menu_destroy(menu);
        show_weapon_menu(id);

        return PLUGIN_HANDLED;
    }

    new info[8];

    menu_item_getinfo(
        menu,
        item,
        _,
        info,
        charsmax(info)
    );

    new selection = str_to_num(info);

    if (selection >= 0 && selection < MAX_SECONDARY_WEAPONS)
    {
        g_Secondary[id] = selection;

        client_print(
            id,
            print_chat,
            "^1[^4REHAB^1] ^3Masodlagos fegyver: %s",
            g_SecondaryNames[selection]
        );

        if (is_user_alive(id))
            give_player_loadout(id);
    }

    menu_destroy(menu);
    show_secondary_menu(id);

    return PLUGIN_HANDLED;
}

// ==========================================
// LOADOUT
// ==========================================

stock give_player_loadout(id)
{
    if (!is_user_alive(id))
        return;

    strip_user_weapons(id);

    // Knife
    give_item(id, "weapon_knife");

    // Primary weapon
    give_weapon(
        id,
        g_PrimaryWeapons[g_Primary[id]],
        get_primary_clip(g_Primary[id]),
        get_primary_ammo(g_Primary[id])
    );

    // Secondary weapon
    give_weapon(
        id,
        g_SecondaryWeapons[g_Secondary[id]],
        get_secondary_clip(g_Secondary[id]),
        get_secondary_ammo(g_Secondary[id])
    );

    // Armor and helmet
    cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM);

    // Grenades
    give_item(id, "weapon_hegrenade");
    give_item(id, "weapon_flashbang");

    client_print(
        id,
        print_center,
        "REHAB - KEZDOFELSZERELES KIOSZTVA"
    );
}

stock give_weapon(id, const weapon[], clip, ammo)
{
    new entity = give_item(id, weapon);

    if (entity > 0)
        cs_set_weapon_ammo(entity, clip);

    new weapon_id = get_weaponid(weapon);

    if (weapon_id > 0)
        cs_set_user_bpammo(id, weapon_id, ammo);
}

// ==========================================
// AMMUNITION
// ==========================================

stock get_primary_clip(selection)
{
    switch (selection)
    {
        case PRIMARY_AK47, PRIMARY_M4A1: return 30;
        case PRIMARY_AWP: return 10;
        case PRIMARY_SCOUT: return 10;
        case PRIMARY_MP5: return 30;
    }

    return 30;
}

stock get_primary_ammo(selection)
{
    switch (selection)
    {
        case PRIMARY_AK47, PRIMARY_M4A1: return 90;
        case PRIMARY_AWP: return 30;
        case PRIMARY_SCOUT: return 90;
        case PRIMARY_MP5: return 120;
    }

    return 90;
}

stock get_secondary_clip(selection)
{
    switch (selection)
    {
        case SECONDARY_DEAGLE: return 7;
        case SECONDARY_FIVESEVEN: return 20;
        case SECONDARY_USP: return 12;
    }

    return 7;
}

stock get_secondary_ammo(selection)
{
    switch (selection)
    {
        case SECONDARY_DEAGLE: return 35;
        case SECONDARY_FIVESEVEN: return 100;
        case SECONDARY_USP: return 100;
    }

    return 35;
}

// ==========================================
// BLOCK BUYING
// ==========================================

public cmd_block_buy(id)
{
    return PLUGIN_HANDLED;
}
