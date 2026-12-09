#include "AsaPace.h"
#include "AsaActs.h"
#include "AsaBody.h"
#include "AsaCharacter.h"
#include "AsaFigure.h"
#include "AsaLog.h"
#include "AsaSkin.h"
#include "Dom/JsonObject.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "PhysicalMaterials/PhysicalMaterial.h"
#include "Serialization/JsonReader.h"
#include "Serialization/JsonSerializer.h"

FAsaStepEvent FAsaSteps::OnStep;

UAsaPace::UAsaPace()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickGroup = TG_PostPhysics;          // 이번 프레임 위치·Bob 이 정해진 뒤
}

void UAsaPace::SetEra(int32 InEra)
{
	Era = InEra; Echoed.Reset(); EchoT = -1.f; W = 0.f; OffT = 1e3f; OnRoad = PrevRoad = NAME_None; ScanT = 0.f;
	if (Era >= 2036) LoadRoads();
}

void UAsaPace::LoadRoads()
{
	if (bRoadsLoaded) return;
	bRoadsLoaded = true;
	FString Txt;
	const FString Path = FPaths::ProjectDir() / TEXT("Story/pace_paths.json");
	if (!FFileHelper::LoadFileToString(Txt, *Path)) { UE_LOG(LogAsa, Warning, TEXT("[asa] pace_paths.json 없음 — 2036 걸음 맞추기 꺼짐")); return; }
	TSharedPtr<FJsonObject> O; TSharedRef<TJsonReader<>> R = TJsonReaderFactory<>::Create(Txt);
	if (!FJsonSerializer::Deserialize(R, O) || !O.IsValid()) return;
	const TArray<TSharedPtr<FJsonValue>>* Arr;
	if (!O->TryGetArrayField(TEXT("roads"), Arr)) return;
	for (const TSharedPtr<FJsonValue>& V : *Arr)
	{
		const TSharedPtr<FJsonObject> RO = V->AsObject();
		FRoad Rd; Rd.Id = FName(*RO->GetStringField(TEXT("id")));
		for (const TSharedPtr<FJsonValue>& P : RO->GetArrayField(TEXT("pts")))
		{
			const TArray<TSharedPtr<FJsonValue>>& A = P->AsArray();
			if (A.Num() >= 3) Rd.Pts.Add(FVector(A[0]->AsNumber(), A[1]->AsNumber(), A[2]->AsNumber()));
		}
		if (Rd.Pts.Num() >= 2) Roads.Add(MoveTemp(Rd));
	}
	UE_LOG(LogAsa, Display, TEXT("[asa] 같은 길 %d 구간"), Roads.Num());
}

void UAsaPace::FireStep(AActor* Who, const FVector& At, float Speed)
{
	if (!FAsaSteps::OnStep.IsBound()) return;
	FHitResult H;
	FCollisionQueryParams Q(TEXT("AsaStep"), false, Who);
	Q.bReturnPhysicalMaterial = true; Q.bTraceComplex = true; Q.bReturnFaceIndex = true;   // 바닥 재질 칸(발소리)
	if (GetWorld()->LineTraceSingleByChannel(H, At + FVector(0, 0, 40.f), At - FVector(0, 0, 120.f), ECC_Visibility, Q))
		FAsaSteps::OnStep.Broadcast(Who, H, Speed);
}

