#include "AsaDirector.h"
#include "AsaCharacter.h"
#include "AsaFigure.h"
#include "AsaActs.h"
#include "AsaUI.h"
#include "AsaSound.h"
#include "Camera/CameraComponent.h"
#include "Framework/Application/SlateApplication.h"
#include "AsaLog.h"
#include "RHI.h"
#include "HAL/PlatformMemory.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Engine/PostProcessVolume.h"
#include "Engine/StaticMesh.h"
#include "Engine/TextureRenderTarget2D.h"
#include "Engine/GameViewportClient.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Kismet/KismetRenderingLibrary.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Serialization/JsonReader.h"
#include "Serialization/JsonSerializer.h"
#include "Widgets/SCompoundWidget.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Text/STextBlock.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SUniformGridPanel.h"
#include "Widgets/SBoxPanel.h"
#include "Fonts/CompositeFont.h"
#include "Styling/CoreStyle.h"
#include "InputCoreTypes.h"
#include "GameFramework/GameUserSettings.h"
#include "HAL/IConsoleManager.h"
#include "Misc/ConfigCacheIni.h"
#include "Kismet/KismetMaterialLibrary.h"
#include "Materials/MaterialParameterCollection.h"

// ───────────────────────── 글꼴(한글·일본어: 엔진에 든 DroidSansFallback) ─────────────────────────
static FSlateFontInfo AsaFont(int32 Size) { return AsaUI::Serif(Size); }   // UI_v10.md 2절: 본문 명조(고운바탕·しっぽり明朝)

static FVector V3(const TArray<TSharedPtr<FJsonValue>>& A)
{
	return A.Num() >= 3 ? FVector(A[0]->AsNumber(), A[1]->AsNumber(), A[2]->AsNumber()) : FVector::ZeroVector;
}
static FVector V3F(const TSharedPtr<FJsonObject>& O, const FString& K)
{
	const TArray<TSharedPtr<FJsonValue>>* A;
	return O->TryGetArrayField(K, A) ? V3(*A) : FVector::ZeroVector;
}
static FLinearColor C3(const TSharedPtr<FJsonObject>& O, const FString& K, FLinearColor Def)
{
	const TArray<TSharedPtr<FJsonValue>>* A;
	if (!O->TryGetArrayField(K, A) || A->Num() < 3) return Def;
	return FLinearColor((*A)[0]->AsNumber(), (*A)[1]->AsNumber(), (*A)[2]->AsNumber());
}
static float Num(const TSharedPtr<FJsonObject>& O, const FString& K, float Def)
{
	double V; return O->TryGetNumberField(K, V) ? (float)V : Def;
}
static FString Str(const TSharedPtr<FJsonObject>& O, const FString& K)
{
	FString V; O->TryGetStringField(K, V); return V;
}
static bool Bool(const TSharedPtr<FJsonObject>& O, const FString& K, bool Def)
{
	bool V; return O->TryGetBoolField(K, V) ? V : Def;
}

FAsaSky FAsaSky::Lerp(const FAsaSky& A, const FAsaSky& B, float T)
{
	FAsaSky R;
	R.Sun = FMath::Lerp(A.Sun, B.Sun, T); R.Pitch = FMath::Lerp(A.Pitch, B.Pitch, T); R.Yaw = FMath::Lerp(A.Yaw, B.Yaw, T);
	R.Sky = FMath::Lerp(A.Sky, B.Sky, T); R.Fog = FMath::Lerp(A.Fog, B.Fog, T); R.Sat = FMath::Lerp(A.Sat, B.Sat, T);
	R.FogCol = FMath::Lerp(A.FogCol, B.FogCol, T); R.Tint = FMath::Lerp(A.Tint, B.Tint, T); R.Night = FMath::Lerp(A.Night, B.Night, T);
	return R;
}

// ───────────────────────── 화면(자막·카드·노트·암전) ─────────────────────────
class SAsaHud : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaHud) {}
	SLATE_ARGUMENT(TWeakObjectPtr<AAsaDirector>, Director)
	SLATE_END_ARGS()

	TWeakObjectPtr<AAsaDirector> D;
	TArray<TSharedPtr<FSlateBrush>> PhotoBrushes;
	TSharedPtr<SUniformGridPanel> Grid;

	static FSlateColor Col(float R, float G, float B, float A) { return FSlateColor(FLinearColor(R, G, B, A)); }

	void Construct(const FArguments& Args)
	{
		D = Args._Director;
		TWeakObjectPtr<AAsaDirector> W = D;
		const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
		auto Shadow = FLinearColor(0, 0, 0, 0.85f);
		ChildSlot
		[
			SNew(SOverlay)
			// 연출용 빛(번쩍임·전철 불빛)
			+ SOverlay::Slot()[ SNew(SImage).Image(White).Visibility(EVisibility::HitTestInvisible)
				.ColorAndOpacity_Lambda([W] { return W.IsValid() ? Col(1, 1, 1, W->FlashA) : Col(0, 0, 0, 0); }) ]
			// 암실 붉은 빛
			+ SOverlay::Slot()[ SNew(SImage).Image(White).Visibility(EVisibility::HitTestInvisible)
				.ColorAndOpacity_Lambda([W] { return W.IsValid() && W->DevelopT >= 0 ? Col(0.16f, 0.01f, 0.01f, FMath::Clamp(W->DevelopT / 1.5f, 0.f, 0.96f)) : Col(0, 0, 0, 0); }) ]
			// 현상된 사진(끝)
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)[ SAssignNew(Grid, SUniformGridPanel).SlotPadding(FMargin(8)) ]
			// 암전
			+ SOverlay::Slot()[ SNew(SImage).Image(White).Visibility(EVisibility::HitTestInvisible)
				.ColorAndOpacity_Lambda([W] { return W.IsValid() ? Col(0, 0, 0, FMath::Max(W->FadeA, W->CardDim * W->CardA)) : Col(0, 0, 0, 1); }) ]
			// 카드(장 제목·지문)
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
			[
				SNew(STextBlock).Font(AsaFont(26)).Justification(ETextJustify::Center).LineHeightPercentage(1.35f)
				.ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity_Lambda([W] { return FLinearColor(0, 0, 0, W.IsValid() ? 0.6f * W->CardA * W->CardA : 0.f); })
				.ColorAndOpacity_Lambda([W] { return W.IsValid() ? Col(0.93f, 0.92f, 0.88f, W->CardA) : Col(0, 0, 0, 0); })
				.Text_Lambda([W] { return W.IsValid() ? FText::FromString(FString::Join(W->CardLines, TEXT("\n"))) : FText::GetEmpty(); })
			]
			// 목표(왼쪽 위)
			+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(FMargin(36, 28))
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight()[ SNew(STextBlock).Font(AsaFont(15)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
					.ColorAndOpacity(Col(0.85f, 0.85f, 0.8f, 0.75f))
					.Text_Lambda([W] { return W.IsValid() ? FText::FromString(W->ChapterTitle) : FText::GetEmpty(); }) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 4)[ SNew(STextBlock).Font(AsaFont(19)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
					.ColorAndOpacity(Col(1, 1, 0.95f, 0.95f))
					.Text_Lambda([W] { return W.IsValid() && !W->Objective.IsEmpty() ? FText::FromString(TEXT("· ") + W->Objective) : FText::GetEmpty(); }) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 6)[ SNew(STextBlock).Font(AsaFont(15)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
					.ColorAndOpacity(Col(0.95f, 0.85f, 0.6f, 0.9f))
					.Text_Lambda([W] { return W.IsValid() ? FText::FromString(W->Hint) : FText::GetEmpty(); }) ]
			]
			// 길 화살표(시오리가 없을 때)
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Top).Padding(FMargin(0, 26))
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center)[ SNew(STextBlock).Font(AsaFont(30)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
					.Text(FText::FromString(TEXT("▲")))
					.ColorAndOpacity_Lambda([W] { return W.IsValid() && W->bArrow ? Col(1, 1, 0.92f, 0.8f) : Col(0, 0, 0, 0); })
					.RenderTransformPivot(FVector2D(0.5f, 0.5f))
					.RenderTransform_Lambda([W] { return TOptional<FSlateRenderTransform>(FSlateRenderTransform(FQuat2D(FMath::DegreesToRadians(W.IsValid() ? W->ArrowAngle : 0.f)))); }) ]
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center)[ SNew(STextBlock).Font(AsaFont(14)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
					.ColorAndOpacity_Lambda([W] { return W.IsValid() && W->bArrow ? Col(1, 1, 0.92f, 0.75f) : Col(0, 0, 0, 0); })
					.Text_Lambda([W] { return W.IsValid() ? FText::FromString(FString::Printf(TEXT("%.0f m"), W->ArrowDist)) : FText::GetEmpty(); }) ]
			]
			// 뷰파인더
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
			[
				SNew(SBox).WidthOverride(620).HeightOverride(370)
				[
					SNew(SBorder).BorderImage(FCoreStyle::Get().GetBrush("FocusRectangle")).Padding(0)
					.BorderBackgroundColor_Lambda([W] { return W.IsValid() && W->bViewfinder ? (W->bAligned ? Col(0.6f, 1, 0.6f, 0.9f) : Col(1, 1, 1, 0.55f)) : Col(0, 0, 0, 0); })
					.Visibility_Lambda([W] { return W.IsValid() && W->bViewfinder ? EVisibility::HitTestInvisible : EVisibility::Collapsed; })
				]
			]
			// 노트
			+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Center).Padding(FMargin(40, 0))
			[
				SNew(SBorder).BorderImage(White).Padding(FMargin(26, 20))
				.BorderBackgroundColor_Lambda([W] { return W.IsValid() && W->bNotebookOpen ? Col(0.93f, 0.9f, 0.82f, 0.94f) : Col(0, 0, 0, 0); })
				[
					SNew(STextBlock).Font(AsaFont(17)).LineHeightPercentage(1.3f)
					.ColorAndOpacity_Lambda([W] { return W.IsValid() && W->bNotebookOpen ? Col(0.12f, 0.12f, 0.16f, 1) : Col(0, 0, 0, 0); })
					.Text_Lambda([W] {
						if (!W.IsValid() || !W->bNotebookOpen) return FText::GetEmpty();
						TArray<FString> L; L.Add(TEXT("촬영 노트")); L.Add(TEXT(""));
						for (const FString& S : W->NoteDone) L.Add(TEXT("●  ") + S);
						for (const FString& S : W->NoteTodo) L.Add(TEXT("○  ") + S);
						if (W->bNotebookBack) { L.Add(TEXT("")); L.Add(TEXT("…… (뒤쪽)")); L.Add(TEXT("")); L.Add(TEXT("2029.6.2  비. 역.")); L.Add(TEXT("")); L.Add(TEXT("(빈 장)")); L.Add(TEXT("(빈 장)")); L.Add(TEXT("(빈 장)")); }
						return FText::FromString(FString::Join(L, TEXT("\n")));
					})
				]
			]
			// 휴대폰 문자(오른쪽 위)
			+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Top).Padding(FMargin(0, 30, 36, 0))
			[
				SNew(SBox).WidthOverride(420)
				[
					SNew(SBorder).BorderImage(White).Padding(FMargin(16, 12))
					.BorderBackgroundColor_Lambda([W] { return W.IsValid() ? Col(0.08f, 0.09f, 0.1f, 0.85f * W->PhoneA) : Col(0, 0, 0, 0); })
					[
						SNew(STextBlock).Font(AsaFont(16)).AutoWrapText(true)
						.ColorAndOpacity_Lambda([W] { return W.IsValid() ? Col(0.95f, 0.95f, 0.95f, W->PhoneA) : Col(0, 0, 0, 0); })
						.Text_Lambda([W] { return W.IsValid() ? FText::FromString(W->PhoneWho + TEXT("\n") + W->PhoneText) : FText::GetEmpty(); })
					]
				]
			]
			// 할 수 있는 것(E·F)
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Bottom).Padding(FMargin(0, 0, 0, 170))
			[
				SNew(STextBlock).Font(AsaFont(18)).ShadowOffset(FVector2D(1, 1)).ShadowColorAndOpacity(Shadow)
				.ColorAndOpacity(Col(1, 1, 0.9f, 0.95f))
				.Text_Lambda([W] { return W.IsValid() ? FText::FromString(W->Prompt) : FText::GetEmpty(); })
			]
			// 자막
			+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Bottom).Padding(FMargin(0, 0, 0, 78))
			[
				SNew(STextBlock).Font(AsaFont(24)).Justification(ETextJustify::Center).ShadowOffset(FVector2D(1.5f, 1.5f)).ShadowColorAndOpacity(Shadow)
				.ColorAndOpacity_Lambda([W] { return W.IsValid() ? Col(1, 1, 1, W->SubA) : Col(0, 0, 0, 0); })
				.Text_Lambda([W] {
					if (!W.IsValid() || W->SubText.IsEmpty()) return FText::GetEmpty();
					return FText::FromString(W->SubWho.IsEmpty() ? W->SubText : W->SubWho + TEXT("  「") + W->SubText + TEXT("」"));
				})
			]
		];
	}

	void BuildDevelop(const TArray<UTextureRenderTarget2D*>& RTs)
	{
		Grid->ClearChildren(); PhotoBrushes.Reset();
		const int32 Cols = RTs.Num() > 6 ? 4 : 3;
		TWeakObjectPtr<AAsaDirector> W = D;
		for (int32 i = 0; i < RTs.Num(); ++i)
		{
			TSharedPtr<FSlateBrush> B = MakeShared<FSlateBrush>();
			B->SetResourceObject(RTs[i]);
			B->ImageSize = FVector2D(320, 180);
			PhotoBrushes.Add(B);
			Grid->AddSlot(i % Cols, i / Cols)
			[
				SNew(SImage).Image(B.Get())
				.ColorAndOpacity_Lambda([W, i, N = RTs.Num()] {
					if (!W.IsValid() || W->DevelopT < 0) return Col(1, 1, 1, 0);
					const float Start = 1.5f + i * (W->DevelopSec - 3.f) / FMath::Max(1, N);
					const float A = FMath::Clamp((W->DevelopT - Start) / 2.5f, 0.f, 1.f);
					return Col(0.55f + 0.45f * A, 0.5f + 0.5f * A, 0.48f + 0.52f * A, A);      // 붉은 빛에서 서서히 떠오름
				})
			];
		}
	}
};

