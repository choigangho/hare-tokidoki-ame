#include "AsaActs.h"
#include "AsaActing.h"
#include "AsaBody.h"
#include "AsaCharacter.h"
#include "AsaDoor.h"
#include "AsaFigure.h"
#include "AsaHands.h"
#include "AsaLog.h"
#include "AsaPace.h"
#include "Camera/CameraComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "Kismet/GameplayStatics.h"

namespace
{
	FString S(const TSharedPtr<FJsonObject>& O, const TCHAR* K, const FString& Def = FString()) { FString V; return O->TryGetStringField(K, V) ? V : Def; }
	double N(const TSharedPtr<FJsonObject>& O, const TCHAR* K, double Def) { double V; return O->TryGetNumberField(K, V) ? V : Def; }
	bool B(const TSharedPtr<FJsonObject>& O, const TCHAR* K, bool Def) { bool V; return O->TryGetBoolField(K, V) ? V : Def; }
	bool V3(const TSharedPtr<FJsonObject>& O, const TCHAR* K, FVector& Out)
	{
		const TArray<TSharedPtr<FJsonValue>>* A;
		if (!O->TryGetArrayField(K, A) || A->Num() < 3) return false;
		Out = FVector((*A)[0]->AsNumber(), (*A)[1]->AsNumber(), (*A)[2]->AsNumber());
		return true;
	}
	AAsaCharacter* Player(UWorld* W) { return Cast<AAsaCharacter>(UGameplayStatics::GetPlayerPawn(W, 0)); }
}

AAsaFigure* AsaActs::FindFigure(UWorld* W, const FString& Id)
{
	const FName T(*Id);
	for (TActorIterator<AAsaFigure> It(W); It; ++It) if (It->ActorHasTag(T)) return *It;
	return nullptr;
}

UAsaActing* AsaActs::Acting(AAsaFigure* F)
{
	if (!F) return nullptr;
	if (UAsaActing* A = F->FindComponentByClass<UAsaActing>()) return A;
	UAsaActing* A = NewObject<UAsaActing>(F, TEXT("Acting"));
	A->RegisterComponent();
	return A;
}

UAsaHands* AsaActs::Hands(UWorld* W)
{
	AAsaCharacter* P = Player(W);
	if (!P) return nullptr;
	if (UAsaHands* H = P->FindComponentByClass<UAsaHands>()) return H;
	UAsaHands* H = NewObject<UAsaHands>(P, TEXT("Hands"));
	H->SetupAttachment(P->Cam);
	H->RegisterComponent();
	return H;
}

UAsaBody* AsaActs::Body(UWorld* W)
{
	AAsaCharacter* P = Player(W);
	if (!P) return nullptr;
	if (UAsaBody* B = P->FindComponentByClass<UAsaBody>()) return B;
	UAsaBody* B = NewObject<UAsaBody>(P, TEXT("Body"));
	B->RegisterComponent();
	return B;
}

UAsaPace* AsaActs::Pace(UWorld* W)
{
	AAsaCharacter* P = Player(W);
	if (!P) return nullptr;
	if (UAsaPace* X = P->FindComponentByClass<UAsaPace>()) return X;
	UAsaPace* X = NewObject<UAsaPace>(P, TEXT("Pace"));
	X->RegisterComponent();
	return X;
}

void AsaActs::OnChapter(UWorld* W, int32 Era)
{
	Body(W);                                                   // 자동 웅크리기·틈은 처음부터 켬
	if (UAsaPace* X = Pace(W)) X->SetEra(Era);                 // 걸음 맞추기(2026 시오리 옆 / 2036 같은 길) + 발 디딤
	if (UAsaHands* H = Hands(W))
	{
		H->SetSleeve(Era >= 2036 ? TEXT("coat") : TEXT("shirt"));
		H->SetUmbrellaColor(FLinearColor(0.05f, 0.05f, 0.06f));
		H->SetPose(TEXT("none"));
	}
	if (UAsaBody* B = Body(W)) { B->SetSpeedCap(0.f); B->SetStopNear(FVector::ZeroVector, 0.f); if (B->IsSitting()) B->StandUp(); }
	for (TActorIterator<AAsaFigure> It(W); It; ++It)
		if (UAsaActing* A = It->FindComponentByClass<UAsaActing>()) { A->Stop(0.1f); A->SetCompanion(FAsaCompanion()); }
}

void AsaActs::OnCameraRaise(UWorld* W, float A)
{
	if (UAsaBody* B = Body(W)) B->SetCameraRaise(A);
	if (UAsaHands* H = Hands(W)) H->SetCameraRaise(A);
}

