// 필름 카메라 · 장 전환 · 저장 · 시작 화면 무대 — 설명은 AsaFilm.h. 컴파일 전 초안.
#include "AsaFilm.h"
#include "AsaUI.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Text/STextBlock.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/SBoxPanel.h"
#include "Kismet/GameplayStatics.h"
#include "GameFramework/PlayerController.h"
#include "Camera/CameraActor.h"
#include "EngineUtils.h"

#define LOCTEXT_NAMESPACE "AsaFilm"

static float JNum(const TSharedPtr<FJsonObject>& O, const TCHAR* K, float D) { double V; return O.IsValid() && O->TryGetNumberField(K, V) ? (float)V : D; }
static FString JStr(const TSharedPtr<FJsonObject>& O, const TCHAR* K) { FString V; if (O.IsValid()) O->TryGetStringField(K, V); return V; }
static bool JVec(const TSharedPtr<FJsonObject>& O, const TCHAR* K, FVector& Out)
{
	// story.json 의 at/look 은 언리얼 cm [x, y, z]
	const TArray<TSharedPtr<FJsonValue>>* A;
	if (!O.IsValid() || !O->TryGetArrayField(K, A) || A->Num() < 3) return false;
	Out = FVector((*A)[0]->AsNumber(), (*A)[1]->AsNumber(), (*A)[2]->AsNumber());
	return true;
}

// ───────────────────────── 구도 ─────────────────────────
FAsaShotSpec FAsaShotSpec::FromJson(const TSharedPtr<FJsonObject>& Step)
{
	FAsaShotSpec S;
	S.N = (int32)JNum(Step, TEXT("n"), 0);
	JVec(Step, TEXT("at"), S.At);
	S.R = JNum(Step, TEXT("r"), 450.f);
	S.bHasLook = JVec(Step, TEXT("look"), S.Look);
	double Y, P;
	if (Step->TryGetNumberField(TEXT("yaw"), Y) && Step->TryGetNumberField(TEXT("pitch"), P)) { S.Yaw = Y; S.Pitch = P; S.bHasAngles = true; }
	S.EyeZ = JNum(Step, TEXT("eye_z"), 0.f);
	// 옛 키 tol 하나만 있으면 yaw 에 씀(예전 판정과 같은 너그러움)
	S.YawTol = JNum(Step, TEXT("yaw_tol"), JNum(Step, TEXT("tol"), 12.f));
	S.PitchTol = JNum(Step, TEXT("pitch_tol"), S.bHasAngles ? 10.f : S.YawTol + 25.f);
	S.ZTol = JNum(Step, TEXT("z_tol"), 6.f);
	S.Overlay = JStr(Step, TEXT("overlay"));
	S.Note = JStr(Step, TEXT("note"));
	return S;
}

FRotator FAsaShotSpec::Want(const FVector& Eye) const
{
	if (bHasAngles) return FRotator(Pitch, Yaw, 0.f);
	if (bHasLook) { const FRotator R = (Look - Eye).Rotation(); return FRotator(R.Pitch, R.Yaw, 0.f); }
	return FRotator::ZeroRotator;
}

FAsaMatch FAsaFilmCamera::Evaluate(const FVector& Eye, const FRotator& View, const FAsaShotSpec* S) const
{
	FAsaMatch M;
	if (!S) return M;
	const FVector D = Eye - S->At;
	M.bIn = D.Size2D() < S->R && FMath::Abs(D.Z) < 450.f;
	if (!M.bIn) return M;
	const FRotator W = S->Want(Eye);
	M.DYaw = FRotator::NormalizeAxis(View.Yaw - W.Yaw);
	M.DPitch = FRotator::NormalizeAxis(View.Pitch - W.Pitch);
	M.DZ = S->EyeZ > 0.f ? Eye.Z - S->EyeZ : 0.f;
	auto Part = [](float Dv, float Tol) { return FMath::Clamp(1.f - FMath::Abs(Dv) / (Tol * 2.5f), 0.f, 1.f); };
	M.Score = Part(M.DYaw, S->YawTol) * Part(M.DPitch, S->PitchTol) * (S->EyeZ > 0.f ? Part(M.DZ, S->ZTol) : 1.f);
	M.bAligned = FMath::Abs(M.DYaw) < S->YawTol && FMath::Abs(M.DPitch) < S->PitchTol && (S->EyeZ <= 0.f || FMath::Abs(M.DZ) < S->ZTol);
	return M;
}

// ───────────────────────── 카메라 ─────────────────────────
void FAsaFilmCamera::Raise(bool bUp)
{
	if (bUp && !bHasCamera) return;
	if (bUp == bRaised) return;
	bRaised = bUp;
	Play(bUp ? TEXT("raise") : TEXT("lower"));
	if (bUp && bLoaded && !bCounterIntroDone) { bCounterIntroDone = true; BigT = 0.f; }
}

