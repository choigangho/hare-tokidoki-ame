#include "AsaSound.h"
#include "AsaPace.h"
#include "AsaDirector.h"
#include "AsaFigure.h"
#include "AsaHands.h"
#include "AsaLog.h"
#include "Sound/SoundWave.h"
#include "Components/AudioComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Components/PrimitiveComponent.h"
#include "Materials/MaterialInterface.h"
#include "EngineUtils.h"
#include "Engine/World.h"
#include "GameFramework/Pawn.h"

UAsaSound::UAsaSound() { PrimaryComponentTick.bCanEverTick = true; }

USoundWave* UAsaSound::Wave(const FString& Path)
{
	if (USoundWave** W = Cache.Find(Path)) return *W;
	USoundWave* W = LoadObject<USoundWave>(nullptr, *Path, nullptr, LOAD_NoWarn | LOAD_Quiet);
	Cache.Add(Path, W); return W;
}

void UAsaSound::BeginPlay()
{
	Super::BeginPlay();
	for (const TCHAR* S : { TEXT("concrete"), TEXT("wood"), TEXT("gravel"), TEXT("grass"), TEXT("metal"), TEXT("water"), TEXT("tile") })
	{
		TArray<USoundWave*>& A = Steps.Add(S);
		for (int32 i = 0; i < 20; ++i)
		{
			USoundWave* W = Wave(FString::Printf(TEXT("/Game/Audio/Steps/%s_%d.%s_%d"), S, i, S, i));
			if (!W) break; A.Add(W);
		}
	}
	auto Loop = [this](const TCHAR* N) -> UAudioComponent*
	{
		USoundWave* W = Wave(FString::Printf(TEXT("/Game/Audio/Fx/%s.%s"), N, N));
		if (!W) return nullptr;
		W->bLooping = true;
		UAudioComponent* C = UGameplayStatics::CreateSound2D(this, W, 0.f, 1.f, 0.f, nullptr, true, false);
		if (C) { C->bAutoDestroy = false; C->Play(); }
		return C;
	};
	RainLight = Loop(TEXT("rain_light")); RainHeavy = Loop(TEXT("rain_heavy")); RainRoof = Loop(TEXT("rain_roof")); RainUmb = Loop(TEXT("rain_umbrella"));
	StepH = FAsaSteps::OnStep.AddUObject(this, &UAsaSound::OnStep);
	int32 N = 0; for (auto& KV : Steps) N += KV.Value.Num();
	UE_LOG(LogAsa, Display, TEXT("[asa] 소리: 발소리 %d, 비 %d/%d"), N, RainLight && RainHeavy, RainRoof && RainUmb);
}

void UAsaSound::EndPlay(const EEndPlayReason::Type R)
{
	FAsaSteps::OnStep.Remove(StepH);
	Super::EndPlay(R);
}

FName UAsaSound::Surface(const FHitResult& H) const
{
	FString N;
	if (UPrimitiveComponent* C = H.GetComponent())
	{
		int32 Sec = 0;
		if (UMaterialInterface* M = C->GetMaterialFromCollisionFaceIndex(H.FaceIndex, Sec)) N = M->GetName();
		if (N.IsEmpty() && C->GetOwner()) N = C->GetOwner()->GetName();
	}
	N = N.ToLower();
	auto Has = [&N](std::initializer_list<const TCHAR*> K) { for (const TCHAR* k : K) if (N.Contains(k)) return true; return false; };
	if (Has({ TEXT("wood"), TEXT("plank"), TEXT("tatami") })) return TEXT("wood");
	if (Has({ TEXT("gravel"), TEXT("roji"), TEXT("dirt"), TEXT("leaves") })) return TEXT("gravel");
	if (Has({ TEXT("grass"), TEXT("moss"), TEXT("forest"), TEXT("t_ground") })) return TEXT("grass");
	if (Has({ TEXT("metal"), TEXT("steel"), TEXT("grating"), TEXT("paint") })) return TEXT("metal");
	if (Has({ TEXT("tile") })) return TEXT("tile");
	return TEXT("concrete");
}

