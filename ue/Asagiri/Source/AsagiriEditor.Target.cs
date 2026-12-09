using UnrealBuildTool;

public class AsagiriEditorTarget : TargetRules
{
	public AsagiriEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("Asagiri");
	}
}
