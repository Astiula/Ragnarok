#include "RagnarokDemoMode.h"
#include "RagnarokScenery.h"
#include "ProceduralMeshComponent.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInterface.h"
#include "InputCoreTypes.h"

namespace {
struct FMeshBuilder {
    TArray<FVector> V,N;TArray<int32> I;TArray<FVector2D> UV;
    TArray<FLinearColor> C;TArray<FProcMeshTangent> T;
    void Tri(FVector A,FVector B,FVector D,FLinearColor Color){
        int32 S=V.Num();V.Append({A,B,D});I.Append({S,S+1,S+2});
        N.Append({FVector::UpVector,FVector::UpVector,FVector::UpVector});
        UV.Append({FVector2D(0,0),FVector2D(1,0),FVector2D(0,1)});
        C.Append({Color,Color,Color});T.Append({FProcMeshTangent(1,0,0),FProcMeshTangent(1,0,0),FProcMeshTangent(1,0,0)});
    }
    FVector Corner(FVector P,float R,int32 K){float A=FMath::DegreesToRadians(90.f+60.f*K);return P+FVector(R*FMath::Cos(A),R*FMath::Sin(A),0);}
    void Hex(FVector P,float R,FLinearColor Color){for(int32 K=0;K<6;++K)Tri(P,Corner(P,R,K+1),Corner(P,R,K),Color);}
    void Rim(FVector P,float R,float Width,FLinearColor Color){
        for(int32 K=0;K<6;++K){FVector A=Corner(P,R,K),B=Corner(P,R,K+1),D=Corner(P,R-Width,K),E=Corner(P,R-Width,K+1);Tri(A,D,B,Color);Tri(B,D,E,Color);}
    }
    void Submit(UProceduralMeshComponent* M,int32 Section){M->CreateMeshSection_LinearColor(Section,V,I,N,UV,C,T,false);}
};
FLinearColor TileColor(TCHAR T){
    switch(T){case 'F':return FLinearColor(.07,.23,.10);case 'M':return FLinearColor(.28,.18,.10);case 'I':return FLinearColor(.45,.75,.9);case 'R':return FLinearColor(.04,.27,.54);case 'B':return FLinearColor(.8,.27,.05);case 'C':return FLinearColor(.95,.83,.43);default:return FLinearColor(.55,.38,.15);}
}
}

