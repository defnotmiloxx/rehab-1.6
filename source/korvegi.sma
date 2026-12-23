#include <amxmodx>
#include <amxmisc>

new szSound[33][64], lens, r_num = 0
new g_pStartOff

public plugin_init()
{
	register_plugin("Round End", "1.0", "OverGame")

	g_pStartOff = register_cvar("re_start_off", "0")

	register_logevent("logevent_round_start", 2, "1=Round_Start")
	register_logevent("logevent_round_end", 2, "1=Round_End")
}

public plugin_precache()
{
	read_ini()

	for (new i = 1; i <= lens; i++)
		precache_sound(szSound[i])
}

public plugin_cfg()
{
	new szCfgDir[64], szFile[192]
	get_configsdir(szCfgDir, charsmax(szCfgDir))
	formatex(szFile, charsmax(szFile), "%s/round_end.cfg", szCfgDir)

	if (file_exists(szFile))
		server_cmd("exec %s", szFile)
}

public read_ini()
{
	new szCfgDir[64], szFile[192]
	get_configsdir(szCfgDir, charsmax(szCfgDir))
	formatex(szFile, charsmax(szFile), "%s/round_end.ini", szCfgDir)

	new file = fopen(szFile, "r")
	if (!file)
		return

	new len = 1, buffer[256]
	while (!feof(file) && len < sizeof(szSound))
	{
		fgets(file, buffer, charsmax(buffer))
		trim(buffer)

		if (buffer[0] == '"')
		{
			parse(buffer, szSound[len], charsmax(szSound[]))
			len++
		}
	}

	lens = len - 1
	fclose(file)
}

public logevent_round_start()
{
	if (!get_pcvar_num(g_pStartOff))
		return

	new players[32], num
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
		client_cmd(players[i], "mp3 stop")
}

public logevent_round_end()
{
	if (lens <= 0)
		return

	if (r_num >= lens)
		r_num = 0

	r_num++

	new players[32], num
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
		client_cmd(players[i], "mp3 play ^"sound/%s^"", szSound[r_num])
}
