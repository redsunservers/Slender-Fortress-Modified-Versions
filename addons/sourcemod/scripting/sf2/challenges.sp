#if defined _sf2_challenges_included
	#endinput
#endif
#define _sf2_challenges_included

#define CHALLENGE_BOOK_MODEL "models/props_halloween/bombonomicon.mdl"
#define CHALLENGE_PICKUP_DISTANCE 70.0

static Handle g_ChallengeCookie;
static Handle g_ChallengeTimer;
static int g_ChallengeItem[MAXTF2PLAYERS];
static int g_ChallengeSecretStage[MAXTF2PLAYERS];
static float g_ChallengeLastPos[MAXTF2PLAYERS][3];
static float g_ChallengeLastMoved[MAXTF2PLAYERS];
static float g_ChallengeNextDamage[MAXTF2PLAYERS];
static float g_ChallengeNextDeathsDoorDamage[MAXTF2PLAYERS];
static bool g_ChallengePositionReady[MAXTF2PLAYERS];

static const char g_ChallengeNames[Challenge_Count][] =
{
	"No Flashlight",
	"No Sprint",
	"Non-Stop Movement",
	"Death's Door",
	"Tons of Fun",
	"Secret Page"
};

static const char g_ChallengeDescriptions[Challenge_Count][] =
{
	"No Flashlight: You cannot use your flashlight or nightvision.",
	"No Sprint: You cannot sprint.",
	"Non-Stop Movement: Standing still deals continous damage.",
	"Death's Door: Lose health every few seconds. Collecting a page restores 50 health.",
	"Tons of Fun: Movement speed, sprint duration, flashlight battery, blink duration and maximum health are reduced by 25%.",
	"Secret Page: Find your Bombinomicon, collect the secret page it reveals, and escape."
};

void ChallengeRegisterCookie()
{
	g_ChallengeCookie = RegClientCookie(
		"sf2_challenges_completed",
		"Completed SF2 challenges",
		CookieAccess_Private
	);
}

void ChallengeLoadCookie(int client)
{
	if (IsFakeClient(client) || !AreClientCookiesCached(client))
	{
		return;
	}

	char value[16];
	GetClientCookie(client, g_ChallengeCookie, value, sizeof(value));

	g_ChallengeCompleted[client] = StringToInt(value) & ((1 << view_as<int>(Challenge_Count)) - 1);

	g_ChallengeCookieReady[client] = true;
}

void ChallengeStart()
{
	PrecacheModel(CHALLENGE_BOOK_MODEL, true);

	g_ChallengeTimer = CreateTimer(0.1,Timer_ChallengeThink,_,TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client) && AreClientCookiesCached(client))
		{
			ChallengeLoadCookie(client);
		}
	}
}

void ChallengeStop()
{
	delete g_ChallengeTimer;
	g_ChallengeTimer = null;
}

bool ChallengeIsActive(int client, SF2Challenge challenge)
{
	return g_Enabled &&
		client > 0 &&
		client <= MaxClients &&
		IsClientInGame(client) &&
		IsPlayerAlive(client) &&
		GetClientTeam(client) == TFTeam_Red &&
		!g_PlayerEliminated[client] &&
		!g_PlayerProxy[client] &&
		!DidClientEscape(client) &&
		(g_ChallengeActive[client] & (1 << view_as<int>(challenge))) != 0;
}

Action Command_Challenge(int client, int args)
{
	if (client <= 0 || !IsClientInGame(client))
	{
		return Plugin_Handled;
	}

	if (!g_Enabled)
	{
		ReplyToCommand(client,"[SF2] Challenges are unavailable while SF2 is disabled.");
		return Plugin_Handled;
	}

	if (!g_ChallengeCookieReady[client])
	{
		ReplyToCommand(client, "[SF2] Challenge data is not available yet.");
		return Plugin_Handled;
	}

	ChallengeShowMenu(client);
	return Plugin_Handled;
}