void UAsaSound::OnStep(AActor* Who, const FHitResult& Ground, float Speed)
{
	if (!Who || Who->GetWorld() != GetWorld()) return;
	TActorIterator<AAsaDirector> DIt(GetWorld()); AAsaDirector* D = DIt ? *DIt : nullptr;
	const bool bPlayer = Who == GetOwner();
	const bool bShiori = Who->ActorHasTag(TEXT("shiori"));
	if (!bPlayer && !bShiori) return;
	if (bShiori && D && D->CurEra >= 2030) return;                   // 2036: 그녀 발소리 없음(연출 D3)
	FName S = Surface(Ground);
	const float Wet = D ? D->GetRain() : 0.f;
	if (Wet > 0.3f && S == TEXT("concrete") && FMath::FRand() < 0.35f) S = TEXT("water");   // 비 오면 가끔 물 밟는 소리
	TArray<USoundWave*>* A = Steps.Find(S);
	if (!A || !A->Num()) A = Steps.Find(TEXT("concrete"));
	if (!A || !A->Num()) return;
	int32 i = FMath::RandRange(0, A->Num() - 1); if (A->Num() > 1 && i == LastStep) i = (i + 1) % A->Num(); LastStep = i;
	const float Sp = FMath::Clamp(Speed / 300.f, 0.4f, 1.3f);
	const float Vol = (bPlayer ? 0.55f : 0.38f) * Sp;
	const float Pitch = (bShiori ? 1.16f : 1.f) * FMath::FRandRange(0.94f, 1.06f);   // 시오리: 같은 묶음을 2.5반음 위로
	UGameplayStatics::PlaySoundAtLocation(this, (*A)[i], Ground.ImpactPoint, Vol, Pitch);
}

void UAsaSound::PlayFx(FName Name, float Vol, const FVector* At)
{
	USoundWave* W = Wave(FString::Printf(TEXT("/Game/Audio/Fx/%s.%s"), *Name.ToString(), *Name.ToString()));
	if (!W) return;
	if (At) UGameplayStatics::PlaySoundAtLocation(this, W, *At, Vol); else UGameplayStatics::PlaySound2D(this, W, Vol);
}

void UAsaSound::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* Fn)
{
	Super::TickComponent(Dt, TickType, Fn);
	TActorIterator<AAsaDirector> DIt(GetWorld()); AAsaDirector* D = DIt ? *DIt : nullptr;
	const float Rain = D ? D->GetRain() : 0.f;
	// 머리 위 지붕·처마(실내 세트·아케이드 밑)면 빗소리를 낮춤 — 0.3초마다 위로 선 하나
	CoverT -= Dt;
	if (CoverT <= 0.f && GetOwner())
	{
		CoverT = 0.3f;
		FHitResult H; FCollisionQueryParams Q(TEXT("AsaRoof"), false, GetOwner());
		const FVector P = GetOwner()->GetActorLocation();
		const bool bHit = GetWorld()->LineTraceSingleByChannel(H, P + FVector(0, 0, 60), P + FVector(0, 0, 1500), ECC_Visibility, Q);
		Cover = bHit ? 1.f : 0.f;
	}
	UAsaHands* Hd = GetOwner() ? GetOwner()->FindComponentByClass<UAsaHands>() : nullptr;
	const bool bUmb = Hd && Hd->GetPose() == TEXT("umbrella");
	UmbA = FMath::FInterpTo(UmbA, (bUmb && Cover < 0.5f) ? 1.f : 0.f, Dt, 3.f);
	static float CoverS = 0.f; CoverS = FMath::FInterpTo(CoverS, Cover, Dt, 2.f);
	// 비 세기 0~0.5 는 약한 비, 0.5 넘으면 센 비가 올라옴. 지붕 밑이면 바깥 비는 줄고 처마·지붕 두드리는 소리가 남
	const float Out = FMath::Lerp(1.f, 0.35f, CoverS);
	const float Hv = FMath::SmoothStep(0.35f, 0.9f, Rain);
	if (RainLight) RainLight->SetVolumeMultiplier(FMath::Max(0.001f, FMath::Min(Rain * 2.f, 1.f) * (1.f - 0.6f * Hv) * Out * 0.9f));
	if (RainHeavy) RainHeavy->SetVolumeMultiplier(FMath::Max(0.001f, Hv * Out));
	if (RainRoof) RainRoof->SetVolumeMultiplier(FMath::Max(0.001f, Rain * CoverS * 0.8f));
	if (RainUmb) RainUmb->SetVolumeMultiplier(FMath::Max(0.001f, Rain * UmbA * 0.7f));
}
