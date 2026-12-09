#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "Animation/AnimInstance.h"
#include "AsaSkin.generated.h"

class USkeletalMeshComponent;

/**
 * 인물 진짜 몸(VRoid → VRM4U 로 가져온 스켈레탈 메시)을 도형 인형에 입힘.
 * 에셋이 없으면 아무것도 안 함(도형 그대로) → 에셋만 넣으면 코드 안 바꾸고 바뀜.
 *   메시:  /Game/Chars/<id>/SK_<id>      (id = 인형 이름표: shiori, soma, takano ...)
 *   애니:  /Game/Chars/ABP_Figure        (UAsaFigureAnim 을 부모로 만든 애니 블루프린트, 모든 인물 공용)
 *   동작:  /Game/Anim/Acts/AM_<동작 이름>  (있으면 AsaActing 이 틂, 없으면 손·팔만 도형 동작)
 * 도형 몸은 숨기되 우산·손 소품(AsaActing)은 그대로 둠. 가슴 카메라는 가슴 뼈에 붙임.
 * 걸음 위치·방향·속도는 지금처럼 감독·AsaFigure 가 정하고, 이 부품은 겉만 바꿈.
 */
UCLASS()
class UAsaSkin : public UActorComponent
{
	GENERATED_BODY()
public:
	UAsaSkin();
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** VRoid 뼈 이름(VRM4U 가 원래 이름을 유지). 다른 모델이면 여기만. */
	FName ChestBone = TEXT("J_Bip_C_UpperChest");
	FName HandBoneR = TEXT("J_Bip_R_Hand");
	/** VRM4U 로 가져온 메시는 보통 +Y 를 봄 → -90 으로 돌려 +X(인형 앞)에 맞춤. 맥에서 확인. */
	float MeshYaw = -90.f;
	bool IsSkinned() const { return Mesh != nullptr; }
	USkeletalMeshComponent* GetMesh() const { return Mesh; }

private:
	void TryApply();
	bool bTried = false;
	UPROPERTY() USkeletalMeshComponent* Mesh = nullptr;
};

/** ABP_Figure 의 부모. 그래프에서 Speed 로 서기/걷기/뛰기(블렌드 스페이스), bUmbrella 로 윗몸 우산 들기 층. */
UCLASS()
class UAsaFigureAnim : public UAnimInstance
{
	GENERATED_BODY()
public:
	UPROPERTY(BlueprintReadOnly, Category = "Asa") float Speed = 0.f;          // cm/s
	UPROPERTY(BlueprintReadOnly, Category = "Asa") bool bUmbrella = false;
	UPROPERTY(BlueprintReadOnly, Category = "Asa") bool bActing = false;        // 동작(AsaActing) 중 — 걸음 층을 약하게
	UPROPERTY(BlueprintReadOnly, Category = "Asa") FName Act;                   // 지금 동작 이름
	UPROPERTY(BlueprintReadOnly, Category = "Asa") bool bCompanion = false;     // 옆에 붙어 걷는 중(손잡기·우산 같이)
	virtual void NativeUpdateAnimation(float Dt) override;
};