// ───────────────────────── 장 진행 ─────────────────────────
AAsaDirector::AAsaDirector()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickGroup = TG_PostPhysics;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

AAsaCharacter* AAsaDirector::Player() const { return Cast<AAsaCharacter>(UGameplayStatics::GetPlayerPawn(this, 0)); }
APlayerController* AAsaDirector::PC() const { return UGameplayStatics::GetPlayerController(this, 0); }

bool AAsaDirector::LoadStory()
{
	FString Txt;
	// 에디터: 프로젝트 폴더 Story/story.json. 내보낸 게임(샌드박스): pak 안 Content/Story/story.json(package_play.sh 가 복사)
	FString Path = FPaths::ProjectDir() / TEXT("Story/story.json");
	if (!FFileHelper::LoadFileToString(Txt, *Path)) Path = FPaths::ProjectContentDir() / TEXT("Story/story.json");
	if (Txt.IsEmpty() && !FFileHelper::LoadFileToString(Txt, *Path)) { UE_LOG(LogAsa, Error, TEXT("story.json 없음: %s"), *Path); return false; }
	TSharedRef<TJsonReader<>> R = TJsonReaderFactory<>::Create(Txt);
	if (!FJsonSerializer::Deserialize(R, Story) || !Story.IsValid()) { UE_LOG(LogAsa, Error, TEXT("story.json 읽기 실패")); return false; }
	Chapters = Story->GetArrayField(TEXT("chapters"));
	const TSharedPtr<FJsonObject>* SkyObj;
	if (Story->TryGetObjectField(TEXT("sky"), SkyObj))
		for (auto& KV : (*SkyObj)->Values)
		{
			TSharedPtr<FJsonObject> O = KV.Value->AsObject(); FAsaSky S;
			S.Sun = Num(O, TEXT("sun"), 1); S.Pitch = Num(O, TEXT("pitch"), -40); S.Yaw = Num(O, TEXT("yaw"), 215);
			S.Sky = Num(O, TEXT("sky"), 1); S.Fog = Num(O, TEXT("fog"), 1); S.Sat = Num(O, TEXT("sat"), 1);
			S.FogCol = C3(O, TEXT("fogcol"), FLinearColor(0.5f, 0.6f, 0.7f)); S.Tint = C3(O, TEXT("tint"), FLinearColor::White);
			S.Night = Bool(O, TEXT("night"), false) ? 1.f : 0.f;
			Skies.Add(FString(KV.Key), S);
		}
	UE_LOG(LogAsa, Display, TEXT("story.json: 장 %d개"), Chapters.Num());
	return true;
}

void AAsaDirector::ApplyQuality(int32 Q, bool bSave)
{
	// 작업(에디터)은 가볍게 두고, 플레이는 8 GB 맥에서 돌아가는 선까지 올림(포워드 렌더링·루멘 끔은 프로젝트 설정이라 그대로).
	Quality = FMath::Clamp(Q, 0, 2);
	UGameUserSettings* GS = GEngine ? GEngine->GetGameUserSettings() : nullptr;
	const int32 SG = Quality == 0 ? 0 : Quality == 1 ? 2 : 3;
	if (GS)
	{
		GS->SetOverallScalabilityLevel(SG);
		GS->SetResolutionScaleNormalized(Quality == 0 ? 0.6f : Quality == 1 ? 0.85f : 1.f);
		GS->SetFrameRateLimit(Quality == 2 ? 60.f : 30.f);
		GS->ApplyNonResolutionSettings();
		if (bSave) { GConfig->SetInt(TEXT("Asagiri"), TEXT("Quality"), Quality, GGameUserSettingsIni); GS->SaveSettings(); }
	}
	auto Set = [](const TCHAR* N, float V) { if (IConsoleVariable* C = IConsoleManager::Get().FindConsoleVariable(N)) C->Set(V, ECVF_SetByCode); };
	const float Hi = Quality / 2.f;                                   // 0, 0.5, 1
	Set(TEXT("t.MaxFPS"), Quality == 2 ? 60.f : 30.f);
	Set(TEXT("r.ScreenPercentage"), Quality == 0 ? 60.f : Quality == 1 ? 85.f : 100.f);
	Set(TEXT("r.Streaming.MipBias"), Quality == 0 ? 1.f : 0.f);          // 1K 텍스처를 제 크기로
	Set(TEXT("r.Streaming.PoolSize"), Quality == 0 ? 400.f : Quality == 1 ? 600.f : 800.f);
	Set(TEXT("r.Shadow.MaxCSMResolution"), Quality == 0 ? 1024.f : 2048.f);   // 해 그림자 선명도(4096 은 그림자만 6 ms → 2048)
	Set(TEXT("r.Shadow.DistanceScale"), 1.f + Hi);                     // 그림자가 멀리까지
	Set(TEXT("r.Shadow.CSM.MaxCascades"), Quality == 0 ? 2.f : 3.f);
	Set(TEXT("r.ContactShadows"), Quality == 0 ? 0.f : 1.f);           // 처마·난간 밑 작은 그늘
	Set(TEXT("r.ViewDistanceScale"), 1.f + Hi);
	Set(TEXT("r.MSAACount"), Quality == 2 ? 4.f : 2.f);
	Set(TEXT("r.BloomQuality"), Quality == 0 ? 2.f : 5.f);
	Set(TEXT("r.Tonemapper.Quality"), Quality == 0 ? 1.f : 5.f);
	Set(TEXT("r.Fog.InscatteringQuality"), Quality == 0 ? 0.f : 1.f);
	RainDensity = Quality == 0 ? 0.45f : Quality == 1 ? 0.75f : 1.f;   // 빗줄기 수
	// 내보낸 게임(디퍼드, tools/ue/play/engine_play.ini)에서만: 루멘 전역 조명·반사, 화면 반사, 그늘(AO)
	static const IConsoleVariable* Fwd = IConsoleManager::Get().FindConsoleVariable(TEXT("r.ForwardShading"));
	// 포워드: 안티에일리어싱은 MSAA(맥에서 TSR 이 혼자 10 ms 먹음)
	if (Fwd && Fwd->GetInt() != 0) Set(TEXT("r.AntiAliasingMethod"), 3.f);
	if (Fwd && Fwd->GetInt() == 0)
	{
		Set(TEXT("r.DynamicGlobalIlluminationMethod"), Quality == 0 ? 0.f : 1.f);   // 가벼움: 루멘 끔
		Set(TEXT("r.ReflectionMethod"), Quality == 2 ? 1.f : 2.f);                  // 높음: 루멘 반사(유리·물웅덩이), 보통: 화면 반사
		Set(TEXT("r.Lumen.Reflections.Allow"), Quality == 2 ? 1.f : 0.f);
		Set(TEXT("r.SSR.Quality"), Quality == 0 ? 1.f : 3.f);
		Set(TEXT("r.AmbientOcclusionLevels"), Quality == 0 ? 0.f : -1.f);
		Set(TEXT("r.Lumen.ScreenProbeGather.DownsampleFactor"), Quality == 2 ? 16.f : 32.f);
		Set(TEXT("r.AntiAliasingMethod"), Quality == 0 ? 1.f : 2.f);
	}
	// 실내 세트 등(interiors.py, 태그 set:*)은 포워드(반사광 없음) 기준 세기 → 루멘이 켜지면 벽·천장 반사광이 더해져 하얗게 날아감 → 그만큼 줄임
	if (UWorld* W = GetWorld())
	{
		const bool bGI = Fwd && Fwd->GetInt() == 0 && Quality > 0;
		for (TActorIterator<AActor> It(W); It; ++It)
		{
			bool bSet = false; for (const FName& T : It->Tags) if (T.ToString().StartsWith(TEXT("set:"))) { bSet = true; break; }
			if (!bSet) continue;
			if (UPointLightComponent* L = It->FindComponentByClass<UPointLightComponent>())
			{
				float& Base = SetLightBase.FindOrAdd(L, L->Intensity);
				L->SetIntensity(Base * (bGI ? 0.3f : 1.f));
			}
		}
	}
	UE_LOG(LogAsa, Display, TEXT("[asa] 화질 %d"), Quality);
}