void ChallengeShowMenu(int client)
{
	Menu menu = new Menu(ChallengeMenuHandler);

	menu.SetTitle("Slender Fortress Challenges\nSelect challenges before the round starts.");

	char info[8];
	char label[128];

	for (int i = 0; i < view_as<int>(Challenge_Count); i++)
	{
		IntToString(i, info, sizeof(info));

		FormatEx(
			label,
			sizeof(label),
			"%s %s%s",
			(g_ChallengeSelected[client] & (1 << i)) ? "[ON]" : "[OFF]",
			g_ChallengeNames[i],
			(g_ChallengeCompleted[client] & (1 << i)) ? " [✓]" : ""
		);

		menu.AddItem(info, label);
	}

	menu.ExitButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

int ChallengeMenuHandler(Menu menu, MenuAction action, int client, int item)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Select && IsClientInGame(client))
	{
		SF2RoundState state = GetRoundState();

		if (state != SF2RoundState_Waiting && state != SF2RoundState_Outro && state != SF2RoundState_Grace)
		{
			CPrintToChat(client,"{royalblue}%t {default}Challenges are locked until the round ends.","SF2 Prefix");
		}
		else
		{
			char info[8];
			menu.GetItem(item, info, sizeof(info));

			int index = StringToInt(info);

			if (index >= 0 && index < view_as<int>(Challenge_Count))
			{
				g_ChallengeSelected[client] ^= 1 << index;

				if (g_ChallengeSelected[client] & (1 << index))
				{
					CPrintToChat(client, "{royalblue}%t {default}%s","SF2 Prefix", g_ChallengeDescriptions[index]);
				}
			}
		}

		ChallengeShowMenu(client);
	}

	return 0;
}

void ChallengeRemoveItem(int client)
{
	int item = EntRefToEntIndex(g_ChallengeItem[client]);

	if (item > MaxClients && item != INVALID_ENT_REFERENCE && IsValidEntity(item))
	{
		RemoveEntity(item);
	}

	g_ChallengeItem[client] = INVALID_ENT_REFERENCE;
}

void ChallengeResetClient(int client)
{
	ChallengeRemoveItem(client);

	g_ChallengeActive[client] = 0;
	g_ChallengeTonsApplied[client] = false;
	g_ChallengeSecretStage[client] = 0;
	g_ChallengePositionReady[client] = false;
	g_ChallengeLastMoved[client] = 0.0;
	g_ChallengeNextDeathsDoorDamage[client] = 0.0;
	g_ChallengeNextDamage[client] = 0.0;
}

void ChallengeEndRound()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		ChallengeFinishClient(client);
	}
}

void ChallengeFinishClient(int client)
{
	bool restoreHealth = g_ChallengeTonsApplied[client];

	ChallengeResetClient(client);

	if (restoreHealth && IsClientInGame(client) && IsPlayerAlive(client))
	{
		int health = GetClientHealth(client);

		TF2Attrib_RemoveByDefIndex(client, 26);
		ApplyClassMaxHealth(client);
		SetEntityHealth(client, health);
	}
}

void ChallengeBeginRound()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		ChallengeResetClient(client);

		if (!IsClientInGame(client) || IsFakeClient(client) || !g_ChallengeCookieReady[client])
		{
			continue;
		}

		g_ChallengeActive[client] = g_ChallengeSelected[client];

		if (ChallengeIsActive(client, Challenge_NoSprint) && IsClientSprinting(client))
		{
			ClientStopSprint(client);
		}

		if (ChallengeIsActive(client, Challenge_NoFlashlight) && IsClientUsingFlashlight(client))
		{
			ClientTurnOffFlashlight(client);
			ClientDeactivateUltravision(client);
			ClientStartRechargingFlashlightBattery(client);
			ClientActivateUltravision(client);
		}

		if (ChallengeIsActive(client, Challenge_TonsOfFun) && IsPlayerAlive(client))
		{
			int health = GetClientHealth(client);

			ApplyClassMaxHealth(client);

			int maxHealth = SDKCall(g_SDKGetMaxHealth, client);
			SetEntityHealth(client, health > maxHealth ? maxHealth : health);

			ClientStartDrainingBlinkMeter(client);
		}
	}
}

void ChallengeOnPageCollected(int client)
{
	if (!ChallengeIsActive(client, Challenge_DeathsDoor) || !IsClientInGame(client) || !IsPlayerAlive(client))
	{
		return;
	}

	int maxHealth = SDKCall(g_SDKGetMaxHealth, client);
	int health = GetClientHealth(client);

	if (health >= maxHealth)
	{
		return;
	}

	health += 50;
	SetEntityHealth(client, health > maxHealth ? maxHealth : health);
}

