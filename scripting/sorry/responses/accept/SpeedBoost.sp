static char STORE_KEY[] = "SpeedBoost";

void SpeedBoost_OnActivate(int apologizer, int target, const char[] eventId) {
    float increment = GetRandomFloat(0.2, 0.5);

    float apologizerSpeed = IncSpeed(apologizer, increment, 1.0);
    SorryStore[apologizer].SetValue(STORE_KEY, apologizerSpeed);

    // Reduce the negative effect, bit too harsh as 1:1
    float targetSpeed = IncSpeed(target, -(increment / 2.0), 0.5);

    PrintToConsoleAll("Sorry_SpeedBoost: new speed (apologizer=%f, target=%f)", apologizerSpeed, targetSpeed);
}

float IncSpeed(int client, float amount, float minSpeed) {
    float speed = GetEntPropFloat(client, Prop_Send, "m_flLaggedMovementValue");
    if(speed < minSpeed) speed = minSpeed;
    SetEntPropFloat(client, Prop_Send, "m_flLaggedMovementValue", speed + amount);
    return speed;
}