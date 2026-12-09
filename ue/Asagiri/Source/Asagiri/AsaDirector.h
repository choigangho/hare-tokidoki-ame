#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Dom/JsonObject.h"
#include "AsaDirector.generated.h"

class AAsaCharacter;
class AAsaFigure;
class UInstancedStaticMeshComponent;
class UTextureRenderTarget2D;
class APostProcessVolume;
class SAsaHud;

struct FAsaSky
{
	float Sun = 1, Pitch = -40, Yaw = 215, Sky = 1, Fog = 1, Sat = 1;
	FLinearColor FogCol = FLinearColor(0.5f, 0.6f, 0.7f), Tint = FLinearColor::White;
	float Night = 0;
	static FAsaSky Lerp(const FAsaSky& A, const FAsaSky& B, float T);
};

struct FAsaWarpLine { FString Who, Text; float Sec = 3.f; };

/** 장 진행: story.json(tools/ue/make_story.py 가 만듦)을 읽어 장면 단계를 차례로 돌림.
 *  시오리 앞장서기, 비·하늘, 암전 넘김(실내·굴), 노트·사진, 자막(Slate). */
UCLASS()
class AAsaDirector : public AActor
{
	GENERATED_BODY()
public:
	float GetRain() const { return bMute ? 0.f : Rain; }
	int32 CurEra = 2026;   // 지금 장의 해(소리·연출이 읽음)
	AAsaDirector();
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type R) override;
	virtual void Tick(float Dt) override;

	/** 시험용(파이썬에서 부름) */
	UFUNCTION(BlueprintCallable) void JumpChapter(int32 Index);
	UFUNCTION(BlueprintCallable) void SetAuto(bool bOn, float TimeScale);
	UFUNCTION(BlueprintCallable) FString GetStatus() const;
	UFUNCTION(BlueprintCallable) void DebugShot(const FString& Name);

	// ── HUD 가 읽는 상태 ──
	float FadeA = 1.f, FlashA = 0.f, CardA = 0.f, CardDim = 0.f, PhoneA = 0.f, NoteA = 0.f, DevelopT = -1.f, DevelopSec = 10.f;
	TArray<FString> CardLines;
	FString SubWho, SubText; float SubA = 0.f;
	FString Objective, Prompt, PhoneWho, PhoneText, Hint;
	bool bViewfinder = false, bAligned = false, bNotebookOpen = false, bNotebookBack = false, bArrow = false;
	float ArrowAngle = 0.f, ArrowDist = 0.f;
	TArray<FString> NoteDone, NoteTodo;
	UPROPERTY() TArray<UTextureRenderTarget2D*> Photos;
	FString ChapterTitle;

