#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "RagnarokScenery.generated.h"

class UInstancedStaticMeshComponent;
class USkeletalMeshComponent;
class USkeletalMesh;
class UStaticMesh;
class UAnimSequence;
struct FRagnarokBoardState;

// All camera modes and cinematics share the board's four-LOD spruce.
UCLASS()
class RAGNAROKUNREAL_API URagnarokVegetation : public UBlueprintFunctionLibrary
{
    GENERATED_BODY()
public:
    UFUNCTION(BlueprintCallable, Category="Ragnarok|Environment")
    static UStaticMesh* GetNordgranForest();
};

// Present only in the opt-in board level. Serialized references are discoverable by the cooker.
UCLASS()
class RAGNAROKUNREAL_API ARagnarokScenery : public AActor
{
    GENERATED_BODY()
public:
    ARagnarokScenery();
    UPROPERTY(EditAnywhere, Category="Board") TArray<float> Seats;
    UPROPERTY(EditAnywhere, Category="Board") TArray<float> Tops;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<UStaticMesh> Spruce;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<UStaticMesh> Outcrop;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<USkeletalMesh> DwalinModel;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<USkeletalMesh> WarriorModel;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<UAnimSequence> DwalinIdle;
    UPROPERTY(EditAnywhere, Category="Board") TObjectPtr<UAnimSequence> WarriorIdle;
    bool Ready() const { return Seats.Num()==900 && Tops.Num()==900; }
    float Seat(FIntPoint P) const;
    float Top(FIntPoint P) const;
    void SyncBoard(const FRagnarokBoardState& State);
private:
    UPROPERTY() TObjectPtr<UInstancedStaticMeshComponent> Forest;
    UPROPERTY() TObjectPtr<UInstancedStaticMeshComponent> Stones;
    UPROPERTY(Transient) TArray<TObjectPtr<USkeletalMeshComponent>> Figures;
    TSet<FIntPoint> LastOccupied;
    bool bPopulated = false;
};