ARagnarokBoardDemo::ARagnarokBoardDemo(){
    PrimaryActorTick.bCanEverTick=true;
    Mesh=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("BoardMesh"));SetRootComponent(Mesh);
    Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);Mesh->CastShadow=false;
}
void ARagnarokBoardDemo::BeginPlay(){
    Super::BeginPlay();
    if(auto* Mat=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Ragnarok/Materials/M_BoardVertex.M_BoardVertex"))){Mesh->SetMaterial(0,Mat);Mesh->SetMaterial(1,Mat);}
    auto* PC=GetWorld()->GetFirstPlayerController();
    if(PC){
        const FVector Mid=FRagnarokBoardState::Center({15,15});
        auto* Camera=GetWorld()->SpawnActor<ACameraActor>(Mid+FVector(0,0,11000),FRotator(-90,UGameplayStatics::GetActorOfClass(this,ARagnarokScenery::StaticClass()) ? -90 : 0,0));
        if(Camera){auto* C=Camera->GetCameraComponent();C->SetProjectionMode(ECameraProjectionMode::Orthographic);C->SetOrthoWidth(14500.f);PC->SetViewTarget(Camera);}
        PC->bShowMouseCursor=true;PC->SetInputMode(FInputModeGameAndUI());
    }
    NewGame();
}
void ARagnarokBoardDemo::NewGame(){State.Reset(FMath::Rand());Selected=INDEX_NONE;AIWait=.5f;Rebuild();}
FIntPoint ARagnarokBoardDemo::PickCell()const{
    auto* PC=GetWorld()->GetFirstPlayerController();FVector O,D;
    if(!PC||!PC->DeprojectMousePositionToWorld(O,D)||FMath::IsNearlyZero(D.Z))return {-1,-1};
    float T=-O.Z/D.Z;if(T<0)return {-1,-1};FVector P=O+D*T;
    FIntPoint Best(-1,-1);double Min=1.e30;
    for(int32 R=0;R<30;++R)for(int32 Q=0;Q<30;++Q){FIntPoint Cell(Q,R);double Dist=FVector::DistSquared2D(P,FRagnarokBoardState::Center(Cell));if(Dist<Min){Min=Dist;Best=Cell;}}
    if(!State.Valid(Best)||Min>FMath::Square(FRagnarokBoardState::Radius))return {-1,-1};
    return Best;
}
void ARagnarokBoardDemo::Click(FIntPoint P){
    if(!State.Valid(P)||State.Winner>=0)return;
    int32 I=State.Occupied(P);
    if(I!=INDEX_NONE&&State.Units[I].Side==State.Side()&&!State.Units[I].Acted)Selected=I;
    else if(Selected!=INDEX_NONE&&(I==INDEX_NONE?State.Move(Selected,P):State.Attack(Selected,I)))Selected=INDEX_NONE;
    Rebuild();
}
void ARagnarokBoardDemo::Tick(float Dt){
    Super::Tick(Dt);auto* PC=GetWorld()->GetFirstPlayerController();if(!PC)return;
    if(PC->WasInputKeyJustPressed(EKeys::N)){NewGame();return;}
    if(PC->WasInputKeyJustPressed(EKeys::Tab)){bSolo=!bSolo;Selected=INDEX_NONE;Rebuild();}
    if(PC->WasInputKeyJustPressed(EKeys::B)){State.bAdvanced=!State.bAdvanced;Rebuild();}
    if(PC->WasInputKeyJustPressed(EKeys::F5)){SaveDemo();return;}
    if(PC->WasInputKeyJustPressed(EKeys::F9)){LoadDemo();return;}
    if(State.Winner>=0)return;
    if(bSolo&&State.Side()==1){AIWait-=Dt;if(AIWait<=0){AIWait=.5f;State.AIPhase();Selected=INDEX_NONE;Rebuild();}return;}
    if(PC->WasInputKeyJustPressed(EKeys::SpaceBar)){State.Advance();Selected=INDEX_NONE;Rebuild();}
    else if(PC->WasInputKeyJustPressed(EKeys::LeftMouseButton))Click(PickCell());
}
void ARagnarokBoardDemo::Rebuild(){
    auto* Art=Cast<ARagnarokScenery>(UGameplayStatics::GetActorOfClass(this,ARagnarokScenery::StaticClass()));
    if (Art && !Art->Ready()) Art=nullptr;
    if (Art) Art->SyncBoard(State);
    auto Surface=[Art](FIntPoint P){ return Art ? Art->Top(P) : 0.f; };
    FMeshBuilder Board,Markers;constexpr float R=FRagnarokBoardState::Radius;
    for(int32 Y=0;Y<30;++Y)for(int32 X=0;X<30;++X){
        FIntPoint P(X,Y);if(!State.Valid(P))continue;
        FVector C=FRagnarokBoardState::Center(P);if(!Art || !State.Mainland(P)) Board.Hex(C,R-1,TileColor(State.Terrain(P)));
        Board.Rim(C+FVector(0,0,Surface(P)+1),R-1,3,FLinearColor(.025,.035,.04));
    }
    if(State.Units.IsValidIndex(Selected)){
        Markers.Rim(FRagnarokBoardState::Center(State.Units[Selected].Cell,5+Surface(State.Units[Selected].Cell)),R-4,9,FLinearColor(.02,.85,1));
        for(auto P:State.Moves(Selected))Markers.Rim(FRagnarokBoardState::Center(P,5+Surface(P)),R-8,5,FLinearColor(.02,.35,.55));
        for(int32 I=0;I<State.Units.Num();++I)if(State.CanAttack(Selected,I))Markers.Rim(FRagnarokBoardState::Center(State.Units[I].Cell,5+Surface(State.Units[I].Cell)),R-5,8,FLinearColor(1,.03,.02));
    }
    for(const auto& U:State.Units){
        FVector C=FRagnarokBoardState::Center(U.Cell,9+(Art ? Art->Seat(U.Cell) : 0.f));
        Markers.Hex(C,83,U.Side==0?FLinearColor(.04,.42,.9):U.Side==1?FLinearColor(.95,.65,.06):FLinearColor(.55,.2,.7));
        Markers.Rim(C+FVector(0,0,1),83,6,U.Acted?FLinearColor(.12,.12,.12):FLinearColor(.85,.85,.85));
    }
    Mesh->ClearAllMeshSections();Board.Submit(Mesh,0);Markers.Submit(Mesh,1);
}
void ARagnarokDemoHUD::DrawHUD(){
    Super::DrawHUD();if(!Canvas)return;
    auto* D=Cast<ARagnarokBoardDemo>(UGameplayStatics::GetActorOfClass(this,ARagnarokBoardDemo::StaticClass()));if(!D)return;
    auto& S=D->State;
    DrawText(FString::Printf(TEXT("RAGNAROK | Round %d | %s %s | Bridge %d | Variant %d"),S.Round,S.Side()==1?TEXT("Chaos"):TEXT("Asgard"),S.AttackPhase()?TEXT("attack"):TEXT("move"),S.Remaining(),S.Variant+1),FLinearColor::White,20,20,nullptr,1.3f);
    DrawText(FString::Printf(TEXT("LMB: select / act | Space: phase | N: new | Tab: %s | B: %s | F5/F9 save/load"),D->bSolo?TEXT("solo"):TEXT("hotseat"),S.bAdvanced?TEXT("advanced"):TEXT("basic")),FLinearColor::White,20,48);
    DrawText(S.Winner<0?S.LastEvent:FString::Printf(TEXT("Winner: %s"),S.Winner==0?TEXT("Asgard"):TEXT("Chaos")),FLinearColor(.9,.8,.4),20,72);
    for(const auto& U:S.Units){FVector P=Project(FRagnarokBoardState::Center(U.Cell,15));DrawText(U.Name.Left(2)+FString::FromInt(U.Power),FLinearColor::White,P.X-9,P.Y-7);}
}
ARagnarokDemoMode::ARagnarokDemoMode(){HUDClass=ARagnarokDemoHUD::StaticClass();DefaultPawnClass=nullptr;}
void ARagnarokDemoMode::StartPlay(){Super::StartPlay();if(!UGameplayStatics::GetActorOfClass(this,ARagnarokBoardDemo::StaticClass()))GetWorld()->SpawnActor<ARagnarokBoardDemo>();}

void ARagnarokBoardDemo::SaveDemo(){
    auto* S=Cast<URagnarokDemoSave>(UGameplayStatics::CreateSaveGameObject(URagnarokDemoSave::StaticClass()));
    if(!S)return;
    S->Variant=State.Variant;S->Round=State.Round;S->Phase=State.Phase;S->Completed=State.Completed;S->Winner=State.Winner;
    S->Seed=State.Random.GetCurrentSeed();S->Solo=bSolo;S->Advanced=State.bAdvanced;S->FreeDisengage=State.bFreeDisengage;S->Gone=State.Gone.Array();
    for(const auto& U:State.Units){FRagnarokSavedUnit R;R.Name=U.Name;R.Side=U.Side;R.Power=U.Power;R.Cell=U.Cell;R.Acted=U.Acted;S->Units.Add(R);}
    State.LastEvent=UGameplayStatics::SaveGameToSlot(S,TEXT("RagnarokDemoV1"),0)?TEXT("Saved."):TEXT("Save failed.");
}
void ARagnarokBoardDemo::LoadDemo(){
    auto* S=Cast<URagnarokDemoSave>(UGameplayStatics::LoadGameFromSlot(TEXT("RagnarokDemoV1"),0));
    auto Fail=[&](){State.LastEvent=TEXT("Invalid or missing save; current game preserved.");};
    if(!S||S->Version!=1||S->Variant<0||S->Variant>=5||S->Round<1||S->Round>100000||S->Phase<0||S->Phase>3||S->Winner<-1||S->Winner>1||S->Completed<0||S->Completed>S->Round||S->Completed<S->Round-1||S->Gone.Num()>50||S->Units.Num()>14){Fail();return;}
    FRagnarokBoardState Next;Next.Reset(S->Seed,S->Variant);Next.Random.Initialize(S->Seed);
    Next.Round=S->Round;Next.Phase=S->Phase;Next.Completed=S->Completed;Next.Winner=S->Winner;Next.bAdvanced=S->Advanced;Next.bFreeDisengage=S->FreeDisengage;
    for(auto P:S->Gone){if((P!=Next.Connector&&!Next.Island.Contains(P))||Next.Gone.Contains(P)){Fail();return;}Next.Gone.Add(P);}
    if(Next.Remaining()!=49-FMath::Min(49,FMath::Max(0,S->Completed-2)*3)||(Next.Remaining()==0)!=Next.Gone.Contains(Next.Connector)){Fail();return;}
    for(auto P:Next.Gone)if(P!=Next.Connector)for(auto Q:Next.Island)if(!Next.Gone.Contains(Q)&&Next.Distance(P,Next.Connector)<Next.Distance(Q,Next.Connector)){Fail();return;}
    Next.Units.Reset();TSet<FIntPoint> Occupied;
    for(const auto& R:S->Units){
        bool Known=false;for(const auto& Start:RagnarokData::Starts)if(R.Name==Start.Name&&R.Side==Start.Side&&R.Power==Start.Power){Known=true;break;}
        if(!Known||!Next.Valid(R.Cell)||Occupied.Contains(R.Cell)){Fail();return;}
        Occupied.Add(R.Cell);FRagnarokUnit U;U.Name=R.Name;U.Side=R.Side;U.Power=R.Power;U.Cell=R.Cell;U.Acted=R.Acted;Next.Units.Add(U);
    }
    State=MoveTemp(Next);bSolo=S->Solo;Selected=INDEX_NONE;AIWait=.5f;State.LastEvent=TEXT("Loaded.");Rebuild();
}