void AAsaDirector::BeginPlay()
{
	Super::BeginPlay();
	// 에디터 안 시험(PIE)은 가벼운 작업 설정 그대로, 따로 켠 게임은 높음(또는 지난번 고른 단계)
	if (!GIsEditor)
	{
		FAsaSettings& St = FAsaSettings::Get(); St.Load(); St.ApplyEngine();
		ApplyQuality(St.Quality, false);
		FAsaSettings::OnChanged().AddUObject(this, &AAsaDirector::OnSettingsChanged);
	}
	// 맵의 빛·안개(장면마다 이 값에 배수)
	for (TActorIterator<AActor> It(GetWorld()); It; ++It)
	{
		AActor* A = *It;
		if (ADirectionalLight* L = Cast<ADirectionalLight>(A)) { SunA = L; BaseSun = L->GetLightComponent()->Intensity; }
		else if (ASkyLight* S = Cast<ASkyLight>(A)) { SkyA = S; BaseSky = S->GetLightComponent()->Intensity; }
		else if (AExponentialHeightFog* F = Cast<AExponentialHeightFog>(A)) { FogA = F; BaseFog = F->GetComponent()->FogDensity; }
		else if (A->GetClass()->GetName().Contains(TEXT("Sky_Sphere"))) SphereA = A;
	}
	FActorSpawnParameters SP; SP.Name = TEXT("AsaGrade");
	PPV = GetWorld()->SpawnActor<APostProcessVolume>(APostProcessVolume::StaticClass(), FTransform::Identity, SP);
	if (PPV) { PPV->bUnbound = true; PPV->Priority = 50.f; }

	// 비: 가는 막대 3200개(카메라 둘레 30 m 상자에서 돌림, 화질 단계에 따라 일부만 씀)
	RainISM = NewObject<UInstancedStaticMeshComponent>(this, TEXT("Rain"));
	RainISM->SetupAttachment(GetRootComponent());
	RainISM->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	RainISM->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	RainISM->SetCastShadow(false);
	RainISM->SetMobility(EComponentMobility::Movable);
	RainISM->RegisterComponent();
	UMaterialInterface* RM = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Asa/M_AsaRain.M_AsaRain"));
	if (!RM)
	{
		UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")), this);
		M->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.75f, 0.8f, 0.85f)); RM = M;
	}
	RainISM->SetMaterial(0, RM);
	TArray<FTransform> T;
	for (int32 i = 0; i < 3200; ++i)
	{
		Drops.Add(FVector(FMath::FRandRange(0.f, 3000.f), FMath::FRandRange(0.f, 3000.f), FMath::FRandRange(0.f, 1400.f)));
		T.Add(FTransform(FRotator::ZeroRotator, FVector::ZeroVector, FVector::ZeroVector));
	}
	RainISM->AddInstances(T, false);

	// 불꽃: 색 넷
	const FLinearColor FC[4] = { FLinearColor(1.f, 0.55f, 0.2f), FLinearColor(0.5f, 0.8f, 1.f), FLinearColor(1.f, 0.35f, 0.5f), FLinearColor(0.9f, 0.95f, 0.6f) };
	UMaterialInterface* Glow = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Asa/M_AsaGlow.M_AsaGlow"));
	for (int32 c = 0; c < 4; ++c)
	{
		UInstancedStaticMeshComponent* I = NewObject<UInstancedStaticMeshComponent>(this);
		I->SetupAttachment(GetRootComponent());
		I->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere")));
		I->SetCollisionEnabled(ECollisionEnabled::NoCollision); I->SetCastShadow(false); I->SetMobility(EComponentMobility::Movable);
		I->RegisterComponent();
		UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Glow ? Glow : LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")), this);
		M->SetVectorParameterValue(TEXT("Color"), FC[c] * (Glow ? 30.f : 1.f));
		I->SetMaterial(0, M);
		TArray<FTransform> Z; Z.Init(FTransform(FRotator::ZeroRotator, FVector::ZeroVector, FVector::ZeroVector), 160);
		I->AddInstances(Z, false);
		FireISM.Add(I);
	}

	if (GEngine && GEngine->GameViewport)
		GEngine->GameViewport->AddViewportWidgetContent(SAssignNew(Hud, SAsaHud).Director(this), 10);

	// 내보낸 게임 시험용 명령줄: -chapter=N -auto -quality=0..2 -tour="x,y,z,yaw,pitch;..." (자리마다 6초, 4초에 스크린샷, 끝나면 종료)
	const TCHAR* Cmd = FCommandLine::Get();
	int32 StartC = 0; FParse::Value(Cmd, TEXT("-chapter="), StartC);
	if (AAsaCharacter* SPl = Player()) if (!SPl->FindComponentByClass<UAsaSound>()) { UAsaSound* Snd = NewObject<UAsaSound>(SPl, TEXT("AsaSound")); Snd->RegisterComponent(); }
	if (LoadStory()) StartChapter(FMath::Clamp(StartC, 0, FMath::Max(0, Chapters.Num() - 1)));
	const bool bTest = FParse::Value(Cmd, TEXT("-chapter="), StartC) || FParse::Param(Cmd, TEXT("auto")) || FCString::Strfind(Cmd, TEXT("-tour=")) || FParse::Param(Cmd, TEXT("notitle"));
	if (!GIsEditor && !bTest) ShowTitle();
	if (FParse::Param(Cmd, TEXT("auto"))) SetAuto(true, 1.f);
	int32 Q = -1; if (FParse::Value(Cmd, TEXT("-quality="), Q) && Q >= 0) ApplyQuality(FMath::Clamp(Q, 0, 2), false);
	if (FParse::Param(Cmd, TEXT("uncap"))) if (IConsoleVariable* C = IConsoleManager::Get().FindConsoleVariable(TEXT("t.MaxFPS"))) C->Set(0.f, ECVF_SetByCode);   // 측정용: fps 상한 없음
	FString TourS;
	if (FParse::Value(Cmd, TEXT("-tour="), TourS, false))
	{
		TArray<FString> Ps; TourS.TrimQuotes().ParseIntoArray(Ps, TEXT(";"));
		for (const FString& PS : Ps)
		{
			TArray<FString> V; PS.ParseIntoArray(V, TEXT(","));
			if (V.Num() >= 5) Tour.Add({ FVector(FCString::Atof(*V[0]), FCString::Atof(*V[1]), FCString::Atof(*V[2])), FRotator(FCString::Atof(*V[4]), FCString::Atof(*V[3]), 0) });
		}
		TourT = -8.f;   // 첫 자리 전 8초(셰이더·스트리밍)
	}
}

void AAsaDirector::UpdateTour(float Dt)
{
	if (!Tour.Num()) return;
	AAsaCharacter* Pl = Player(); APlayerController* P = PC();
	if (!Pl || !P) return;
	TourT += Dt;
	if (TourT < 0.f) return;
	const int32 I = FMath::FloorToInt(TourT / 6.f);
	if (I >= Tour.Num()) { if (!bTourQuit) { bTourQuit = true; P->ConsoleCommand(TEXT("quit")); } return; }
	Pl->bLockMove = true;
	Pl->SetActorLocation(Tour[I].Key, false, nullptr, ETeleportType::TeleportPhysics);
	P->SetControlRotation(Tour[I].Value);
	const float L = TourT - I * 6.f;
	if (L >= 1.5f && L < 4.f) { TourAcc += Dt; TourN++; TourGpu += FPlatformTime::ToMilliseconds(RHIGetGPUFrameCycles()); TourWorst = FMath::Max(TourWorst, Dt); }
	if (L >= 4.f && TourShot <= I)
	{
		TourShot = I + 1;
		const FPlatformMemoryStats M = FPlatformMemory::GetStats();
		UE_LOG(LogAsa, Display, TEXT("[asa] 측정 %d fps=%.1f 최저=%.1f gpu=%.1fms 메모리=%lluMB"), I, TourN / FMath::Max(TourAcc, 1e-3f), 1.f / FMath::Max(TourWorst, 1e-3f),
			TourGpu / FMath::Max(TourN, 1), (unsigned long long)(M.UsedPhysical >> 20));
		TourAcc = 0; TourN = 0; TourGpu = 0; TourWorst = 0;
		if (!FParse::Param(FCommandLine::Get(), TEXT("noshot"))) P->ConsoleCommand(TEXT("shot"));
		if (FParse::Param(FCommandLine::Get(), TEXT("profile"))) P->ConsoleCommand(TEXT("profilegpu"));   // GPU 단계별 시간 → 로그
	}
}

void AAsaDirector::EndPlay(const EEndPlayReason::Type R)
{
	if (Hud.IsValid() && GEngine && GEngine->GameViewport) GEngine->GameViewport->RemoveViewportWidgetContent(Hud.ToSharedRef());
	Hud.Reset();
	UGameplayStatics::SetGlobalTimeDilation(this, 1.f);
	Super::EndPlay(R);
}

FVector AAsaDirector::Ground(const FVector& P, float Up, float Down) const
{
	FHitResult H; FCollisionQueryParams Q(TEXT("AsaGround"), false);
	if (APawn* Pw = UGameplayStatics::GetPlayerPawn(this, 0)) Q.AddIgnoredActor(Pw);
	for (auto& KV : Figs) if (KV.Value) Q.AddIgnoredActor(KV.Value);
	if (GetWorld()->LineTraceSingleByChannel(H, P + FVector(0, 0, Up), P - FVector(0, 0, Down), ECC_Visibility, Q)) return H.ImpactPoint;
	return P;
}

void AAsaDirector::Teleport(const FVector& At, const FVector* LookAt)
{
	AAsaCharacter* Pl = Player(); if (!Pl) return;
	const FVector G = Ground(At, 180.f, 800.f);
	Pl->SetActorLocation(G + FVector(0, 0, 92.f), false, nullptr, ETeleportType::TeleportPhysics);
	Pl->GetCharacterMovement()->StopMovementImmediately();
	if (LookAt && PC())
	{
		const FVector Eye = G + FVector(0, 0, 160.f);
		FRotator R = (*LookAt - Eye).Rotation(); R.Roll = 0; R.Pitch = FMath::Clamp(R.Pitch, -35.f, 35.f);
		PC()->SetControlRotation(R);
	}
}

