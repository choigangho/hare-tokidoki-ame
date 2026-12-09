#pragma once
// 필름 카메라(플레이어 촬영) · 장 전환 · 엔딩 저장값 — 장면표 SCENES_v10.md 0-1절 D0·D2·D5·D6.
// 컴파일 전 초안. 맥 스레드가 ue/Asagiri/Source/Asagiri/ 로 옮겨 빌드하며 고침(docs/ui/UI_v10.md 6-7~6-9절).
//
// 원칙
//  - 미리보기 없음: 셔터 → 한 박자 암전 + 셔터·감기 레버 소리, 남은 컷 숫자만 줄어듦. 찍은 사진 보는 화면 없음.
//  - 2026·2036 같은 카메라 화면(사진부 필름 카메라). 휴대폰 카메라 없음.
//  - 구도 판정 = 위치(반지름) + 방향(yaw·pitch) + 눈높이(그녀 눈높이 ≈ 내 눈 -10 cm, 얕은 웅크림 필요).
//  - 글자로 정답을 알려 주지 않음: 맞으면 밝은 테가 주황, 틀린 채 셔터를 누르면 그냥 찍히지 않음(헛셔터 소리).
#include "CoreMinimal.h"
#include "Widgets/SCompoundWidget.h"
#include "GameFramework/SaveGame.h"
#include "GameFramework/Actor.h"
#include "Dom/JsonObject.h"
#include "AsaFilm.generated.h"

// ───────────────────────── 구도 한 장 ─────────────────────────
/** story.json 의 photo 단계 하나. 옛 키(at·look·r·tol·note)를 그대로 읽고, 새 키가 있으면 더 엄격히 봄.
 *  새 키: n(필름 칸 번호), yaw·pitch(도, 있으면 look 대신), eye_z(cm, 절대 눈높이 — 0 이면 안 봄),
 *        yaw_tol·pitch_tol·z_tol, overlay(Content/UI/shots/ 안 PNG 이름 — 노트 연필 구도 스케치) */
struct FAsaShotSpec
{
	int32 N = 0;
	FVector At = FVector::ZeroVector;  float R = 450.f;       // 서는 곳(cm)과 반지름
	FVector Look = FVector::ZeroVector; bool bHasLook = false; // 바라볼 점
	float Yaw = 0.f, Pitch = 0.f;       bool bHasAngles = false;
	float EyeZ = 0.f;                                          // 0 = 높이 안 봄
	float YawTol = 12.f, PitchTol = 14.f, ZTol = 6.f;          // 눈높이 6 cm: 서 있으면 안 맞고 얕게 숙이면 맞음
	FString Overlay, Note;

	static FAsaShotSpec FromJson(const TSharedPtr<FJsonObject>& Step);
	FRotator Want(const FVector& Eye) const;
};

struct FAsaMatch
{
	bool bIn = false;        // 서는 곳 반지름 안 → 파인더를 들 수 있음
	bool bAligned = false;   // 셔터 인정
	float Score = 0.f;       // 0~1(겹침 그림 진하기·테 색 섞기에 씀)
	float DYaw = 0.f, DPitch = 0.f, DZ = 0.f;  // 부호 있음(디버그·자동 시험용)
};

// ───────────────────────── 카메라 상태 ─────────────────────────
/** 플레이어 손의 사진부 필름 카메라. AAsaDirector 가 하나 들고 매 프레임 Tick. 저장은 UAsaSave 로. */
class FAsaFilmCamera
{
public:
	bool bHasCamera = false;   // 1장 방공호 상자(c1_09)에서 얻음 — 비어 있음
	bool bLoaded = false;      // 6장에서 새 필름 넣음(LoadFilm)
	int32 Left = 0;            // 남은 컷
	TArray<int32> Taken;       // 찍은 칸 번호(노트 칸 n) — 현상 안 함, 끝 장 「반도 안 찼다」 판정에만
	bool bCounterIntroDone = false; // 처음 한 번만 컷 숫자 크게

	// 화면 상태(SAsaViewfinder 가 읽음)
	bool bRaised = false;  float RaiseA = 0.f;     // 파인더 섞기(리그가 있으면 UAsaCameraRig::FinderA)
	bool bRigDriven = false;                       // UAsaCameraRig 가 화면 값을 넣음(동작·소리도 리그가 냄)
	float BlackA = 0.f;                            // 셔터 암전
	float BigCounterA = 0.f;                       // 처음 한 번 큰 숫자
	FAsaMatch Match; const FAsaShotSpec* Spec = nullptr;

	/** 소리 이름: shutter_film, film_advance, shutter_dry(헛셔터), raise, lower. Director 가 Sound 표에 묶음. */
	TFunction<void(FName)> PlaySound;

	void GetCamera() { bHasCamera = true; }
	void LoadFilm(int32 Frames = 36) { bLoaded = true; Left = Frames; Taken.Reset(); bCounterIntroDone = false; Play(TEXT("film_advance")); }
	bool CanRaise() const { return bHasCamera; }
	void Raise(bool bUp);

	/** 지금 눈 위치·방향으로 구도 판정. Spec 이 없으면 bIn=false. */
	FAsaMatch Evaluate(const FVector& Eye, const FRotator& View, const FAsaShotSpec* S) const;

	/** 셔터. 찍혔으면 true(칸 기록·숫자 감소). 필름 없음·다 씀·구도 틀림 → 헛셔터 소리만 내고 false. */
	bool Shutter();

	void Tick(float Dt);

