#pragma once
#include "CoreMinimal.h"
#include "Components/SceneComponent.h"
#include "AsaHands.generated.h"

class UStaticMeshComponent;
class UPointLightComponent;
class UMaterialInstanceDynamic;

/** 한쪽 손 자세(카메라 기준 cm: X 앞, Y 오른쪽, Z 위). 손목 피벗에서 아래팔은 -X 로 뻗음. */
struct FAsaArmPose
{
	bool bShow = false;
	FVector Loc = FVector::ZeroVector;
	FRotator Rot = FRotator::ZeroRotator;   // Pitch + = 손끝이 위로(아래팔은 아래 뒤로)
	bool bFlat = false;                       // 편 손(벽·유리·손바닥) / 주먹(쥐기)
};

struct FAsaHandsPose
{
	FAsaArmPose L, R;
	uint32 Props = 0;
	uint8 Wobble = 0;      // 1 손목 문지르기, 2 손 떨림(벽 앞에서 멈춤)
};

/**
 * 1인칭 손·교복 소매(세키네). 카메라에 붙음. 감독이 {"t":"hands","pose":"umbrella"} 로 부름.
 * 자세가 바뀌면 손을 화면 아래로 내렸다가 새 자세로 올림(0.25초씩) — 소품이 뚝 바뀌는 걸 감춤.
 * 2026 = 흰 셔츠 소매 걷어 올림, 2036 = 어두운 코트 소매(SetSleeve).
 * 사진(노트 카메라 캡처)에는 안 찍히게 캐릭터 Capture 에서 숨김.
 * 지금은 도형 자리표시. 나중에 1인칭 팔 스켈레탈(언리얼 1인칭 템플릿 팔 등)로 바꾸면 Build 만 바꿈.
 */
UCLASS()
class UAsaHands : public USceneComponent
{
	GENERATED_BODY()
public:
	UAsaHands();
	virtual void BeginPlay() override;
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** 자세 이름: none, umbrella, bag_head, camera, camera_low, phone, phone_low, notebook, lantern, wrist_held, rub_wrist,
	 *  palm_wall, palm_wall_stop, hold_fingers, pocket, key, card, cans. Sec > 0 이면 그만큼 뒤 none 으로. */
	bool SetPose(FName Pose, float Sec = 0.f);
	FName GetPose() const { return Target; }
	/** "shirt"(2026) / "coat"(2036) */
	void SetSleeve(FName Kind);
	/** 우산 색(2036 검정, 2026 시오리 비닐우산은 플레이어가 안 듦) */
	void SetUmbrellaColor(FLinearColor C);

	static const FAsaHandsPose* FindPose(FName Name);

private:
	void Build();
	UStaticMeshComponent* Mk(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot = FRotator::ZeroRotator);
	void ApplySide(bool bRight, const FAsaArmPose& P, float Dt, bool bSnap);

	FName Cur = TEXT("none"), Target = TEXT("none");
	float W = 0.f, AutoOffT = 0.f, Clock = 0.f;
	bool bBuilt = false;

	UPROPERTY() USceneComponent* RigL = nullptr;
	UPROPERTY() USceneComponent* RigR = nullptr;
	UPROPERTY() USceneComponent* WristL = nullptr;
	UPROPERTY() USceneComponent* WristR = nullptr;
	UPROPERTY() TArray<UStaticMeshComponent*> SleeveL;
	UPROPERTY() TArray<UStaticMeshComponent*> SleeveR;
	UPROPERTY() UStaticMeshComponent* HandL = nullptr;
	UPROPERTY() UStaticMeshComponent* HandR = nullptr;
	UPROPERTY() TMap<uint32, USceneComponent*> Props;
	UPROPERTY() UPointLightComponent* Lamp = nullptr;
	UPROPERTY() TArray<UMaterialInstanceDynamic*> SleeveMats;
	UPROPERTY() TArray<UMaterialInstanceDynamic*> UmbMats;
	UPROPERTY() TArray<UPrimitiveComponent*> AllPrims;
	bool bCoat = false;
};
