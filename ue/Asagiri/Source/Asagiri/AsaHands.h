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
	uint8 Wobble = 0;      // 1 손목 문지르기, 2 손 떨림(벽 앞에서 멈춤), 3 엄지로 문자 치기
};

/** 한 번 하는 손동작(집기·내려놓기·문 밀기·열쇠 돌리기 등)의 키 하나. 자세 위에 한쪽 손만 덮어씀. */
struct FAsaHandKey
{
	float T = 0.f;
	FVector Loc = FVector::ZeroVector;
	FRotator Rot = FRotator::ZeroRotator;
	bool bFlat = false;
	bool bProp = false;     // 이 키 구간에 손에 소품(동작마다 하나)이 보임
};

struct FAsaHandAct
{
	bool bRight = true;
	FName Prop;             // key / bottle / tank / sheet / tape / thing / lid (없으면 빈손)
	TArray<FAsaHandKey> Keys;
	float Len() const { return Keys.Num() ? Keys.Last().T : 0.f; }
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

	/** 한 번 하는 손동작: take, place, reach, key_turn, open_box, flip, faucet, pour, tank_invert, clip_print, label.
	 *  자세(SetPose)는 그대로 두고 한쪽 손만 잠깐 덮어씀. 모르는 이름이면 false. */
	bool PlayAction(FName Act);
	bool IsActing() const { return ActName != NAME_None; }
	static const FAsaHandAct* FindAction(FName Name);

	/** 카메라를 눈에 대는 정도 0~1(UI 스레드 카메라 부품이 매 프레임 AsaActs::OnCameraRaise 로 넣음).
	 *  올라가면 내 손·소품은 아래로 비켜 숨고, 2036 우산은 어깨에 걸침(umbrella_shoulder). 0.25초 안 오면 저절로 0. */
	void SetCameraRaise(float A);
	float GetCameraRaise() const { return Raise; }
	/** 노트 펼침·문자 올 때 손 자세를 저절로 바꿀지(기본 켬) */
	bool bAutoPoses = true;

private:
	void Build();
	UStaticMeshComponent* Mk(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot = FRotator::ZeroRotator);
	void ApplySide(bool bRight, const FAsaArmPose& P, float Dt, bool bSnap);
	FName AutoPose();       // 감독 상태(노트·문자)·카메라 들기로 바꿀 자세(없으면 Target)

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
	// 카메라 들기
	float Raise = 0.f, RaiseIn = 0.f, RaiseStamp = -1.f;
	// 한 번 하는 손동작
	FName ActName = NAME_None; float ActT = 0.f;
	UPROPERTY() TMap<FName, USceneComponent*> ActProps;
	// 우산 펴기(자세가 umbrella 로 막 바뀌었을 때)
	float UmbOpen = 1.f;
	UPROPERTY() UStaticMeshComponent* UmbCanopy = nullptr;
	TWeakObjectPtr<class AAsaDirector> Dir;
};
