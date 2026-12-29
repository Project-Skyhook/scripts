global function Habitat_Init
global const asset HABITAT_LEVIATHAN_MODEL = $"mdl/creatures/leviathan/leviathan_kingscanyon_preview_animated.rmdl"

void function Habitat_Init()
{
	SetVictorySequencePlatformModel( $"mdl/dev/empty_model.rmdl", <0, 0, -10>, <0, 0, 0> )

	#if CLIENT
		SetVictorySequenceLocation( <1358.82422, -1499.49658, -2373.40796>, <0, 201.828598, 0> )
	#endif
}