private:
	TSharedPtr<FJsonObject> Story;
	TArray<TSharedPtr<FJsonValue>> Chapters;
	TMap<FString, FAsaSky> Skies;
	int32 Chap = -1, StepI = 0;
	bool bStepStarted = false;
	float StepT = 0.f, Clock = 0.f;
	TSharedPtr<FJsonObject> Step;

	// 길
	TArray<FVector> RouteP; TArray<bool> RouteW; TArray<float> RouteS;
	TMap<int32, TArray<FAsaWarpLine>> WarpLines; TMap<int32, FString> WarpFx; TSet<int32> WarpMute;
	int32 PlayerI = 0; float PlayerS = 0.f;
	int32 GotoI = -1; FVector GotoAt; float GotoR = 400.f; bool bGoto = false;
	float LastProgressT = 0.f; int32 LastProgressI = 0;

	// 넘김(암전)
	int32 WarpTo = -1; int32 WarpPhase = 0; float WarpT = 0.f; int32 WarpLineI = 0; float WarpLineT = 0.f;

	// 인물
	UPROPERTY() TMap<FString, AAsaFigure*> Figs;
	FString LeadId = TEXT("shiori");
	enum class EMode : uint8 { Hidden, Stand, Lead, Leave };
	TMap<FString, EMode> FigMode;
	TMap<FString, FVector> FigAt, FigFace;
	float ShioriS = 0.f; bool bShioriRun = false; float ShioriWait = 0.f;
	FVector LeaveTo;

	// 날씨
	FAsaSky SkyCur, SkyFrom, SkyTo; float SkyT = 1.f, SkySec = 1.f;
	float Rain = 0.f, RainFrom = 0.f, RainTo = 0.f, RainT = 1.f, RainSec = 1.f; bool bMute = false;
	UPROPERTY() UInstancedStaticMeshComponent* RainISM;
	TArray<FVector> Drops;
	float BaseSun = 10.f, BaseSky = 1.5f, BaseFog = 0.02f;
	UPROPERTY() AActor* SunA; UPROPERTY() AActor* SkyA; UPROPERTY() AActor* FogA; UPROPERTY() AActor* SphereA;
	UPROPERTY() APostProcessVolume* PPV;

	// 연출
	float TrainT = 0.f, FireT = 0.f;
	UPROPERTY() TArray<UInstancedStaticMeshComponent*> FireISM;
	struct FSpark { FVector P, V; float Life; int32 C; };
	TArray<FSpark> Sparks; float NextBurst = 0.f;
	float AlignHold = 0.f;

	// 시험
	bool bAuto = false; float AutoTimeScale = 1.f;
	TSharedPtr<SAsaHud> Hud;

	AAsaCharacter* Player() const;
	APlayerController* PC() const;
	bool LoadStory();
	void StartChapter(int32 I);
	void StartStep();
	bool UpdateStep(float Dt);
	void NextStep() { ++StepI; bStepStarted = false; }
	void UpdateProgress();
	void UpdateWarp(float Dt);
	void UpdateLead(float Dt);
	void UpdateWeather(float Dt);
	void UpdateRain(float Dt);
	void UpdateFx(float Dt);
	void UpdateHud(float Dt);
	void ApplySky(const FAsaSky& S);
	void ApplyQuality(int32 Q, bool bSave);
	int32 Quality = 0; float FilmAmt = 0.f;
	TArray<TPair<FVector, FRotator>> Tour; float TourT = 0.f; int32 TourShot = 0; bool bTourQuit = false; float TourAcc = 0, TourGpu = 0, TourWorst = 0; int32 TourN = 0;
	void UpdateTour(float Dt);
	// 시작 화면·일시정지·설정(AsaUI)
	TSharedPtr<class SWidget> TitleW, PauseW, SettingsW;
	void ShowTitle(); void OnTitlePick(int32 Item);
	void ShowPause(); void OnPausePick(int32 Item);
	void ShowSettings(TSharedPtr<class SWidget> Back);
	void MenuMode(bool bOn, TSharedPtr<class SWidget> Focus);
	void OnSettingsChanged();
	TMap<TWeakObjectPtr<class UPointLightComponent>, float> SetLightBase;
	float GroundWet = 0.f, Puddle = 0.f;
	UPROPERTY() class UMaterialParameterCollection* WeatherMPC = nullptr; float RainDensity = 0.45f; float QualityMsgT = 0.f;
	void Say(const FString& Who, const FString& Text, float Sec);
	AAsaFigure* Fig(const FString& Id);
	FVector Ground(const FVector& P, float Up = 250.f, float Down = 1200.f) const;
	FVector RouteAt(float S, int32* OutI = nullptr) const;
	int32 NearestRoute(const FVector& P, int32 From) const;
	int32 NextWarpAfter(int32 I) const;
	void Teleport(const FVector& At, const FVector* LookAt);
	float SubLeft = 0.f, CardLeft = 0.f, PhoneLeft = 0.f, NoteLeft = 0.f;
	float FadeTo = 0.f, FadeSpd = 1.f, IntroLeft = 0.f, ShakeAmt = 0.f;
	int32 LeadStopI = -1; bool bEnded = false; bool bPendingStand = false; bool CutDone = false; float LastWet = -1.f;
	FString StepType;
};