void ChallengeOnEscape(int client)
{
	if (!IsRoundPlaying() ||
		!IsClientInGame(client) ||
		!IsPlayerAlive(client) ||
		g_PlayerEliminated[client] ||
		GetClientTeam(client) != TFTeam_Red ||
		!g_ChallengeCookieReady[client])
	{
		return;
	}

	int completed = g_ChallengeActive[client];

	if (g_ChallengeSecretStage[client] != 3)
	{
		completed &= ~(1 << view_as<int>(Challenge_SecretPage));
	}

	if (completed == 0)
	{
		ChallengeFinishClient(client);
		return;
	}

	Call_StartForward(g_OnClientChallengeEscapeFwd);
	Call_PushCell(client);
	Call_PushCell(completed);
	Call_Finish();

	int newCompletions = completed & ~g_ChallengeCompleted[client];
	g_ChallengeCompleted[client] |= completed;

	char value[16];
	IntToString(g_ChallengeCompleted[client], value, sizeof(value));
	SetClientCookie(client, g_ChallengeCookie, value);

	if (newCompletions != 0)
	{
		CPrintToChat(client, "{royalblue}%t {default}Challenge completed! Check /slchallenge.", "SF2 Prefix");
	}

	ChallengeFinishClient(client);
}

bool ChallengeFindPosition(int client, float position[3])
{
	float playerPos[3];
	GetClientAbsOrigin(client, playerPos);

	CNavArea start = TheNavMesh.GetNearestNavArea(playerPos, false, _, false, false);

	if (start == NULL_AREA)
	{
		return false;
	}

	SurroundingAreasCollector collector = TheNavMesh.CollectSurroundingAreas(start, 3000.0);

	int count = collector.Count();
	bool found = false;

	float mins[3] = { -16.0, -16.0, 0.0 };
	float maxs[3] = { 16.0, 16.0, 72.0 };

	if (count > 0)
	{
		int first = GetRandomInt(0, count - 1);

		for (int offset = 0; offset < count; offset++)
		{
			CNavArea area = collector.Get((first + offset) % count);

			if (area == NULL_AREA || (area.GetAttributes() & NAV_MESH_CROUCH))
			{
				continue;
			}

			area.GetCenter(position);
			position[2] += 2.0;

			if (GetVectorSquareMagnitude(position, playerPos) < SquareFloat(1000.0) ||
				IsSpaceOccupiedIgnorePlayers(position, mins, maxs, client))
			{
				continue;
			}

			found = true;
			break;
		}
	}

	delete collector;
	return found;
}

bool ChallengeSpawnItem(int client, bool page)
{
	float position[3];

	if (!ChallengeFindPosition(client, position))
	{
		LogError("Unable to find a Secret Page spawn for client %d", client);
		return false;
	}

	int entity = CreateEntityByName("prop_dynamic_override");

	if (entity == -1)
	{
		LogError("Unable to create a Secret Page entity for client %d", client);
		return false;
	}

	DispatchKeyValue(entity, "model", page ? PAGE_MODEL : CHALLENGE_BOOK_MODEL);
	DispatchKeyValue(entity, "solid", "0");

	if (!DispatchSpawn(entity))
	{
		LogError("Unable to spawn a Secret Page entity for client %d", client);
		RemoveEntity(entity);
		return false;
	}

	TeleportEntity(entity, position, NULL_VECTOR, NULL_VECTOR);
	ActivateEntity(entity);

	g_ChallengeItem[client] = EntIndexToEntRef(entity);
	SDKHook(entity, SDKHook_SetTransmit, ChallengeItemTransmit);

	return true;
}

Action ChallengeItemTransmit(int entity, int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || EntRefToEntIndex(g_ChallengeItem[client]) != entity)
	{
		return Plugin_Handled;
	}

	return Plugin_Continue;
}

