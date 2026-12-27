#pragma once
#include "CoreMinimal.h"
#include "RagnarokBoardData.h"

struct FRagnarokUnit {
    FString Name;
    int32 Side=0, Power=0;
    FIntPoint Cell;
    bool Acted=false;
};

struct FRagnarokBoardState {
    int32 Variant=0, Round=1, Phase=0, Completed=0, Winner=-1;
    bool bAdvanced=true, bFreeDisengage=true;
    FIntPoint Connector;
    TSet<FIntPoint> Island, Gone;
    TArray<FRagnarokUnit> Units;
    FRandomStream Random;
    FString LastEvent;
    static constexpr float Radius=150.f;
    static FIntPoint Axial(FIntPoint P) {return {P.X-P.Y/2,P.Y};}
    static int32 Distance(FIntPoint A,FIntPoint B) {
        FIntPoint D=Axial(A)-Axial(B);return FMath::Max3(FMath::Abs(D.X),FMath::Abs(D.Y),FMath::Abs(D.X+D.Y));
    }
    static TArray<FIntPoint> Neighbors(FIntPoint P) {
        int32 O=P.Y&1;
        return {P+FIntPoint(O,-1),P+FIntPoint(1,0),P+FIntPoint(O,1),P+FIntPoint(O-1,1),P+FIntPoint(-1,0),P+FIntPoint(O-1,-1)};
    }
    static bool Mainland(FIntPoint P) {
        return P.X>=0&&P.X<30&&P.Y>=0&&P.Y<30&&P.X>=RagnarokData::Mainland[P.Y].X&&P.X<=RagnarokData::Mainland[P.Y].Y;
    }
    bool Valid(FIntPoint P) const {return !Gone.Contains(P)&&(Mainland(P)||P==Connector||Island.Contains(P));}
    TCHAR Terrain(FIntPoint P) const {if(!Valid(P))return 'V';if(P==Connector)return 'C';if(Island.Contains(P))return 'B';return RagnarokData::Terrain[P.Y][P.X];}
    static FVector Center(FIntPoint P,float Z=0) {return FVector(FMath::Sqrt(3.f)*Radius*(P.X+.5f*(P.Y&1)),1.5f*Radius*P.Y,Z);}
    int32 Side() const {return Phase<2?1:0;}
    bool AttackPhase() const {return (Phase&1)!=0;}
    int32 Occupied(FIntPoint P) const {return Units.IndexOfByPredicate([&](const FRagnarokUnit& U){return U.Cell==P;});}
    int32 Remaining() const {int32 N=0;for(auto P:Island)if(!Gone.Contains(P))++N;return N;}
    void Reset(int32 Seed,int32 FixedVariant=-1);
    TArray<FIntPoint> Collapse(int32 FullRound);
    TArray<FIntPoint> Moves(int32 Index) const;
    bool CanAttack(int32 A,int32 D) const;
    bool Move(int32 Index,FIntPoint To);
    bool Attack(int32 A,int32 D,int32 ForcedDie=0);
    void Advance();
    void AIPhase();
    void Remove(int32 Index);
    void Retreat(int32 Index);
    bool EnemyNear(FIntPoint P,int32 Team) const;
};
