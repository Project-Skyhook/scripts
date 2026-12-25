// Remembers the hits each player took and dealt, and sends them for the death recap when the player dies.

global function DeathRecap_RecordHit
global function DeathRecap_PlayerDowned
global function DeathRecap_Send

const int DEATH_RECAP_MAX_BLOCKS = 10       // rows on the death recap page
const int DEATH_RECAP_MAX_HEADSHOT_BITS = 30
const float DEATH_RECAP_HISTORY_TIME = 60.0
const float DEATH_RECAP_MERGE_TIME = 5.0    // hits closer together than this share a row

struct RecapBlock
{
	DeathRecapDamageData& data
	float                 lastHitTime
}

struct
{
	table<entity, array<RecapBlock> > playerBlocks      // the newest block comes first
} file


// Call before the damage is taken from the victim's health.
void function DeathRecap_RecordHit( entity attacker, entity victim, var damageInfo, float damage )
{
	if ( damage < 1.0 )
		return

	if ( IsValid( attacker ) && !attacker.IsPlayer() )
	{
		entity owner = GetPlayerFromEntity( attacker )
		if ( IsValid( owner ) )
			attacker = owner
	}

	bool isPlayerAttacker = IsValid( attacker ) && attacker.IsPlayer()

	DeathRecapDamageData hit
	hit.attackerEHandle = isPlayerAttacker ? attacker.GetEncodedEHandle() : EncodedEHandle_null
	hit.victimEHandle = victim.GetEncodedEHandle()
	hit.damageSourceID = DamageInfo_GetDamageSourceIdentifier( damageInfo )
	hit.damageType = DamageInfo_GetCustomDamageType( damageInfo ) & ~DF_KNOCKDOWN
	hit.totalDamage = int( damage )
	hit.hitCount = 1
	hit.headShotBits = IsValidHeadShot( damageInfo, victim ) ? 1 : 0
	hit.healthFrac = clamp( GetHealthFrac( victim ), 0.0, 1.0 )
	hit.shieldFrac = victim.GetShieldHealthMax() > 0 ? clamp( GetShieldHealthFrac( victim ), 0.0, 1.0 ) : 0.0
	hit.blockTime = Time()

	AddHit( victim, hit )
	if ( isPlayerAttacker && attacker != victim )
		AddHit( attacker, hit )
}


void function DeathRecap_PlayerDowned( entity victim )
{
	if ( victim in file.playerBlocks && file.playerBlocks[ victim ].len() > 0 )
		file.playerBlocks[ victim ][ 0 ].data.damageType = file.playerBlocks[ victim ][ 0 ].data.damageType | DF_KNOCKDOWN
}


void function DeathRecap_Send( entity victim, entity killer )
{
	if ( !( victim in file.playerBlocks ) )
		return

	array<RecapBlock> blocks = file.playerBlocks[ victim ]
	delete file.playerBlocks[ victim ]

	if ( blocks.len() == 0 || victim.IsBot() )
		return

	foreach ( block in blocks )
	{
		DeathRecapDamageData data = block.data
		Remote_CallFunction_NonReplay( victim, "ServerCallback_SendDeathRecapData", data.attackerEHandle, data.victimEHandle, data.damageSourceID, data.damageType, data.totalDamage, data.hitCount, data.headShotBits, data.healthFrac, data.shieldFrac, data.blockTime )
	}

	bool wasDowned = ( blocks[ 0 ].data.damageType & DF_KNOCKDOWN ) != 0
	Remote_CallFunction_NonReplay( victim, "ServerCallback_DeathRecapDataUpdated", wasDowned, IsValid( killer ) && killer.IsPlayer() ? killer.GetEncodedEHandle() : EncodedEHandle_null )
}


void function AddHit( entity player, DeathRecapDamageData hit )
{
	if ( !( player in file.playerBlocks ) )
	{
		file.playerBlocks[ player ] <- []
		AddEntityDestroyedCallback( player, ForgetPlayer )
	}

	array<RecapBlock> blocks = file.playerBlocks[ player ]

	while ( blocks.len() > 0 && Time() - blocks.top().lastHitTime > DEATH_RECAP_HISTORY_TIME )
		blocks.pop()

	if ( blocks.len() > 0 )
	{
		RecapBlock newest = blocks[ 0 ]
		DeathRecapDamageData data = newest.data
		if ( data.attackerEHandle == hit.attackerEHandle && data.victimEHandle == hit.victimEHandle && data.damageSourceID == hit.damageSourceID && ( data.damageType & DF_KNOCKDOWN ) == 0 && Time() - newest.lastHitTime < DEATH_RECAP_MERGE_TIME )
		{
			if ( hit.headShotBits != 0 && data.hitCount < DEATH_RECAP_MAX_HEADSHOT_BITS )
				data.headShotBits = data.headShotBits | ( 1 << data.hitCount )
			data.hitCount++
			data.totalDamage += hit.totalDamage
			newest.lastHitTime = Time()
			return
		}
	}

	RecapBlock block
	block.data = clone hit
	block.lastHitTime = Time()
	blocks.insert( 0, block )
	if ( blocks.len() > DEATH_RECAP_MAX_BLOCKS )
		blocks.pop()
}


void function ForgetPlayer( entity player )
{
	if ( player in file.playerBlocks )
		delete file.playerBlocks[ player ]
}
