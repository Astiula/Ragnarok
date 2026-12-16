#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "GameFramework/SaveGame.h"
#include "RagnarokBoardState.h"
#include "RagnarokDemoMode.generated.h"

class UProceduralMeshComponent;

USTRUCT()
struct FRagnarokSavedUnit {
    GENERATED_BODY()
    UPROPERTY(SaveGame) FString Name;
    UPROPERTY(SaveGame) int32 Side=0;
    UPROPERTY(SaveGame) int32 Power=0;
    UPROPERTY(SaveGame) FIntPoint Cell=FIntPoint(0,0);
    UPROPERTY(SaveGame) bool Acted=false;
};

UCLASS()
class RAGNAROKUNREAL_API URagnarokDemoSave : public USaveGame {
    GENERATED_BODY()
public:
    UPROPERTY(SaveGame) int32 Version=1;
    UPROPERTY(SaveGame) int32 Variant=0;
    UPROPERTY(SaveGame) int32 Round=1;
    UPROPERTY(SaveGame) int32 Phase=0;
    UPROPERTY(SaveGame) int32 Completed=0;
    UPROPERTY(SaveGame) int32 Winner=-1;
    UPROPERTY(SaveGame) int32 Seed=0;
    UPROPERTY(SaveGame) bool Solo=false;
    UPROPERTY(SaveGame) bool Advanced=true;
    UPROPERTY(SaveGame) bool FreeDisengage=true;
    UPROPERTY(SaveGame) TArray<FIntPoint> Gone;
    UPROPERTY(SaveGame) TArray<FRagnarokSavedUnit> Units;
};
UCLASS()
class RAGNAROKUNREAL_API ARagnarokBoardDemo : public AActor {
    GENERATED_BODY()
public:
    ARagnarokBoardDemo();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
    FRagnarokBoardState State;
    int32 Selected=INDEX_NONE;
    bool bSolo=false;
    void Rebuild();
private:
    UPROPERTY() TObjectPtr<UProceduralMeshComponent> Mesh;
    float AIWait=.5f;
    FIntPoint PickCell() const;
    void Click(FIntPoint P);
    void NewGame();
    void SaveDemo();
    void LoadDemo();
};

UCLASS()
class RAGNAROKUNREAL_API ARagnarokDemoHUD : public AHUD {
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
};

UCLASS()
class RAGNAROKUNREAL_API ARagnarokDemoMode : public AGameModeBase {
    GENERATED_BODY()
public:
    ARagnarokDemoMode();
    virtual void StartPlay() override;
};
