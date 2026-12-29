// Ported from Apex Recharged for the Arenas ability variants.
#if SERVER || CLIENT || UI
global function LobaUltimateBlackMarket_LevelInit

global function GetBlackMarketNearbyLootRadius
global function GetBlackMarketUseLimit
#endif

#if SERVER
global function DoBlackMarketPrePickupLogic
global function DoBlackMarketPostPickupLogic
global function ForceKillBlackMarket
global function ClientCallback_OpenBlackMarket
global function ClientCallback_CloseBlackMarket
global function ClientCallback_TryPickupBlackMarket
global function GetBlackMarketInUseByPlayer
#endif

#if SERVER || CLIENT
global function OnWeaponRegenEnd_ability_black_market
global function OnWeaponAttemptOffhandSwitch_ability_black_market
global function OnWeaponActivate_ability_black_market
global function OnWeaponDeactivate_ability_black_market
global function OnWeaponPrimaryAttack_ability_black_market
global function GetBlackMarketUseCount
global function GetBlackMarketLastUseTime
#endif

#if CLIENT
global function MarketEvent
global function ServerToClient_UpdateBlackMarketUseCount
	global function MarketPage
	global function MarketItem
	global function MarketOpen
	global function CloseMarketUI
global function GetBlackMarketUseItemRefs

#endif
#if SERVER || CLIENT
global const string BLACK_MARKET_SCRIPTNAME = "arenas_black_market"
global const string BLACK_MARKET_MOVER_SCRIPTNAME = "arenas_black_market_mover"
global const string BLACK_MARKET_HIGHLIGHT_PROXY_SCRIPTNAME = "arenas_black_market_highlight_proxy"
global const string BLACK_MARKET_CLOSE_CMD = "ClientCallback_CloseBlackMarket"
const string BLACK_MARKET_OPEN_CMD = "ClientCallback_OpenBlackMarket"
const string BLACK_MARKET_TRY_PICKUP_CMD = "ClientCallback_TryPickupBlackMarket"
const string BLACK_MARKET_ENTITY_CLASS = "prop_death_box"
const int BLACK_MARKET_EVENT_PAGE = -1
const int BLACK_MARKET_EVENT_ITEM = -2
const int BLACK_MARKET_EVENT_OPEN = -3

const asset BLACK_MARKET_MODEL = $"mdl/props/loba_loot_stick/loba_loot_stick.rmdl"
const asset BLACK_MARKET_PROXY_MODEL = $"mdl/fx/loba_staff_holo_stand.rmdl"

// These names are backed by a dedicated Season 3-compatible PCF adaptation.
// The raw Season 9 EFCT records use a newer element topology and crash the
// Season 3 particle loader, so the visual donors remain native S3 graphs.
const asset BLACK_MARKET_RADIUS_FX = $"P_arenas_loba_staff_ar_ring"
const string BLACK_MARKET_PLACEMENT_IMPACT_TABLE = "arenas_black_market_placement"
const asset BLACK_MARKET_START_FX = $"P_arenas_loba_staff_ar_init"
const string BLACK_MARKET_START_IMPACT_TABLE = "arenas_black_market_activation"
const asset BLACK_MARKET_DESTRUCTION_FX = $"P_arenas_loba_staff_exp"
const string BLACK_MARKET_START_FRIENDLY_SOUND = "Loba_Ultimate_BlackMarket_Pulse"
const string BLACK_MARKET_START_ENEMY_SOUND = "Loba_Ultimate_BlackMarket_Pulse"
const asset BLACK_MARKET_WARP_BEAM_FX = $"P_arenas_item_warp_travel"

const float BLACK_MARKET_PLACEMENT_RANGE_MAX = 94
const float BLACK_MARKET_PLACEMENT_RANGE_MIN = 64
const float BLACK_MARKET_PLACEMENT_ANGLE_LIMIT = 0.74
const vector BLACK_MARKET_PLACEMENT_OFFSET = <0, 0, 0>
const vector BLACK_MARKET_BOUND_MINS = <-16, -16, 0>
const vector BLACK_MARKET_BOUND_MAXS = <16, 16, 80>
const vector BLACK_MARKET_PLACEMENT_DOWN_TRACE_OFFSET = <0, 0, 94>
const float BLACK_MARKET_PLACEMENT_MAX_GROUND_DIST = 12.0

const vector BLACK_MARKET_PLACEMENT_COLOR = <1, 1, 1>
const float BLACK_MARKET_PLACEMENT_PLAYER_ALPHA = 1.0
const float BLACK_MARKET_PLACEMENT_SPECTATOR_ALPHA = 0.2

const bool BLACK_MARKET_DEBUG = false
const bool BLACK_MARKET_DEBUG_DRAW_PLACEMENT = false

const vector BLACK_MARKET_PLACEMENT_SIGHT_CHECK_OFFSET = < 0, 0, 4 >
#endif


#if SERVER || CLIENT
struct PlacementInfo
{
	vector origin
	vector angles
	entity parentTo
	bool   success = false
	string failReason = ""
}
#endif


#if SERVER || CLIENT
struct BlackMarketPlayerUseData
{
	array<LootData> lootFlavs
	array<int>      lootCounts
	float           lastUseTime
}
#endif


// Keep the existing three-argument RPC within the S3 registration buffer.
const int BLACK_MARKET_OWN_TEAM_PAGE_FLAG = 4096
const int BLACK_MARKET_EMPTY_PAGE = BLACK_MARKET_OWN_TEAM_PAGE_FLAG - 1

#if SERVER
struct BlackMarketListing
{
	entity source
	int lootIndex
	bool fromBin
	int totalCount
}

struct BlackMarketPage
{
	int number
	array<BlackMarketListing> items
}
#endif

struct {
	#if SERVER || CLIENT
		table< EHI, table< EHI, BlackMarketPlayerUseData > > byBlackMarket_byPlayer_useData
	#endif
	#if SERVER
		table< entity, entity > playersToBlackMarketMap
		table<entity, BlackMarketPage> marketPageItems
		table<entity, float> nextMarketRequest
	#endif
	#if CLIENT
		table<entity, bool> marketsSeenReady
		entity marketInUse
	#endif
	#if SERVER
		table<entity, entity> marketHighlightProxies
	#endif
} file


#if SERVER || CLIENT || UI
void function LobaUltimateBlackMarket_LevelInit()
{
	#if SERVER || CLIENT
		// One lossless six-value channel fits the target's 2048-byte remote
		// argument-schema pool. Negative first values select UI messages;
		// nonnegative values retain the full six-field use-count snapshot.
		Remote_RegisterClientFunction( "MarketEvent", "int", BLACK_MARKET_EVENT_OPEN, INT_MAX,
			"int", 0, INT_MAX, "int", 0, INT_MAX, "int", 0, INT_MAX, "int", 0, INT_MAX, "int", 0, INT_MAX )
		#if CLIENT
			RegisterSignal( "MarketClosed" )
		#endif
		PrecacheParticleSystem( BLACK_MARKET_RADIUS_FX )
		PrecacheImpactEffectTable( BLACK_MARKET_PLACEMENT_IMPACT_TABLE )
		PrecacheParticleSystem( BLACK_MARKET_START_FX )
		PrecacheImpactEffectTable( BLACK_MARKET_START_IMPACT_TABLE )
		PrecacheParticleSystem( BLACK_MARKET_DESTRUCTION_FX )
		PrecacheParticleSystem( BLACK_MARKET_WARP_BEAM_FX )
		PrecacheModel( BLACK_MARKET_MODEL )
		PrecacheModel( BLACK_MARKET_PROXY_MODEL )

	#endif

	#if SERVER
		AddClientCommandCallback( BLACK_MARKET_OPEN_CMD, ClientCallback_OpenBlackMarket )
		AddClientCommandCallback( BLACK_MARKET_CLOSE_CMD, ClientCallback_CloseBlackMarket )
		AddClientCommandCallback( BLACK_MARKET_TRY_PICKUP_CMD, ClientCallback_TryPickupBlackMarket )

		AddCallback_OnClientDisconnected( BlackMarket_OnDisconnected )
		AddClientCommandCallback( "ArenasBlackMarketPage", BlackMarket_PageCommand )
		AddClientCommandCallback( "ArenasBlackMarketTake", BlackMarket_TakeCommand )
	#endif

	#if CLIENT
		AddCreateCallback( BLACK_MARKET_ENTITY_CLASS, OnPropScriptCreated )

		RegisterSignal( "BlackMarket_StopPlacementProxy" )

		// The stock prop_script minimap package is initialized after the mod callback.
		AddCallback_OnClientScriptInit( void function( entity player ) : ()
		{
			RegisterMinimapPackage( BLACK_MARKET_ENTITY_CLASS, eMinimapObject_prop_script.FW_CAMP_C,
				MINIMAP_OBJ_AREA_RUI, void function( entity ent, var rui ) {
					SetupMapRui( ent, rui, false )
				},
				$"ui/in_world_minimap_objective_area.rpak", void function( entity ent, var rui ) {
					SetupMapRui( ent, rui, true )
				}
			)
		} )

		AddConCommandCallback( "+scriptCommand5", OnCharacterButtonPressed )
	#endif
}
#endif

