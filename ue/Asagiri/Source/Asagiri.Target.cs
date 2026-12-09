using UnrealBuildTool;

public class AsagiriTarget : TargetRules
{
	public AsagiriTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("Asagiri");
	}
}
