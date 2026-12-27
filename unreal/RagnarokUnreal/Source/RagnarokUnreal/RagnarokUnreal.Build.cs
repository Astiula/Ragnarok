using UnrealBuildTool;
public class RagnarokUnreal : ModuleRules {
    public RagnarokUnreal(ReadOnlyTargetRules Target) : base(Target) {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new string[] {"Core","CoreUObject","Engine","InputCore","ProceduralMeshComponent"});
    }
}