#if SERVER
void function BlackMarket_SendEvent( entity player, int event, int a = 0, int b = 0, int c = 0, int d = 0, int e = 0 )
{
	Remote_CallFunction_NonReplay( player, "MarketEvent", event, a, b, c, d, e )
}
#endif

#if SERVER || CLIENT
void function OnWeaponRegenEnd_ability_black_market( entity weapon )
{
	OnWeaponRegenEndGeneric( weapon )
}
#endif


#if SERVER || CLIENT
bool function OnWeaponAttemptOffhandSwitch_ability_black_market( entity weapon )
{
	return true
}
#endif


#if SERVER || CLIENT
void function OnWeaponActivate_ability_black_market( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	#if CLIENT
		if ( !InPrediction() || !IsFirstTimePredicted() )
			return

		OnBeginPlacement( weapon, owner )
	#endif
}
#endif


#if SERVER || CLIENT
void function OnWeaponDeactivate_ability_black_market( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	#if CLIENT
		OnEndPlacement( owner )
		if ( !InPrediction() || !IsFirstTimePredicted() )
			return
	#endif
}
#endif


#if SERVER || CLIENT
var function OnWeaponPrimaryAttack_ability_black_market( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	PlacementInfo placementInfo = GetPlacementInfo( owner )

	if ( !placementInfo.success )
		return 0

	#if SERVER
		thread BlackMarketDeployThread( owner, placementInfo )
	#endif

	PlayerUsedOffhand( owner, weapon, true, null, {pos = placementInfo.origin} )

#if CLIENT
	if ( InPrediction() )
	{
		OnEndPlacement( owner )
	}
#endif

	return weapon.GetAmmoPerShot()
}
#endif


#if SERVER || CLIENT
PlacementInfo function GetPlacementInfo( entity player )
{
	PlacementInfo info
	info.success = true

	vector eyePos            = player.EyePosition()
	vector viewVec           = player.GetViewVector()
	vector angles            = < 0, VectorToAngles( viewVec ).y, 0 >
	vector up                = <0, 0, 1>
	float hullWidth          = BLACK_MARKET_BOUND_MAXS.x - BLACK_MARKET_BOUND_MINS.x
	float hullHeight         = BLACK_MARKET_BOUND_MAXS.z - BLACK_MARKET_BOUND_MINS.z
	array<entity> ignoreEnts = []

	float range = BLACK_MARKET_PLACEMENT_RANGE_MAX

	TraceResults viewTraceResults = TraceLine(
		eyePos,
		eyePos + player.GetViewVector() * (BLACK_MARKET_PLACEMENT_RANGE_MAX + 0.5 * hullWidth),
		ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE, player )

	TraceResults fwdResults = TraceHull(
		viewTraceResults.endPos - 0.5 * (BLACK_MARKET_PLACEMENT_RANGE_MAX - BLACK_MARKET_PLACEMENT_RANGE_MIN) * viewVec,
		viewTraceResults.endPos - 0.5 * hullWidth * viewVec,
		BLACK_MARKET_BOUND_MINS, BLACK_MARKET_BOUND_MAXS,
		ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE, up, player )

	TraceResults downResults = TraceHull(
		fwdResults.endPos - 1.0 * viewVec,
		fwdResults.endPos - 1.0 * viewVec - BLACK_MARKET_PLACEMENT_DOWN_TRACE_OFFSET,
		BLACK_MARKET_BOUND_MINS, BLACK_MARKET_BOUND_MAXS,
		ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE, up, player )

	info.origin = downResults.endPos
	info.angles = AnglesCompose( angles, <0, 180, 0> )

	#if BLACK_MARKET_DEBUG_DRAW_PLACEMENT
		//DebugDrawBox( fwdResults.endPos, BLACK_MARKET_BOUND_MINS, BLACK_MARKET_BOUND_MAXS, <0, 255, 0>, 1, 1.0 )
		//DebugDrawBox( info.origin, BLACK_MARKET_BOUND_MINS, BLACK_MARKET_BOUND_MAXS, <0, 0, 255>, 1, 1.0 )
		//DebugDrawLine( eyePos + viewVec * min( BLACK_MARKET_PLACEMENT_RANGE_MIN, range ), fwdResults.endPos, <0, 255, 0>, true, 1.0 )
		//DebugDrawLine( fwdResults.endPos, eyePos + viewVec * range, <255, 0, 0>, true, 1.0 )
		//DebugDrawLine( fwdResults.endPos, info.origin, <0, 0, 255>, true, 1.0 )
		//DebugDrawLine( player.GetOrigin(), player.GetOrigin() + (AnglesToForward( angles ) * BLACK_MARKET_PLACEMENT_RANGE_MAX), <0, 255, 0>, true, 1.0 )
		//DebugDrawLine( eyePos + <0, 0, 8>, eyePos + <0, 0, 8> + (viewVec * BLACK_MARKET_PLACEMENT_RANGE_MAX), <0, 255, 0>, true, 1.0 )
	#endif

	if ( info.success && downResults.fraction > 0.99 )
	{
		info.success = false
		info.failReason = ""
	}

	if ( info.success && downResults.startSolid )
	{
		info.success = false
		info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_START_SOLID"
	}

	info.parentTo = null
	if ( info.success )
	{
		if ( IsValid( downResults.hitEnt ) && (downResults.hitEnt.IsWorld() || BlackMarket_CanParentTo( downResults.hitEnt )) )
		{
			if ( BlackMarket_CanParentTo( downResults.hitEnt ) )
			{
				info.parentTo = downResults.hitEnt
			}
		}
		else
		{
			info.success = false
			info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_INVALID_PARENT"
		}
	}

	if ( info.success )
	{
		TraceResults upResults = TraceHull( info.origin, info.origin, BLACK_MARKET_BOUND_MINS, BLACK_MARKET_BOUND_MAXS, ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE, up, player )
		if ( upResults.startSolid )
		{
			info.success = false
			info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_OBSTRUCTED"
		}
	}

	if ( info.success && !PlayerCanSeePos( player, info.origin + BLACK_MARKET_PLACEMENT_SIGHT_CHECK_OFFSET, true, 90 ) )
	{
		info.success = false
		info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_CANNOT_SEE"
	}

	if ( info.success && DotProduct( downResults.surfaceNormal, up ) < BLACK_MARKET_PLACEMENT_ANGLE_LIMIT )
	{
		info.success = false
		info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_TOO_STEEP"
	}

	if ( GetCurrentPlaylistVarBool("loba_ultimate_respects_oob", true) )
	{
		array<string> triggersToCheck =
		[
			"trigger_out_of_bounds",
			"trigger_no_object_placement",
			"trigger_networked_out_of_bounds",
			"trigger_networked_no_op",
			"trigger_networked_block_all_op"
		]

		array<vector> triggerTestPoints = [
			info.origin,
			info.origin + < BLACK_MARKET_BOUND_MINS.x, BLACK_MARKET_BOUND_MINS.y, BLACK_MARKET_BOUND_MINS.z >,
			info.origin + < BLACK_MARKET_BOUND_MINS.x, BLACK_MARKET_BOUND_MAXS.y, BLACK_MARKET_BOUND_MINS.z >,
			info.origin + < BLACK_MARKET_BOUND_MAXS.x, BLACK_MARKET_BOUND_MINS.y, BLACK_MARKET_BOUND_MINS.z >,
			info.origin + < BLACK_MARKET_BOUND_MAXS.x, BLACK_MARKET_BOUND_MAXS.y, BLACK_MARKET_BOUND_MINS.z >,
			info.origin + < BLACK_MARKET_BOUND_MINS.x, BLACK_MARKET_BOUND_MINS.y, BLACK_MARKET_BOUND_MAXS.z >,
			info.origin + < BLACK_MARKET_BOUND_MINS.x, BLACK_MARKET_BOUND_MAXS.y, BLACK_MARKET_BOUND_MAXS.z >,
			info.origin + < BLACK_MARKET_BOUND_MAXS.x, BLACK_MARKET_BOUND_MINS.y, BLACK_MARKET_BOUND_MAXS.z >,
			info.origin + < BLACK_MARKET_BOUND_MAXS.x, BLACK_MARKET_BOUND_MAXS.y, BLACK_MARKET_BOUND_MAXS.z >
		]

		#if SERVER
			foreach ( string triggerClass in triggersToCheck )
			{
				foreach ( entity trigger in GetEntArrayByClass_Expensive( triggerClass ) )
				{
					if ( !IsValid( trigger ) )
						continue

					if ( !trigger.DoesShareRealms( player ) )
						continue

					bool overlapsBlockedTrigger = false
					foreach ( vector testPoint in triggerTestPoints )
					{
						if ( trigger.ContainsPoint( testPoint ) )
						{
							overlapsBlockedTrigger = true
							break
						}
					}

					if ( !overlapsBlockedTrigger )
						continue

					info.success = false
					info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_OBSTRUCTED"
					break
				}

				if ( !info.success )
					break
			}
		#endif
	}

	if ( info.success )
	{
		vector onSurfaceAngles = AnglesOnSurface( downResults.surfaceNormal, AnglesToForward( angles ) )
		vector osaForward      = AnglesToForward( onSurfaceAngles )
		vector osaUp           = AnglesToUp( onSurfaceAngles )
		vector osaRight        = AnglesToRight( onSurfaceAngles )

		float length = Length( BLACK_MARKET_BOUND_MINS )

		array< vector > groundTestOffsets = [
			Normalize( osaRight + osaForward ) * length,
			Normalize( -osaRight + osaForward ) * length,
			Normalize( osaRight + -osaForward ) * length,
			Normalize( -osaRight + -osaForward ) * length
		]

		#if BLACK_MARKET_DEBUG_DRAW_PLACEMENT
			//DebugDrawLine( info.origin, info.origin + (osaRight * 64), <0, 255, 0>, true, 1.0 )
			//DebugDrawLine( info.origin, info.origin + (osaForward * 64), <0, 0, 255>, true, 1.0 )
		#endif

		foreach ( vector testOffset in groundTestOffsets )
		{
			vector testPos           = info.origin + testOffset
			TraceResults traceResult = TraceLine(
				testPos + (osaUp * BLACK_MARKET_PLACEMENT_MAX_GROUND_DIST),
				testPos + (osaUp * -BLACK_MARKET_PLACEMENT_MAX_GROUND_DIST),
				ignoreEnts, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE )

			#if BLACK_MARKET_DEBUG_DRAW_PLACEMENT
				//DebugDrawLine( testPos + (osaUp * BLACK_MARKET_PLACEMENT_MAX_GROUND_DIST), traceResult.endPos, <255, 0, 0>, true, 1.0 )
			#endif

			if ( traceResult.fraction == 1.0 )
			{
				info.success = false
				info.failReason = "#PLAYER_DEPLOY_FAIL_HINT_TOO_UNEVEN"
				break
			}
		}
	}

	info.origin += BLACK_MARKET_PLACEMENT_OFFSET

	return info
}
#endif