bool FAsaFilmCamera::Shutter()
{
	if (!bRaised || BlackT >= 0.f) return false;
	// 필름 없음·다 씀·구도 틀림: 셔터가 잠긴 소리만(글자 안내 없음)
	if (!bLoaded || Left <= 0 || !Spec || !Match.bAligned || Taken.Contains(Spec->N)) { Play(TEXT("shutter_dry")); return false; }
	Play(TEXT("shutter_film"));
	BlackT = 0.f; AdvanceAt = 0.42f;
	--Left; Taken.Add(Spec->N);
	return true;
}

void FAsaFilmCamera::Tick(float Dt)
{
	RaiseA = FMath::FInterpConstantTo(RaiseA, bRaised ? 1.f : 0.f, Dt, 1.f / 0.18f);
	if (BlackT >= 0.f)
	{
		BlackT += Dt;
		// 한 박자: 0.1초 완전 검정 → 0.22초에 걸쳐 열림
		BlackA = BlackT < 0.1f ? 1.f : FMath::Clamp(1.f - (BlackT - 0.1f) / 0.22f, 0.f, 1.f);
		if (AdvanceAt >= 0.f && BlackT >= AdvanceAt) { Play(TEXT("film_advance")); AdvanceAt = -1.f; }
		if (BlackT > 0.9f) { BlackT = -1.f; BlackA = 0.f; }
	}
	if (BigT >= 0.f)
	{
		BigT += Dt;
		BigCounterA = BigT < 1.8f ? FMath::Min(1.f, BigT / 0.25f) : FMath::Clamp(1.f - (BigT - 1.8f) / 0.7f, 0.f, 1.f);
		if (BigT > 2.5f) { BigT = -1.f; BigCounterA = 0.f; }
	}
}

void FAsaFilmCamera::Write(UAsaSave* S) const
{
	if (!S) return;
	S->bHasCamera = bHasCamera; S->bFilmLoaded = bLoaded; S->FramesLeft = Left; S->Taken = Taken; S->bCounterIntroDone = bCounterIntroDone;
}

void FAsaFilmCamera::Read(const UAsaSave* S)
{
	if (!S) return;
	bHasCamera = S->bHasCamera; bLoaded = S->bFilmLoaded; Left = S->FramesLeft; Taken = S->Taken; bCounterIntroDone = S->bCounterIntroDone;
}

// ───────────────────────── 파인더 화면 ─────────────────────────
// 1080p 기준 자리(시안 viewfinder.html): 밝은 테 330,170 1260×740 / 초점 창 120×78 가운데 / 아래 글 930 / 남은 컷 오른쪽 위
static const FLinearColor VfLine(1.f, 0.957f, 0.871f, 0.82f);     // #FFF4DE
static const FLinearColor VfOk(0.91f, 0.66f, 0.36f, 1.f);          // #E8A85C

const FSlateBrush* SAsaViewfinder::OverlayBrush() const
{
	if (!Cam || !Cam->Spec || Cam->Spec->Overlay.IsEmpty()) return nullptr;
	return AsaUI::Image(Cam->Spec->Overlay, FVector2D(1260, 740));
}

