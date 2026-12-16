#include "RagnarokScenery.h"
#include "RagnarokBoardState.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/SkeletalMesh.h"
#include "Animation/AnimSequence.h"

UStaticMesh* URagnarokVegetation::GetNordgranForest()
{
    static const TCHAR* const Path = TEXT("/Game/Ragnarok/Environment/Trees/Nordgran/Forest_v01/SM_Nordgran_Forest.SM_Nordgran_Forest");
    UStaticMesh* Model = LoadObject<UStaticMesh>(nullptr, Path);
    if (!Model || Model->GetPathName() != Path)
    {
        UE_LOG(LogTemp, Error, TEXT("Missing canonical Nordgran Forest mesh: %s"), Path);
        return nullptr;
    }
    return Model;
}

ARagnarokScenery::ARagnarokScenery()
{
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Origin")));
    Forest=CreateDefaultSubobject<UInstancedStaticMeshComponent>(TEXT("Spruces"));
    Stones=CreateDefaultSubobject<UInstancedStaticMeshComponent>(TEXT("Outcrops"));
    for (UInstancedStaticMeshComponent* Batch : {Forest.Get(), Stones.Get()})
    {
        Batch->SetupAttachment(GetRootComponent());
        Batch->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Batch->SetCanEverAffectNavigation(false);
    }
}
float ARagnarokScenery::Seat(FIntPoint P) const
{
    return Ready() && FRagnarokBoardState::Mainland(P) ? Seats[P.Y*30+P.X] : 0.f;
}
float ARagnarokScenery::Top(FIntPoint P) const
{
    return Ready() && FRagnarokBoardState::Mainland(P) ? Tops[P.Y*30+P.X] : 0.f;
}
void ARagnarokScenery::SyncBoard(const FRagnarokBoardState& State)
{
    if (!Ready()) return;
    TSet<FIntPoint> Occupied;
    for (const auto& Unit : State.Units) Occupied.Add(Unit.Cell);
    bool bChanged=!bPopulated || Occupied.Num()!=LastOccupied.Num();
    if (!bChanged) for (const auto P : Occupied) if (!LastOccupied.Contains(P)) { bChanged=true; break; }
    if (bChanged)
    {
        Forest->ClearInstances();
        Stones->ClearInstances();
        // Keep the serialized reference for cooking, but never render a per-level override.
        if (!bPopulated) Spruce=URagnarokVegetation::GetNordgranForest();
        Forest->SetStaticMesh(Spruce.Get());
        Stones->SetStaticMesh(Outcrop.Get());
        TArray<FTransform> Trees, Rocks;
        for (int32 Y=0;Y<30;++Y) for (int32 X=0;X<30;++X)
        {
            FIntPoint P(X,Y);
            if (!State.Mainland(P) || Occupied.Contains(P)) continue;
            const FVector Center=State.Center(P,Seat(P));
            FRandomStream Local(471+30*Y+X); // Never consume gameplay randomness.
            if (State.Terrain(P)=='F' && Spruce)
            {
                for (int32 K=0;K<3;++K)
                {
                    const double A=2.*PI*K/3.+X+.7*Y;
                    const float Scale=Local.FRandRange(.15f,.243f);
                    Trees.Emplace(FRotator(0,Local.FRandRange(0.f,360.f),0),
                        Center+FVector(65*FMath::Cos(A),65*FMath::Sin(A),-2),FVector(Scale));
                }
            }
            if (State.Terrain(P)=='M' && Outcrop)
            {
                const FBoxSphereBounds Box=Outcrop->GetBounds();
                const double Scale=Local.FRandRange(43.f,77.f)/FMath::Max(1.,double(Box.SphereRadius));
                const FRotator Turn(0,Local.FRandRange(0.f,360.f),0);
                const FVector Base=Box.Origin-FVector(0,0,Box.BoxExtent.Z);
                Rocks.Emplace(Turn,Center-Turn.RotateVector(Base*Scale)-FVector(0,0,6),FVector(Scale));
            }
        }
        if (!Trees.IsEmpty()) Forest->AddInstances(Trees,false,true,false);
        if (!Rocks.IsEmpty()) Stones->AddInstances(Rocks,false,true,false);
        LastOccupied=MoveTemp(Occupied);
        bPopulated=true;
    }
    int32 Used=0;
    for (const auto& Unit : State.Units)
    {
        const bool bDwarf=Unit.Name==TEXT("Dwalin");
        if (!bDwarf && Unit.Name!=TEXT("Wojownicy")) continue;
        USkeletalMesh* Model=bDwarf ? DwalinModel.Get() : WarriorModel.Get();
        if (!Model) continue;
        if (Figures.Num()==Used)
        {
            auto* NewPart=NewObject<USkeletalMeshComponent>(this);
            NewPart->SetupAttachment(GetRootComponent());
            NewPart->SetCollisionEnabled(ECollisionEnabled::NoCollision);
            NewPart->SetCanEverAffectNavigation(false);
            NewPart->RegisterComponent();
            Figures.Add(NewPart);
        }
        auto* Part=Figures[Used++].Get();
        if (Part->GetSkeletalMeshAsset()!=Model)
        {
            Part->Stop();
            Part->SetSkeletalMesh(Model);
            Part->SetAnimationMode(EAnimationMode::AnimationSingleNode);
            UAnimSequence* Idle=bDwarf ? DwalinIdle.Get() : WarriorIdle.Get();
            if (Idle && Idle->GetSkeleton()==Model->GetSkeleton()) Part->PlayAnimation(Idle,true);
            else Part->SetAnimation(nullptr);
        }
        const FBoxSphereBounds B=Model->GetBounds();
        const double Scale=FMath::Min(82./FMath::Max(1.,double(B.BoxExtent.Z)),
            71./FMath::Max(1.,double(FMath::Max(B.BoxExtent.X,B.BoxExtent.Y))));
        const FVector Base=B.Origin-FVector(0,0,B.BoxExtent.Z);
        const FVector Anchor=State.Center(Unit.Cell,Seat(Unit.Cell)+11);
        Part->SetWorldTransform(FTransform(FQuat::Identity,Anchor-Base*Scale,FVector(Scale)));
        Part->SetVisibility(true);
    }
    for (int32 I=Used;I<Figures.Num();++I) Figures[I]->SetVisibility(false);
}
