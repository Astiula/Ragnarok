#include "RagnarokBoardState.h"

void FRagnarokBoardState::Reset(int32 Seed,int32 FixedVariant) {
    Random.Initialize(Seed); Variant=FixedVariant<0?Random.RandRange(0,4):FMath::Clamp(FixedVariant,0,4);
    Round=1;Phase=0;Completed=0;Winner=-1;Island.Reset();Gone.Reset();Units.Reset();
    Connector=RagnarokData::Connectors[Variant];
    for(int32 I=0;I<9;++I)for(int32 Q=RagnarokData::IslandBounds[I].X;Q<=RagnarokData::IslandBounds[I].Y;++Q){
        FIntPoint A=Axial({Q,I+19})+RagnarokData::Offsets[Variant];Island.Add({A.X+A.Y/2,A.Y});
    }
    TArray<FIntPoint> Starts=Island.Array();
    Starts.Sort([&](FIntPoint A,FIntPoint B){int32 DA=Distance(A,Connector),DB=Distance(B,Connector);return DA!=DB?DA<DB:(A.Y!=B.Y?A.Y<B.Y:A.X<B.X);});
    int32 N=0;
    for(const auto& S:RagnarokData::Starts){
        FRagnarokUnit U;U.Name=S.Name;U.Side=S.Side;U.Power=S.Power;U.Cell=S.Cell;
        if(U.Side==1&&U.Name!=TEXT("Lodowy gigant"))U.Cell=Starts[N++];
        Units.Add(U);
    }
    LastEvent=TEXT("New game: two protected rounds.");
}
TArray<FIntPoint> FRagnarokBoardState::Collapse(int32 FullRound){
    TArray<FIntPoint> Removed;
    if(FullRound<=Completed)return Removed;
    Completed=FullRound;
    if(FullRound<=2)return Removed;
    TArray<FIntPoint> Left;
    for(auto P:Island)if(!Gone.Contains(P))Left.Add(P);
    if(Left.IsEmpty())return Removed;
    Left.Sort([](FIntPoint A,FIntPoint B){return A.Y!=B.Y?A.Y<B.Y:A.X<B.X;});
    for(int32 I=Left.Num()-1;I>0;--I)Left.Swap(I,Random.RandRange(0,I));
    // Random order within the current farthest distance. Prefer a tie that keeps
    // all surviving tiles connected to the single connector. Never remove a closer tile.
    auto ConnectedWithout=[&](FIntPoint Drop){
        TSet<FIntPoint> Allowed,Seen;Allowed.Add(Connector);
        for(auto P:Left)if(P!=Drop)Allowed.Add(P);
        TArray<FIntPoint> Queue{Connector};Seen.Add(Connector);
        for(int32 I=0;I<Queue.Num();++I)for(auto N:Neighbors(Queue[I]))if(Allowed.Contains(N)&&!Seen.Contains(N)){Seen.Add(N);Queue.Add(N);}
        return Seen.Num()==Allowed.Num();
    };
    for(int32 Step=0;Step<3&&!Left.IsEmpty();++Step){
        int32 MaxD=-1;for(auto P:Left)MaxD=FMath::Max(MaxD,Distance(P,Connector));
        int32 Choice=INDEX_NONE,Fallback=INDEX_NONE;
        for(int32 I=0;I<Left.Num();++I)if(Distance(Left[I],Connector)==MaxD){
            if(Fallback==INDEX_NONE)Fallback=I;
            if(ConnectedWithout(Left[I])){Choice=I;break;}
        }
        // For future unvalidated board shapes, distance priority still takes precedence.
        if(Choice==INDEX_NONE)Choice=Fallback;
        Removed.Add(Left[Choice]);Left.RemoveAt(Choice);
    }
    if(Left.IsEmpty())Removed.Add(Connector);
    for(auto P:Removed)Gone.Add(P);
    int32 Lost=0;
    for(int32 I=Units.Num()-1;I>=0;--I)if(Removed.Contains(Units[I].Cell)){Remove(I);++Lost;}
    LastEvent=FString::Printf(TEXT("Bridge: %d fields lost, %d units lost."),Removed.Num(),Lost);
    return Removed;
}
bool FRagnarokBoardState::EnemyNear(FIntPoint P,int32 Team)const{
    for(const auto& U:Units)if(U.Side==1-Team&&Distance(P,U.Cell)==1)return true;return false;
}
TArray<FIntPoint> FRagnarokBoardState::Moves(int32 Index)const{
    TArray<FIntPoint> Result;
    if(!Units.IsValidIndex(Index)||AttackPhase())return Result;
    const auto& U=Units[Index];
    if(U.Acted||U.Side!=Side()||U.Name==TEXT("Yggdrasill")||(!bFreeDisengage&&EnemyNear(U.Cell,U.Side)))return Result;
    TArray<FIntPoint> Queue{U.Cell};TMap<FIntPoint,int32> Costs;Costs.Add(U.Cell,0);
    for(int32 I=0;I<Queue.Num();++I){
        FIntPoint P=Queue[I];int32 Cost=Costs.FindChecked(P)+1;
        for(auto N:Neighbors(P)){
            if(Cost>2||!Valid(N)||Costs.Contains(N)||Occupied(N)!=INDEX_NONE)continue;
            Costs.Add(N,Cost);Result.Add(N);
            TCHAR T=Terrain(N);
            bool Stop=(T=='F'||T=='I')&&!(bAdvanced&&(U.Name==TEXT("Walkirie")||(T=='F'&&(U.Name==TEXT("Vidar")||U.Name==TEXT("Surtur")||U.Name==TEXT("Plomienny gigant")))||(T=='I'&&(U.Name==TEXT("Thyrm")||U.Name==TEXT("Lodowy gigant")))));
            bool River=T=='R'&&!(bAdvanced&&(U.Name==TEXT("Walkirie")||U.Name==TEXT("Thyrm")||U.Name==TEXT("Lodowy gigant")));
            if(!Stop&&!River&&!EnemyNear(N,U.Side))Queue.Add(N);
        }
    }return Result;
}
bool FRagnarokBoardState::CanAttack(int32 A,int32 D)const{
    return Units.IsValidIndex(A)&&Units.IsValidIndex(D)&&AttackPhase()&&!Units[A].Acted&&Units[A].Side==Side()&&Units[D].Side==1-Side()&&Units[A].Name!=TEXT("Yggdrasill")&&Distance(Units[A].Cell,Units[D].Cell)<=(bAdvanced&&Units[A].Name==TEXT("Uller")?2:1);
}
bool FRagnarokBoardState::Move(int32 I,FIntPoint To){
    if(!Moves(I).Contains(To))return false;
    Units[I].Cell=To;Units[I].Acted=true;LastEvent=Units[I].Name+TEXT(": move");return true;
}
void FRagnarokBoardState::Remove(int32 I){
    if(!Units.IsValidIndex(I))return;
    if(Units[I].Name==TEXT("Loki"))Winner=0;
    else if(Units[I].Name==TEXT("Yggdrasill"))Winner=1;
    Units.RemoveAt(I);
}
void FRagnarokBoardState::Retreat(int32 I){
    if(!Units.IsValidIndex(I))return;
    TArray<FIntPoint> All,Safe;
    for(auto P:Neighbors(Units[I].Cell))if(Valid(P)&&Occupied(P)==INDEX_NONE){All.Add(P);if(!EnemyNear(P,Units[I].Side))Safe.Add(P);}
    if(!Safe.IsEmpty())All=Safe;
    All.Sort([](FIntPoint A,FIntPoint B){return A.Y!=B.Y?A.Y<B.Y:A.X<B.X;});
    if(All.IsEmpty())Remove(I);else Units[I].Cell=All[0];
}
bool FRagnarokBoardState::Attack(int32 A,int32 D,int32 ForcedDie){
    if(!CanAttack(A,D))return false;
    const FRagnarokUnit U=Units[A],V=Units[D];Units[A].Acted=true;
    const TCHAR T=Terrain(U.Cell);int32 Power=U.Power-((T=='F'||T=='M'||T=='I'||Terrain(V.Cell)=='R')?1:0);
    if(bAdvanced){
        const TMap<FString,FString> Match={{TEXT("Dwalin"),TEXT("Surtur")},{TEXT("Heimdall"),TEXT("Loki")},{TEXT("Thor"),TEXT("Jormungandr")},{TEXT("Tyr"),TEXT("Garm")},{TEXT("Loki"),TEXT("Heimdall")},{TEXT("Fenris"),TEXT("Odin")},{TEXT("Garm"),TEXT("Tyr")},{TEXT("Jormungandr"),TEXT("Thor")},{TEXT("Surtur"),TEXT("Frey")},{TEXT("Thyrm"),TEXT("Odin")}};
        if(Match.FindRef(U.Name)==V.Name)++Power;
        if(V.Name==TEXT("Forseti")||V.Name==TEXT("Magni"))--Power;
        for(int32 I=0;I<Units.Num();++I)if(I!=A&&Units[I].Side==U.Side&&Distance(Units[I].Cell,U.Cell)==1){
            const FString& S=Units[I].Name;
            if(S==TEXT("Odin")||S==TEXT("Modi")||(S==TEXT("Surtur")&&U.Name==TEXT("Plomienny gigant"))||(S==TEXT("Thyrm")&&U.Name==TEXT("Lodowy gigant")))++Power;
        }
    }
    int32 Delta=Power-V.Power;if(bAdvanced&&V.Name==TEXT("Sif"))Delta=FMath::Min(Delta,3);
    int32 Die=ForcedDie>0?FMath::Clamp(ForcedDie,1,6):Random.RandRange(1,6);
    enum {AP,AU,DRAW,BU,BP};
    static const int32 Table[6][11]={{AU,AU,DRAW,DRAW,BU,BU,BP,BP,BP,BP,BP},{AP,AU,AU,DRAW,DRAW,BU,BU,BP,BP,BP,BP},{AP,AP,AU,AU,DRAW,DRAW,BU,BU,BP,BP,BP},{AP,AP,AP,AU,AU,DRAW,DRAW,BU,BU,BP,BP},{AP,AP,AP,AP,AU,AU,DRAW,DRAW,BU,BU,BP},{AP,AP,AP,AP,AP,AU,AU,DRAW,DRAW,BU,BU}};
    int32 R=Table[Die-1][FMath::Clamp(Delta,-5,5)+5];if(bAdvanced&&V.Name==TEXT("Yggdrasill")&&R==BU)R=DRAW;
    static const TCHAR* Labels[]={TEXT("AP"),TEXT("AU"),TEXT("DRAW"),TEXT("BU"),TEXT("BP")};
    LastEvent=FString::Printf(TEXT("%s vs %s: d6=%d %s"),*U.Name,*V.Name,Die,Labels[R]);
    switch(R){case AP:Remove(A);break;case AU:Retreat(A);break;case BU:Retreat(D);break;case BP:Remove(D);break;default:break;}
    return true;
}
void FRagnarokBoardState::Advance(){
    if(Winner>=0)return;
    ++Phase;if(Phase==4){Phase=0;Collapse(Round);if(Winner<0)++Round;}
    for(auto& U:Units)if(U.Side==Side())U.Acted=false;
}
void FRagnarokBoardState::AIPhase(){
    if(Side()!=1||Winner>=0)return;
    for(int32 I=0;I<Units.Num()&&Winner<0;){
        if(Units[I].Side!=1||Units[I].Acted){++I;continue;}
        if(AttackPhase()){
            bool Did=false;int32 Before=Units.Num();for(int32 J=0;J<Units.Num();++J)if(CanAttack(I,J)){Attack(I,J);Did=true;break;}
            if(!Did)Units[I].Acted=true;
            if(Units.Num()==Before)++I;else I=0;
        }else{
            FIntPoint Goal(4,25);for(const auto& U:Units)if(U.Name==TEXT("Yggdrasill"))Goal=U.Cell;
            const auto& U=Units[I];bool Escape=Island.Contains(U.Cell)||U.Cell==Connector;
            auto Score=[&](FIntPoint P){return Escape?(Mainland(P)?100-Distance(P,Goal):-Distance(P,Connector)):-Distance(P,Goal);};
            FIntPoint Best=U.Cell;for(auto P:Moves(I))if(Score(P)>Score(Best))Best=P;
            if(Best!=U.Cell)Move(I,Best);else Units[I].Acted=true;++I;
        }
    }Advance();
}