void SAsaViewfinder::Construct(const FArguments& Args)
{
	Cam = Args._Camera;
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FSlateBrush* Line = AsaUI::Image(TEXT("key_frame.png"), FVector2D(32, 32), 0.4f);   // 가는 테두리 9칸 그림 재사용
	auto A = [this] { return Cam ? Cam->RaiseA : 0.f; };

	ChildSlot
	[
		SNew(SOverlay)
		.Visibility_Lambda([A] { return A() > 0.01f ? EVisibility::HitTestInvisible : EVisibility::Collapsed; })
		// 주변 어둡게
		+ SOverlay::Slot()[ SNew(SImage).Image(AsaUI::Image(TEXT("viewfinder_mask.png"), FVector2D(1920, 1080)))
			.ColorAndOpacity_Lambda([A] { return FLinearColor(1, 1, 1, A()); }) ]
		// 노트 연필 구도(겹침): 맞을수록 조금 옅어짐(겹치면 선이 장면에 녹아듦)
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(330, 170, 0, 0)
		[
			SNew(SBox).WidthOverride(1260).HeightOverride(740)
			[
				SNew(SImage).Image_Lambda([this] { return OverlayBrush(); })
				.Visibility_Lambda([this] { return OverlayBrush() ? EVisibility::HitTestInvisible : EVisibility::Collapsed; })
				.ColorAndOpacity_Lambda([this, A] { const float S = Cam ? Cam->Match.Score : 0.f; return FLinearColor(1, 1, 1, A() * FMath::Lerp(0.5f, 0.32f, S)); })
			]
		]
		// 밝은 테
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(330, 170, 0, 0)
		[
			SNew(SBox).WidthOverride(1260).HeightOverride(740)
			[
				SNew(SBorder).BorderImage(Line).Padding(0)
				.BorderBackgroundColor_Lambda([this, A] { const bool bOk = Cam && Cam->Match.bAligned; FLinearColor C = bOk ? VfOk : VfLine; C.A *= A(); return C; })
			]
		]
		// 초점 창
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[
			SNew(SBox).WidthOverride(120).HeightOverride(78)
			[
				SNew(SBorder).BorderImage(Line).Padding(0).BorderBackgroundColor_Lambda([A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.55f * A()); })
				[ SNew(SImage).Image(White).ColorAndOpacity_Lambda([A] { return FLinearColor(1.f, 0.94f, 0.78f, 0.08f * A()); }) ]
			]
		]
		// 노트 한 줄
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(330, 930, 0, 0)
		[
			SNew(STextBlock).Font(AsaUI::Sans(18))
			.Text_Lambda([this] { return Cam && Cam->Spec && !Cam->Spec->Note.IsEmpty()
				? FText::Format(LOCTEXT("NoteLine", "노트 {0} · 「{1}」"), FText::AsNumber(Cam->Spec->N), FText::FromString(Cam->Spec->Note)) : FText::GetEmpty(); })
			.ColorAndOpacity_Lambda([A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.85f * A()); })
		]
		// 남은 컷(작게, 오른쪽 위) — 필름이 들어 있을 때만
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Top).Padding(0, 112, 330, 0)
		[
			SNew(SHorizontalBox)
			.Visibility_Lambda([this] { return Cam && Cam->bLoaded ? EVisibility::HitTestInvisible : EVisibility::Collapsed; })
			+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(0, 0, 10, 0)
			[ SNew(STextBlock).Font(AsaUI::Sans(14)).Text(LOCTEXT("Left", "남은 컷"))
				.ColorAndOpacity_Lambda([this, A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.63f * A() * (1.f - Cam->BigCounterA)); }) ]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				SNew(SBox).WidthOverride(44).HeightOverride(44).HAlign(HAlign_Center).VAlign(VAlign_Center)
				[ SNew(STextBlock).Font(AsaUI::Sans(20, true)).Text_Lambda([this] { return FText::AsNumber(Cam->Left); })
					.ColorAndOpacity_Lambda([this, A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.9f * A() * (1.f - Cam->BigCounterA)); }) ]
			]
		]
		// 남은 컷(처음 한 번만 크게, 테 바깥 오른쪽)
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Top).Padding(0, 170, 120, 0)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Right)
			[ SNew(STextBlock).Font(AsaUI::Sans(120)).Text_Lambda([this] { return FText::AsNumber(Cam->Left); })
				.ColorAndOpacity_Lambda([this, A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.92f * A() * Cam->BigCounterA); }) ]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Right)
			[ SNew(STextBlock).Font(AsaUI::Sans(16)).Text(LOCTEXT("Left2", "남은 컷"))
				.ColorAndOpacity_Lambda([this, A] { return FLinearColor(1.f, 0.957f, 0.871f, 0.7f * A() * Cam->BigCounterA); }) ]
		]
		// 셔터 암전(파인더보다 위, 화면 전체)
		+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity_Lambda([this] { return FLinearColor(0, 0, 0, Cam ? Cam->BlackA : 0.f); }) ]
	];
}

// ───────────────────────── 장 전환 ─────────────────────────
EAsaCut FAsaChapterFlow::CutAfter(const TSharedPtr<FJsonObject>& C)
{
	const FString K = JStr(C, TEXT("cut"));
	if (K == TEXT("wind")) return EAsaCut::Wind;
	if (K == TEXT("cut")) return EAsaCut::Cut;
	return JNum(C, TEXT("era"), 2026) < 2030 ? EAsaCut::Wind : EAsaCut::Cut;   // 2026 장 끝 = 감기, 2036 장 끝 = 컷
}

void FAsaChapterFlow::Begin(EAsaCut Kind, TFunction<void()> OnSwap)
{
	K = Kind; Swap = MoveTemp(OnSwap); T = 0.f; Phase = 1;
	if (K == EAsaCut::Cut) A = 1.f;    // 컷: 바로 검정
}