void ChallengeUpdateSecret(int client)
{
	if (!ChallengeIsActive(client, Challenge_SecretPage) || g_ChallengeSecretStage[client] >= 3)
	{
		return;
	}

	if (g_ChallengeSecretStage[client] == 0)
	{
		if (!ChallengeSpawnItem(client, false))
		{
			g_ChallengeSecretStage[client] = 4;

			CPrintToChat(
				client,
				"{royalblue}%t {default}Secret Page unavailable: no valid book spawn.",
				"SF2 Prefix"
			);

			return;
		}

		g_ChallengeSecretStage[client] = 1;

		CPrintToChat(client, "{royalblue}%t {default}Find your Bombinomicon!", "SF2 Prefix");
	}

	int entity = EntRefToEntIndex(g_ChallengeItem[client]);

	if (entity <= MaxClients || entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
	{
		g_ChallengeSecretStage[client] = 4;

		LogError("Secret Page item disappeared for client %d", client);

		CPrintToChat(
			client,
			"{royalblue}%t {default}Secret Page unavailable: your item disappeared.",
			"SF2 Prefix"
		);

		return;
	}

	float origin[3];
	float playerPos[3];

	GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", origin);
	GetClientAbsOrigin(client, playerPos);

	if (GetVectorSquareMagnitude(playerPos, origin) > SquareFloat(CHALLENGE_PICKUP_DISTANCE))
	{
		return;
	}

	float eye[3];
	GetClientEyePosition(client, eye);

	Handle trace = TR_TraceRayFilterEx(eye,origin,MASK_SOLID_BRUSHONLY,RayType_EndPoint,TraceRayDontHitEntity,client);

	bool blocked = TR_DidHit(trace);
	delete trace;

	if (blocked)
	{
		return;
	}

	ChallengeRemoveItem(client);

	if (g_ChallengeSecretStage[client] == 1)
	{
		if (!ChallengeSpawnItem(client, true))
		{
			g_ChallengeSecretStage[client] = 4;

			CPrintToChat(client,"{royalblue}%t {default}Secret Page unavailable: no valid page spawn.","SF2 Prefix");

			return;
		}

		g_ChallengeSecretStage[client] = 2;

		CPrintToChat(client, "{royalblue}%t {default}Bombinomicon collected! Find your secret page.", "SF2 Prefix");
	}
	else
	{
		g_ChallengeSecretStage[client] = 3;

		CPrintToChat(client,"{royalblue}%t {default}Secret page collected! Escape to complete the challenge.","SF2 Prefix");
	}
}

Action Timer_ChallengeThink(Handle timer)
{
	if (!g_Enabled || timer != g_ChallengeTimer)
	{
		return Plugin_Stop;
	}

	if (!IsRoundPlaying())
	{
		return Plugin_Continue;
	}

	float now = GetGameTime();

	for (int client = 1; client <= MaxClients; client++)
	{
		if (g_ChallengeActive[client] == 0 ||
			!IsClientInGame(client) ||
			!IsPlayerAlive(client) ||
			g_PlayerEliminated[client] ||
			g_PlayerProxy[client] ||
			DidClientEscape(client) ||
			GetClientTeam(client) != TFTeam_Red ||
			IsClientInDeathCam(client))
		{
			g_ChallengePositionReady[client] = false;
			continue;
		}

		ChallengeUpdateSecret(client);

		float position[3];
		GetClientAbsOrigin(client, position);

		if (!g_ChallengePositionReady[client])
		{
			g_ChallengePositionReady[client] = true;
			g_ChallengeLastMoved[client] = now;
		}
		else if (GetVectorSquareMagnitude(position, g_ChallengeLastPos[client]) >
			SquareFloat(2.0))
		{
			g_ChallengeLastMoved[client] = now;
		}

		g_ChallengeLastPos[client] = position;

		if (ChallengeIsActive(client, Challenge_DeathsDoor))
		{
			if (g_ChallengeNextDeathsDoorDamage[client] == 0.0)
			{
				g_ChallengeNextDeathsDoorDamage[client] = now + 5.0;
			}
			else if (now >= g_ChallengeNextDeathsDoorDamage[client])
			{
				g_ChallengeNextDeathsDoorDamage[client] = now + 5.0;
				float damage = 2.0;

				if (TF2_GetPlayerClass(client) == TFClass_Heavy)
				{
					damage = 10.0;
				}
				else if (TF2_GetPlayerClass(client) == TFClass_Medic)
				{
					damage = 25.0; // 5 challenge damage + 20 to offset healing
				}

				SDKHooks_TakeDamage(client, 0, 0, damage, DMG_GENERIC);

				if (!IsPlayerAlive(client))
				{
					continue;
				}
			}
		}
		else
		{
			g_ChallengeNextDeathsDoorDamage[client] = 0.0;
		}

		if (now < g_ChallengeNextDamage[client])
		{
			continue;
		}

		g_ChallengeNextDamage[client] = now + 0.1;

		float damage = 0.0;

		if (ChallengeIsActive(client, Challenge_NonStopMovement) && now - g_ChallengeLastMoved[client] >= 1.0)
		{
			damage += 10.0;
		}

		if (damage > 0.0)
		{
			SDKHooks_TakeDamage(client, 0, 0, damage, DMG_GENERIC);
		}
	}

	return Plugin_Continue;
}