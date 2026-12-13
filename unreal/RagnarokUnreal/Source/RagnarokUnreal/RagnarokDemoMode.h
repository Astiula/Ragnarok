#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "RagnarokBoardState.h"
#include "RagnarokDemoMode.generated.h"

class UProceduralMeshComponent;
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