AAsaFigure* AAsaDirector::Fig(const FString& Id)
{
	if (AAsaFigure** F = Figs.Find(Id)) return *F;
	AAsaFigure* F = GetWorld()->SpawnActor<AAsaFigure>(AAsaFigure::StaticClass(), FTransform::Identity);
	const TSharedPtr<FJsonObject>* FO; const TSharedPtr<FJsonObject>* O = nullptr;
	if (Story->TryGetObjectField(TEXT("figures"), FO)) (*FO)->TryGetObjectField(Id, O);
	TSharedPtr<FJsonObject> X = O ? *O : MakeShared<FJsonObject>();
	F->Build(Num(X, TEXT("h"), 160), C3(X, TEXT("skirt"), FLinearColor(0.15f, 0.15f, 0.3f)), C3(X, TEXT("top"), FLinearColor(0.9f, 0.9f, 0.9f)),
		C3(X, TEXT("vest"), FLinearColor(0.12f, 0.14f, 0.26f)), C3(X, TEXT("hair"), FLinearColor(0.06f, 0.05f, 0.05f)), Id == TEXT("shiori"));
	F->SetActorHiddenInGame(true);
	F->Tags.Add(FName(*Id));                                   // 동작 부품(AsaActs)이 이름으로 찾음
	Figs.Add(Id, F); FigMode.Add(Id, EMode::Hidden);
	return F;
}

void AAsaDirector::StartChapter(int32 I)
{
	if (!Chapters.IsValidIndex(I))
	{
		bEnded = true; FadeTo = 1.f; FadeSpd = 0.5f; Objective.Empty(); Prompt.Empty(); ChapterTitle.Empty();
		CardLines = { TEXT("— 끝 —"), TEXT(""), TEXT("Esc  나가기") }; CardA = 1.f; CardLeft = 1e9f; CardDim = 0.f;
		UE_LOG(LogAsa, Display, TEXT("[asa] 끝까지 옴"));
		return;
	}
	Chap = I; StepI = 0; bStepStarted = false;
	TSharedPtr<FJsonObject> C = Chapters[I]->AsObject();
	UE_LOG(LogAsa, Display, TEXT("[asa] 장 시작 %d %s"), I, *Str(C, TEXT("id")));
	for (auto& KV : Figs) { KV.Value->SetActorHiddenInGame(true); FigMode[KV.Key] = EMode::Hidden; KV.Value->SetUmbrella(false); }
	if (AAsaCharacter* Pl0 = Player()) Pl0->ShowHand(false);
	bShioriRun = false; LeadStopI = -1; bGoto = false; GotoI = -1; bPendingStand = false;
	Objective.Empty(); Prompt.Empty(); Hint.Empty(); bViewfinder = false; bNotebookOpen = false; bNotebookBack = false;
	SubLeft = 0; PhoneLeft = 0; WarpPhase = 0;

	RouteP.Reset(); RouteW.Reset(); RouteS.Reset(); WarpLines.Reset(); WarpFx.Reset(); WarpMute.Reset();
	const TArray<TSharedPtr<FJsonValue>>* R;
	if (C->TryGetArrayField(TEXT("route"), R))
		for (const TSharedPtr<FJsonValue>& V : *R)
		{
			const TArray<TSharedPtr<FJsonValue>>& A = V->AsArray();
			RouteP.Add(V3(A)); RouteW.Add(A.Num() > 3 && A[3]->AsNumber() > 0.5);
			const int32 k = RouteP.Num() - 1;
			RouteS.Add(k == 0 ? 0.f : RouteS[k - 1] + (RouteW[k] ? 0.f : FVector::Dist(RouteP[k - 1], RouteP[k])));
		}
	const TArray<TSharedPtr<FJsonValue>>* WA;
	if (C->TryGetArrayField(TEXT("warps"), WA))
		for (const TSharedPtr<FJsonValue>& V : *WA)
		{
			TSharedPtr<FJsonObject> O = V->AsObject(); const int32 k = (int32)Num(O, TEXT("i"), -1);
			TArray<FAsaWarpLine>& L = WarpLines.FindOrAdd(k);
			const TArray<TSharedPtr<FJsonValue>>* LA;
			if (O->TryGetArrayField(TEXT("lines"), LA))
				for (const TSharedPtr<FJsonValue>& LV : *LA)
				{
					const TArray<TSharedPtr<FJsonValue>>& X = LV->AsArray();
					FAsaWarpLine W; W.Who = X[0]->AsString(); W.Text = X[1]->AsString(); W.Sec = X.Num() > 2 ? X[2]->AsNumber() : 3.f; L.Add(W);
				}
			if (O->HasField(TEXT("fx"))) WarpFx.Add(k, Str(O, TEXT("fx")));
			if (Bool(O, TEXT("mute"), false)) WarpMute.Add(k);
		}

	// 한 해에만 있는 장면 소품 켜고 끄기(tag prop:<이름>)
	{
		const int32 Era = (int32)Num(C, TEXT("era"), 2026);
		const TSharedPtr<FJsonObject>* EP;
		TMap<FName, int32> Only;
		if (Story->TryGetObjectField(TEXT("era_props"), EP))
			for (auto& KV : (*EP)->Values)
				for (const TSharedPtr<FJsonValue>& V : KV.Value->AsArray()) Only.Add(FName(TEXT("prop:") + V->AsString()), FCString::Atoi(*KV.Key));
		for (TActorIterator<AActor> It(GetWorld()); It; ++It)
			for (const FName& Tg : It->Tags)
				if (const int32* Y = Only.Find(Tg))
				{
					const bool bShow = *Y == Era;
					It->SetActorHiddenInGame(!bShow); It->SetActorEnableCollision(bShow);
				}
	}

	// 장 해가 2026(과거)면 필름 화면, 2036(현재)면 디지털. 장면표가 장/장면별로 "film" 을 주면 그걸 따름.
	FilmAmt = Bool(C, TEXT("film"), (int32)Num(C, TEXT("era"), 2026) < 2030) ? 1.f : 0.f;

	// 하늘·비
	const FString SkyName = Str(C, TEXT("sky"));
	if (const FAsaSky* S = Skies.Find(SkyName)) { SkyCur = SkyFrom = SkyTo = *S; SkyT = 1.f; LastWet = -1.f; }
	ApplySky(SkyCur);
	Rain = RainTo = RainFrom = Num(C, TEXT("rain"), 0.f); RainT = 1.f; bMute = false;
	GroundWet = Rain > 0.05f ? 1.f : 0.f; Puddle = Rain > 0.05f ? FMath::Clamp(Rain * 1.2f, 0.f, 0.85f) : 0.f;      // 비 오는 장은 이미 젖은 채로 시작

	// 노트(6장): 찍을 자리 목록
	NoteTodo.Reset();
	if (Bool(C, TEXT("notebook"), false))
	{
		NoteDone.Reset(); Photos.Reset();
		for (const TSharedPtr<FJsonValue>& SV : C->GetArrayField(TEXT("steps")))
			if (Str(SV->AsObject(), TEXT("t")) == TEXT("photo")) NoteTodo.Add(Str(SV->AsObject(), TEXT("note")));
	}

	// 자리
	const TSharedPtr<FJsonObject> St = C->GetObjectField(TEXT("start"));
	const FVector Look = V3F(St, TEXT("look"));
	Teleport(V3F(St, TEXT("at")), &Look);
	if (AAsaCharacter* Pl = Player()) { Pl->bLockMove = Bool(C, TEXT("lock"), false); Pl->bRunning = false; }
	CurEra = (int32)Num(C, TEXT("era"), 2026);
	AsaActs::OnChapter(GetWorld(), (int32)Num(C, TEXT("era"), 2026));   // 소매(2026 셔츠·2036 코트), 손·몸·동작 초기화
	PlayerI = 0; PlayerS = 0; ShioriS = 0; LastProgressT = Clock; LastProgressI = 0;
	UpdateProgress();

	ChapterTitle = Str(C, TEXT("title"));
	FadeA = 1.f; FadeTo = 1.f;
	if (!ChapterTitle.IsEmpty())
	{
		CardLines = { ChapterTitle, TEXT(""), Str(C, TEXT("sub")) }; CardA = 1.f; CardDim = 0.f; CardLeft = 0.f;
		IntroLeft = 4.2f;
	}
	else IntroLeft = 0.6f;
}

void AAsaDirector::ApplySky(const FAsaSky& S)
{
	if (ADirectionalLight* L = Cast<ADirectionalLight>(SunA))
	{
		L->GetLightComponent()->SetIntensity(BaseSun * S.Sun);
		L->SetActorRotation(FRotator(S.Pitch, S.Yaw, 0));
	}
	if (ASkyLight* K = Cast<ASkyLight>(SkyA)) K->GetLightComponent()->SetIntensity(BaseSky * S.Sky);
	if (AExponentialHeightFog* F = Cast<AExponentialHeightFog>(FogA))
	{
		F->GetComponent()->SetFogDensity(BaseFog * S.Fog);
		F->GetComponent()->SetFogInscatteringColor(S.FogCol);
	}
	if (SphereA) SphereA->SetActorHiddenInGame(S.Night > 0.5f);
	if (PPV)
	{
		FPostProcessSettings& P = PPV->Settings;
		// 과거(2026) = 필름: 살짝 바랜 색·따뜻한 쪽·그레인·비네트·가장자리 색 번짐 / 현재(2036) = 깨끗한 디지털
		const float Fm = FilmAmt;
		const float Sat = S.Sat * (1.f - 0.18f * Fm);
		P.bOverride_ColorSaturation = true; P.ColorSaturation = FVector4(Sat, Sat, Sat * (1.f - 0.08f * Fm), 1);
		P.bOverride_ColorGain = true; P.ColorGain = FVector4(S.Tint.R * (1.f + 0.05f * Fm), S.Tint.G * (1.f + 0.015f * Fm), S.Tint.B * (1.f - 0.06f * Fm), 1);
		P.bOverride_ColorOffset = true; P.ColorOffset = FVector4(0.012f * Fm, 0.010f * Fm, 0.006f * Fm, 0);        // 검정이 조금 뜸(바램)
		P.bOverride_ColorContrast = true; { const float C = 1.f - 0.08f * Fm; P.ColorContrast = FVector4(C, C, C, 1); }
		P.bOverride_AutoExposureBias = true; P.AutoExposureBias = -1.6f * S.Night;
		P.bOverride_VignetteIntensity = true; P.VignetteIntensity = 0.25f + 0.35f * Fm;
		P.bOverride_FilmGrainIntensity = true; P.FilmGrainIntensity = 0.38f * Fm;
		P.bOverride_FilmGrainIntensityShadows = true; P.FilmGrainIntensityShadows = 0.6f * Fm;
		P.bOverride_SceneFringeIntensity = true; P.SceneFringeIntensity = 0.9f * Fm;
	}
}

void AAsaDirector::Say(const FString& Who, const FString& Text, float Sec)
{
	SubWho = Who; SubText = Text; SubLeft = Sec;
	UE_LOG(LogAsa, Display, TEXT("[asa] 자막 %s: %s"), *Who, *Text);
}

int32 AAsaDirector::NextWarpAfter(int32 I) const
{
	for (int32 j = I + 1; j < RouteP.Num(); ++j) if (RouteW[j]) return j;
	return -1;
}

