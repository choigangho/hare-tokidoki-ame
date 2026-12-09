#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "AsaActing.generated.h"

class AAsaFigure;
class UStaticMeshComponent;
class UPointLightComponent;
class USceneComponent;

/** 인물 한 자세(도형 인형 기준). 팔·다리 피벗 회전, 몸 기울기·높이, 우산. */
struct FAsaFigPose
{
	FRotator ArmL = FRotator::ZeroRotator, ArmR = FRotator::ZeroRotator;   // 어깨 피벗(앞으로 들기 = Pitch +, 오른팔 바깥 = Roll +)
	float LegL = 0.f, LegR = 0.f;                                            // 엉덩이 피벗 Pitch(앞으로 = +)
	float Pitch = 0.f, Roll = 0.f, Yaw = 0.f;                                // 몸 기울기(앞으로 숙임 = Pitch +), 몸 돌리기
	float Drop = 0.f, Fwd = 0.f;                                             // 몸 높이(cm, 아래 = -), 앞뒤 밀기
	float UmbTilt = 0.f;                                                     // 우산 기울기(Roll, 플레이어 쪽 = -)
	uint32 Props = 0;                                                        // 손에 든 것(EAsaProp 비트)
	static FAsaFigPose Lerp(const FAsaFigPose& A, const FAsaFigPose& B, float T);
};

/** 손에 드는 소품(도형 자리표시). 진짜 메시가 생기면 BuildProps 만 바꿈. */
enum EAsaProp : uint32
{
	PROP_CAM     = 1 << 0,   // 필름 카메라(오른손) — 이때 가슴 카메라는 숨김
	PROP_NOTE    = 1 << 1,   // 노트(왼손)
	PROP_PENCIL  = 1 << 2,   // 짧은 연필(오른손)
	PROP_TOWEL   = 1 << 3,   // 수건(왼손)
	PROP_LANTERN = 1 << 4,   // 랜턴 + 불빛(오른손)
	PROP_FILM    = 1 << 5,   // 필름 통(오른손)
	PROP_PHONE   = 1 << 6,   // 휴대폰(왼손)
	PROP_CARD    = 1 << 7,   // 약속 카드(왼손)
	PROP_KEY     = 1 << 8,   // 열쇠(오른손)
};

/** 어느 부위를 덮어쓸지(나머지는 원래 걸음 흔들기 그대로). */
enum EAsaMask : uint8 { MASK_ARMS = 1, MASK_LEGS = 2, MASK_BODY = 4, MASK_ALL = 7 };

/** 흔들기(손 흔들기·우산 돌리기·웃음 등) */
struct FAsaOsc
{
	uint8 Ch = 0;            // 0 오른팔 Roll, 1 오른팔 Pitch, 2 왼팔 Pitch, 3 몸 Pitch, 4 우산 돌리기(도/초), 5 우산 Roll, 6 왼팔 Roll, 7 오른다리 Pitch
	float Amp = 0.f, Hz = 1.f, T0 = 0.f, T1 = 1e9f;
};

struct FAsaActDef
{
	TArray<TPair<float, FAsaFigPose>> Keys;
	TArray<FAsaOsc> Osc;
	uint8 Mask = MASK_ARMS;
	bool bLoop = false;      // 마지막 키 뒤엔 그 자세로 머묾(멈출 때까지)
	int32 Umbrella = 0;      // +1 펴면서 시작(펼침 애니) · -1 접으며 끝 · 2 그냥 켬
	FName Next;              // 끝나면 이어서 할 동작(예: 카드 쓰고 다시 앉아 있기)
	float Len() const { return Keys.Num() ? Keys.Last().Key : 0.f; }
};

/** 플레이어 옆에 붙어 걷기(우산 같이 쓰기·손가락 잡기·손목 끌기·입맞춤). */
struct FAsaCompanion
{
	bool bOn = false;
	float Side = 1.f;        // +1 플레이어 오른쪽, -1 왼쪽, 0 앞
	float Dist = 45.f;       // 옆으로(cm) — Side 0 이면 앞으로 떨어진 거리
	bool bFacePlayer = false;
};

/**
 * 인물(AAsaFigure)에 붙는 동작 부품. 감독이 {"t":"act","id":"shiori","anim":"sit_window"} 로 부름.
 * - 지금은 도형 인형의 팔·다리·몸을 절차적으로 움직임(걸음 흔들기 위에 덮어씀).
 * - 나중에 스켈레탈 인형이 들어오면: 주인 액터에 USkeletalMeshComponent 가 있고
 *   /Game/Anim/Acts/AM_<동작 이름> 몽타주가 있으면 그걸 틀어 줌(이름만 맞추면 코드 안 바꿈).
 * 인형 Tick(걸음) 뒤에 돌도록 TG_PostUpdateWork.
 */
UCLASS()
class UAsaActing : public UActorComponent
{
	GENERATED_BODY()
public:
	UAsaActing();
	virtual void BeginPlay() override;
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** 동작 시작. 모르는 이름이면 false(로그만). */
	bool Play(FName Anim);
	/** 지금 동작을 부드럽게 멈춤(자세 → 원래 걸음). */
	void Stop(float BlendOut = 0.35f);
	/** 한 번 하는 동작이 아직 도는 중? (반복 동작은 늘 false) */
	bool IsBusy() const;
	FName Current() const { return Cur; }

	void SetCompanion(const FAsaCompanion& C) { Comp = C; if (!C.bOn) CompBlend = 0.f; }
	const FAsaCompanion& GetCompanion() const { return Comp; }

	static const FAsaActDef* FindAct(FName Name);
	static void ListActs(TArray<FName>& Out);

private:
	AAsaFigure* Fig() const;
	void EnsureRig();
	void BuildProps();
	void ApplyPrimitive(float Dt);
	bool TryMontage(FName Anim);
	void UpdateCompanion(float Dt);

	FName Cur;
	float T = 0.f, W = 0.f, WTarget = 0.f, WSpeed = 4.f;
	bool bMontage = false;
	FAsaCompanion Comp; float CompBlend = 0.f; float CompYaw = 0.f; FVector CompPos = FVector::ZeroVector; bool bCompInit = false;
	float UmbSpin = 0.f, UmbOpen = 1.f;
	float IdleT = 0.f, IdleW = 0.f, IdlePhase = FMath::FRand() * 6.28f;   // 서 있을 때 무게 옮기기

	// 인형 부품(찾아 둠)
	UPROPERTY() USceneComponent* ArmLPv = nullptr;
	UPROPERTY() USceneComponent* ArmRPv = nullptr;
	UPROPERTY() USceneComponent* LegLPv = nullptr;
	UPROPERTY() USceneComponent* LegRPv = nullptr;
	UPROPERTY() UStaticMeshComponent* ChestCam = nullptr;
	UPROPERTY() TMap<uint32, UStaticMeshComponent*> PropMesh;
	UPROPERTY() UPointLightComponent* LanternLight = nullptr;
	bool bRig = false;
};
