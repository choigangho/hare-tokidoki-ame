#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "AsaBody.generated.h"

class AAsaCharacter;

/**
 * 세키네 몸(1인칭): 캐릭터 Tick 뒤, 이동 계산(CharacterMovement) 앞에 돎.
 * - 자동 웅크리기: 머리 위가 낮으면(暗渠 U1·방공호 등) 저절로 숙이고 눈높이를 천장 밑으로. 버튼 없음.
 * - 좁은 틈: 양옆 벽이 가까우면(ねずみ穴 X4·마당 틈) 몸을 옆으로(캡슐 가늘게) + 화면 살짝 기울임 + 느리게.
 * - 앉기(창틀·돌계단), 미끄러짐(엉덩방아 c3_04), 고개 꾸벅(c3_09), 속도 제한(손잡기), 멈춰 서기(c6_13).
 * 캐릭터 파일은 안 건드리고 공개 멤버(Cam·bLockMove)와 이동 부품만 씀.
 */
UCLASS()
class UAsaBody : public UActorComponent
{
	GENERATED_BODY()
public:
	UAsaBody();
	virtual void BeginPlay() override;
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** 앉기: Seat = 엉덩이 닿는 자리(월드 cm), Face = 볼 곳. EyeAboveSeat 는 앉은 눈높이(약 78). W·S 로 일어남(MinSec 뒤). */
	void SitAt(const FVector& Seat, const FVector& Face, float EyeAboveSeat = 78.f, float MinSec = 1.5f);
	void StandUp();
	bool IsSitting() const { return bSit; }
	/** 엉덩방아: 1.6초 묶고 눈높이 쿵, 다시 일어남. */
	void Slip();
	/** 고개 꾸벅(입력 없이 자동). */
	void Nod(float Deg = 12.f);
	/** 걷기 최고 속도 제한(cm/s). 0 이하 = 풂. */
	void SetSpeedCap(float Cap) { SpeedCap = Cap; }
	/** At 에 가까워질수록 느려져 R 안에선 그쪽으로 못 감(돌아서면 걸을 수 있음). R <= 0 = 풂. */
	void SetStopNear(const FVector& At, float R, float Ramp = 600.f) { StopAt = At; StopR = R; StopRamp = Ramp; }
	/** 자동 웅크리기·틈 끄기(컷신 등). */
	void SetAutoPosture(bool b) { bAutoPosture = b; }

	float EyeStand = 156.f;      // 서 있는 눈높이(캐릭터: 캡슐 반 88 + 카메라 68)

private:
	AAsaCharacter* Ch() const;
	float CeilingAbove(const FVector& FeetAt, float MaxUp) const;
	float GapWidth(const FVector& At, const FVector& Right) const;

	bool bAutoPosture = true;
	float Eye = 156.f;           // 지금 눈높이(발 기준)
	float EyeWant = 156.f;
	bool bNarrow = false; float Roll = 0.f, RollApplied = 0.f;
	float SpeedCap = 0.f;
	FVector StopAt = FVector::ZeroVector; float StopR = 0.f, StopRamp = 600.f;
	// 앉기
	bool bSit = false; FVector SitSeat, SitFace; float SitEye = 78.f, SitT = 0.f, SitMin = 1.5f;
	// 미끄러짐·꾸벅
	float SlipT = -1.f, NodT = -1.f, NodDeg = 12.f, PitchApplied = 0.f;
	bool bLockedByMe = false, bPrevLock = false;
};
