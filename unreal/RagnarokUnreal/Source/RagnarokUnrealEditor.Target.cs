using UnrealBuildTool;
public class RagnarokUnrealEditorTarget : TargetRules {
    public RagnarokUnrealEditorTarget(TargetInfo Target) : base(Target) {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_5;
        ExtraModuleNames.Add("RagnarokUnreal");
    }
}