	// 저장
	void Write(class UAsaSave* S) const;
	void Read(const class UAsaSave* S);

private:
	float BlackT = -1.f, AdvanceAt = -1.f, BigT = -1.f;
	void Play(const TCHAR* N) const { if (PlaySound) PlaySound(FName(N)); }
};

// ───────────────────────── 파인더 화면(Slate) ─────────────────────────
/** 수동 SLR 파인더의 Slate 층: 눈 대는 순간 어두워짐 + 노트 연필 구도(파인더 창 안) + 미러 암전.
 *  파인더 창·분할 원·마이크로프리즘·매트 결은 후처리 재질 M_PP_Finder(finder_pp.hlsl). 시안 docs/ui/mock/viewfinder.jpg. */
class SAsaViewfinder : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaViewfinder) {}
		SLATE_ARGUMENT(const FAsaFilmCamera*, Camera)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
private:
	const FAsaFilmCamera* Cam = nullptr;
	const FSlateBrush* OverlayBrush() const;
};

// ───────────────────────── 장 전환 ─────────────────────────
/** 장 경계 연출(D5). 2026 장(era < 2030) 끝 = 어두워짐 → 필름 감기 한 칸 소리 → 다음 장. 2036 장(1·6장) 끝 = 소리 없이 컷.
 *  story.json 장에 "cut": "wind" | "cut" 가 있으면 그게 우선. 끝 장 암실(c7_04)은 Director 가 fx "film_advance" 로 따로 냄. */
enum class EAsaCut : uint8 { Wind, Cut };

class FAsaChapterFlow
{
public:
	static EAsaCut CutAfter(const TSharedPtr<FJsonObject>& Chapter);

	/** 전환 시작. OnSwap 은 화면이 완전히 까만 동안 딱 한 번 불림(여기서 StartChapter(To)). */
	void Begin(EAsaCut Kind, TFunction<void()> OnSwap);
	bool IsBusy() const { return Phase != 0; }

	/** 매 프레임. 화면 검정 정도(0~1)를 돌려줌 — Director 의 FadeA 에 Max 로 섞음. */
	float Tick(float Dt);

	TFunction<void(FName)> PlaySound;

	// 시간(초). Wind: 0.9 어두워짐 · 0.35 정적 · 감기 소리(약 0.7) · 0.6 정적 · 1.2 밝아짐 / Cut: 0 · 0.25 · 0.8
	static constexpr float WindOut = 0.9f, WindPre = 0.35f, WindSound = 0.7f, WindPost = 0.6f, WindIn = 1.2f;
	static constexpr float CutHold = 0.25f, CutIn = 0.8f;
private:
	EAsaCut K = EAsaCut::Cut; int32 Phase = 0; float T = 0.f; float A = 0.f;
	TFunction<void()> Swap;
};

// ───────────────────────── 저장 ─────────────────────────
/** 두 칸으로 나눔: "Asagiri_Play"(이어 걷기 — 처음부터 하면 지움) / "Asagiri_Meta"(엔딩 봤음 — 처음부터 해도 남음). */
UCLASS()
class UAsaSave : public USaveGame
{
	GENERATED_BODY()
public:
	// 진행
	UPROPERTY() FString ChapterId;
	UPROPERTY() int32 Chapter = 0;
	UPROPERTY() int32 Step = 0;
	UPROPERTY() TArray<FString> NoteDone;
	// 카메라
	UPROPERTY() bool bHasCamera = false;
	UPROPERTY() bool bFilmLoaded = false;
	UPROPERTY() int32 FramesLeft = 0;
	UPROPERTY() TArray<int32> Taken;
	UPROPERTY() bool bCounterIntroDone = false;
	// 메타
	UPROPERTY() bool bEndingSeen = false;
	UPROPERTY() int32 EndingCount = 0;
	UPROPERTY() TArray<FString> ChaptersSeen;   // 장 고르기용

	static UAsaSave* LoadPlay();                 // 없으면 nullptr
	static void SavePlay(UAsaSave* S);
	static void ClearPlay();
	static UAsaSave* LoadMeta();                 // 없으면 새로 만듦
	static void MarkEnding();                    // 크레딧 시작 때 부름
	static void MarkChapterSeen(const FString& Id);
	static bool HasPlay();
};

// ───────────────────────── 시작 화면 무대 ─────────────────────────
/** 시작 화면 = 지학실 3D 장면(D6). 맵에 이 액터 하나 두고, 태그로 찾음:
 *   - "title_cam"      카메라 액터(창 쪽을 봄, 숨 쉬듯 ±0.3°)
 *   - "title_umbrella" 투명 비닐우산(접힘, 손잡이 누런 테이프) — 엔딩 봤을 때만 보임. 앞 창 쪽 실험대 모서리에 기대 세움.
 *  배치는 tools/ue/live/title_stage.py 가 해 줌(방 원점·소품 이름은 props_v10.json rooms.jigaku). */
UCLASS()
class AAsaTitleStage : public AActor
{
	GENERATED_BODY()
public:
	AAsaTitleStage();
	/** 시작 화면 들어올 때: 뷰를 title_cam 으로, 우산은 엔딩 저장값대로. */
	void Enter(class APlayerController* PC);
	/** 게임 시작할 때: 뷰를 플레이어로 돌려줌(블렌드 0 — 바로 장 카드 암전이 덮음). */
	void Leave(class APlayerController* PC);
	virtual void Tick(float Dt) override;
private:
	UPROPERTY() AActor* Cam = nullptr;
	UPROPERTY() AActor* Umbrella = nullptr;
	FRotator CamRot0; float Breath = 0.f; bool bActive = false;
};
