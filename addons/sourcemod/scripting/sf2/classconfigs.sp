#if defined _sf2_client_classconfigs_included
 #endinput
#endif
#define _sf2_client_classconfigs_included

#pragma semicolon 1

float g_ClassRunSpeed[MAX_CLASSES + 1];
float g_ClassWalkSpeed[MAX_CLASSES + 1];
float g_ClassDangerSpeedMultipler[MAX_CLASSES + 1];
float g_ClassSprintDurationMultipler[MAX_CLASSES + 1];
float g_ClassScareSprintDurationMultipler[MAX_CLASSES + 1];
int g_ClassSprintPointLossJumping[MAX_CLASSES + 1];

float g_ClassProxyDamageVulnerability[MAX_CLASSES + 1];
bool g_ClassCanPickUpHealth[MAX_CLASSES + 1];
float g_ClassHealthPickupMultiplier[MAX_CLASSES + 1];

float g_ClassBossPriorityMultiplier[MAX_CLASSES + 1];
float g_ClassBossHearingSensitivity[MAX_CLASSES + 1];
float g_ClassBossSoundVolume[MAX_CLASSES + 1];

float g_ClassBlinkRateMultiplier[MAX_CLASSES + 1];

float g_ClassResistanceStaticIncrease[MAX_CLASSES + 1];
float g_ClassResistanceStaticDecrease[MAX_CLASSES + 1];

float g_ClassUltravisionRadiusMultiplier[MAX_CLASSES + 1];
float g_ClassUltravisionBrightnessMultiplier[MAX_CLASSES + 1];
float g_ClassUltravisionFadeInTimer[MAX_CLASSES + 1];

bool g_ClassUsesNightvision[MAX_CLASSES + 1];
float g_ClassNightvisionRadiusMultiplier[MAX_CLASSES + 1];
float g_ClassNightvisionBrightnessMultiplier[MAX_CLASSES + 1];

int g_ClassFlashlightBrightness[MAX_CLASSES + 1];
float g_ClassFlashlightRadius[MAX_CLASSES + 1];
float g_ClassFlashlightLength[MAX_CLASSES + 1];
float g_ClassFlashlightDamageMultiplier[MAX_CLASSES + 1];
float g_ClassFlashlightDrainRate[MAX_CLASSES + 1];
float g_ClassFlashlightRechargeRate[MAX_CLASSES + 1];
float g_ClassFlashlightSoundRadius[MAX_CLASSES + 1];

bool g_ClassBlockedOnThanatophobia[MAX_CLASSES + 1];

bool g_ClassInvulnerableToTraps[MAX_CLASSES + 1];

int g_ClassMaxHealth[MAX_CLASSES + 1];
int g_HeavyHealthScale[MAXTF2PLAYERS];


int g_ClassMeleeHitsToStun[MAX_CLASSES + 1];
float g_ClassMeleeSpeedBoostDuration[MAX_CLASSES + 1];

void ReloadClassConfigs()
{
	if (g_ClassStatsConfig != null)
	{
		delete g_ClassStatsConfig;
		g_ClassStatsConfig = null;
	}

	char buffer[PLATFORM_MAX_PATH];
	if (!g_UseAlternateConfigDirectoryConVar.BoolValue)
	{
		BuildPath(Path_SM, buffer, sizeof(buffer), FILE_CLASSCONFIGS);
	}
	else
	{
		BuildPath(Path_SM, buffer, sizeof(buffer), FILE_CLASSCONFIGS_DATA);
	}
	KeyValues kv = new KeyValues("root");
	if (!FileToKeyValues(kv, buffer))
	{
		delete kv;
		LogError("Failed to load the class stats config! File not found!");
	}
	else
	{
		g_ClassStatsConfig = kv;
		LogSF2Message("Reloaded class stats configuration file successfully");
	}
	PrecacheClassProfiles();
}

bool IsClassConfigsValid()
{
    return g_ClassStatsConfig == null ? false : true;
}

static int GetClassStatNum(const char[] class, const char[] keyValue, int defaultValue = 0)
{
    g_ClassStatsConfig.Rewind();
    g_ClassStatsConfig.JumpToKey(class);

    return g_ClassStatsConfig.GetNum(keyValue, defaultValue);
}

static float GetClassStatFloat(const char[] class, const char[] keyValue, float defaultValue = 0.0)
{
    g_ClassStatsConfig.Rewind();
    g_ClassStatsConfig.JumpToKey(class);

    return g_ClassStatsConfig.GetFloat(keyValue, defaultValue);
}

