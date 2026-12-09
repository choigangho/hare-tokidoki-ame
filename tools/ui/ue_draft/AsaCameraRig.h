#pragma once
// 1인칭 필름 카메라(모델 + 두 손 + 동작). 컴파일 전 초안 — 맥 스레드가 Source 로 옮김.
//
// 모델: assets/camera_v10/SM_Cam_*.glb(tools/ui/camera/make_camera.py) → /Game/Camera/SM_Cam_<부품>
// 동작은 전부 코드(곡선) — 애니 에셋 없이 부품을 돌리고 밂. 손은 AsaHands 와 같은 도형 자리표시(나중에 팔 메시로).
//
// 실제 수동 SLR 의 순서를 그대로 흉내 냄:
//   들기(0.42초, 아래→눈으로 호를 그리며) → 접안부가 눈에 닿으며 화면 가장자리가 어두워지고 파인더 화면으로 넘어감
//   → 초점 맞추기(왼손이 초점 링을 돌림, 가운데 분할 원의 위아래가 어긋났다 맞음 0.35초)
//   → 셔터(검지가 단추를 1.2 mm 누름, 미러가 올라가 파인더가 1/15초쯤 까맣게, 몸이 살짝 튐)
//   → 감기(엄지가 레버를 135° 밀었다 놓음, 카운터 한 칸) → 내리기(0.32초)
//   필름 끝(36): 레버가 50° 에서 걸려 안 넘어감. 필름 없음: 단추가 안 눌림(잠긴 소리).
//   필름 넣기(6장, 약 7초): 되감기 손잡이 뽑기 → 뒷뚜껑 열림 → 필름 통 넣기 → 혀 끌어 감는 축에 → 닫기 → 빈 셔터 두 번(S→0→1).
#include "CoreMinimal.h"
#include "Components/SceneComponent.h"
#include "AsaCameraRig.generated.h"

class UStaticMeshComponent;
class FAsaFilmCamera;

UENUM()
enum class EAsaCamState : uint8 { Hidden, Hold, Raising, Eye, Lowering, Loading };

UCLASS()
class UAsaCameraRig : public USceneComponent
{
	GENERATED_BODY()
public:
	UAsaCameraRig();
	virtual void BeginPlay() override;
	virtual void TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* F) override;

	// ── 감독이 부름 ──
	void Show(bool bOn);                 // 카메라를 손에 듦(Hold) / 넣음(Hidden)
	void Raise(bool bUp);                // 파인더 들기/내리기
	/** 셔터: bFire = 찍힘(필름 있음·구도 맞음) / false = 잠긴 단추. bLastFrame = 이게 36번째. */
	void Shutter(bool bFire, bool bLastFrame);
	void PlayLoadFilm();                 // 6장 필름 넣기(끝나면 OnLoaded)
	void SetCounter(int32 Shown) { CounterTo = Shown; }   // 카운터 창 숫자(0 = S 앞, 1..36)
	void SetSleeve(bool bCoat);          // 2026 셔츠 / 2036 코트
	void SetFocusDistance(float Cm) { FocusCmTo = Cm; }   // 감독이 화면 가운데 선 쏘아 넘김(초점 다시 맞추기 판단)

	TFunction<void(FName)> PlaySound;    // raise, lower, focus, shutter_film, mirror_return, shutter_dry, film_advance, lever_return, lever_stuck, rewind_pull, door_open, cartridge_in, film_leader, door_close
	TFunction<void()> OnLoaded;

	// ── 화면이 읽음(SAsaViewfinder · 후처리 재질 · AsaActs::OnCameraRaise) ──
	float RaiseA = 0.f;     // 0 내림 ~ 1 눈에 댐(손 동작 기준)
	float FinderA = 0.f;    // 파인더 화면 섞기(접안부가 눈에 닿는 마지막 15 %)
	float BlackA = 0.f;     // 미러 암전
	float SplitPx = 0.f;    // 분할 원 어긋남(1080p 픽셀, 0 = 초점 맞음)
	FRotator ViewKick = FRotator::ZeroRotator;   // 셔터 반동·감기 흔들림 — 캐릭터가 카메라 회전에 더함
	bool IsBusy() const { return State == EAsaCamState::Raising || State == EAsaCamState::Lowering || State == EAsaCamState::Loading || ActT >= 0.f; }
	bool IsAtEye() const { return State == EAsaCamState::Eye; }

private:
	void Build();
	UStaticMeshComponent* Part(const TCHAR* Name, USceneComponent* Parent, const FVector& AtM);
	UStaticMeshComponent* Box(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector SizeCm, FLinearColor C, FRotator Rot = FRotator::ZeroRotator);
	FTransform PoseHold() const;
	FTransform PoseEye() const;
	FTransform PoseInspect() const;
	void TickLoad(float Dt);
	void TickAction(float Dt);

	EAsaCamState State = EAsaCamState::Hidden;
	float T = 0.f;                  // 상태 안 시간
	float RaiseFrom = 0.f;
	// 동작(셔터·감기)
	enum class EAct : uint8 { None, Fire, Dry, Wind, WindStuck } Act = EAct::None;
	float ActT = -1.f; bool bLast = false;
	// 부품 상태
	float Lever = 0.f, Button = 0.f, Counter = 0.f, Rewind = 0.f, Door = 0.f, FocusDeg = 0.f;
	int32 CounterTo = 0;
	float FocusCm = 500.f, FocusCmTo = 500.f, FocusedCm = 500.f, FocusT = -1.f, SplitFrom = 0.f;
	float LoadT = -1.f; int32 LoadCue = 0;
	bool bCoat = false;

	UPROPERTY() USceneComponent* Model = nullptr;      // 카메라 몸통 기준(메시 원점)
	UPROPERTY() UStaticMeshComponent* Body = nullptr;
	UPROPERTY() UStaticMeshComponent* LeverC = nullptr;
	UPROPERTY() UStaticMeshComponent* ButtonC = nullptr;
	UPROPERTY() UStaticMeshComponent* CounterC = nullptr;
	UPROPERTY() UStaticMeshComponent* RewindC = nullptr;
	UPROPERTY() UStaticMeshComponent* FocusC = nullptr;
	UPROPERTY() UStaticMeshComponent* DoorC = nullptr;
	UPROPERTY() UStaticMeshComponent* CartC = nullptr;
	// 손(자리표시): 오른손 = 몸통 오른쪽 끝을 쥐고 검지는 셔터, 엄지는 레버 / 왼손 = 렌즈 밑을 받치고 초점 링
	UPROPERTY() USceneComponent* HandR = nullptr;
	UPROPERTY() USceneComponent* IndexR = nullptr;
	UPROPERTY() USceneComponent* ThumbR = nullptr;
	UPROPERTY() USceneComponent* HandL = nullptr;
	UPROPERTY() TArray<UStaticMeshComponent*> Sleeves;
	UPROPERTY() TArray<UPrimitiveComponent*> All;
	FVector PartAt[8];
};