#if CLIENT
void function OnBeginPlacement( entity weapon, entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	thread PlacementProxyThread( weapon, player )
}
#endif


#if CLIENT
void function OnEndPlacement( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( "BlackMarket_StopPlacementProxy" )
}
#endif


#if CLIENT
void function PlacementProxyThread( entity weapon, entity player )
{
	weapon.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "BlackMarket_StopPlacementProxy" )

	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, BLACK_MARKET_PROXY_MODEL )
	proxy.EnableRenderAlways()
	proxy.kv.rendermode = 3
	proxy.kv.renderamt = 1
	DeployableModelHighlight( proxy )

	float lootGrabDist = GetBlackMarketNearbyLootRadius( player )

	proxy.e.clientMinimapScale = lootGrabDist / 16384.0

	int proxyRadiusFx = StartParticleEffectOnEntity( proxy, GetParticleSystemIndex( BLACK_MARKET_RADIUS_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	EffectSetControlPointVector( proxyRadiusFx, 1, <lootGrabDist, 0, 0> )

	string[1] displayedHint = [""]

	OnThreadEnd( void function() : ( proxy, proxyRadiusFx, displayedHint ) {
		if ( EffectDoesExist( proxyRadiusFx ) )
			EffectStop( proxyRadiusFx, false, true )

		if ( IsValid( proxy ) )
			proxy.Destroy()

		if ( displayedHint[0] != "" )
			HidePlayerHint( displayedHint[0] )
	} )

	PlacementInfo placementInfo
	while ( true )
	{
		placementInfo = GetPlacementInfo( player )
		// The legacy particle instance refreshes CP1 while following the proxy.
		if ( EffectDoesExist( proxyRadiusFx ) )
			EffectSetControlPointVector( proxyRadiusFx, 1, <lootGrabDist, 0, 0> )

		proxy.SetOrigin( placementInfo.origin )
		proxy.SetAngles( placementInfo.angles )
		if ( IsValid( placementInfo.parentTo ) )
			proxy.SetParent( placementInfo.parentTo, "", true )
		proxy.SetOrigin( placementInfo.origin )
		proxy.SetAngles( placementInfo.angles )

		string hint
		if ( placementInfo.success )
		{
			hint = "#LOBA_ULT_BLACK_MARKET_DEPLOY_HINT"
			DeployableModelHighlight( proxy )
		}
		else
		{
			hint = placementInfo.failReason
			DeployableModelInvalidHighlight( proxy )
		}

		if ( hint != displayedHint[0] )
		{
			if ( displayedHint[0] != "" )
				HidePlayerHint( displayedHint[0] )
			if ( hint != "" )
				AddPlayerHint( 60.0, 0, $"", hint )
			displayedHint[0] = hint
		}

		WaitFrame()
	}
}
#endif


#if SERVER
void function BlackMarketDeployThread( entity owner, PlacementInfo placementInfo )
{
	vector origin = placementInfo.origin
	vector angles = placementInfo.angles

	float lootGrabDist = GetBlackMarketNearbyLootRadius( owner )

	int maxConcurrentBlackMarketCount = GetCurrentPlaylistVarInt( "loba_ultimate_max_concurrent", 1 )
	while ( owner.e.activeUltimateTraps.len() > (maxConcurrentBlackMarketCount - 1) )
	{
		entity entToDelete = owner.e.activeUltimateTraps.pop()
		if( IsValid( entToDelete ) )
		{
			if ( IsBlackMarketDevice( entToDelete ) )
			{
				if ( !GradeFlagsHas( entToDelete, eGradeFlags.IS_BUSY ) )
				{
					GradeFlagsSet( entToDelete, eGradeFlags.IS_BUSY )

					thread (void function() : ( entToDelete ) {
						OnThreadEnd( void function() : ( entToDelete ) {
							if ( IsValid( entToDelete ) )
								entToDelete.Destroy()
						} )
						BlackMarket_DestroyHighlight( entToDelete )
						waitthread PlayAnim( entToDelete, "mp_prop_lootcane_destroy" )
					})()
				}
				else if ( !entToDelete.IsDissolving() )
				{
					entToDelete.Dissolve( ENTITY_DISSOLVE_CORE, <0,0,0>, 500 )
				}
			}
			else
			{
				entToDelete.Destroy()
			}
		}
	}

	entity blackMarket
	{
		blackMarket = CreateEntity( BLACK_MARKET_ENTITY_CLASS )
		blackMarket.SetScriptName( BLACK_MARKET_SCRIPTNAME )
		SetTargetName( blackMarket, BLACK_MARKET_SCRIPTNAME )

		blackMarket.SetValueForModelKey( BLACK_MARKET_MODEL )
		blackMarket.kv.fadedist = 320000
		blackMarket.kv.solid = SOLID_CYLINDER
		{
			int contents = int( blackMarket.kv.contents )
			contents = (contents | CONTENTS_NOCLIMB)
			contents = (contents & ~CONTENTS_TITANCLIP)
			blackMarket.kv.contents = contents
		}

		blackMarket.DisableHibernation()

		blackMarket.SetOrigin( origin )
		blackMarket.SetAngles( angles )

		//if ( blackMarket.SetLootGrabDist != null )
		//	blackMarket.SetLootGrabDist( lootGrabDist )

		#if BLACK_MARKET_DEBUG
			//DebugDrawCircle( origin, <0, 0, 0>, lootGrabDist, <255, 0, 0>, true, 20.0 )
		#endif

		blackMarket.SetOwner( owner )
		SetTeam( blackMarket, owner.GetTeam() )

		blackMarket.SetAbsOrigin( origin )
		blackMarket.SetAbsAngles( angles )

		blackMarket.SetCanBeMeleed( true )
		SetVisibleEntitiesInConeQueriableEnabled( blackMarket, true )

		thread TrapDestroyOnRoundEnd( owner, blackMarket )

		AddSonarDetectionForPropScript( blackMarket )

		blackMarket.Minimap_SetCustomState( eMinimapObject_prop_script.FW_CAMP_C )
		foreach ( entity player in GetPlayerArray() )
			blackMarket.Minimap_Hide( player.GetTeam(), null )
		blackMarket.Minimap_AlwaysShow( owner.GetTeam(), null )

		// AllianceProximity_SetMinimapAlwaysShow_ForAlliance( owner.GetTeam(), blackMarket, null )  // TODO: Port if needed

		blackMarket.Minimap_SetObjectScale( lootGrabDist / 16384.0 )
		blackMarket.Minimap_SetAlignUpright( true )
		blackMarket.Minimap_SetZOrder( MINIMAP_Z_OBJECT )

		DispatchSpawn( blackMarket )

		blackMarket.kv.impacteffectcolorid = COLORID_FX_LOOT_TIER1
		blackMarket.SetTouchTriggers( true )
		blackMarket.SetIgnorePredictedTriggerTypes( TT_JUMP_PAD  )
		blackMarket.SetPhysics( MOVETYPE_FLY )

		if ( IsValid( placementInfo.parentTo ) )
		{
			entity mover = CreateArenasMover( BLACK_MARKET_MOVER_SCRIPTNAME, origin, angles )
			mover.SetParent( placementInfo.parentTo )
			blackMarket.SetParent( mover )
		}

		int health = GetCurrentPlaylistVarInt( "loba_ultimate_health", 150 )
		blackMarket.SetMaxHealth( health )
		blackMarket.SetHealth( health )

		AddToUltimateRealm( owner, blackMarket )

		blackMarket.SetTakeDamageType( DAMAGE_YES )
		blackMarket.SetBlocksRadiusDamage( false )
		AddEntityCallback_OnPostDamaged( blackMarket, OnBlackMarketPostDamaged )
		AddEntityCallback_OnKilled( blackMarket, OnBlackMarketKilled )

		AddEMPDestroyDevice( blackMarket )

		// Season 3 has no Wrecking Ball subsystem; Black Market still uses
		// the native EMP destroy callback immediately above.

		thread (void function() : (blackMarket) {
			blackMarket.EndSignal( "OnDestroy" )

			blackMarket.WaitSignal( "EMP_Destroy" )
			blackMarket.TakeDamage( 99999, null, null, {} )
		})()

		SetCallback_CanUseEntityCallback( blackMarket, CanUseBlackMarket )
		AddCallback_OnUseEntity( blackMarket, OnBlackMarketUsed )
	}

	entity blackMarketHighlightProxy
	{
		blackMarketHighlightProxy = CreatePropDynamic( BLACK_MARKET_PROXY_MODEL, blackMarket.GetOrigin(), blackMarket.GetAngles(), 0, 320000 )
		file.marketHighlightProxies[ blackMarket ] <- blackMarketHighlightProxy

		blackMarketHighlightProxy.kv.rendermode = 3
		blackMarketHighlightProxy.kv.renderamt = 1

		CopyRealmsFromTo( blackMarket, blackMarketHighlightProxy )
		blackMarketHighlightProxy.SetParent( blackMarket )
		blackMarketHighlightProxy.DisableHibernation()

		SetTeam( blackMarketHighlightProxy, blackMarket.GetTeam() )
		blackMarketHighlightProxy.SetOwner( blackMarket.GetOwner() )
		blackMarketHighlightProxy.Highlight_Enable()
		Highlight_SetOwnedHighlight( blackMarketHighlightProxy, "sp_friendly_hero" )
		Highlight_SetFriendlyHighlight( blackMarketHighlightProxy, "sp_friendly_hero" )

		blackMarketHighlightProxy.SetAbsOrigin( blackMarket.GetOrigin() )
		blackMarketHighlightProxy.SetAbsAngles( blackMarket.GetAngles() )
	}

	owner.e.activeUltimateTraps.insert( 0, blackMarket )

	EndSignal( blackMarket, "OnDestroy" )

	OnThreadEnd( void function() : ( blackMarket, owner, blackMarketHighlightProxy ) {
		if ( IsValid( owner ) )
			owner.e.activeUltimateTraps.fastremovebyvalue( blackMarket )
		if ( IsValid( blackMarket ) )
			blackMarket.Destroy()
		if ( IsValid( blackMarketHighlightProxy ) )
			blackMarketHighlightProxy.Destroy()
	} )

	GradeFlagsSet( blackMarket, eGradeFlags.IS_BUSY )

	blackMarketHighlightProxy.Hide()
	blackMarket.Hide()
	blackMarket.NotSolid()
	wait 0.4
	blackMarket.Show()
	blackMarket.Solid()

	// Season 3 loot bins populate eagerly; INDEV's delayed-loot activation
	// pass is not present in this runtime.

	WaitFrame()

	EmitSoundOnEntity( blackMarket, "Loba_Ultimate_Staff_Impact_Generic" )

	blackMarket.SetUsable()
	blackMarket.SetUsableByGroup( "pilot" )
	blackMarket.AddUsableValue( USABLE_CUSTOM_HINTS )
	blackMarket.SetUsablePriority( USABLE_PRIORITY_LOW )

	PlayBattleChatterLineToSpeakerAndTeam( owner, "bc_super" )

	//if ( IsValid( owner ) )
	//	CreateWaypoint_Ping_Location( owner, ePingType.ABILITY_BLACK_MARKET, blackMarket, blackMarket.GetOrigin(), -1, false )

	PlayImpactFXTable( blackMarket.GetOrigin(), blackMarket, BLACK_MARKET_PLACEMENT_IMPACT_TABLE )

	blackMarket.Anim_DisableUpdatePosition()
	waitthread PlayAnim( blackMarket, "mp_prop_lootcane_deploy" )
	blackMarketHighlightProxy.Show()

	thread PlayAnim( blackMarket, "mp_prop_lootcane_deploy_idle" )

	GradeFlagsClear( blackMarket, eGradeFlags.IS_BUSY )

	StartParticleEffectOnEntity( blackMarket, GetParticleSystemIndex( BLACK_MARKET_START_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	PlayImpactFXTable( blackMarket.GetOrigin(), blackMarket, BLACK_MARKET_START_IMPACT_TABLE )
	EmitSoundOnEntityToTeam( blackMarket, BLACK_MARKET_START_FRIENDLY_SOUND, blackMarket.GetTeam() )
	EmitSoundOnEntityToEnemies( blackMarket, BLACK_MARKET_START_ENEMY_SOUND, blackMarket.GetTeam() )

	// Season 3 loot bins are already populated, so there is no delayed-spawn
	// service to poll while the Black Market is active. Keep this lifetime
	// thread alive so its OnThreadEnd cleanup only runs after OnDestroy.
	WaitForever()
}
#endif


#if SERVER
void function OnBlackMarketPostDamaged( entity device, var damageInfo )
{
	float damage = DamageInfo_GetDamage( damageInfo )

	if ( damage <= 0 )
		return

	if ( IsBitFlagSet( DamageInfo_GetCustomDamageType( damageInfo ), DF_MELEE ) )
		DamageInfo_SetDamage( damageInfo, device.GetMaxHealth() * (1.0 / GetCurrentPlaylistVarFloat( "loba_ult_melee_hits_to_kill", 2.85714285714 )) )

	if ( device.GetHealth() < DamageInfo_GetDamage( damageInfo ) )
		EmitSoundAtPosition( device.GetTeam(), device.GetOrigin(), "Loba_Ultimate_Staff_Destroy", device )

	float newHealth = max( device.GetHealth() - damage, 0.0 )
	if ( newHealth <= 0 )
		DamageInfo_AddCustomDamageType( damageInfo, DF_CRITICAL )

	entity attacker = DamageInfo_GetAttacker( damageInfo )
	if ( IsValid( attacker ) && attacker.IsPlayer() )
	{
		float damageToDisplay = DamageInfo_GetDamage( damageInfo )
		attacker.NotifyDidDamage(
			device, DamageInfo_GetHitBox( damageInfo ),
			DamageInfo_GetDamagePosition( damageInfo ), DamageInfo_GetCustomDamageType( damageInfo ),
			damageToDisplay,
			DamageInfo_GetDamageFlags( damageInfo ), DamageInfo_GetHitGroup( damageInfo ),
			DamageInfo_GetWeapon( damageInfo ), DamageInfo_GetDistFromAttackOrigin( damageInfo )
		)
	}
}
#endif


#if SERVER
void function OnBlackMarketKilled( entity device, var damageInfo )
{
	BlackMarket_PlayCollapseEffect( device )
}

void function BlackMarket_PlayCollapseEffect( entity device )
{
	StartParticleEffectInWorld_ReturnEntity( GetParticleSystemIndex( BLACK_MARKET_DESTRUCTION_FX ), device.GetOrigin(), device.GetAngles() )
}
#endif


#if SERVER
int function DoBlackMarketPrePickupLogic( entity player, entity blackMarket, entity lootEnt, int pickupFlags )
{
	int blackMarketFailure = -1
	if ( GradeFlagsHas( blackMarket, eGradeFlags.IS_BUSY ) )
	{
		PIN_PlayerAbility( player, "mp_ability_black_market", ABILITY_TYPE.ULTIMATE, null, {loot_success = false, reason = "is_busy"} )
		return blackMarketFailure
	}

	if ( Distance( blackMarket.GetOrigin(), lootEnt.GetOrigin() ) > GetBlackMarketNearbyLootRadius( blackMarket.GetOwner() ) )
	{
		PIN_PlayerAbility( player, "mp_ability_black_market", ABILITY_TYPE.ULTIMATE, null, {loot_success = false, reason = "too_far"} )
		return blackMarketFailure
	}

	if ( !IsBitFlagSet( pickupFlags, PICKUP_FLAG_DONT_COUNT_TOWARD_BLACK_MARKET_QUOTA )
		&& GetBlackMarketUseCount( blackMarket, player ) >= GetBlackMarketUseLimit( player ) )
	{
		PIN_PlayerAbility( player, "mp_ability_black_market", ABILITY_TYPE.ULTIMATE, null, {loot_success = false, reason = "at_quota"} )
		return blackMarketFailure
	}

	return pickupFlags
}
#endif


#if SERVER
void function DoBlackMarketPostPickupLogic( entity player, entity blackMarket, LootData lootFlav, int unitsPickedUp, int pickupFlags )
{
	int useCount = GetBlackMarketUseCount( blackMarket, player )

	if ( !IsBitFlagSet( pickupFlags, PICKUP_FLAG_DONT_COUNT_TOWARD_BLACK_MARKET_QUOTA ) )
		useCount += 1

	Assert( useCount > 0 || IsBitFlagSet( pickupFlags, PICKUP_FLAG_DONT_COUNT_TOWARD_BLACK_MARKET_QUOTA ) )
	if ( useCount > 0 )
	{
		int maxUseCount = GetBlackMarketUseLimit( player )
		if ( !IsBitFlagSet( pickupFlags, PICKUP_FLAG_DONT_COUNT_TOWARD_BLACK_MARKET_QUOTA ) )
		{
			// This bumps GetBlackMarketUseCount
			AddToBlackMarketPlayerUseData(
				ToEHI( blackMarket ), ToEHI( player ),
				useCount, lootFlav.index, unitsPickedUp, maxUseCount )
		}

		foreach ( entity teammate in GetPlayerArrayOfTeam_Connected( player.GetTeam() ) )
		{
			BlackMarket_SendEvent( teammate,
				blackMarket.GetEncodedEHandle(), player.GetEncodedEHandle(),
				GetBlackMarketUseCount( blackMarket, player ), lootFlav.index, unitsPickedUp, maxUseCount )
		}
	}

}
#endif



#if SERVER || CLIENT
void function AddToBlackMarketPlayerUseData( EHI blackMarketEHI, EHI userEHI, int useCount, int lootRefIdx, int lootRefCount, int maxUseCount )
{
	Assert( SURVIVAL_Loot_IsLootIndexValid( lootRefIdx ) )
	LootData lootFlav = SURVIVAL_Loot_GetLootDataByIndex( lootRefIdx )

	if ( !(blackMarketEHI in file.byBlackMarket_byPlayer_useData) )
		file.byBlackMarket_byPlayer_useData[ blackMarketEHI ] <- {}

	BlackMarketPlayerUseData bmpud
	if ( userEHI in file.byBlackMarket_byPlayer_useData[ blackMarketEHI ] )
		bmpud = file.byBlackMarket_byPlayer_useData[ blackMarketEHI ][ userEHI ]
	else
		file.byBlackMarket_byPlayer_useData[ blackMarketEHI ][ userEHI ] <- bmpud

	if ( bmpud.lootFlavs.len() < useCount )
	{
		bmpud.lootFlavs.resize( useCount )
		bmpud.lootCounts.resize( useCount )
	}
	bmpud.lootFlavs[ useCount - 1 ] = lootFlav
	// Every quota slot represents one purchase. Reopening a market resends a
	// snapshot; assigning its count makes those snapshots idempotent.
	bmpud.lootCounts[ useCount - 1 ] = lootRefCount

	bmpud.lastUseTime = Time()

#if CLIENT
	if ( IsValid( GetLocalViewPlayer() ) && userEHI == GetLocalViewPlayer().GetEncodedEHandle() && useCount >= maxUseCount )
		EmitSoundOnEntity( GetLocalViewPlayer(), "Loba_Ultimate_BlackMarket_MaxedOut" )
#endif

#if CLIENT
	if ( IsValid( GetEntityFromEncodedEHandle( blackMarketEHI ) ) && IsValid( GetEntityFromEncodedEHandle( userEHI ) ) )
#endif
	{
		array<EHI> invalidBlackMarkets = []
		foreach ( EHI bm, table<EHI, BlackMarketPlayerUseData> perPlayerData in file.byBlackMarket_byPlayer_useData )
		{
			if ( !IsValid( FromEHI( bm ) ) )
				invalidBlackMarkets.append( bm )
		}
		foreach ( EHI bm in invalidBlackMarkets )
			delete file.byBlackMarket_byPlayer_useData[bm]
	}
}
#endif



#if SERVER || CLIENT
float function GetBlackMarketLastUseTime( entity blackMarket, entity user )
{
	EHI blackMarketEHI = ToEHI( blackMarket )
	EHI userEHI        = ToEHI( user )

	if ( blackMarketEHI in file.byBlackMarket_byPlayer_useData )
	{
		if ( userEHI in file.byBlackMarket_byPlayer_useData[blackMarketEHI] )
			return file.byBlackMarket_byPlayer_useData[blackMarketEHI][userEHI].lastUseTime
	}

	return -9999.0
}
#endif


#if SERVER || CLIENT
int function GetBlackMarketUseCount( entity blackMarket, entity user )
{
	EHI blackMarketEHI = ToEHI( blackMarket )
	EHI userEHI        = ToEHI( user )

	if ( blackMarketEHI in file.byBlackMarket_byPlayer_useData )
	{
		if ( userEHI in file.byBlackMarket_byPlayer_useData[blackMarketEHI] )
			return file.byBlackMarket_byPlayer_useData[blackMarketEHI][userEHI].lootFlavs.len()
	}

	return 0
}
#endif


#if SERVER
void function WarpBeamFXThread( entity blackMarket, vector startPos, vector endPos )
{
	entity controlPoint = CreateEntity( "info_placement_helper" )
	SetTargetName( controlPoint, UniqueString( "translocation_endPos" ) )
	controlPoint.SetOrigin( endPos )
	CopyRealmsFromTo( blackMarket, controlPoint )
	DispatchSpawn( controlPoint )

	entity beamFX = CreateEntity( "info_particle_system" )
	beamFX.SetValueForEffectNameKey( BLACK_MARKET_WARP_BEAM_FX )
	beamFX.kv.VisibilityFlags = ENTITY_VISIBLE_TO_EVERYONE
	beamFX.kv.cpoint1 = controlPoint.GetTargetName()
	beamFX.kv.start_active = 1
	beamFX.SetOrigin( startPos )
	CopyRealmsFromTo( blackMarket, beamFX )
	DispatchSpawn( beamFX )

	OnThreadEnd( function () : ( beamFX, controlPoint ) {
		if ( IsValid( beamFX ) )
			beamFX.Destroy()

		if ( IsValid( controlPoint ) )
			controlPoint.Destroy()
	} )

	wait 2.0
}
#endif


#if SERVER
bool function ClientCallback_OpenBlackMarket( entity player, array<string> args )
{
	if ( args.len() != 1 || args[0].len() > 5 || !Arenas_IsIntegerArgument( args[0] ) )
		return true

	int marketIndex = int( args[0] )
	if ( marketIndex >= 65536 )
		return true
	entity grabber = GetEntByIndex( marketIndex )

	if ( !BlackMarket_CanAccess( player, grabber ) || !BlackMarket_AcceptRequest( player ) )
		return true

	//if ( grabber.IncrementPlayersGrabbingLoot != null )
		//grabber.IncrementPlayersGrabbingLoot()
	file.playersToBlackMarketMap[ player ] <- grabber
	EHI marketEHI = ToEHI( grabber )
	if ( marketEHI in file.byBlackMarket_byPlayer_useData )
	{
		foreach ( EHI userEHI, BlackMarketPlayerUseData data in file.byBlackMarket_byPlayer_useData[marketEHI] )
		{
			entity user = FromEHI( userEHI )
			if ( !IsValid( user ) || (user != player && user.GetTeam() != player.GetTeam()) )
				continue
			foreach ( int index, LootData item in data.lootFlavs )
				BlackMarket_SendEvent( player, grabber.GetEncodedEHandle(), user.GetEncodedEHandle(), index + 1, item.index, data.lootCounts[index], GetBlackMarketUseLimit( user ) )
		}
	}
	BlackMarket_SendEvent( player, BLACK_MARKET_EVENT_OPEN, grabber.GetEncodedEHandle() )
	BlackMarket_SendPage( player, grabber, 0 )
	return true
}
#endif


#if SERVER
bool function ClientCallback_CloseBlackMarket( entity player, array<string> args )
{
	if ( player in file.playersToBlackMarketMap )
		delete file.playersToBlackMarketMap[ player ]
	if ( player in file.marketPageItems )
		delete file.marketPageItems[ player ]
	return true
}
#endif


#if SERVER
entity function GetBlackMarketInUseByPlayer( entity player )
{
	entity grabber = null

	if ( !IsValid( player ) )
		return grabber

	if ( player in file.playersToBlackMarketMap )
		grabber = file.playersToBlackMarketMap[ player ]

	return grabber
}
#endif


#if SERVER || CLIENT
bool function IsBlackMarketDevice( entity ent )
{
	if ( !IsValid( ent ) )
		return false

	if ( ent.GetScriptName() == BLACK_MARKET_SCRIPTNAME )
		return true

	return false
}
#endif


#if SERVER || CLIENT
bool function CanUseBlackMarket( entity player, entity ent )
{
	return SURVIVAL_PlayerAllowedToPickup( player )
}
#endif

#if CLIENT
void function MarketEvent( int event, int a, int b, int c, int d, int e )
{
	switch ( event )
	{
		case BLACK_MARKET_EVENT_PAGE:
			MarketPage( a, b, c != 0, d != 0 )
			return
		case BLACK_MARKET_EVENT_ITEM:
			MarketItem( a, b, c )
			return
		case BLACK_MARKET_EVENT_OPEN:
			MarketOpen( a )
			return
	}
	if ( event >= 0 )
		ServerToClient_UpdateBlackMarketUseCount( event, a, b, c, d, e )
}

void function ServerToClient_UpdateBlackMarketUseCount( EncodedEHandle blackMarketEEH, EncodedEHandle userEEH, int useCount, int lootRefIdx, int lootRefCount, int maxUseCount )
{
	LootData lootFlav = SURVIVAL_Loot_GetLootDataByIndex( lootRefIdx )
	if (lootFlav.lootType != eLootType.AMMO)
		AddToBlackMarketPlayerUseData( blackMarketEEH, userEEH, useCount, lootRefIdx, lootRefCount, maxUseCount )
}
#endif


#if SERVER || CLIENT
void function OnBlackMarketUsed( entity blackMarket, entity player, int useInputFlags )
{
	if ( !IsBitFlagSet( useInputFlags, USE_INPUT_LONG ) )
		return

	if ( IsBitFlagSet( useInputFlags, USE_INPUT_ALT ) )
		return

	#if CLIENT
		if ( Survival_IsGroundlistOpen() )
			return
	#endif

	if ( GradeFlagsHas( blackMarket, eGradeFlags.IS_BUSY ) )
		return

	thread (void function() : ( blackMarket, player ) {
		ExtendedUseSettings settings
		settings.duration = GetCurrentPlaylistVarFloat( "loba_ultimate_open_duration", 0.3 )
		settings.loopSound = "UI_Survival_PickupTicker"
		settings.successSound = ""
		#if SERVER
		#elseif CLIENT
			settings.displayRui = $"ui/extended_use_hint.rpak"
			settings.displayRuiFunc = void function( entity blackMarket, entity player, var rui, ExtendedUseSettings settings )
			{
				RuiSetString( rui, "holdButtonHint", settings.holdHint )
				RuiSetString( rui, "hintText", settings.hint )
				RuiSetGameTime( rui, "startTime", Time() )
				RuiSetGameTime( rui, "endTime", Time() + settings.duration )
			}
			settings.icon = $""
			settings.hint = "#PROMPT_OPEN"
			settings.successFunc = void function( entity blackMarket, entity player, ExtendedUseSettings settings )
			{

				player.ClientCommand( BLACK_MARKET_OPEN_CMD + " " + blackMarket.GetEntIndex() )
			}
		#endif

		#if CLIENT
			EndSignal( clGlobal.levelEnt, "ClearSwapOnUseThread" )
		#endif
		EndSignal( blackMarket, "OnDestroy" )
		waitthread ExtendedUse( blackMarket, player, settings )
	})()
}
#endif


#if CLIENT
void function OnCharacterButtonPressed( entity player )
{
	entity useEnt = player.GetUsePromptEntity()
	if ( !IsBlackMarketDevice( useEnt ) )
		return

	if ( useEnt.GetOwner() != player )
		return

	player.ClientCommand( BLACK_MARKET_TRY_PICKUP_CMD + " " + useEnt.GetEntIndex() )
}
#endif


#if SERVER
bool function ClientCallback_TryPickupBlackMarket( entity player, array<string> args )
{
	if ( args.len() != 1 || args[0].len() > 5 || !Arenas_IsIntegerArgument( args[0] ) )
		return false

	int index = int( args[0] )
	if ( index >= 65536 )
		return false
	entity device = GetEntByIndex( index )

	if ( !SURVIVAL_PlayerAllowedToPickup( player ) )
		return false

	if ( !IsBlackMarketDevice( device ) )
		return false

	if ( device != player.GetUseEntity() || device.GetOwner() != player )
		return false

	if ( GradeFlagsHas( device, eGradeFlags.IS_BUSY ) )
		return false

	GradeFlagsSet( device, eGradeFlags.IS_BUSY )

	thread (void function() : ( device ) {
		OnThreadEnd( void function() : ( device ) {
			if ( IsValid( device ) )
				device.Destroy()
		} )
		BlackMarket_DestroyHighlight( device )
		BlackMarket_PlayCollapseEffect( device )
		waitthread PlayAnim( device, "mp_prop_lootcane_destroy" )
	})()
	return true
}
#endif


#if CLIENT
void function OnPropScriptCreated( entity ent )
{
	if ( ent.GetScriptName() == BLACK_MARKET_SCRIPTNAME )
	{
		AddEntityCallback_GetUseEntOverrideText( ent, GetBlackMarketUsePromptText )
		SetCallback_CanUseEntityCallback( ent, CanUseBlackMarket )
		AddCallback_OnUseEntity( ent, OnBlackMarketUsed )
	}
	if ( ent.GetScriptName() == BLACK_MARKET_HIGHLIGHT_PROXY_SCRIPTNAME )
	{
		ManageHighlightEntity( ent )
	}
}
#endif


#if CLIENT
string function GetBlackMarketUsePromptText( entity device )
{
	if ( GradeFlagsHas( device, eGradeFlags.IS_BUSY ) )
	{
		if ( !(device in file.marketsSeenReady) )
			return ""
		else
			return ""
	}

	file.marketsSeenReady[ device ] <- true

	if ( device.GetOwner() == GetLocalClientPlayer() )
		return "#LOBA_ULT_BLACK_MARKET_USE_HINT_OWNER"

	return "#LOBA_ULT_BLACK_MARKET_USE_HINT"
}
#endif


#if CLIENT
void function SetupMapRui( entity ent, var rui, bool isFullMap )
{
	RuiSetAsset( rui, "areaImage", $"rui/abilities/loba_market_map_circle" )
	RuiSetFloat( rui, "areaImageAlpha",
		GetLocalClientPlayer().GetTeam() == TEAM_SPECTATOR ? BLACK_MARKET_PLACEMENT_SPECTATOR_ALPHA : BLACK_MARKET_PLACEMENT_PLAYER_ALPHA )
	RuiSetImage( rui, "clampedImage", $"" )

	string areaColorArgName = "objColor"
	if ( !isFullMap )
	{
		RuiSetBool( rui, "useOverrideColor", true )
		areaColorArgName = "overrideColor"
	}
	RuiSetColorAlpha( rui, areaColorArgName, BLACK_MARKET_PLACEMENT_COLOR, 1 )

	if ( ent.IsClientOnly() )
	{
		RuiSetImage( rui, "centerImage", $"" )
		RuiSetFloat( rui, "objectRadius", ent.e.clientMinimapScale )
		thread PROTO_PulseMinimapRui( ent, rui, areaColorArgName )
	}
	else
	{
		RuiSetImage( rui, "centerImage", $"rui/abilities/loba_market_map_icon" )
		RuiTrackFloat( rui, "objectRadius", ent, RUI_TRACK_MINIMAP_SCALE )
	}
}
#endif


#if CLIENT
void function PROTO_PulseMinimapRui( entity ent, var rui, string argName )
{
	EndSignal( ent, "OnDestroy" )

	while ( true )
	{
		float v = 0.8 + 0.6 * sin( 1.15 * 2 * PI * Time() )
		RuiSetColorAlpha( rui, argName, <v, v, v>, v )
		WaitFrame()
	}
}
#endif


#if SERVER || CLIENT || UI
float function GetBlackMarketNearbyLootRadius( entity owner = null )
{
	float radius = GetCurrentPlaylistVarFloat( "loba_ultimate_nearby_loot_radius", 4500.0 )
	#if SERVER || CLIENT
		if ( IsValid( owner ) && owner.IsPlayer() && PlayerHasPassive( owner, ePassives.PAS_ULT_UPGRADE_TWO ) )
			radius *= GetCurrentPlaylistVarFloat( "loba_ultimate_upgraded_range_multiplier", 1.25 )
	#endif
	return radius
}

int function GetBlackMarketUseLimit( entity player )
{
	if ( GetCurrentPlaylistVarBool( "survival_infinite_ammo", false ) )
		return 99

	int limit = GetCurrentPlaylistVarInt( "loba_ultimate_use_limit", 2 )
	#if SERVER || CLIENT
		if ( IsValid( player ) && PlayerHasPassive( player, ePassives.PAS_LOBA_EYE_FOR_QUALITY )
			&& PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_ONE ) )
			limit++
	#endif
	return limit
}
#endif


#if SERVER
void function ForceKillBlackMarket( entity device )
{
	thread ForceKillBlackMarket_Thread( device )
}

void function ForceKillBlackMarket_Thread( entity device )
{
	if ( IsValid( device ) )
		GradeFlagsSet( device, eGradeFlags.IS_BUSY )

	WaitFrame()

	if ( IsValid( device ) )
		device.TakeDamage( 9999, null, null, {} )
}
#endif

#if CLIENT
array<LootRef> function GetBlackMarketUseItemRefs( entity blackMarket, entity user )
{
	EHI blackMarketEHI = ToEHI( blackMarket )
	EHI userEHI        = ToEHI( user )

	array<LootRef> lootRefs = []
	if ( blackMarketEHI in file.byBlackMarket_byPlayer_useData )
	{
		if ( userEHI in file.byBlackMarket_byPlayer_useData[blackMarketEHI] )
		{
			BlackMarketPlayerUseData data = file.byBlackMarket_byPlayer_useData[blackMarketEHI][userEHI]
			foreach ( int idx, LootData lootFlav in data.lootFlavs )
			{
				LootRef ref
				ref.lootData = lootFlav
				ref.count = data.lootCounts[idx]
				lootRefs.append( ref )
			}
		}
	}
	return lootRefs
}
#endif

#if SERVER || CLIENT
bool function BlackMarket_CanParentTo( entity hitEnt )
{
	string ornull classname = hitEnt.GetNetworkedClassName()
	return classname == "func_brush" || classname == "script_mover"
}
#endif

#if SERVER
void function BlackMarket_DestroyHighlight( entity market )
{
	if ( !(market in file.marketHighlightProxies) )
		return
	entity proxy = file.marketHighlightProxies[ market ]
	delete file.marketHighlightProxies[ market ]
	if ( IsValid( proxy ) )
		proxy.Destroy()
}
#endif

#if SERVER
bool function BlackMarket_CanAccess( entity player, entity market )
{
	return IsValid( player ) && IsAlive( player ) && player.IsPlayer()
		&& IsBlackMarketDevice( market ) && market.DoesShareRealms( player )
		&& !GradeFlagsHas( market, eGradeFlags.IS_BUSY )
		&& SURVIVAL_PlayerAllowedToPickup( player )
		&& GetGameState() == eGameState.Playing
		&& DistanceSqr( player.GetOrigin(), market.GetOrigin() ) <= 192.0 * 192.0
}

bool function BlackMarket_IsNearbySource( entity player, entity market, entity source )
{
	float radius = GetBlackMarketNearbyLootRadius( market.GetOwner() )
	return IsValid( source ) && source.DoesShareRealms( player )
		&& DistanceSqr( source.GetOrigin(), market.GetOrigin() ) <= radius * radius
}

void function BlackMarket_SendPage( entity player, entity market, int requestedPage )
{
	if ( !BlackMarket_CanAccess( player, market ) )
		return

	array<BlackMarketListing> items
	foreach ( entity source in GetEntArrayByClass_Expensive( "prop_survival" ) )
	{
		if ( !BlackMarket_IsNearbySource( player, market, source ) || !SURVIVAL_Loot_IsLootIndexValid( source.GetSurvivalInt() ) )
			continue
		BlackMarketListing listing
		listing.source = source
		listing.lootIndex = source.GetSurvivalInt()
		items.append( listing )
	}
	foreach ( entity bin in GetAllLootBins() )
	{
		if ( !BlackMarket_IsNearbySource( player, market, bin ) || bin.e.hasBeenOpened || LootBin_IsBusy( bin ) )
			continue
		foreach ( string ref in GetLootBinContents( bin ) )
		{
			if ( !SURVIVAL_Loot_IsRefValid( ref ) )
				continue
			BlackMarketListing listing
			listing.source = bin
			listing.lootIndex = SURVIVAL_Loot_GetLootDataByRef( ref ).index
			listing.fromBin = true
			items.append( listing )
		}
	}
	items.sort( int function( BlackMarketListing left, BlackMarketListing right )
	{
		LootData leftData = SURVIVAL_Loot_GetLootDataByIndex( left.lootIndex )
		LootData rightData = SURVIVAL_Loot_GetLootDataByIndex( right.lootIndex )
		int category = GetPriorityForLootType( leftData ) - GetPriorityForLootType( rightData )
		if ( category != 0 )
			return category
		if ( leftData.tier != rightData.tier )
			return rightData.tier - leftData.tier
		int order = left.lootIndex - right.lootIndex
		return order != 0 ? order : left.source.GetEntIndex() - right.source.GetEntIndex()
	} )

	// The page lists loot types. Taking a row still consumes one real source,
	// which is revalidated on pickup, and the next page refresh recounts it.
	array<BlackMarketListing> grouped
	foreach ( listing in items )
	{
		LootData item = SURVIVAL_Loot_GetLootDataByIndex( listing.lootIndex )
		int amount = listing.fromBin ? item.countPerDrop : listing.source.GetClipCount()
		if ( item.lootType == eLootType.MAINWEAPON )
			amount = 1
		if ( grouped.len() == 0 || grouped.top().lootIndex != listing.lootIndex )
			grouped.append( listing )
		grouped.top().totalCount += maxint( 1, amount )
	}

	const int rows = 128
	BlackMarketPage currentPage
	currentPage.number = maxint( 0, minint( requestedPage, (grouped.len() - 1) / rows ) )
	int start = currentPage.number * rows
	int stop = minint( grouped.len(), start + rows )
	int remaining = maxint( 0, GetBlackMarketUseLimit( player ) - GetBlackMarketUseCount( market, player ) )
	int page = stop > start ? currentPage.number : BLACK_MARKET_EMPTY_PAGE
	if ( player.GetTeam() == market.GetTeam() )
		page = page | BLACK_MARKET_OWN_TEAM_PAGE_FLAG
	BlackMarket_SendEvent( player, BLACK_MARKET_EVENT_PAGE, page, remaining, stop < grouped.len() ? 1 : 0, SURVIVAL_CountPrimaryWeapons( player ) > 1 ? 1 : 0 )
	for ( int index = start; index < stop; ++index )
	{
		BlackMarketListing listing = grouped[index]
		currentPage.items.append( listing )
		BlackMarket_SendEvent( player, BLACK_MARKET_EVENT_ITEM, index - start, listing.lootIndex, minint( 16384, listing.totalCount ) )
	}
	file.marketPageItems[ player ] <- currentPage
}

void function BlackMarket_TakeListing( entity player, entity market, BlackMarketListing listing, bool swap )
{
	entity source = listing.source
	if ( !BlackMarket_IsNearbySource( player, market, source ) || !SURVIVAL_Loot_IsLootIndexValid( listing.lootIndex ) )
		return

	LootData data = SURVIVAL_Loot_GetLootDataByIndex( listing.lootIndex )
	// The menu has already timed the hold. A world-use thread would finish
	// outside the purchase and miss both bin consumption and quota accounting.
	bool needsSwap = data.lootType == eLootType.MAINWEAPON && SURVIVAL_CountPrimaryWeapons( player ) > 1
	if ( swap != needsSwap )
		return

	int pickupFlags = data.lootType == eLootType.AMMO ? PICKUP_FLAG_DONT_COUNT_TOWARD_BLACK_MARKET_QUOTA : 0
	if ( swap )
		pickupFlags = PICKUP_FLAG_FROM_MENU
	if ( DoBlackMarketPrePickupLogic( player, market, source, pickupFlags ) < 0 )
		return

	entity item = source
	vector origin = source.GetOrigin()
	array<string> binContents
	int binSlot = -1
	if ( listing.fromBin )
	{
		if ( !GetAllLootBins().contains( source ) || source.e.hasBeenOpened || LootBin_IsBusy( source ) )
			return
		binContents = GetLootBinContents( source )
		binSlot = binContents.find( data.ref )
		if ( binSlot < 0 )
			return

		item = SpawnGenericLoot( data.ref, origin + <0, 0, 24>, <0, 0, 0>, maxint( 1, data.countPerDrop ) )
		if ( !IsValid( item ) )
			return
		item.RemoveFromAllRealms()
		item.AddToOtherEntitysRealms( source )
	}
	else if ( item.GetSurvivalInt() != listing.lootIndex )
		return

	int previousCount = maxint( 1, item.GetClipCount() )
	if ( !Survival_PickupItem( item, player, pickupFlags ) )
	{
		if ( listing.fromBin && IsValid( item ) )
			item.Destroy()
		return
	}

	if ( listing.fromBin )
		binContents.remove( binSlot )
	int taken = IsValid( item ) ? maxint( 1, previousCount - item.GetClipCount() ) : previousCount
	// A weapon clip can contain the full-ammo marker. It is one item taken.
	if ( data.lootType == eLootType.MAINWEAPON )
		taken = 1
	DoBlackMarketPostPickupLogic( player, market, data, taken, pickupFlags )
	EmitSoundOnEntity( market, "Loba_Ultimate_BlackMarket_WarpOut" )
	EmitSoundAtPosition( TEAM_UNASSIGNED, origin, "Loba_Ultimate_BlackMarket_WarpIn", market )
	thread WarpBeamFXThread( market, market.GetOrigin() + market.GetUpVector() * 48.0, origin )
}

bool function BlackMarket_AcceptRequest( entity player )
{
	if ( !IsValid( player ) || !IsAlive( player ) )
		return false
	if ( player in file.nextMarketRequest && Time() < file.nextMarketRequest[player] )
		return false
	file.nextMarketRequest[player] <- Time() + 0.15
	return true
}

void function BlackMarket_OnDisconnected( entity player )
{
	if ( player in file.nextMarketRequest )
		delete file.nextMarketRequest[player]
	if ( player in file.marketPageItems )
		delete file.marketPageItems[player]
	if ( player in file.playersToBlackMarketMap )
		delete file.playersToBlackMarketMap[player]
}

bool function BlackMarket_PageCommand( entity player, array<string> args )
{
	if ( args.len() == 1 && args[0].len() <= 4 && Arenas_IsIntegerArgument( args[0] ) && BlackMarket_AcceptRequest( player ) )
		BlackMarket_SendPage( player, GetBlackMarketInUseByPlayer( player ), int( args[0] ) )
	return true
}

bool function BlackMarket_TakeCommand( entity player, array<string> args )
{
	if ( args.len() != 3 && (args.len() != 4 || args[3] != "swap") )
		return true
	if ( args[0].len() == 0 || args[0].len() > 3 || args[1].len() > 4 || !Arenas_IsIntegerArgument( args[0] ) || !Arenas_IsIntegerArgument( args[1] ) || !(player in file.marketPageItems) )
		return true
	entity market = GetBlackMarketInUseByPlayer( player )
	if ( !BlackMarket_CanAccess( player, market ) || !BlackMarket_AcceptRequest( player ) )
		return true
	int row = int( args[0] )
	BlackMarketPage page = file.marketPageItems[ player ]
	if ( int( args[1] ) != page.number || row < 0 || row >= page.items.len() )
		return true

	if ( args[2] == string( page.items[row].lootIndex ) )
		BlackMarket_TakeListing( player, market, page.items[row], args.len() == 4 )
	BlackMarket_SendPage( player, market, page.number )
	return true
}
#endif

#if CLIENT
void function MarketPage( int page, int remaining, bool hasNext, bool swapWeapons )
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return

	EHI playerEHI = ToEHI( player )
	asset portrait = $""
	asset background = $""
	if ( EHIHasValidScriptStruct( playerEHI ) && LoadoutSlot_IsReady( playerEHI, Loadout_CharacterClass() ) )
	{
		ItemFlavor character = LoadoutSlot_GetItemFlavor( playerEHI, Loadout_CharacterClass() )
		portrait = CharacterClass_GetGalleryPortrait( character )
		background = CharacterClass_GetGalleryPortraitBackground( character )
	}

	bool ownTeam = IsBitFlagSet( page, BLACK_MARKET_OWN_TEAM_PAGE_FLAG )
	page = page & BLACK_MARKET_EMPTY_PAGE
	bool hasItems = page != BLACK_MARKET_EMPTY_PAGE
	RunUIScript( "UI_BlackMarketPage", hasItems ? page : 0, remaining, GetBlackMarketUseLimit( player ), hasNext, hasItems, ownTeam, player.GetPlayerName(), portrait, background, swapWeapons )
}

void function MarketItem( int row, int lootIndex, int count )
{
	LootData item = SURVIVAL_Loot_GetLootDataByIndex( lootIndex )
	int category = GetPriorityForLootType( item )
	RunUIScript( "Arenas_UI_BlackMarketItem", row, lootIndex, count, category, GetCategoryTitleFromPriority( category ) )
}

void function MarketOpen( EncodedEHandle marketEEH )
{
	CloseMarketUI()
	file.marketInUse = GetEntityFromEncodedEHandle( marketEEH )
	if ( IsValid( file.marketInUse ) )
		thread BlackMarket_TrackUseWidget( file.marketInUse )
}

void function CloseMarketUI()
{
	Arenas_SetWeaponHudMarketOpen( false )
	file.marketInUse = null
	clGlobal.levelEnt.Signal( "MarketClosed" )
}

void function BlackMarket_TrackUseWidget( entity market )
{
	clGlobal.levelEnt.EndSignal( "OnDestroy", "MarketClosed" )
	market.EndSignal( "OnDestroy" )
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return
	player.EndSignal( "OnDestroy", "OnDeath" )
	int radiusFx = StartParticleEffectOnEntity( market, GetParticleSystemIndex( BLACK_MARKET_RADIUS_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	EffectSetControlPointVector( radiusFx, 1, <GetBlackMarketNearbyLootRadius( market.GetOwner() ), 0, 0> )
	OnThreadEnd( void function() : ( market, radiusFx )
	{
		if ( EffectDoesExist( radiusFx ) )
			EffectStop( radiusFx, false, true )
		if ( file.marketInUse == market )
		{
			Arenas_SetWeaponHudMarketOpen( false )
			file.marketInUse = null
			RunUIScript( "UI_CloseBlackMarket" )
		}
	} )
	while ( IsAlive( player ) && GetGameState() == eGameState.Playing && DistanceSqr( player.GetOrigin(), market.GetOrigin() ) <= 224.0 * 224.0 )
	{
		array<entity> squad = [player]
		if ( player.GetTeam() == market.GetTeam() )
			foreach ( entity mate in GetPlayerArrayOfTeam( player.GetTeam() ) )
				if ( IsValid( mate ) && mate != player && squad.len() < 3 )
					squad.append( mate )
		for ( int slot = 0; slot < 3; ++slot )
		{
			asset portrait = $""
			asset background = $""
			string name = ""
			int used = -1
			float lastUse = -1.0
			array<LootRef> acquired
			if ( slot < squad.len() )
			{
				entity user = squad[slot]
				EHI userEHI = ToEHI( user )
				name = user.GetPlayerName()
				used = GetBlackMarketUseCount( market, user )
				lastUse = GetBlackMarketLastUseTime( market, user )
				acquired = GetBlackMarketUseItemRefs( market, user )
				if ( EHIHasValidScriptStruct( userEHI ) && LoadoutSlot_IsReady( userEHI, Loadout_CharacterClass() ) )
				{
					ItemFlavor character = LoadoutSlot_GetItemFlavor( userEHI, Loadout_CharacterClass() )
					portrait = CharacterClass_GetGalleryPortrait( character )
					background = CharacterClass_GetGalleryPortraitBackground( character )
				}
			}
			RunUIScript( "UI_BlackMarketUser", slot, name, used, lastUse, portrait, background )
			for ( int item = 0; item < 3; ++item )
				RunUIScript( "UI_BlackMarketTaken", slot, item, item < acquired.len() ? acquired[item].lootData.index : -1, item < acquired.len() ? acquired[item].count : 0 )
		}
		wait 0.1
	}
}
#endif
