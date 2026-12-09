#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "AsaCharacter.generated.h"

class UCameraComponent;
class USceneCaptureComponent2D;
class UTextureRenderTarget2D;

/** 세키네(플레이어): 1인칭. 키는 매 프레임 직접 읽음(입력 에셋 없이). */
UCLASS()
class AAsaCharacter : public ACharacter
{
	GENERATED_BODY()
public:
	AAsaCharacter();
	virtual void BeginPlay() override;
	virtual void Tick(float Dt) override;

	UPROPERTY(VisibleAnywhere) UCameraComponent* Cam;
	UPROPERTY(VisibleAnywhere) USceneCaptureComponent2D* Capture;

	bool bLockMove = false;      // 여는 장면 등: 둘러보기만
	bool bFrozen = false;        // 암전·카드 중: 아무것도 못 함
	bool bAuto = false;          // 시험용 자동 걷기
	bool bHasAutoTarget = false;
	FVector AutoTarget = FVector::ZeroVector;
	bool bRunning = false;
	float WalkSpeed = 210.f, RunSpeed = 520.f;
	float Bob = 0.f;
	float ShakeAmt = 0.f;
	// 턱오르기: 앞이 막혔고 위에 디딜 곳(0.5~1.25 m)이 있으면 손 짚고 올라감(사다리·높은 턱·길 이음매)
	float MantleT = -1.f; FVector MantleFrom, MantleTo;
	float BlockedT = 0.f;
	bool TryMantle(const FVector& Dir);
	// 1인칭 손(끝 장 기억 장면: 교복 소매 + 손이 문손잡이로 뻗음)
	UPROPERTY() class UStaticMeshComponent* Sleeve = nullptr;
	UPROPERTY() class UStaticMeshComponent* Cuff = nullptr;
	UPROPERTY() class UStaticMeshComponent* Hand = nullptr;
	float HandT = 0.f, HandTo = 0.f;
	void ShowHand(bool bOn) { HandTo = bOn ? 1.f : 0.f; }

	/** 지금 카메라로 한 장 찍어 렌더 타깃으로 돌려줌(끝 장면 현상에 씀). */
	UTextureRenderTarget2D* TakePhoto(int32 W, int32 H);
	FVector EyeLoc() const;
	FVector EyeDir() const;
};
