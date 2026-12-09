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

	/** 지금 카메라로 한 장 찍어 렌더 타깃으로 돌려줌(끝 장면 현상에 씀). */
	UTextureRenderTarget2D* TakePhoto(int32 W, int32 H);
	FVector EyeLoc() const;
	FVector EyeDir() const;
};
