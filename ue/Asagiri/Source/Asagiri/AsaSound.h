#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "AsaSound.generated.h"

class USoundWave; class UAudioComponent;

/** 소리(SOUND_v10.md): 바닥별 발소리(FAsaSteps::OnStep 구독) + 빗소리 고리(약한 비·센 비를 비 세기로 섞음, 우산 위, 지붕 밑은 처마 소리) + 하나짜리 소리.
 *  소리 파일: tools/ue/make_audio.py → live/audio_import.py → /Game/Audio/Steps/<바닥>_<n>, /Game/Audio/Fx/<이름>.
 *  감독이 플레이어에 붙임. */
UCLASS()
class UAsaSound : public UActorComponent
{
	GENERATED_BODY()
public:
	UAsaSound();
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type R) override;
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* Fn) override;
	/** 하나짜리 소리(shutter_film·film_advance 등). At 이 0 이면 2D. */
	void PlayFx(FName Name, float Vol = 1.f, const FVector* At = nullptr);

private:
	void OnStep(AActor* Who, const FHitResult& Ground, float Speed);
	FName Surface(const FHitResult& H) const;
	USoundWave* Wave(const FString& Path);
	TMap<FName, TArray<USoundWave*>> Steps;
	TMap<FString, USoundWave*> Cache;
	UPROPERTY() UAudioComponent* RainLight = nullptr;
	UPROPERTY() UAudioComponent* RainHeavy = nullptr;
	UPROPERTY() UAudioComponent* RainRoof = nullptr;
	UPROPERTY() UAudioComponent* RainUmb = nullptr;
	FDelegateHandle StepH;
	float Cover = 0.f, UmbA = 0.f, CoverT = 0.f;
	int32 LastStep = -1;
};