void UAsaPace::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(Dt, TickType, ThisTickFunction);
	AAsaCharacter* C = Cast<AAsaCharacter>(GetOwner());
	if (!C) return;
	const float Half = C->GetSimpleCollisionHalfHeight();
	const FVector Feet = C->GetActorLocation() - FVector(0, 0, Half);

	// ── 발 디딤: 플레이어(카메라 위아래 흔들림 바닥 = sin(Bob) 최저점마다) ──
	{
		const float Sp = C->GetVelocity().Size2D();
		const float Phase0 = 1.5f * PI;
		const int32 Was = FMath::FloorToInt((LastBob - Phase0) / (2.f * PI)), Now = FMath::FloorToInt((C->Bob - Phase0) / (2.f * PI));
		if (Now != Was && Sp > 30.f && C->GetCharacterMovement()->IsMovingOnGround()) FireStep(C, Feet, Sp);
		LastBob = C->Bob;
	}
	// ── 발 디딤: 인형(다리 흔들기 끝 = cos(Phase) 부호 바뀜) + 시오리가 옆에 있나 ──
	bool bShioriNear = false;
	for (TActorIterator<AAsaFigure> It(GetWorld()); It; ++It)
	{
		AAsaFigure* F = *It;
		if (!F->FindComponentByClass<UAsaSkin>()) { UAsaSkin* K = NewObject<UAsaSkin>(F, TEXT("SkinCheck")); K->RegisterComponent(); }   // 진짜 몸 에셋 있으면 입힘
		if (F->IsHidden()) { LastCos.Remove(F); continue; }
		const float Cs = FMath::Cos(F->Phase);
		if (const float* Prev = LastCos.Find(F))
			if ((*Prev < 0.f) != (Cs < 0.f) && F->CurSpeed > 30.f) FireStep(F, F->GetActorLocation(), F->CurSpeed);
		LastCos.Add(F, Cs);
		if (F->ActorHasTag(TEXT("shiori")) && FVector::Dist2D(F->GetActorLocation(), Feet) < NearR && FMath::Abs(F->GetActorLocation().Z - Feet.Z) < 250.f) bShioriNear = true;
	}

	// ── 걸음 맞추기 ──
	float Want = 0.f, Rate = 1.f;
	if (Era < 2036)
	{
		Want = bShioriNear ? 1.f : 0.f;
		Rate = bShioriNear ? 1.f : 0.67f;                       // 묶기 1초, 풀기 1.5초
	}
	else
	{
		// 지금 밟은 같은 길 구간(0.5초마다만 잼)
		ScanT -= Dt;
		if (ScanT <= 0.f)
		{
			ScanT = 0.5f; OnRoad = NAME_None;
			for (const FRoad& Rd : Roads)
			{
				for (int32 i = 0; i + 1 < Rd.Pts.Num(); ++i)
				{
					const FVector P = FMath::ClosestPointOnSegment(Feet, Rd.Pts[i], Rd.Pts[i + 1]);
					if (FVector::Dist2D(P, Feet) < RoadR && FMath::Abs(P.Z - Feet.Z) < 300.f) { OnRoad = Rd.Id; break; }
				}
				if (OnRoad != NAME_None) break;
			}
		}
		// 다른 데 6초 이상 있다가 같은 길의 아직 안 밟은 구간에 들어설 때만 — 길 따라 쭉 걸으면 처음 한 번
		const bool bEnter = OnRoad != NAME_None && PrevRoad == NAME_None;
		if (bEnter && OffT >= 6.f && EchoT < 0.f && !Echoed.Contains(OnRoad))
		{
			Echoed.Add(OnRoad); Echo(); UE_LOG(LogAsa, Display, TEXT("[asa] 같은 길 %s"), *OnRoad.ToString());
		}
		OffT = OnRoad == NAME_None ? OffT + Dt : 0.f;
		PrevRoad = OnRoad;
		if (EchoT >= 0.f)
		{
			EchoT += Dt;
			Want = EchoT < EchoHold ? 1.f : FMath::Clamp(1.f - (EchoT - EchoHold) / EchoFade, 0.f, 1.f);
			Rate = EchoT < EchoHold ? 1.f : 10.f;                 // 풀리는 건 Want 가 이미 천천히 내려감
			if (EchoT > EchoHold + EchoFade) EchoT = -1.f;
		}
	}
	W = FMath::FInterpConstantTo(W, Want, Dt, Rate);
	if (UAsaBody* B = C->FindComponentByClass<UAsaBody>())
	{
		// 0 이면 풂. W 가 오르면 달리기 속도 → 그녀 걸음 쪽으로 내려옴
		const float Her = C->WalkSpeed * HerRatio;
		B->SetPaceCap(W > 0.01f ? FMath::Lerp(C->RunSpeed, Her, FMath::SmoothStep(0.f, 1.f, W)) : 0.f);
	}
}