float FAsaChapterFlow::Tick(float Dt)
{
	if (Phase == 0) return 0.f;
	T += Dt;
	auto Next = [this] { ++Phase; T = 0.f; };
	if (K == EAsaCut::Wind)
	{
		switch (Phase)
		{
		case 1: A = FMath::Clamp(T / WindOut, 0.f, 1.f); if (T >= WindOut) Next(); break;            // 어두워짐
		case 2: A = 1.f; if (T >= WindPre) { if (PlaySound) PlaySound(TEXT("film_advance")); Next(); } break;
		case 3: A = 1.f; if (T >= WindSound) { if (Swap) Swap(); Swap = nullptr; Next(); } break;   // 소리 끝날 때 장 바꿈
		case 4: A = 1.f; if (T >= WindPost) Next(); break;
		case 5: A = 1.f - FMath::Clamp(T / WindIn, 0.f, 1.f); if (T >= WindIn) { Phase = 0; A = 0.f; } break;
		}
	}
	else
	{
		switch (Phase)
		{
		case 1: A = 1.f; if (Swap) Swap(); Swap = nullptr; Next(); break;
		case 2: A = 1.f; if (T >= CutHold) Next(); break;
		case 3: A = 1.f - FMath::Clamp(T / CutIn, 0.f, 1.f); if (T >= CutIn) { Phase = 0; A = 0.f; } break;
		}
	}
	return A;
}

// ───────────────────────── 저장 ─────────────────────────
static const TCHAR* PlaySlot = TEXT("Asagiri_Play");
static const TCHAR* MetaSlot = TEXT("Asagiri_Meta");

UAsaSave* UAsaSave::LoadPlay() { return Cast<UAsaSave>(UGameplayStatics::LoadGameFromSlot(PlaySlot, 0)); }
bool UAsaSave::HasPlay() { return UGameplayStatics::DoesSaveGameExist(PlaySlot, 0); }
void UAsaSave::SavePlay(UAsaSave* S) { if (S) UGameplayStatics::AsyncSaveGameToSlot(S, PlaySlot, 0); }
void UAsaSave::ClearPlay() { UGameplayStatics::DeleteGameInSlot(PlaySlot, 0); }

UAsaSave* UAsaSave::LoadMeta()
{
	if (UAsaSave* S = Cast<UAsaSave>(UGameplayStatics::LoadGameFromSlot(MetaSlot, 0))) return S;
	return Cast<UAsaSave>(UGameplayStatics::CreateSaveGameObject(UAsaSave::StaticClass()));
}

void UAsaSave::MarkEnding()
{
	UAsaSave* M = LoadMeta(); M->bEndingSeen = true; ++M->EndingCount;
	UGameplayStatics::SaveGameToSlot(M, MetaSlot, 0);    // 크레딧 중 꺼도 남게 바로(동기) 저장
}

void UAsaSave::MarkChapterSeen(const FString& Id)
{
	UAsaSave* M = LoadMeta();
	if (Id.IsEmpty() || M->ChaptersSeen.Contains(Id)) return;
	M->ChaptersSeen.Add(Id);
	UGameplayStatics::AsyncSaveGameToSlot(M, MetaSlot, 0);
}

// ───────────────────────── 시작 화면 무대 ─────────────────────────
AAsaTitleStage::AAsaTitleStage()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.bTickEvenWhenPaused = true;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

void AAsaTitleStage::Enter(APlayerController* PC)
{
	for (TActorIterator<AActor> It(GetWorld()); It; ++It)
	{
		if (It->ActorHasTag(TEXT("title_cam"))) Cam = *It;
		if (It->ActorHasTag(TEXT("title_umbrella"))) Umbrella = *It;
	}
	const UAsaSave* Meta = UAsaSave::LoadMeta();
	if (Umbrella)
	{
		const bool bShow = Meta && Meta->bEndingSeen;
		Umbrella->SetActorHiddenInGame(!bShow);
		Umbrella->SetActorEnableCollision(false);
	}
	if (Cam && PC)
	{
		CamRot0 = Cam->GetActorRotation();
		PC->SetViewTargetWithBlend(Cam, 0.f);
	}
	bActive = true;
}

void AAsaTitleStage::Leave(APlayerController* PC)
{
	bActive = false;
	if (Cam) Cam->SetActorRotation(CamRot0);
	if (PC && PC->GetPawn()) PC->SetViewTargetWithBlend(PC->GetPawn(), 0.f);
	if (Umbrella) Umbrella->SetActorHiddenInGame(true);   // 게임 안 지학실엔 장면표대로(끝 장 c7_02 에서 Director 가 켬)
}

void AAsaTitleStage::Tick(float Dt)
{
	Super::Tick(Dt);
	if (!bActive || !Cam) return;
	Breath += Dt;
	// 숨 쉬듯 ±0.3°(주기 7초·11초 섞음 — 반복이 눈에 안 띄게)
	const float P = 0.3f * FMath::Sin(Breath * 2.f * PI / 7.f), Y = 0.22f * FMath::Sin(Breath * 2.f * PI / 11.f + 1.3f);
	Cam->SetActorRotation(CamRot0 + FRotator(P, Y, 0.f));
}

#undef LOCTEXT_NAMESPACE