int32 AAsaDirector::NearestRoute(const FVector& P, int32 From) const
{
	if (RouteP.Num() == 0) return 0;
	const int32 W = NextWarpAfter(From);
	const int32 Hi = W > 0 ? W - 1 : RouteP.Num() - 1;
	int32 Best = From; float BD = 1e18f;
	for (int32 i = FMath::Max(0, From - 8); i <= FMath::Min(Hi, From + 40); ++i)
	{
		FVector D = RouteP[i] - P; D.Z *= 0.5f;
		const float d = D.Size() + (i < From ? 250.f : 0.f);           // 막다른 데를 찍고 되돌아오는 길: 앞쪽 번호를 우선
		if (d < BD) { BD = d; Best = i; }
	}
	return BD < 1500.f ? Best : From;
}

FVector AAsaDirector::RouteAt(float S, int32* OutI) const
{
	if (RouteP.Num() == 0) return FVector::ZeroVector;
	for (int32 i = 1; i < RouteP.Num(); ++i)
		if (RouteS[i] >= S && !RouteW[i])
		{
			const float L = RouteS[i] - RouteS[i - 1];
			const float T = L > 1.f ? FMath::Clamp((S - RouteS[i - 1]) / L, 0.f, 1.f) : 1.f;
			if (OutI) *OutI = i;
			return FMath::Lerp(RouteP[i - 1], RouteP[i], T);
		}
		else if (RouteS[i] >= S && RouteW[i]) { if (OutI) *OutI = i - 1; return RouteP[i - 1]; }
	if (OutI) *OutI = RouteP.Num() - 1;
	return RouteP.Last();
}

void AAsaDirector::UpdateProgress()
{
	AAsaCharacter* Pl = Player(); if (!Pl || RouteP.Num() == 0) return;
	const FVector Feet = Pl->GetActorLocation() - FVector(0, 0, 90.f);
	PlayerI = NearestRoute(Feet, PlayerI);
	// 구간 안에서의 거리(투영)
	float S = RouteS[PlayerI];
	if (PlayerI + 1 < RouteP.Num() && !RouteW[PlayerI + 1])
	{
		const FVector A = RouteP[PlayerI], B = RouteP[PlayerI + 1];
		const float T = FMath::Clamp(FVector::DotProduct(Feet - A, B - A) / FMath::Max(1.f, (B - A).SizeSquared()), 0.f, 1.f);
		S += T * (RouteS[PlayerI + 1] - RouteS[PlayerI]);
	}
	PlayerS = S;
	if (PlayerI > LastProgressI) { LastProgressI = PlayerI; LastProgressT = Clock; }
}

// ── 단계 ──
void AAsaDirector::StartStep()
{
	TSharedPtr<FJsonObject> C = Chapters[Chap]->AsObject();
	const TArray<TSharedPtr<FJsonValue>>& Steps = C->GetArrayField(TEXT("steps"));
	if (!Steps.IsValidIndex(StepI)) { StartChapter(Chap + 1); return; }
	Step = Steps[StepI]->AsObject(); StepT = 0.f; bStepStarted = true;
	StepType = Str(Step, TEXT("t"));
	UE_LOG(LogAsa, Display, TEXT("[asa] 단계 %d.%d %s %s"), Chap, StepI, *StepType, *Str(Step, TEXT("obj")));
	AlignHold = 0.f;
	if (StepType == TEXT("goto") || StepType == TEXT("photo") || StepType == TEXT("interact"))
	{
		GotoAt = V3F(Step, TEXT("at")); GotoR = Num(Step, TEXT("r"), 400); bGoto = true;
		Objective = Str(Step, TEXT("obj"));
		GotoI = -1;
		if (RouteP.Num())
		{
			float BD = 1e18f;
			for (int32 i = PlayerI; i < RouteP.Num(); ++i)
			{
				const float d = FVector::DistSquared(RouteP[i], GotoAt);
				if (d < BD) { BD = d; GotoI = i; }
				if (d < 60.f * 60.f) break;                         // 앞쪽 첫 통과점
			}
		}
		LastProgressT = Clock;
	}
	else if (StepType == TEXT("look")) Objective = Str(Step, TEXT("obj"));
}

bool AAsaDirector::UpdateStep(float Dt)
{
	AAsaCharacter* Pl = Player(); APlayerController* P = PC();
	if (!Pl || !P) return false;
	const FString& T = StepType;
	StepT += Dt;
	const FVector Feet = Pl->GetActorLocation() - FVector(0, 0, 90.f);

	if (T == TEXT("card"))
	{
		if (StepT <= Dt) { TArray<FString> L; for (auto& V : Step->GetArrayField(TEXT("lines"))) L.Add(V->AsString()); CardLines = L; CardLeft = Num(Step, TEXT("sec"), 4); CardDim = 0.78f; }
		return CardLeft <= 0.f && CardA < 0.05f;
	}
	if (T == TEXT("say"))
	{
		if (StepT <= Dt) Say(Str(Step, TEXT("who")), Str(Step, TEXT("text")), Num(Step, TEXT("sec"), 3));
		return SubLeft <= 0.f;
	}
	if (T == TEXT("wait")) return StepT >= Num(Step, TEXT("sec"), 1);
	if (T == TEXT("weather"))
	{
		RainFrom = Rain; RainTo = Num(Step, TEXT("rain"), Rain); RainSec = FMath::Max(0.1f, Num(Step, TEXT("sec"), 3)); RainT = 0.f;
		if (Step->HasField(TEXT("mute"))) bMute = Bool(Step, TEXT("mute"), false);
		const FString SN = Str(Step, TEXT("sky"));
		if (const FAsaSky* S = Skies.Find(SN)) { SkyFrom = SkyCur; SkyTo = *S; SkyT = 0.f; SkySec = RainSec; }
		return true;
	}
	if (T == TEXT("fig"))
	{
		const FString Id = Str(Step, TEXT("id"));
		AAsaFigure* F = Fig(Id);
		if (Step->HasField(TEXT("show"))) { const bool b = Bool(Step, TEXT("show"), true); F->SetActorHiddenInGame(!b); if (!b) FigMode[Id] = EMode::Hidden; else if (FigMode[Id] == EMode::Hidden) FigMode[Id] = EMode::Stand; }
		if (Step->HasField(TEXT("at")))
		{
			FigAt.Add(Id, V3F(Step, TEXT("at")));
			F->SetActorLocation(Ground(FigAt[Id], 150.f, 600.f));
			if (Id == LeadId && RouteP.Num()) { int32 i = NearestRoute(FigAt[Id], 0); ShioriS = RouteS[i]; }
		}
		if (Step->HasField(TEXT("face"))) { FigFace.Add(Id, V3F(Step, TEXT("face"))); F->SetActorRotation(FRotator(0, (FigFace[Id] - F->GetActorLocation()).Rotation().Yaw, 0)); }
		if (Step->HasField(TEXT("umbrella"))) F->SetUmbrella(Bool(Step, TEXT("umbrella"), false));
		if (Step->HasField(TEXT("run"))) bShioriRun = Bool(Step, TEXT("run"), false);
		const FString M = Str(Step, TEXT("mode"));
		if (M == TEXT("stand"))
		{
			// 앞장서던 중이면 멈출 자리(stop·지금 목표)까지 가서 섬
			if (FigMode[Id] == EMode::Lead && Id == LeadId && !Step->HasField(TEXT("at")) && RouteP.Num()) bPendingStand = true;
			else { FigMode[Id] = EMode::Stand; FigAt.Add(Id, F->GetActorLocation()); }
		}
		else if (M == TEXT("lead")) { FigMode[Id] = EMode::Lead; if (RouteP.Num()) ShioriS = RouteS[NearestRoute(F->GetActorLocation(), 0)]; }
		else if (M == TEXT("leave")) { FigMode[Id] = EMode::Leave; LeaveTo = V3F(Step, TEXT("to")); }
		if (M == TEXT("lead") || M == TEXT("leave")) { LeadStopI = -1; bPendingStand = false; }
		if (Step->HasField(TEXT("stop")) && RouteP.Num()) LeadStopI = NearestRoute(V3F(Step, TEXT("stop")), 0);
		return true;
	}
	if (T == TEXT("goto"))
	{
		const FVector D = Feet - GotoAt;
		const bool bIn = D.Size2D() < GotoR && FMath::Abs(D.Z) < 450.f;
		const bool bPassed = RouteP.Num() && GotoI >= 0 && PlayerI >= GotoI;          // 길에서 그 점을 지났으면(넘김 뒤 포함)
		if (bIn || bPassed) { bGoto = false; Objective.Empty(); return true; }
		return false;
	}
	if (T == TEXT("interact"))
	{
		const FVector D = Feet - GotoAt;
		const bool bIn = D.Size2D() < GotoR && FMath::Abs(D.Z) < 450.f;
		Prompt = bIn ? Str(Step, TEXT("prompt")) : FString();
		if (bIn && (P->WasInputKeyJustPressed(EKeys::E) || (bAuto && StepT > 1.f)))
		{
			Prompt.Empty(); Objective.Empty(); bGoto = false; return true;
		}
		return false;
	}
	if (T == TEXT("photo") || T == TEXT("look"))
	{
		const bool bPhoto = T == TEXT("photo");
		const FVector Target = V3F(Step, bPhoto ? TEXT("look") : TEXT("at"));
		const FVector D = Feet - GotoAt;
		const bool bIn = !bPhoto || (D.Size2D() < GotoR && FMath::Abs(D.Z) < 450.f);
		const FVector Eye = Pl->EyeLoc();
		const FVector Want = (Target - Eye).GetSafeNormal();
		if (bIn && bAuto)
		{
			FRotator R = P->GetControlRotation();
			const FRotator W = Want.Rotation();
			P->SetControlRotation(FMath::RInterpTo(R, FRotator(W.Pitch, W.Yaw, 0), Dt, 5.f));
		}
		const FVector Fwd = Pl->EyeDir();
		const float Ang = FMath::RadiansToDegrees(FMath::Acos(FMath::Clamp(FVector::DotProduct(Fwd, Want), -1.f, 1.f)));
		// 수평 방향이 맞으면 됨(높낮이는 너그럽게)
		const float AngYaw = FMath::Abs(FRotator::NormalizeAxis(Fwd.Rotation().Yaw - Want.Rotation().Yaw));
		const float Tol = Num(Step, TEXT("tol"), bPhoto ? 14.f : 22.f);
		const bool bOk = AngYaw < Tol && Ang < Tol + 25.f;
		if (!bPhoto)
		{
			AlignHold = bOk ? AlignHold + Dt : 0.f;
			if (AlignHold > 0.6f) { Objective.Empty(); return true; }
			return false;
		}
		bViewfinder = bIn; bAligned = bIn && bOk;
		Prompt = bIn ? (bOk ? TEXT("F  찍기") : TEXT("노트의 구도를 찾아 보기")) : FString();
		AlignHold = bAligned ? AlignHold + Dt : 0.f;
		const bool bShoot = P->WasInputKeyJustPressed(EKeys::F) || P->WasInputKeyJustPressed(EKeys::LeftMouseButton) || (bAuto && AlignHold > 0.4f);
		if (bIn && bShoot)
		{
			if (!bOk) { Hint = TEXT("노트의 구도와 다르다"); return false; }
			UTextureRenderTarget2D* RT = Pl->TakePhoto(640, 360);
			Photos.Add(RT);
			UKismetRenderingLibrary::ExportRenderTarget(this, RT, FPaths::ProjectSavedDir() / TEXT("Photos"), FString::Printf(TEXT("photo_%02d.png"), Photos.Num()));
			FlashA = 0.9f;
			const FString N = Str(Step, TEXT("note"));
			NoteTodo.Remove(N); NoteDone.Add(N);
			Say(TEXT(""), TEXT("노트  ") + N, 3.6f);
			bViewfinder = false; Prompt.Empty(); Objective.Empty(); Hint.Empty(); bGoto = false;
			UE_LOG(LogAsa, Display, TEXT("[asa] 사진 %d %s"), Photos.Num(), *N);
			return true;
		}
		return false;
	}
	if (T == TEXT("text"))
	{
		if (StepT <= Dt) { PhoneWho = Str(Step, TEXT("who")); PhoneText = Str(Step, TEXT("text")); PhoneLeft = Num(Step, TEXT("sec"), 6); UE_LOG(LogAsa, Display, TEXT("[asa] 문자 %s: %s"), *PhoneWho, *PhoneText); }
		return PhoneLeft <= 0.f;
	}
	if (T == TEXT("note")) { NoteDone.AddUnique(Str(Step, TEXT("text"))); return true; }
	if (T == TEXT("fx"))
	{
		const FString K = Str(Step, TEXT("kind")); const float S = Num(Step, TEXT("sec"), 2);
		if (K == TEXT("shutter")) FlashA = 0.55f;
		else if (K == TEXT("train")) TrainT = S;
		else if (K == TEXT("fireworks")) { FireT = S; NextBurst = 0.f; }
		return true;
	}
	if (T == TEXT("fade"))
	{
		if (StepT <= Dt) { FadeTo = 1.f; FadeSpd = 1.f / FMath::Max(0.1f, Num(Step, TEXT("sec"), 1)); }
		if (FadeA >= 0.99f) { if (!Bool(Step, TEXT("hold"), false)) FadeTo = 0.f; return true; }
		return false;
	}
	if (T == TEXT("notebook"))
	{
		if (StepT <= Dt) { bNotebookOpen = true; bNotebookBack = Bool(Step, TEXT("back"), false); }
		if (StepT > 9.f || (StepT > 1.5f && P->WasInputKeyJustPressed(EKeys::Tab))) { bNotebookOpen = false; bNotebookBack = false; return true; }
		return false;
	}
	if (T == TEXT("develop"))
	{
		if (StepT <= Dt)
		{
			DevelopSec = Num(Step, TEXT("sec"), 12); DevelopT = 0.f; FadeTo = 0.f;
			if (Hud.IsValid()) Hud->BuildDevelop(Photos);
		}
		return DevelopT >= DevelopSec;
	}
	if (T == TEXT("hand"))                 // 1인칭 손(교복 소매) 보이기/감추기
	{
		Pl->ShowHand(Bool(Step, TEXT("on"), true));
		return StepT > Num(Step, TEXT("sec"), 0.f);
	}
	if (T == TEXT("film"))                 // 장 안에서 필름 ↔ 디지털(기억 장면 등)
	{
		FilmAmt = Bool(Step, TEXT("on"), true) ? 1.f : 0.f; LastWet = -1.f; ApplySky(SkyCur);
		return true;
	}
	if (T == TEXT("cut"))
	{
		// 장면 자리 옮김: 암전 → 옮기고 → (굴이면 어둡게 둔 채) 돌아옴. 자리 이름을 잠깐 띄움.
		const float Dark = Num(Step, TEXT("dark"), 0.f);
		if (StepT <= Dt) { FadeTo = 1.f; FadeSpd = 2.5f; CutDone = false; }
		if (!CutDone && FadeA >= 0.99f)
		{
			const FVector At = V3F(Step, TEXT("at")), Lk = V3F(Step, TEXT("look"));
			Teleport(At, Lk.IsZero() ? nullptr : &Lk);
			if (RouteP.Num())
			{
				const FVector Fe = Pl->GetActorLocation() - FVector(0, 0, 90.f);
				int32 Best = PlayerI; float BD = 1e18f;
				for (int32 i = 0; i < RouteP.Num(); ++i)
				{
					const float d = FVector::DistSquared(RouteP[i], Fe) + (i < PlayerI ? 600.f * 600.f : 0.f);
					if (d < BD) { BD = d; Best = i; }
				}
				PlayerI = Best; LastProgressI = Best; LastProgressT = Clock; UpdateProgress();
				if (FigMode.Contains(LeadId) && FigMode[LeadId] == EMode::Lead) ShioriS = PlayerS + 300.f;
			}
			if (AAsaFigure** S = Figs.Find(LeadId))
				if (FigMode[LeadId] == EMode::Stand && !(*S)->IsHidden())
				{
					const FRotator Y(0, P->GetControlRotation().Yaw, 0);
					const FVector Np = Ground(Pl->GetActorLocation() + Y.RotateVector(FVector(170, 70, 0)), 150.f, 500.f);
					(*S)->SetActorLocation(Np); FigAt.Add(LeadId, Np); FigFace.Add(LeadId, Pl->GetActorLocation());
				}
			const FString Cap = Str(Step, TEXT("caption"));
			if (!Cap.IsEmpty()) { CardLines = { Cap }; CardLeft = 2.2f; CardDim = 0.f; }
			FadeTo = Dark; FadeSpd = 1.3f; CutDone = true;
		}
		return CutDone && FadeA <= Dark + 0.03f;
	}
	if (T == TEXT("end"))
	{
		DevelopT = -1.f;
		StartChapter(Chap + 1);
		return false;                                 // StartChapter 가 단계를 처음으로 돌림
	}
	{ bool bDone = false; if (AsaActs::HandleStep(GetWorld(), Step, StepT, Dt, bDone)) return bDone; }   // act·companion·hands·body·door
	UE_LOG(LogAsa, Warning, TEXT("[asa] 모르는 단계 %s"), *T);
	return true;
}

