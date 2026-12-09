using UnrealBuildTool;

public class Asagiri : ModuleRules
{
	public Asagiri(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PublicDependencyModuleNames.AddRange(new string[] { "Core", "CoreUObject", "Engine", "InputCore", "Slate", "SlateCore", "Json", "RenderCore", "RHI" });
	}
}