static bool GetClassProfileName(TFClassType class, char[] buffer,int bufferLen)
{
	if (!IsClassConfigsValid())
	{
		return false;
	}
	g_ClassStatsConfig.Rewind();

	switch (class)
	{
		case TFClass_Scout:
		{
			if (g_ClassStatsConfig.JumpToKey("scout"))
			{
				strcopy(buffer, bufferLen, "scout");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Soldier:
		{
			if (g_ClassStatsConfig.JumpToKey("soldier"))
			{
				strcopy(buffer, bufferLen, "soldier");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Pyro:
		{
			if (g_ClassStatsConfig.JumpToKey("pyro"))
			{
				strcopy(buffer, bufferLen, "pyro");
			}
			else
			{
				return false;
			}
		}
		case TFClass_DemoMan:
		{
			if (g_ClassStatsConfig.JumpToKey("demoman"))
			{
				strcopy(buffer, bufferLen, "demoman");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Heavy:
		{
			if (g_ClassStatsConfig.JumpToKey("heavy"))
			{
				strcopy(buffer, bufferLen, "heavy");
			}
			else
			{
				g_ClassStatsConfig.Rewind();
				if (g_ClassStatsConfig.JumpToKey("heavyweapons"))
				{
					strcopy(buffer, bufferLen, "heavyweapons");
				}
				else
				{
					return false;
				}
			}
		}
		case TFClass_Engineer:
		{
			if (g_ClassStatsConfig.JumpToKey("engineer"))
			{
				strcopy(buffer, bufferLen, "engineer");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Medic:
		{
			if (g_ClassStatsConfig.JumpToKey("medic"))
			{
				strcopy(buffer, bufferLen, "medic");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Sniper:
		{
			if (g_ClassStatsConfig.JumpToKey("sniper"))
			{
				strcopy(buffer, bufferLen, "sniper");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Spy:
		{
			if (g_ClassStatsConfig.JumpToKey("spy"))
			{
				strcopy(buffer, bufferLen, "spy");
			}
			else
			{
				return false;
			}
		}
		case TFClass_Unknown:
		{
			return false;
		}
	}
	return true;
}

static void PrecacheClassProfiles()
{
	if (!IsClassConfigsValid())
	{
		return;
	}

	for (int i = 0; i < MAX_CLASSES + 1; i++)
	{
		if (i == 0)
		{
			continue;
		}
		char className[35];
		TFClassType class = view_as<TFClassType>(i);
		GetClassProfileName(class, className, sizeof(className));

		g_ClassRunSpeed[i] = GetClassStatFloat(className, "runspeed", ClientGetDefaultSprintSpeed(-1, class));
		g_ClassWalkSpeed[i] = GetClassStatFloat(className, "walkspeed", ClientGetDefaultWalkSpeed(-1, class));
		g_ClassDangerSpeedMultipler[i] = GetClassStatFloat(className, "danger_speed_multiplier", 1.34);
		g_ClassSprintDurationMultipler[i] = GetClassStatFloat(className, "sprint_multiplier", 1.0);
		g_ClassScareSprintDurationMultipler[i] = GetClassStatFloat(className, "scare_sprint_multiplier", 1.0);
		g_ClassSprintPointLossJumping[i] = GetClassStatNum(className, "sprint_loss_while_jumping", 7);
		g_ClassMaxHealth[i] = GetClassStatNum(className, "max_health", 0);

		g_ClassProxyDamageVulnerability[i] = GetClassStatFloat(className, "proxy_damage_vulnerability");
		g_ClassCanPickUpHealth[i] = !!GetClassStatNum(className, "can_pickup_health", 1);
		g_ClassHealthPickupMultiplier[i] = GetClassStatFloat(className, "health_pickup_multiplier", 1.0);

		g_ClassBossPriorityMultiplier[i] = GetClassStatFloat(className, "boss_priority");
		g_ClassBossHearingSensitivity[i] = GetClassStatFloat(className, "boss_hearing_multiplier", 1.0);
		g_ClassBossSoundVolume[i] = GetClassStatFloat(className, "sound_perception", 1.0);
		if (g_ClassBossSoundVolume[i] < 0.0 || g_ClassBossSoundVolume[i] > 1.0)
		{
			LogError("Invalid boss_sound_volume for class %s; expected 0.0 to 1.0", className);
			g_ClassBossSoundVolume[i] = 1.0;
		}

		g_ClassBlinkRateMultiplier[i] = GetClassStatFloat(className, "blink_rate_multiplier", 1.0);

		g_ClassResistanceStaticIncrease[i] = GetClassStatFloat(className, "static_resistance_increase", 1.0);
		g_ClassResistanceStaticDecrease[i] = GetClassStatFloat(className, "static_resistance_decrease", 1.0);

		g_ClassUltravisionRadiusMultiplier[i] = GetClassStatFloat(className, "ultravision_radius_multiplier", 1.0);
		g_ClassUltravisionBrightnessMultiplier[i] = GetClassStatFloat(className, "ultravision_brightness_multiplier", 1.0);
		g_ClassUltravisionFadeInTimer[i] = GetClassStatFloat(className, "ultravision_fadein_timer");

		g_ClassUsesNightvision[i] = !!GetClassStatNum(className, "has_nightvision", 0);
		g_ClassNightvisionRadiusMultiplier[i] = GetClassStatFloat(className, "nightvision_radius_multiplier", 1.0);
		g_ClassNightvisionBrightnessMultiplier[i] = GetClassStatFloat(className, "nightvision_brightness_multiplier", 1.0);

		g_ClassFlashlightBrightness[i] = GetClassStatNum(className, "flashlight_brightness");
		g_ClassFlashlightRadius[i] = GetClassStatFloat(className, "flashlight_radius_multiplier", 1.0);
		g_ClassFlashlightLength[i] = GetClassStatFloat(className, "flashlight_length_multiplier", 1.0);
		g_ClassFlashlightDamageMultiplier[i] = GetClassStatFloat(className, "flashlight_damage_multiplier", 1.0);
		g_ClassFlashlightDrainRate[i] = GetClassStatFloat(className, "flashlight_drain_rate", 1.0);
		g_ClassFlashlightRechargeRate[i] = GetClassStatFloat(className, "flashlight_recharge_rate", 1.0);
		g_ClassFlashlightSoundRadius[i] = GetClassStatFloat(className, "flashlight_sound_radius", 0.5);

		g_ClassBlockedOnThanatophobia[i] = !!GetClassStatNum(className, "blocked_on_thanatophobia");

		g_ClassInvulnerableToTraps[i] = !!GetClassStatNum(className, "immune_to_traps");

		g_ClassMeleeHitsToStun[i] = GetClassStatNum(className, "melee_hits_to_stun", 0);
		g_ClassMeleeSpeedBoostDuration[i] = GetClassStatFloat(className, "melee_speed_boost_duration", 0.0);
	}
}

static int GetClassVanillaHealth(TFClassType class)
{
	switch (class)
	{
		case TFClass_Scout, TFClass_Sniper, TFClass_Engineer, TFClass_Spy: return 125;
		case TFClass_Soldier: return 200;
		case TFClass_Pyro, TFClass_DemoMan: return 175;
		case TFClass_Heavy: return 300;
		case TFClass_Medic: return 150;
	}
	return 125;
}

bool IsActiveHeavy(int client)
{
	return IsClientInGame(client) && IsPlayerAlive(client) && GetClientTeam(client) == TFTeam_Red && TF2_GetPlayerClass(client) == TFClass_Heavy && !g_PlayerEliminated[client] && !g_PlayerProxy[client] && !DidClientEscape(client) && !IsClientInDeathCam(client);
}

int GetActiveHeavyCount()
{
	int count = 0;

	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsActiveHeavy(client))
			count++;
	}

	return count;
}

//Nuh uh uh, not so fast
int GetHeavyScaledHealth()
{
	int count = GetActiveHeavyCount();

	if (count <= 1)
		return g_ClassMaxHealth[view_as<int>(TFClass_Heavy)];

	if (count == 2)
		return 400;

	if (count == 3)
		return 350;

	return 300;
}

int GetHeavyHealthTarget(int client)
{
	int target = GetHeavyScaledHealth();

	if (ChallengeIsActive(client, Challenge_TonsOfFun))
		target = RoundToFloor(float(target) * 0.75);

	return target;
}

//Update clients
void UpdateHeavyHealthScaling()
{
	if (!IsClassConfigsValid())
		return;

	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsActiveHeavy(client))
		{
			g_HeavyHealthScale[client] = 0;
			continue;
		}

		int target = GetHeavyHealthTarget(client);

		if (g_HeavyHealthScale[client] != target)
		{
			bool wasApplied = g_HeavyHealthScale[client] > 0;
			ApplyClassMaxHealth(client, true);

			if (wasApplied)
			{
				CPrintToChat(client, "{royalblue}%t {default}Your Heavy max health scaled to {green}%d HP{default} with %d active Heavy player(s).", "SF2 Prefix", target, GetActiveHeavyCount());
			}
		}
	}
}

void ApplyClassMaxHealth(int client, bool preserveHealth = false)
{
	bool tonsOfFun = ChallengeIsActive(client, Challenge_TonsOfFun);

	if (!IsClassConfigsValid() && !tonsOfFun)
		return;

	TFClassType class = TF2_GetPlayerClass(client);
	int target = g_ClassMaxHealth[view_as<int>(class)];

	if (class == TFClass_Heavy && IsActiveHeavy(client) && IsClassConfigsValid())
		target = GetHeavyScaledHealth();

	if (tonsOfFun)
	{
		g_ChallengeTonsApplied[client] = true;

		if (target <= 0)
			target = GetClassVanillaHealth(class);

		target = RoundToFloor(float(target) * 0.75);
	}

	int health;
	int oldMaxHealth;

	if (preserveHealth)
	{
		health = GetClientHealth(client);
		oldMaxHealth = SDKCall(g_SDKGetMaxHealth, client);
	}

	TF2Attrib_RemoveByDefIndex(client, 26);

	if (target <= 0)
		return;

	int bonus = target - GetClassVanillaHealth(class);

	if (bonus != 0)
		TF2Attrib_SetByDefIndex(client, 26, float(bonus));

	if (class == TFClass_Heavy && IsActiveHeavy(client))
		g_HeavyHealthScale[client] = target;

	if (preserveHealth)
	{
		int newMaxHealth = SDKCall(g_SDKGetMaxHealth, client);

		if (newMaxHealth < oldMaxHealth && health > newMaxHealth)
			health = newMaxHealth;

		SetEntityHealth(client, health);
	}
	else
	{
		SetEntityHealth(client, target);
	}
}

static void PrintClassStat(int client, const char[] name, float value, float baseline, bool higherIsBetter)
{
	if (baseline == 0.0 || FloatAbs(value - baseline) < 0.001)
	{
		return;
	}

	int percent = RoundToNearest((value / baseline - 1.0) * 100.0);
	bool good = (value > baseline) == higherIsBetter;
	CPrintToChat(client, "%s%s %s: %s%d%%", good ? "{green}" : "{red}", good ? "[+]" : "[-]", name, percent > 0 ? "+" : "", percent);
}

static void PrintClassFlag(int client, const char[] name, bool good)
{
	CPrintToChat(client, "%s%s %s", good ? "{green}" : "{red}", good ? "[+]" : "[-]", name);
}

static void PrintClassSpeed(int client, int classIndex)
{
	float speed = g_ClassRunSpeed[classIndex];
	float total = 0.0, highest = 0.0, lowest = 99999.0;
	int count = 0;

	for (int c = 1; c <= 9; c++)
	{
		float other = g_ClassRunSpeed[c];
		if (other <= 0.0)
		{
			continue;
		}
		total += other;
		count++;
		if (other > highest)
		{
			highest = other;
		}
		if (other < lowest)
		{
			lowest = other;
		}
	}

	if (count == 0 || speed <= 0.0)
	{
		return;
	}

	float average = total / float(count);
	int percent = RoundToNearest((speed / average - 1.0) * 100.0);
	char tag[32];
	if (count > 1 && speed >= highest)
	{
		strcopy(tag, sizeof(tag), " - fastest class!");
	}
	else if (count > 1 && speed <= lowest)
	{
		strcopy(tag, sizeof(tag), " - slowest class!");
	}

	if (percent == 0 && tag[0] == '\0')
	{
		return;
	}

	bool good = speed >= average;
	CPrintToChat(client, "%s%s Sprint speed: %d (%s%d%% vs average)%s", good ? "{green}" : "{red}", good ? "[+]" : "[-]", RoundToNearest(speed), percent > 0 ? "+" : "", percent, tag);
}

void PrintClassPerks(int client, TFClassType class)
{
	if (!IsClassConfigsValid() || class == TFClass_Unknown)
	{
		return;
	}

	int i = view_as<int>(class);
	char className[32];
	switch (class)
	{
		case TFClass_Scout: strcopy(className, sizeof(className), "Scout");
		case TFClass_Soldier: strcopy(className, sizeof(className), "Soldier");
		case TFClass_Pyro: strcopy(className, sizeof(className), "Pyro");
		case TFClass_DemoMan: strcopy(className, sizeof(className), "Demoman");
		case TFClass_Heavy: strcopy(className, sizeof(className), "Heavy");
		case TFClass_Engineer: strcopy(className, sizeof(className), "Engineer");
		case TFClass_Medic: strcopy(className, sizeof(className), "Medic");
		case TFClass_Sniper: strcopy(className, sizeof(className), "Sniper");
		case TFClass_Spy: strcopy(className, sizeof(className), "Spy");
	}

	CPrintToChat(client, "{royalblue}%t {default}Perks and drawbacks of the {valve}%s{default}:", "SF2 Prefix", className);

	PrintClassSpeed(client, i);
	PrintClassStat(client, "Sprint duration", g_ClassSprintDurationMultipler[i], 1.0, true);
	PrintClassStat(client, "Danger sprint duration", g_ClassScareSprintDurationMultipler[i], 1.0, true);
	PrintClassStat(client, "Danger speed boost", g_ClassDangerSpeedMultipler[i], 1.34, true);
	if (g_ClassSprintPointLossJumping[i] != 7)
	{
		PrintClassStat(client, "Sprint lost while jumping", float(g_ClassSprintPointLossJumping[i]), 7.0, false);
	}

	PrintClassStat(client, "Blink meter length", g_ClassBlinkRateMultiplier[i], 1.0, true);
	PrintClassStat(client, "Static build-up", g_ClassResistanceStaticIncrease[i] == 0.0 ? 1.0 : 1.0 / g_ClassResistanceStaticIncrease[i], 1.0, false);
	PrintClassStat(client, "Static fade time", g_ClassResistanceStaticDecrease[i], 1.0, false);
	PrintClassStat(client, "Flashlight battery life", g_ClassFlashlightDrainRate[i], 1.0, true);
	PrintClassStat(client, "Flashlight recharge time", g_ClassFlashlightRechargeRate[i], 1.0, false);

	PrintClassStat(client, "Noise made (bosses hear you)", g_ClassBossHearingSensitivity[i] == 0.0 ? 1.0 : 1.0 / g_ClassBossHearingSensitivity[i], 1.0, false);
	PrintClassStat(client, "Auditory perception", g_ClassBossSoundVolume[i], 1.0, true);
	if (g_ClassBossPriorityMultiplier[i] != 0.0)
	{
		PrintClassStat(client, "Boss targeting priority", 1.0 + g_ClassBossPriorityMultiplier[i], 1.0, false);
	}

	if (g_ClassMaxHealth[i] > 0)
	{
		PrintClassStat(client, "Max health (Scaling)", float(g_ClassMaxHealth[i]), float(GetClassVanillaHealth(class)), true);
	}
	if (g_ClassMeleeHitsToStun[i] > 0)
	{
		CPrintToChat(client, "{green}[+] Melee stuns bosses in %d hit%s", g_ClassMeleeHitsToStun[i], g_ClassMeleeHitsToStun[i] == 1 ? "" : "s");
	}
	if (g_ClassMeleeSpeedBoostDuration[i] > 0.0)
	{
		CPrintToChat(client, "{green}[+] Melee hits on bosses give a %.1fs speed boost", g_ClassMeleeSpeedBoostDuration[i]);
	}

	PrintClassStat(client, "Flashlight radius", g_ClassFlashlightRadius[i], 1.0, true);
	PrintClassStat(client, "Flashlight length", g_ClassFlashlightLength[i], 1.0, true);
	PrintClassStat(client, "Ultravision radius", g_ClassUltravisionRadiusMultiplier[i], 1.0, true);

	if (g_ClassProxyDamageVulnerability[i] > 0.0)
	{
		PrintClassStat(client, "Damage taken from proxies", 1.0 + g_ClassProxyDamageVulnerability[i], 1.0, false);
	}
	if (!g_ClassCanPickUpHealth[i])
	{
		PrintClassFlag(client, "Cannot pick up health kits", false);
	}
	else
	{
		PrintClassStat(client, "Health kit healing", g_ClassHealthPickupMultiplier[i], 1.0, true);
	}
	if (g_ClassInvulnerableToTraps[i])
	{
		PrintClassFlag(client, "Immune to traps", true);
	}
	if (g_ClassBlockedOnThanatophobia[i])
	{
		PrintClassFlag(client, "Cannot be played on Thanatophobia", false);
	}
	if (g_ClassUsesNightvision[i])
	{
		PrintClassFlag(client, "Nightvision replaces flashlight", true);
	}
}