// ── 넘김(실내·굴: 암전 → 다음 자리) ──
void AAsaDirector::UpdateWarp(float Dt)
{
	AAsaCharacter* Pl = Player(); if (!Pl || RouteP.Num() == 0) return;
	if (WarpPhase == 0)
	{
		const bool bMoving = StepType == TEXT("goto") || StepType == TEXT("photo") || StepType == TEXT("interact");
		if (!bMoving || IntroLeft > 0.f || !bStepStarted) return;
		const int32 j = NextWarpAfter(PlayerI);
		if (j < 1 || PlayerI < j - 5) return;
		const FVector Feet = Pl->GetActorLocation() - FVector(0, 0, 90.f);
		const FVector D = Feet - RouteP[j - 1];
		if (D.Size2D() > 300.f || FMath::Abs(D.Z) > 500.f) return;
		WarpTo = j; WarpPhase = 1; FadeTo = 1.f; FadeSpd = 2.2f; WarpLineI = 0;
		UE_LOG(LogAsa, Display, TEXT("[asa] 넘김 %d → %d"), j - 1, j);
		return;
	}
	if (WarpPhase == 1 && FadeA >= 0.99f)
	{
		const int32 j = WarpTo;
		const FVector Next = RouteP[FMath::Min(j + 3, RouteP.Num() - 1)];
		Teleport(RouteP[j], &Next);
		PlayerI = j; PlayerS = RouteS[j]; LastProgressI = j; LastProgressT = Clock;
		if (FigMode.Contains(LeadId) && FigMode[LeadId] == EMode::Lead) ShioriS = FMath::Max(ShioriS, RouteS[j] + 260.f);
		if (WarpMute.Contains(j)) bMute = true;
		if (const FString* Fx = WarpFx.Find(j)) { if (*Fx == TEXT("train")) TrainT = 3.0f; }
		WarpPhase = 2; WarpT = 0.f; WarpLineI = 0; SubLeft = 0.f;
		return;
	}
	if (WarpPhase == 2)
	{
		WarpT += Dt;
		const TArray<FAsaWarpLine>* L = WarpLines.Find(WarpTo);
		if (SubLeft <= 0.f)
		{
			if (L && L->IsValidIndex(WarpLineI)) { const FAsaWarpLine& W = (*L)[WarpLineI++]; Say(W.Who, W.Text, W.Sec); }
			else if (WarpT > 0.9f) { WarpPhase = 0; FadeTo = 0.f; FadeSpd = 1.4f; bMute = false; }
		}
	}
}

// ── 시오리: 길을 따라 3~6 m 앞, 멀어지면 멈춰 돌아봄 ──
void AAsaDirector::UpdateLead(float Dt)
{
	AAsaCharacter* Pl = Player(); if (!Pl) return;
	for (auto& KV : Figs)
	{
		AAsaFigure* F = KV.Value; const EMode M = FigMode[KV.Key];
		if (M == EMode::Hidden) continue;
		if (M == EMode::Stand)
		{
			F->PlaceAt(Ground(F->GetActorLocation(), 120.f, 400.f), 0.f, Dt);
			if (const FVector* Fc = FigFace.Find(KV.Key)) F->FaceTo(*Fc, Dt, 3.f);
			continue;
		}
		if (M == EMode::Leave)
		{
			FVector D = LeaveTo - F->GetActorLocation(); D.Z = 0;
			const float StepLen = FMath::Min(D.Size(), 150.f * Dt);
			const FVector Np = Ground(F->GetActorLocation() + D.GetSafeNormal() * StepLen, 120.f, 400.f);
			F->PlaceAt(Np, StepLen / FMath::Max(Dt, 1e-3f), Dt); F->FaceDir(D, Dt);
			if (D.Size() < 60.f || FVector::Dist(Np, Pl->GetActorLocation()) > 2600.f) { F->SetActorHiddenInGame(true); FigMode[KV.Key] = EMode::Hidden; }
			continue;
		}
		// Lead
		if (RouteP.Num() == 0) continue;
		float Limit = ShioriS;
		int32 StopI = bGoto && GotoI >= 0 ? GotoI : -1;
		if (LeadStopI >= 0) StopI = LeadStopI;
		if (StopI >= 0) Limit = FMath::Max(Limit, RouteS[StopI]);
		int32 Si = 0; RouteAt(ShioriS, &Si);
		const int32 W = NextWarpAfter(Si - 1 > 0 ? Si - 1 : 0);
		if (W > 0 && W > PlayerI) Limit = FMath::Min(Limit, RouteS[W - 1]);        // 넘김 앞에서 기다림
		const float Desired = FMath::Min(PlayerS + 450.f, Limit);
		const float PSpeed = Pl->GetVelocity().Size2D();
		float Speed = 0.f;
		if (ShioriS < Desired - 20.f)
		{
			const bool bBehind = PlayerS > ShioriS + 80.f;
			Speed = bBehind ? 700.f : (bShioriRun || PSpeed > 320.f ? 470.f : 175.f);
			if (PlayerS < ShioriS - 1300.f) Speed = 0.f;                               // 너무 뒤처지면 기다림
		}
		const float Old = ShioriS;
		ShioriS = FMath::Min(Desired, ShioriS + Speed * Dt);
		const float Moved = (ShioriS - Old) / FMath::Max(Dt, 1e-3f);
		FVector Pt = RouteAt(ShioriS);
		const FVector Ahead = RouteAt(ShioriS + 120.f);
		const FVector Side = FVector::CrossProduct(FVector::UpVector, (Ahead - Pt).GetSafeNormal());
		Pt += Side * 35.f;                                                             // 길 가운데를 조금 비켜
		F->PlaceAt(Ground(Pt, 150.f, 500.f), Moved, Dt);
		if (bPendingStand && (StopI < 0 || ShioriS >= Limit - 30.f))
		{
			bPendingStand = false; FigMode[KV.Key] = EMode::Stand; FigAt.Add(KV.Key, F->GetActorLocation()); LeadStopI = -1;
			continue;
		}
		if (Moved > 20.f) { F->FaceDir(Ahead - Pt, Dt); ShioriWait = 0.f; }
		else { ShioriWait += Dt; if (ShioriWait > 0.8f) F->FaceTo(Pl->GetActorLocation(), Dt, 3.f); }
	}
}