bool AsaActs::HandleStep(UWorld* W, const TSharedPtr<FJsonObject>& Step, float StepT, float Dt, bool& bDone)
{
	if (!W || !Step.IsValid()) return false;
	const FString T = S(Step, TEXT("t"));
	const bool bFirst = StepT <= Dt + KINDA_SMALL_NUMBER;
	if (T == TEXT("act") || T == TEXT("companion") || T == TEXT("hands") || T == TEXT("body") || T == TEXT("door")) { Body(W); Pace(W); }   // 몸·걸음 부품은 처음 한 번 붙음

	if (T == TEXT("act"))
	{
		UAsaActing* A = Acting(FindFigure(W, S(Step, TEXT("id"), TEXT("shiori"))));
		if (!A) { bDone = true; return true; }
		const FString Anim = S(Step, TEXT("anim"));
		if (bFirst)
		{
			if (B(Step, TEXT("stop"), false) || Anim.IsEmpty()) A->Stop();
			else A->Play(FName(*Anim));
			if (Anim == TEXT("kiss"))                         // 한 걸음 다가와 짧게 — 흔들림·소리·암전 없음
			{
				FAsaCompanion C; C.bOn = true; C.Side = 0.f; C.Dist = 34.f; C.bFacePlayer = true; A->SetCompanion(C);
			}
		}
		if (Anim == TEXT("kiss"))
		{
			if (StepT > 1.05f) { FAsaCompanion C = A->GetCompanion(); C.Dist = 85.f; A->SetCompanion(C); }
			bDone = StepT > 1.5f;
			return true;
		}
		bDone = !B(Step, TEXT("wait"), false) || !A->IsBusy();
		return true;
	}
	if (T == TEXT("companion"))
	{
		if (UAsaActing* A = Acting(FindFigure(W, S(Step, TEXT("id"), TEXT("shiori")))))
		{
			FAsaCompanion C;
			C.bOn = B(Step, TEXT("on"), true);
			const FString Side = S(Step, TEXT("side"), TEXT("right"));
			C.Side = Side == TEXT("left") ? -1.f : Side == TEXT("front") ? 0.f : 1.f;
			C.Dist = N(Step, TEXT("dist"), C.Side == 0.f ? 70.0 : 45.0);
			C.bFacePlayer = B(Step, TEXT("face_player"), false);
			A->SetCompanion(C);
		}
		bDone = true;
		return true;
	}
	if (T == TEXT("hands"))
	{
		if (UAsaHands* H = Hands(W))
		{
			const FString Act = S(Step, TEXT("act"));
			if (!Act.IsEmpty())
			{
				if (bFirst) H->PlayAction(FName(*Act));
				bDone = !B(Step, TEXT("wait"), false) || (!bFirst && !H->IsActing());
				return true;
			}
			if (bFirst)
			{
				const FString Sl = S(Step, TEXT("sleeve"));
				if (!Sl.IsEmpty()) H->SetSleeve(FName(*Sl));
				H->SetPose(FName(*S(Step, TEXT("pose"), TEXT("none"))), N(Step, TEXT("sec"), 0.0));
			}
		}
		bDone = !B(Step, TEXT("wait"), false) || StepT >= N(Step, TEXT("sec"), 0.0);
		return true;
	}
	if (T == TEXT("body"))
	{
		UAsaBody* Bd = Body(W);
		const FString Do = S(Step, TEXT("do"));
		if (Bd && bFirst)
		{
			FVector At = FVector::ZeroVector, Face = FVector::ZeroVector;
			const bool bAt = V3(Step, TEXT("at"), At); V3(Step, TEXT("face"), Face);
			if (Do == TEXT("sit") && bAt) Bd->SitAt(At, Face.IsZero() ? At + FVector(100, 0, 0) : Face, N(Step, TEXT("eye"), 78.0), N(Step, TEXT("min"), 1.5));
			else if (Do == TEXT("stand")) Bd->StandUp();
			else if (Do == TEXT("slip")) Bd->Slip();
			else if (Do == TEXT("nod")) Bd->Nod(N(Step, TEXT("deg"), 12.0));
			else if (Do == TEXT("cap")) Bd->SetSpeedCap(N(Step, TEXT("speed"), 0.0));
			else if (Do == TEXT("stop_near") && bAt) Bd->SetStopNear(At, N(Step, TEXT("r"), 150.0), N(Step, TEXT("ramp"), 600.0));
			else if (Do == TEXT("free")) { Bd->SetSpeedCap(0.f); Bd->SetStopNear(FVector::ZeroVector, 0.f); }
			else if (Do == TEXT("pace_echo")) { if (UAsaPace* X = Pace(W)) X->Echo(N(Step, TEXT("hold"), 4.0), N(Step, TEXT("fade"), 3.0)); }
			else if (Do == TEXT("posture")) Bd->SetAutoPosture(B(Step, TEXT("on"), true));
			else UE_LOG(LogAsa, Warning, TEXT("[asa] 모르는 몸 동작 %s"), *Do);
		}
		// 앉기는 "wait":true 면 일어날 때까지 기다림(창틀에 앉아 보기 c2_12 같은 곳)
		if (Do == TEXT("sit") && B(Step, TEXT("wait"), false)) bDone = Bd && !Bd->IsSitting();
		else if (Do == TEXT("slip")) bDone = StepT > 1.9f;
		else bDone = true;
		return true;
	}
	if (T == TEXT("door"))
	{
		const FName Tag(*S(Step, TEXT("tag")));
		for (TActorIterator<AAsaDoor> It(W); It; ++It)
			if (It->DoorTag == Tag || It->ActorHasTag(Tag))
			{
				bool b;
				if (Step->TryGetBoolField(TEXT("locked"), b)) It->SetLocked(b);
				if (Step->TryGetBoolField(TEXT("open"), b)) It->SetOpen(b);
			}
		bDone = true;
		return true;
	}
	return false;
}
