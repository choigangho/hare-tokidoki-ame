#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "AsaPace.generated.h"

class AAsaFigure;

/** 발 디딤 이벤트 — 맥의 재질별 발소리 시스템(F_footstep)이 구독.
 *  Who = 플레이어(AAsaCharacter) 또는 인형(AAsaFigure, 태그 shiori 등), Ground = 발 밑 바닥(PhysMaterial·컴포넌트·태그로 재질 판단), Speed = cm/s.
 *  예: FAsaSteps::OnStep.AddUObject(this, &UMyFootsteps::Play); */
DECLARE_MULTICAST_DELEGATE_ThreeParams(FAsaStepEvent, AActor* /*Who*/, const FHitResult& /*Ground*/, float /*Speed*/);
struct FAsaSteps
{
	static FAsaStepEvent OnStep;
};

/**
 * 걸음 맞추기(연출 D1_pace) + 발 디딤(D3_steps 훅). 플레이어에 붙음.
 * - 2026: 시오리가 3 m 안에 있으면 최고 속도를 그녀 걸음(걷기의 약 88 %)으로 묶음 — 달리기도 막힘. 안내 글 없음.
 *   묶을 땐 1초에 걸쳐 서서히, 풀 땐 1.5초.
 * - 2036: 2026 에 같이 걸은 길(Story/pace_paths.json: 3장 길을 구간별로 + X1 육교 + SANDO 돌계단)에 처음 들어서면
 *   4초 같은 묶음 → 3초에 걸쳐 풀림. 다른 데 6초 이상 있다가 아직 안 밟은 구간에 들어설 때만(길 따라 쭉 걸으면 처음 한 번).
 * - 발 디딤: 플레이어는 걸음 흔들림(Bob) 바닥마다, 인형은 다리 흔들기 끝마다 FAsaSteps::OnStep.
 */
UCLASS()
class UAsaPace : public UActorComponent
{
	GENERATED_BODY()
public:
	UAsaPace();
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	void SetEra(int32 InEra);
	/** 지금 자리에서 바로 '같은 길' 묶음(장면표에서 직접 부를 때). */
	void Echo(float HoldSec = 4.f, float FadeSec = 3.f) { EchoT = 0.f; EchoHold = HoldSec; EchoFade = FadeSec; }
	/** 0 = 안 묶임, 1 = 그녀 걸음으로 묶임 */
	float GetPaceWeight() const { return W; }

	float HerRatio = 0.88f;      // 그녀 걸음 = 플레이어 걷기 × 이 값(10~15 % 느림)
	float NearR = 300.f;         // 이 안이면 '옆'(cm, 평면)
	float RoadR = 250.f;         // 같은 길 판정 폭(cm)

private:
	struct FRoad { FName Id; TArray<FVector> Pts; };
	void LoadRoads();
	void FireStep(AActor* Who, const FVector& At, float Speed);

	int32 Era = 2026;
	TArray<FRoad> Roads; bool bRoadsLoaded = false;
	TSet<FName> Echoed;
	FName OnRoad, PrevRoad; float ScanT = 0.f, OffT = 1e3f;
	float EchoT = -1.f, EchoHold = 4.f, EchoFade = 3.f;
	float W = 0.f;
	float LastBob = 0.f;
	TMap<TWeakObjectPtr<AActor>, float> LastCos;
};