void AAsaDirector::UpdateWeather(float Dt)
{
	if (RainT < 1.f) { RainT = FMath::Min(1.f, RainT + Dt / RainSec); Rain = FMath::Lerp(RainFrom, RainTo, FMath::SmoothStep(0.f, 1.f, RainT)); }
	const bool bSkyMove = SkyT < 1.f;
	if (bSkyMove) { SkyT = FMath::Min(1.f, SkyT + Dt / SkySec); SkyCur = FAsaSky::Lerp(SkyFrom, SkyTo, FMath::SmoothStep(0.f, 1.f, SkyT)); }
	// 땅 젖음(MPC_Weather → M_Wet): 빨리 젖고 천천히 마름, 웅덩이는 더 느리게(WET_v10.md 3절)
	GroundWet = FMath::Clamp(GroundWet + (Rain > 0.05f ? Dt / 20.f : -Dt / 180.f), 0.f, 1.f);
	Puddle = FMath::Clamp(Puddle + (Rain > 0.05f ? Dt / 60.f * Rain : -Dt / 400.f), 0.f, 0.85f);
	if (!WeatherMPC) WeatherMPC = LoadObject<UMaterialParameterCollection>(nullptr, TEXT("/Game/Asa/Rain/MPC_Weather.MPC_Weather"));
	if (WeatherMPC)
	{
		UKismetMaterialLibrary::SetScalarParameterValue(this, WeatherMPC, TEXT("Rain"), bMute ? 0.f : Rain);
		UKismetMaterialLibrary::SetScalarParameterValue(this, WeatherMPC, TEXT("Wet"), GroundWet);
		UKismetMaterialLibrary::SetScalarParameterValue(this, WeatherMPC, TEXT("Puddle"), Puddle);
	}
	// 비가 오면 그만큼 하늘도 흐리게(장 하늘 → 비 하늘 쪽으로 섞음)
	const float Wet = FMath::Clamp(Rain, 0.f, 1.f) * 0.6f;
	if (bSkyMove || !FMath::IsNearlyEqual(Wet, LastWet, 0.002f))
	{
		LastWet = Wet;
		const FAsaSky* RS = Skies.Find(TEXT("rain36"));
		ApplySky(RS && Wet > 0.f && SkyCur.Night < 0.5f ? FAsaSky::Lerp(SkyCur, *RS, Wet) : SkyCur);
	}
}

void AAsaDirector::UpdateRain(float Dt)
{
	AAsaCharacter* Pl = Player(); if (!Pl || !RainISM) return;
	const FVector Eye = Pl->EyeLoc();
	const float R = bMute ? 0.f : Rain;
	const int32 Vis = FMath::RoundToInt(R * Drops.Num() * RainDensity);
	static TArray<FTransform> T; T.SetNum(Drops.Num());
	const float W = 3000.f, H = 1400.f, Fall = 1100.f * Dt;
	const FRotator Tilt(0, 0, 0);
	auto Wrap = [](float V, float M) { V = FMath::Fmod(V, M); return V < 0 ? V + M : V; };
	for (int32 i = 0; i < Drops.Num(); ++i)
	{
		FVector& D = Drops[i];
		D.Z -= Fall; D.X += Fall * 0.08f;
		if (D.Z < 0) D.Z += H;
		if (i >= Vis) { T[i] = FTransform(FRotator::ZeroRotator, Eye, FVector::ZeroVector); continue; }
		const FVector P(Eye.X - W * 0.5f + Wrap(D.X - (Eye.X - W * 0.5f), W), Eye.Y - W * 0.5f + Wrap(D.Y - (Eye.Y - W * 0.5f), W), Eye.Z - 500.f + Wrap(D.Z - (Eye.Z - 500.f), H));
		T[i] = FTransform(FRotator(4.f, 0, 0), P, FVector(0.012f, 0.012f, 0.5f));
	}
	RainISM->BatchUpdateInstancesTransforms(0, T, true, true, true);
}

void AAsaDirector::UpdateFx(float Dt)
{
	AAsaCharacter* Pl = Player();
	// 전철: 흔들림 + 불빛 깜빡임
	if (TrainT > 0.f)
	{
		TrainT -= Dt;
		if (Pl) Pl->ShakeAmt = 2.2f * FMath::Clamp(TrainT, 0.f, 1.f);
		FlashA = FMath::Max(FlashA, 0.06f + 0.06f * FMath::Sin(Clock * 40.f));
	}
	else if (Pl) Pl->ShakeAmt = 0.f;
	// 불꽃: 학교 위 하늘에 터짐
	if (FireT > 0.f)
	{
		FireT -= Dt; NextBurst -= Dt;
		if (NextBurst <= 0.f && FireT > 1.5f)
		{
			NextBurst = FMath::FRandRange(0.7f, 1.6f);
			const FVector C(FMath::FRandRange(18500.f, 23500.f), FMath::FRandRange(-9000.f, -3000.f), FMath::FRandRange(7500.f, 10500.f));
			const int32 Col = FMath::RandRange(0, 3); const float Sp = FMath::FRandRange(1100.f, 1700.f);
			for (int32 k = 0; k < 60; ++k) { FSpark S; S.P = C; S.V = FMath::VRand() * Sp; S.Life = FMath::FRandRange(1.6f, 2.4f); S.C = Col; Sparks.Add(S); }
			FlashA = FMath::Max(FlashA, 0.05f);
		}
	}
	for (int32 i = Sparks.Num() - 1; i >= 0; --i)
	{
		FSpark& S = Sparks[i];
		S.V *= FMath::Pow(0.35f, Dt); S.V.Z -= 260.f * Dt; S.P += S.V * Dt; S.Life -= Dt;
		if (S.Life <= 0.f) Sparks.RemoveAtSwap(i);
	}
	if (Sparks.Num() || FireT > -1.f)
	{
		for (int32 c = 0; c < FireISM.Num(); ++c)
		{
			TArray<FTransform> T; T.Init(FTransform(FRotator::ZeroRotator, FVector::ZeroVector, FVector::ZeroVector), 160);
			int32 n = 0;
			for (const FSpark& S : Sparks) if (S.C == c && n < 160) T[n++] = FTransform(FRotator::ZeroRotator, S.P, FVector(0.5f * FMath::Clamp(S.Life, 0.f, 1.f)));
			FireISM[c]->BatchUpdateInstancesTransforms(0, T, true, true, true);
		}
	}
}

void AAsaDirector::UpdateHud(float Dt)
{
	FadeA = FMath::FInterpConstantTo(FadeA, FadeTo, Dt, FadeSpd);
	FlashA = FMath::Max(0.f, FlashA - Dt * 2.2f);
	if (SubLeft > 0.f) SubLeft -= Dt;
	SubA = FMath::FInterpConstantTo(SubA, SubLeft > 0.f ? 1.f : 0.f, Dt, 5.f);
	if (SubA <= 0.f && SubLeft <= 0.f) { SubText.Empty(); SubWho.Empty(); }
	if (CardLeft > 0.f) CardLeft -= Dt;
	CardA = FMath::FInterpConstantTo(CardA, (CardLeft > 0.f || IntroLeft > 0.f) ? 1.f : 0.f, Dt, 1.6f);
	if (PhoneLeft > 0.f) PhoneLeft -= Dt;
	PhoneA = FMath::FInterpConstantTo(PhoneA, PhoneLeft > 0.f ? 1.f : 0.f, Dt, 3.f);
	if (DevelopT >= 0.f) DevelopT += Dt;

	// 길 화살표: 시오리가 앞장서지 않을 때, 걸어야 하는 단계에서
	bArrow = false;
	AAsaCharacter* Pl = Player();
	const bool bLead = FigMode.Contains(LeadId) && FigMode[LeadId] == EMode::Lead && !Figs[LeadId]->IsHidden();
	if (Pl && bGoto && !bLead && RouteP.Num() && WarpPhase == 0)
	{
		const int32 W = NextWarpAfter(PlayerI);
		const int32 Hi = W > 0 ? W - 1 : RouteP.Num() - 1;
		const int32 Tgt = GotoI >= 0 ? FMath::Min(FMath::Min(PlayerI + 5, Hi), GotoI) : FMath::Min(PlayerI + 5, Hi);
		const FVector D = (FVector::Dist2D(Pl->GetActorLocation(), GotoAt) < 700.f ? GotoAt : RouteP[Tgt]) - Pl->GetActorLocation();
		if (PC())
		{
			ArrowAngle = FRotator::NormalizeAxis(D.Rotation().Yaw - PC()->GetControlRotation().Yaw);
			ArrowDist = FVector::Dist2D(Pl->GetActorLocation(), GotoAt) / 100.f;
			bArrow = ArrowDist > 2.5f;
		}
	}
}

