#include "RagnarokBoardState.h"
#if WITH_DEV_AUTOMATION_TESTS
#include "Misc/AutomationTest.h"
IMPLEMENT_SIMPLE_AUTOMATION_TEST(FRagnarokBridgeTest,"Ragnarok.Board.Core",EAutomationTestFlags::EditorContext|EAutomationTestFlags::EngineFilter)
bool FRagnarokBridgeTest::RunTest(const FString& Parameters){
    for(int32 V=0;V<5;++V){
        FRagnarokBoardState B;B.Reset(1234,V);
        TestEqual(TEXT("island count"),B.Remaining(),49);
        bool Land=false,Island=false;
        for(auto N:B.Neighbors(B.Connector)){Land|=B.Mainland(N);Island|=B.Island.Contains(N);}
        TestTrue(TEXT("connector links both"),Land&&Island&&!B.Mainland(B.Connector));
        for(auto P:B.Island)for(auto N:B.Neighbors(P))TestFalse(TEXT("no island-main edge"),B.Mainland(N));
        TSet<FIntPoint> Occupied;for(auto U:B.Units){TestTrue(TEXT("valid unique spawn"),B.Valid(U.Cell)&&!Occupied.Contains(U.Cell));Occupied.Add(U.Cell);}
        B.Units.Reset();FRagnarokUnit U;U.Name=TEXT("test");U.Cell=B.Connector;B.Units.Add(U);
        for(int32 R=1;R<=19;++R){
            const int32 Before=B.Remaining();
            for(int32 P=0;P<3;++P){B.Advance();TestEqual(TEXT("partial round"),B.Remaining(),Before);}
            B.Advance();TestEqual(TEXT("full round"),B.Remaining(),R<=2?Before:FMath::Max(0,Before-3));
            TestEqual(TEXT("counter"),B.Round,R+1);
            if(B.Remaining()>0){
                TSet<FIntPoint> Seen;TArray<FIntPoint> Queue{B.Connector};Seen.Add(B.Connector);
                for(int32 I=0;I<Queue.Num();++I)for(auto N:B.Neighbors(Queue[I]))if(B.Island.Contains(N)&&B.Valid(N)&&!Seen.Contains(N)){Seen.Add(N);Queue.Add(N);}
                TestEqual(TEXT("survivors connected"),Seen.Num(),B.Remaining()+1);
            }
            TestTrue(TEXT("idempotent collapse"),B.Collapse(R).IsEmpty());
            for(auto A:B.Gone)if(A!=B.Connector)for(auto C:B.Island)if(!B.Gone.Contains(C))TestTrue(TEXT("farthest priority"),B.Distance(A,B.Connector)>=B.Distance(C,B.Connector));
        }
        TestFalse(TEXT("connector gone"),B.Valid(B.Connector));TestEqual(TEXT("unit lost"),B.Units.Num(),0);
    }return true;
}
#endif
