// Max distance cut off for threat calculations
#define THREAT_SCORE_MAX_DIST 600.0
// Minimum mass value for a prop to be deemed "dangerous" for tank throws
#define THREAT_SCORE_PHYSICS_MIN_MASS 500.0

// don't touch
#define THREAT_SCORE_MAX_DIST_SQ (THREAT_SCORE_MAX_DIST*THREAT_SCORE_MAX_DIST)

/** Finds the player with best spawn score, or -1  */
public int FindBestSpawnTarget(int client) {
	float lowestScore = 0.0; 
	int lowestClient = -1;
	for(int i = 1; i <= MaxClients; i++) {
		if(i != client && IsClientInGame(i) && GetClientTeam(i) == 2 && IsPlayerAlive(i)) {
			float score = GetSpawnScore(i);
			if(lowestClient == -1 || score < lowestScore) {
				lowestClient = i;
				lowestScore = score;
			}
		}
	}
	return lowestClient;
}

/** Final score, combination of self score + intensity + threat score. Lower better, higher worse */
float GetSpawnScore(int client) {
	float selfScore = GetSelfScore(client);
	float intensity = L4D_GetPlayerIntensity(client);
	float threatsScore = GetTotalThreatScore(client);

	float totalScore = selfScore + intensity + threatsScore;

	PrintToConsoleAll("EPI Candidate (%N): selfScore=%.4f intensity=%.4f threatsScore=%.4f total=%.1f", client, selfScore, intensity, threatsScore, totalScore);

	return totalScore;
}
/**
 * Returns score for player specifically, if they are boomed, attacked, incapped, or on fire, higher worse
 */
float GetSelfScore(int client) {
	float score = 0.0;
	if(GetEntProp(client, Prop_Send, "m_isHangingFromLedge") || GetEntProp(client, Prop_Send, "m_isIncapacitated")) score += 1.0;
	if(IsPlayerBoomed(client)) score += 0.5;
	if(L4D_IsPlayerOnFire(client)) score += 1.0; 
	// If they are firing
	if(GetClientButtons(client) & IN_ATTACK) score += 1.0;

	return score;
}

stock bool IsPlayerBoomed(int client) {
	return GetEntPropFloat(client, Prop_Send, "m_vomitStart") + 20.1 > GetGameTime();
}

/** 
 * Calculates the threat score for a player. Higher worse
 * O(#entities)
 */
float GetTotalThreatScore(int client) {
	float posClient[3];
	GetEntPropVector(client, Prop_Send, "m_vecOrigin", posClient);
	// Scan all entities for threats
	int entity = -1;
	char buffer[64];
	float totalScore = 0.0;
	while ((entity = FindEntityByClassname(entity, "*")) != -1) {
		GetEntityClassname(entity, buffer, sizeof(buffer));
		float score = GetThreatScore(entity, posClient, buffer);
		totalScore += score;
	}
	return totalScore;
}


/** 
 * Calculates threat value to player. Higher worse 
 * 
 * Tank 					+5.00
 * Witch 					+4.00
 * Special Infected 		+1.00
 * Tank prop			   [+0.25,inf) based on mass
 * Infected					 0.00
 * 
 * 
 * Base score: 1.0 - distance / THREAT_SCORE_MAX_DIST (0.0-1.0), closer higher
 * 
 * @returns [0.0, inf)
*/
float GetThreatScore(int entity, const float entityPos[3], const char[] classname) {
	float innerScore;
	if(StrEqual(classname, "witch")) {
		innerScore = 4.0;
	} else if(StrEqual(classname, "prop_physics") || StrEqual(classname, "prop_car_alarm")) {
		float mass = L4D_GetMass(entity);
		if(mass <= THREAT_SCORE_PHYSICS_MIN_MASS) return 0.0;
		// 1 prop ~= 1/4 special
		// As the size of the prop can be tiny (trashcan) or large (car)
		innerScore = mass / (THREAT_SCORE_PHYSICS_MIN_MASS * 4);
	} else if(StrEqual(classname, "infected")) {
		innerScore = 0.0;
	} else if(StrEqual(classname, "player") && IsPlayerAlive(entity) && GetClientTeam(entity) == 3) {
		L4D2ZombieClassType type = L4D2_GetPlayerZombieClass(entity);
		if(type == L4D2ZombieClass_Tank) innerScore = 5.0;
		else innerScore = 1.0;
	} else { return 0.0; } // ignore entity

	float posTarget[3];
	GetEntPropVector(entity, Prop_Send, "m_vecOrigin", posTarget);

	float distanceSqr = GetVectorDistance(entityPos, posTarget, true);
	if(distanceSqr > THREAT_SCORE_MAX_DIST_SQ) return 0.0;

	float baseScore = 1.0 - distanceSqr / THREAT_SCORE_MAX_DIST_SQ;
	// PrintToConsoleAll("THREAT %d(%s) -> base +%.1f; inner +%.1f", entity, classname, baseScore, innerScore);
	return baseScore + innerScore;
}