void AAsaDirector::Tick(float Dt)
{
	Super::Tick(Dt);
	Clock += Dt;
	UpdateTour(Dt);
	if (APlayerController* EP = PC()) if (!TitleW.IsValid() && !PauseW.IsValid() && EP->WasInputKeyJustPressed(EKeys::Escape)) ShowPause();
	AAsaCharacter* Pl = Player(); APlayerController* P = PC();
	if (!Pl || !P || Chap < 0) { UpdateHud(Dt); return; }

	if (IntroLeft > 0.f) { IntroLeft -= Dt; LastProgressT = Clock; if (IntroLeft <= 0.f) { FadeTo = 0.f; FadeSpd = 0.8f; } }
	if (CardLeft > 0.f || WarpPhase > 0 || FadeA > 0.5f || SubLeft > 0.f) LastProgressT = FMath::Max(LastProgressT, Clock - 5.f);   // 보는 중엔 '막힘' 안내 안 띄움
	UpdateProgress();
	if (!bEnded && WarpPhase == 0 && IntroLeft <= 0.f)
	{
		if (!bStepStarted) StartStep();
		if (bStepStarted && UpdateStep(Dt)) NextStep();
	}
	UpdateWarp(Dt);
	UpdateLead(Dt);
	UpdateWeather(Dt);
	UpdateRain(Dt);
	UpdateFx(Dt);

	// 화질: F5 작업용(가벼움) · F6 보통 · F7 높음
	for (int32 q = 0; q < 3; ++q)
		if (P->WasInputKeyJustPressed(q == 0 ? EKeys::F5 : q == 1 ? EKeys::F6 : EKeys::F7)) { ApplyQuality(q, true); QualityMsgT = 2.5f; }
	if (QualityMsgT > 0.f) { QualityMsgT -= Dt; Hint = FString::Printf(TEXT("화질: %s   (F5 가벼움 · F6 보통 · F7 높음)"), Quality == 0 ? TEXT("가벼움") : Quality == 1 ? TEXT("보통") : TEXT("높음")); if (QualityMsgT <= 0.f) Hint.Empty(); }

	// 키: Tab 노트, Enter 대사 넘김, R 길 찾기
	if (P->WasInputKeyJustPressed(EKeys::Tab) && StepType != TEXT("notebook") && (NoteDone.Num() || NoteTodo.Num())) bNotebookOpen = !bNotebookOpen;
	if (P->WasInputKeyJustPressed(EKeys::Enter) && SubLeft > 0.3f) SubLeft = 0.3f;
	const bool bStuck = bGoto && RouteP.Num() && WarpPhase == 0 && Clock - LastProgressT > 12.f;
	if (bStuck && !bAuto) Hint = TEXT("R  막혔으면 길 앞으로 건너뛰기");
	else if (Hint.StartsWith(TEXT("R "))) Hint.Empty();
	if (bGoto && RouteP.Num() && WarpPhase == 0 && (P->WasInputKeyJustPressed(EKeys::R) || (bAuto && Clock - LastProgressT > 6.f)))
	{
		const int32 W = NextWarpAfter(PlayerI);
		const int32 Hi = W > 0 ? W - 1 : RouteP.Num() - 1;
		const int32 To = FMath::Min(PlayerI + 4, Hi);
		UE_LOG(LogAsa, Warning, TEXT("[asa] 막힘 %d (%s) → %d"), PlayerI, *Pl->GetActorLocation().ToString(), To);
		const FVector Next = RouteP[FMath::Min(To + 2, RouteP.Num() - 1)];
		Teleport(RouteP[To], &Next); PlayerI = To; LastProgressI = To; LastProgressT = Clock; Hint.Empty();
	}

	// 몸 묶기(암전·카드 중)
	Pl->bFrozen = WarpPhase > 0 || IntroLeft > 0.f || CardLeft > 0.f || FadeA > 0.85f || DevelopT >= 0.f || bEnded;

	// 시험용 자동 걷기
	Pl->bAuto = bAuto;
	if (bAuto)
	{
		Pl->bRunning = true;
		Pl->bHasAutoTarget = false;
		if (bGoto && StepType != TEXT("look"))
		{
			FVector Tgt = GotoAt;
			if (RouteP.Num())
			{
				const int32 W = NextWarpAfter(PlayerI);
				const int32 Hi = W > 0 ? W - 1 : RouteP.Num() - 1;
				int32 I = FMath::Min(PlayerI + 3, Hi);
				if (GotoI >= 0 && GotoI >= PlayerI) I = FMath::Min(I, GotoI);
				if (FVector::Dist2D(Pl->GetActorLocation(), GotoAt) > 500.f || (GotoI >= 0 && PlayerI < GotoI)) Tgt = RouteP[I];
			}
			const bool bThere = (StepType == TEXT("photo") || StepType == TEXT("interact")) && FVector::Dist2D(Pl->GetActorLocation(), GotoAt) < GotoR * 0.6f;
			if (!bThere) { Pl->AutoTarget = Tgt; Pl->bHasAutoTarget = true; }
		}
	}
	UpdateHud(Dt);
}

// ── 시험 ──
void AAsaDirector::JumpChapter(int32 Index)
{
	DevelopT = -1.f; bEnded = false; Sparks.Reset(); FireT = 0.f; TrainT = 0.f;
	StartChapter(Index);
}

void AAsaDirector::SetAuto(bool bOn, float TimeScale)
{
	bAuto = bOn; AutoTimeScale = TimeScale;
	UGameplayStatics::SetGlobalTimeDilation(this, bOn ? TimeScale : 1.f);
}

FString AAsaDirector::GetStatus() const
{
	const AAsaCharacter* Pl = Player();
	return FString::Printf(TEXT("chap=%d step=%d type=%s warp=%d playerI=%d/%d S=%.0f shioriS=%.0f fade=%.2f intro=%.1f obj=%s sub=%s pos=%s photos=%d ended=%d"),
		Chap, StepI, *StepType, WarpPhase, PlayerI, RouteP.Num(), PlayerS, ShioriS, FadeA, IntroLeft, *Objective, *SubText,
		Pl ? *Pl->GetActorLocation().ToString() : TEXT("-"), Photos.Num(), bEnded ? 1 : 0);
}

void AAsaDirector::DebugShot(const FString& Name)
{
	if (AAsaCharacter* Pl = Player())
	{
		UTextureRenderTarget2D* RT = Pl->TakePhoto(1280, 720);
		UKismetRenderingLibrary::ExportRenderTarget(this, RT, FPaths::ProjectSavedDir() / TEXT("Shots"), Name + TEXT(".png"));
	}
}

// ───────────────────────── 시작 화면·일시정지·설정(UI_v10.md 6절, AsaUI) ─────────────────────────
void AAsaDirector::OnSettingsChanged()
{
	const FAsaSettings& St = FAsaSettings::Get();
	ApplyQuality(St.Quality, false);
	if (AAsaCharacter* Pl = Player()) if (Pl->Cam) Pl->Cam->SetFieldOfView(St.FOV);
}

void AAsaDirector::MenuMode(bool bOn, TSharedPtr<SWidget> Focus)
{
	APlayerController* P = PC(); if (!P) return;
	if (bOn)
	{
		P->SetShowMouseCursor(false);
		FInputModeUIOnly M; if (Focus.IsValid()) M.SetWidgetToFocus(Focus); P->SetInputMode(M);
		if (Focus.IsValid()) FSlateApplication::Get().SetAllUserFocus(Focus, EFocusCause::SetDirectly);
	}
	else { P->SetInputMode(FInputModeGameOnly()); FSlateApplication::Get().SetAllUserFocusToGameViewport(); }
}

void AAsaDirector::ShowTitle()
{
	if (!GEngine || !GEngine->GameViewport) return;
	if (AAsaCharacter* Pl = Player()) Pl->bFrozen = true;
	UGameplayStatics::SetGamePaused(this, true);
	TSharedPtr<SAsaTitle> T;
	GEngine->GameViewport->AddViewportWidgetContent(SAssignNew(T, SAsaTitle).bHasSave(false).OnPick(FAsaOnPick::CreateUObject(this, &AAsaDirector::OnTitlePick)), 20);
	TitleW = T; MenuMode(true, T->Menu);
}

void AAsaDirector::OnTitlePick(int32 Item)
{
	switch (Item)
	{
	case SAsaTitle::Settings: ShowSettings(TitleW.IsValid() ? StaticCastSharedPtr<SAsaTitle>(TitleW)->Menu : nullptr); return;
	case SAsaTitle::Quit: if (APlayerController* P = PC()) P->ConsoleCommand(TEXT("quit")); return;
	default: break;   // 이어 하기·장 고르기·크레딧은 저장 붙인 뒤 → 지금은 처음부터
	}
	if (GEngine && GEngine->GameViewport && TitleW.IsValid()) GEngine->GameViewport->RemoveViewportWidgetContent(TitleW.ToSharedRef());
	TitleW.Reset(); MenuMode(false, nullptr);
	UGameplayStatics::SetGamePaused(this, false);
	if (AAsaCharacter* Pl = Player()) Pl->bFrozen = false;
	StartChapter(0);
}

void AAsaDirector::ShowPause()
{
	if (!GEngine || !GEngine->GameViewport) return;
	UGameplayStatics::SetGamePaused(this, true);
	const int32 Era = Chapters.IsValidIndex(Chap) ? (int32)Num(Chapters[Chap]->AsObject(), TEXT("era"), 2026) : 2026;
	const FString Title = Chapters.IsValidIndex(Chap) ? Chapters[Chap]->AsObject()->GetStringField(TEXT("title")) : FString();
	TSharedPtr<SAsaPause> W;
	GEngine->GameViewport->AddViewportWidgetContent(SAssignNew(W, SAsaPause)
		.Era(FText::FromString(FString::Printf(TEXT("%d · %d장"), Era, Chap)))
		.Chapter(FText::FromString(Title)).Frame(0)
		.OnPick(FAsaOnPick::CreateUObject(this, &AAsaDirector::OnPausePick)), 20);
	PauseW = W; MenuMode(true, W->Menu);
}

void AAsaDirector::OnPausePick(int32 Item)
{
	if (Item == SAsaPause::Settings) { ShowSettings(PauseW.IsValid() ? StaticCastSharedPtr<SAsaPause>(PauseW)->Menu : nullptr); return; }
	if (GEngine && GEngine->GameViewport && PauseW.IsValid()) GEngine->GameViewport->RemoveViewportWidgetContent(PauseW.ToSharedRef());
	PauseW.Reset(); MenuMode(false, nullptr);
	UGameplayStatics::SetGamePaused(this, false);
	if (Item == SAsaPause::Notebook) bNotebookOpen = true;
	else if (Item == SAsaPause::RestartChapter) StartChapter(Chap);
	else if (Item == SAsaPause::ToTitle) UGameplayStatics::OpenLevel(this, FName(*UGameplayStatics::GetCurrentLevelName(this)));
}

void AAsaDirector::ShowSettings(TSharedPtr<SWidget> Back)
{
	if (!GEngine || !GEngine->GameViewport) return;
	TSharedPtr<SAsaSettings> W;
	GEngine->GameViewport->AddViewportWidgetContent(SAssignNew(W, SAsaSettings).OnClose(FSimpleDelegate::CreateLambda([this, Back]
	{
		if (GEngine && GEngine->GameViewport && SettingsW.IsValid()) GEngine->GameViewport->RemoveViewportWidgetContent(SettingsW.ToSharedRef());
		SettingsW.Reset(); FAsaSettings::Get().Save();
		MenuMode(true, Back);
	})), 30);
	SettingsW = W; MenuMode(true, W);
}
