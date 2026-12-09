#include "AsaUI.h"
#include "AsaScreens.h"
#include "Fonts/CompositeFont.h"
#include "Styling/CoreStyle.h"
#include "Styling/SlateBrush.h"
#include "Brushes/SlateImageBrush.h"
#include "Brushes/SlateBoxBrush.h"
#include "Widgets/SOverlay.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Text/STextBlock.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SSpacer.h"
#include "Widgets/Input/SButton.h"
#include "Framework/Application/SlateApplication.h"
#include "GameFramework/GameUserSettings.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Misc/ConfigCacheIni.h"
#include "Misc/Paths.h"
#include "Engine/Engine.h"
#include "InputCoreTypes.h"

#define LOCTEXT_NAMESPACE "AsaUI"

// ───────────────────────── 글꼴 ─────────────────────────
namespace
{
	FString FontPath(const TCHAR* File) { return FPaths::ProjectContentDir() / TEXT("Fonts") / File; }

	// 일본어 가나·한자·전각 기호 → 일본어 글꼴로(고운바탕엔 가나·한자가 없음)
	void AddJapanese(FCompositeFont& CF, const TCHAR* File)
	{
		FCompositeSubFont& Sub = CF.SubTypefaces.AddDefaulted_GetRef();
		Sub.Typeface.AppendFont(TEXT("Regular"), FontPath(File), EFontHinting::Default, EFontLoadingPolicy::LazyLoad);
		auto R = [&Sub](int32 A, int32 B) { Sub.CharacterRanges.Add(FInt32Range(FInt32Range::BoundsType::Inclusive(A), FInt32Range::BoundsType::Inclusive(B))); };
		R(0x3000, 0x30FF);   // 기호·히라가나·가타카나
		R(0x31F0, 0x31FF);   // 가타카나 확장
		R(0x3400, 0x4DBF);   // 한자 확장 A
		R(0x4E00, 0x9FFF);   // 한자
		R(0xFF00, 0xFFEF);   // 전각
	}

	TSharedPtr<const FCompositeFont> MakeFont(const TCHAR* Main, const TCHAR* Jp)
	{
		TSharedRef<FCompositeFont> CF = MakeShared<FStandaloneCompositeFont>(NAME_None, FontPath(Main), EFontHinting::Default, EFontLoadingPolicy::LazyLoad);
		if (Jp) AddJapanese(*CF, Jp);
		return CF;
	}
}

FSlateFontInfo AsaUI::Serif(int32 Size)
{
	static TSharedPtr<const FCompositeFont> F = MakeFont(TEXT("GowunBatang-Regular.ttf"), TEXT("ShipporiMincho-Regular-JIS.ttf"));
	return FSlateFontInfo(F, Size);
}

FSlateFontInfo AsaUI::Sans(int32 Size, bool bMedium)
{
	static TSharedPtr<const FCompositeFont> R = MakeFont(TEXT("PretendardJP-Regular.otf"), nullptr);
	static TSharedPtr<const FCompositeFont> M = MakeFont(TEXT("PretendardJP-Medium.otf"), nullptr);
	return FSlateFontInfo(bMedium ? M : R, Size);
}

FSlateFontInfo AsaUI::Hand(int32 Size)
{
	static TSharedPtr<const FCompositeFont> F = MakeFont(TEXT("NanumPenScript-Regular.ttf"), nullptr);
	return FSlateFontInfo(F, Size);
}

const FSlateBrush* AsaUI::Image(const FString& Name, FVector2D Size, float BoxMargin)
{
	static TMap<FString, TSharedPtr<FSlateBrush>> Cache;
	if (TSharedPtr<FSlateBrush>* B = Cache.Find(Name)) return B->Get();
	const FString Path = FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("UI") / Name);
	TSharedPtr<FSlateBrush> B = BoxMargin > 0.f
		? StaticCastSharedRef<FSlateBrush>(MakeShared<FSlateBoxBrush>(FName(*Path), FMargin(BoxMargin), FLinearColor::White))
		: StaticCastSharedRef<FSlateBrush>(MakeShared<FSlateImageBrush>(FName(*Path), Size));
	B->ImageSize = Size;
	Cache.Add(Name, B);
	return B.Get();
}

const FLinearColor AsaUI::Paper = FLinearColor(FColor(0xEE, 0xEA, 0xE1));
const FLinearColor AsaUI::Ink   = FLinearColor(FColor(0x22, 0x28, 0x2D));
const FLinearColor AsaUI::Rain  = FLinearColor(FColor(0x7D, 0x8C, 0x95));
const FLinearColor AsaUI::Amber = FLinearColor(FColor(0xC9, 0x8B, 0x45));
const FLinearColor AsaUI::Clean = FLinearColor(FColor(0xF4, 0xF6, 0xF7));
const FLinearColor AsaUI::Light = FLinearColor(FColor(0xF3, 0xF1, 0xEC));
const FLinearColor AsaUI::Blue  = FLinearColor(FColor(0x2F, 0x4E, 0x9C));
const FLinearColor AsaUI::Red   = FLinearColor(FColor(0xE0, 0x50, 0x3C));

// ───────────────────────── 설정 저장·적용 ─────────────────────────
static const TCHAR* SEC = TEXT("Asagiri.Settings");

FAsaSettings::FOnChanged& FAsaSettings::OnChanged()
{
	static FOnChanged D; return D;
}

FAsaSettings& FAsaSettings::Get()
{
	static FAsaSettings S; static bool bLoaded = false;
	if (!bLoaded) { bLoaded = true; S.Load(); }
	return S;
}

void FAsaSettings::Load()
{
	const FString& Ini = GGameUserSettingsIni;
	GConfig->GetInt(SEC, TEXT("Quality"), Quality, Ini);
	GConfig->GetFloat(SEC, TEXT("Brightness"), Brightness, Ini);
	GConfig->GetFloat(SEC, TEXT("FOV"), FOV, Ini);
	GConfig->GetInt(SEC, TEXT("HeadBob"), HeadBob, Ini);
	GConfig->GetFloat(SEC, TEXT("MouseSens"), MouseSens, Ini);
	GConfig->GetBool(SEC, TEXT("InvertY"), bInvertY, Ini);
	GConfig->GetFloat(SEC, TEXT("VolMaster"), VolMaster, Ini);
	GConfig->GetFloat(SEC, TEXT("VolMusic"), VolMusic, Ini);
	GConfig->GetFloat(SEC, TEXT("VolAmbient"), VolAmbient, Ini);
	GConfig->GetString(SEC, TEXT("Language"), Language, Ini);
	GConfig->GetInt(SEC, TEXT("SubSize"), SubSize, Ini);
	GConfig->GetBool(SEC, TEXT("SubBack"), bSubBack, Ini);
	GConfig->GetBool(SEC, TEXT("WalkVideo"), bWalkVideo, Ini);
	GConfig->GetBool(SEC, TEXT("WalkVideoSubs"), bWalkVideoSubs, Ini);
	GConfig->GetBool(SEC, TEXT("LessMotion"), bLessMotion, Ini);
	GConfig->GetBool(SEC, TEXT("LessFlash"), bLessFlash, Ini);
	GConfig->GetFloat(SEC, TEXT("PadSens"), PadSens, Ini);
	GConfig->GetBool(SEC, TEXT("FinderHold"), bFinderHold, Ini);
	GConfig->GetBool(SEC, TEXT("Rumble"), bRumble, Ini);
	GConfig->GetInt(SEC, TEXT("PadGlyphs"), PadGlyphs, Ini);
	if (UGameUserSettings* GS = GEngine ? GEngine->GetGameUserSettings() : nullptr)
	{
		Resolution = GS->GetScreenResolution();
		WindowMode = GS->GetFullscreenMode() == EWindowMode::Fullscreen ? 0 : GS->GetFullscreenMode() == EWindowMode::WindowedFullscreen ? 1 : 2;
		FrameLimit = FMath::RoundToInt(GS->GetFrameRateLimit());
		bVSync = GS->IsVSyncEnabled();
	}
}

void FAsaSettings::Save() const
{
	const FString& Ini = GGameUserSettingsIni;
	GConfig->SetInt(SEC, TEXT("Quality"), Quality, Ini);
	GConfig->SetFloat(SEC, TEXT("Brightness"), Brightness, Ini);
	GConfig->SetFloat(SEC, TEXT("FOV"), FOV, Ini);
	GConfig->SetInt(SEC, TEXT("HeadBob"), HeadBob, Ini);
	GConfig->SetFloat(SEC, TEXT("MouseSens"), MouseSens, Ini);
	GConfig->SetBool(SEC, TEXT("InvertY"), bInvertY, Ini);
	GConfig->SetFloat(SEC, TEXT("VolMaster"), VolMaster, Ini);
	GConfig->SetFloat(SEC, TEXT("VolMusic"), VolMusic, Ini);
	GConfig->SetFloat(SEC, TEXT("VolAmbient"), VolAmbient, Ini);
	GConfig->SetString(SEC, TEXT("Language"), *Language, Ini);
	GConfig->SetInt(SEC, TEXT("SubSize"), SubSize, Ini);
	GConfig->SetBool(SEC, TEXT("SubBack"), bSubBack, Ini);
	GConfig->SetBool(SEC, TEXT("WalkVideo"), bWalkVideo, Ini);
	GConfig->SetBool(SEC, TEXT("WalkVideoSubs"), bWalkVideoSubs, Ini);
	GConfig->SetBool(SEC, TEXT("LessMotion"), bLessMotion, Ini);
	GConfig->SetBool(SEC, TEXT("LessFlash"), bLessFlash, Ini);
	GConfig->SetFloat(SEC, TEXT("PadSens"), PadSens, Ini);
	GConfig->SetBool(SEC, TEXT("FinderHold"), bFinderHold, Ini);
	GConfig->SetBool(SEC, TEXT("Rumble"), bRumble, Ini);
	GConfig->SetInt(SEC, TEXT("PadGlyphs"), PadGlyphs, Ini);
	GConfig->Flush(false, Ini);
}

void FAsaSettings::ApplyEngine() const
{
	UGameUserSettings* GS = GEngine ? GEngine->GetGameUserSettings() : nullptr;
	if (!GS) return;
	GS->SetScreenResolution(Resolution);
	GS->SetFullscreenMode(WindowMode == 0 ? EWindowMode::Fullscreen : WindowMode == 1 ? EWindowMode::WindowedFullscreen : EWindowMode::Windowed);
	GS->SetVSyncEnabled(bVSync);
	GS->SetFrameRateLimit((float)FrameLimit);
	GS->ApplySettings(false);
}

// ───────────────────────── 메뉴 줄 ─────────────────────────
void SAsaMenu::Construct(const FArguments& Args)
{
	OnPick = Args._OnPick; OnBack = Args._OnBack; Off = Args._Disabled;
	Off.SetNum(Args._Items.Num());
	const bool bPaper = Args._Paper && !Args._Dark;
	const FLinearColor Fg = Args._Dark ? AsaUI::Light : bPaper ? AsaUI::Blue : AsaUI::Ink;
	const float LineH = Args._LineHeight > 0.f ? Args._LineHeight : Args._FontSize * 1.75f;
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FSlateBrush* Circle = AsaUI::Image(TEXT("red_circle.png"), FVector2D(128, 48));
	TSharedRef<SVerticalBox> Box = SNew(SVerticalBox);
	for (int32 i = 0; i < Args._Items.Num(); ++i)
	{
		TSharedRef<SWidget> Mark = bPaper
			// 종이: 글자 뒤 빨간 연필 동그라미(글자보다 조금 크게)
			// 고를 때마다 연필로 새로 그리는 느낌: 0.14초에 커지며 진해지고, 기울기는 그때그때 조금 다름(움직임 줄이기면 바로)
			? StaticCastSharedRef<SWidget>(SNew(SImage).Image(Circle).Visibility(EVisibility::HitTestInvisible)
				.ColorAndOpacity_Lambda([this, i] { return FSlateColor(FLinearColor(1, 1, 1, Sel == i ? DrawA() : 0.f)); })
				.RenderTransformPivot(FVector2D(0.5f, 0.5f))
				.RenderTransform_Lambda([this, i]
				{
					const float a = Sel == i ? DrawA() : 1.f;
					return FSlateRenderTransform(FScale2D(0.9f + 0.1f * a), FVector2D::ZeroVector).Concatenate(FSlateRenderTransform(FQuat2D(FMath::DegreesToRadians(SelTilt))));
				}))
			// 어두운 바탕: 앞 빨간 선
			: StaticCastSharedRef<SWidget>(SNew(SBox).HAlign(HAlign_Left).VAlign(VAlign_Center).Padding(FMargin(-38, 0, 0, 0))
				[ SNew(SBox).WidthOverride(22).HeightOverride(3)[ SNew(SImage).Image(White).ColorAndOpacity_Lambda([this, i] { return FSlateColor(AsaUI::Red.CopyWithNewOpacity(Sel == i ? 1.f : 0.f)); }) ] ]);
		Box->AddSlot().AutoHeight()
		[
			SNew(SBox).HeightOverride(LineH).VAlign(VAlign_Center)
			[
				SNew(SButton).ButtonStyle(&FCoreStyle::Get().GetWidgetStyle<FButtonStyle>("NoBorder")).ContentPadding(0).IsFocusable(false)
				.OnHovered_Lambda([this, i] { if (!Off[i]) SetSel(i); })
				.OnClicked_Lambda([this, i] { if (!Off[i]) { SetSel(i); OnPick.ExecuteIfBound(i); } return FReply::Handled(); })
				[
					SNew(SOverlay)
					+ SOverlay::Slot().Padding(FMargin(-26, -14, -34, -14))[ Mark ]
					+ SOverlay::Slot()
					[
						SNew(STextBlock).Text(Args._Items[i]).Font(AsaUI::Serif(Args._FontSize))
						.ColorAndOpacity_Lambda([this, i, Fg] { return FSlateColor(Fg.CopyWithNewOpacity(Off[i] ? 0.38f : 0.92f)); })
					]
				]
			]
		];
	}
	ChildSlot[ Box ];
	while (Sel < Off.Num() && Off[Sel]) ++Sel;
}

void SAsaMenu::SetSel(int32 i)
{
	if (i == Sel) return;
	Sel = i;
	SelT = FSlateApplication::Get().GetCurrentTime();
	SelTilt = FMath::Lerp(-4.f, 3.f, FMath::Frac(FMath::Sin(float(++SelSeed) * 12.9898f) * 43758.547f));
}

float SAsaMenu::DrawA() const
{
	if (FAsaSettings::Get().bLessMotion) return 1.f;
	const float t = FMath::Clamp(float(FSlateApplication::Get().GetCurrentTime() - SelT) / 0.14f, 0.f, 1.f);
	return 1.f - (1.f - t) * (1.f - t);
}

void SAsaMenu::Move(int32 D)
{
	const int32 N = Off.Num(); if (!N) return;
	int32 S = Sel;
	for (int32 k = 0; k < N; ++k) { S = (S + D + N) % N; if (!Off[S]) break; }
	SetSel(S);
}

FReply SAsaMenu::OnKeyDown(const FGeometry& G, const FKeyEvent& E)
{
	const FKey K = E.GetKey();
	if (K == EKeys::Up || K == EKeys::W || K == EKeys::Gamepad_DPad_Up || K == EKeys::Gamepad_LeftStick_Up) { Move(-1); return FReply::Handled(); }
	if (K == EKeys::Down || K == EKeys::S || K == EKeys::Gamepad_DPad_Down || K == EKeys::Gamepad_LeftStick_Down) { Move(1); return FReply::Handled(); }
	if (K == EKeys::Enter || K == EKeys::SpaceBar || K == EKeys::Gamepad_FaceButton_Bottom) { OnPick.ExecuteIfBound(Sel); return FReply::Handled(); }
	if (K == EKeys::Escape || K == EKeys::Gamepad_FaceButton_Right || K == EKeys::Gamepad_Special_Right) { OnBack.ExecuteIfBound(); return FReply::Handled(); }
	return FReply::Unhandled();
}

// 키 안내는 AsaScreens 의 AsaKeyHint(입력 장치 따라 키캡 ↔ 패드 그림)

// ───────────────────────── 시작 화면 ─────────────────────────
void SAsaTitle::Construct(const FArguments& Args)
{
	// 위치는 시안 docs/ui/mock/title.jpg 와 같음(1080p 기준). 종이는 -1.1° 기울어 붙어 있어 메뉴도 같이 기울임.
	const FSlateRenderTransform Tilt(FQuat2D(FMath::DegreesToRadians(-1.1f)));
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(60, 30, 0, 0)
		[ SNew(SImage).Image(AsaUI::Image(TEXT("title_sheet.png"), FVector2D(820, 1020))) ]
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(228, 556, 0, 0)
		[
			SNew(SBox).RenderTransform(Tilt).RenderTransformPivot(FVector2D(0.f, 0.f))
			[
				SAssignNew(Menu, SAsaMenu).FontSize(29).LineHeight(51.f).OnPick(Args._OnPick)
				.Items(TArray<FText>{ LOCTEXT("Continue", "이어 걷기"), LOCTEXT("New", "처음부터"), LOCTEXT("Chapters", "장 고르기"),
				         LOCTEXT("Settings", "설정"), LOCTEXT("Credits", "만든 사람들"), LOCTEXT("Quit", "끝내기") })
				.Disabled(TArray<bool>{ !Args._bHasSave, false, !Args._bHasSave, false, false, false })
			]
		]
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 80, 56)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Confirm, LOCTEXT("Pick", "고르기"), AsaUI::Ink) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Back, LOCTEXT("Back", "뒤로"), AsaUI::Ink) ]
		]
	];
}

// ───────────────────────── 일시정지 ─────────────────────────
void SAsaPause::Construct(const FArguments& Args)
{
	// 사진부 일지 한 장(pause_page.png: 「写真部 日誌」, 날씨 칸 晴·曇·雨, 줄). 장 이름·날짜·컷 수·메뉴만 Slate 글자.
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FSlateRenderTransform Tilt(FQuat2D(FMath::DegreesToRadians(-0.6f)));
	const int32 Frame = Args._Frame;
	ChildSlot
	[
		SNew(SOverlay)
		// 화면 어둡게(흐림·채도 빼기는 포스트 프로세스 쪽: UI_v10.md 3-2)
		+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity(FLinearColor(0.08f, 0.095f, 0.11f, 0.18f)) ]   // 배경이 더 보이게(2026-12-09)
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(70, 0, 0, 0)
		[ SNew(SImage).Image(AsaUI::Image(TEXT("pause_page.png"), FVector2D(780, 1080))) ]
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(166, 112, 0, 0)
		[
			SNew(SBox).RenderTransform(Tilt)
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight()[ SNew(STextBlock).Text(Args._Chapter).Font(AsaUI::Serif(44)).ColorAndOpacity(AsaUI::Blue) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 18, 0, 0)[ SNew(STextBlock).Text(Args._Era).Font(AsaUI::Sans(17)).ColorAndOpacity(AsaUI::Blue) ]
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Right).Padding(0, 30, 90, 0)
				[
					// 컷 수 도장(빨간 테두리)
					SNew(SBorder).Visibility(Frame > 0 ? EVisibility::Visible : EVisibility::Collapsed)
					.BorderImage(AsaUI::Image(TEXT("key_frame.png"), FVector2D(32, 32), 0.4f)).BorderBackgroundColor(AsaUI::Red).Padding(FMargin(12, 4))
					[ SNew(STextBlock).Text(FText::FromString(FString::Printf(TEXT("▸ %d / 36"), Frame))).Font(AsaUI::Sans(18, true)).ColorAndOpacity(AsaUI::Red) ]
				]
			]
		]
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(206, 388, 0, 0)
		[
			SNew(SBox).RenderTransform(Tilt)
			[
				SAssignNew(Menu, SAsaMenu).FontSize(31).LineHeight(64.5f).OnPick(Args._OnPick)
				.OnBack(FSimpleDelegate::CreateLambda([P = Args._OnPick] { P.ExecuteIfBound(SAsaPause::Resume); }))
				.Items(TArray<FText>{ LOCTEXT("Resume", "계속 걷기"), LOCTEXT("Note", "노트 보기"), LOCTEXT("Photos", "사진 보기"),
				         LOCTEXT("PSettings", "설정"), LOCTEXT("Restart", "이 장 처음부터"), LOCTEXT("ToTitle", "시작 화면으로") })
			]
		]
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 80, 56)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Pause, LOCTEXT("Resume2", "계속 걷기"), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Confirm, LOCTEXT("Pick2", "고르기"), AsaUI::Light) ]
		]
	];
}

// ───────────────────────── 설정 ─────────────────────────
void SAsaSettings::BuildRows()
{
	FAsaSettings* S = &FAsaSettings::Get();
	UKismetSystemLibrary::GetSupportedFullscreenResolutions(Resolutions);
	if (!Resolutions.Num()) Resolutions = { FIntPoint(1280, 720), FIntPoint(1600, 900), FIntPoint(1920, 1080), FIntPoint(2560, 1440), FIntPoint(3840, 2160) };
	TArray<FText> ResNames; for (const FIntPoint& R : Resolutions) ResNames.Add(FText::FromString(FString::Printf(TEXT("%d × %d"), R.X, R.Y)));
	const TArray<int32> Fps = { 30, 60, 120, 0 };

	auto Choice = [](FText L, TArray<FText> C, TFunction<int32()> G, TFunction<void(int32)> Set, FText Note = FText()) {
		FRow R; R.Label = L; R.Choices = C; R.GetI = G; R.SetI = Set; R.Note = Note; return R; };
	auto Slider = [](FText L, TFunction<float()> G, TFunction<void(float)> Set, FText Note = FText()) {
		FRow R; R.Label = L; R.GetF = G; R.SetF = Set; R.Note = Note; return R; };
	const TArray<FText> OnOff = { LOCTEXT("Off", "끔"), LOCTEXT("On", "켬") };

	TabNames = { LOCTEXT("TScreen", "화면"), LOCTEXT("TSound", "소리"), LOCTEXT("TControl", "조작"), LOCTEXT("TSub", "자막·언어"), LOCTEXT("TWalk", "걷기 영상") };
	Tabs.SetNum(5);
	Tabs[0] = {
		Choice(LOCTEXT("Quality", "화질"), { LOCTEXT("Q0", "가벼움"), LOCTEXT("Q1", "보통"), LOCTEXT("Q2", "높음") },
			[S] { return S->Quality; }, [S](int32 v) { S->Quality = v; },
			LOCTEXT("QNote", "화질 「높음」은 비 반사와 먼 그림자를 켭니다.\n느리면 「보통」으로 내려 주세요.")),
		Choice(LOCTEXT("Res", "해상도"), ResNames,
			[S, this] { return FMath::Max(0, Resolutions.IndexOfByKey(S->Resolution)); }, [S, this](int32 v) { S->Resolution = Resolutions[v]; }),
		Choice(LOCTEXT("Mode", "화면 모드"), { LOCTEXT("M0", "전체 화면"), LOCTEXT("M1", "전체 화면(창)"), LOCTEXT("M2", "창") },
			[S] { return S->WindowMode; }, [S](int32 v) { S->WindowMode = v; }),
		Choice(LOCTEXT("Fps", "프레임 제한"), { FText::FromString(TEXT("30")), FText::FromString(TEXT("60")), FText::FromString(TEXT("120")), LOCTEXT("NoLimit", "없음") },
			[S, Fps] { return FMath::Max(0, Fps.IndexOfByKey(S->FrameLimit)); }, [S, Fps](int32 v) { S->FrameLimit = Fps[v]; }),
		Choice(LOCTEXT("VSync", "수직 동기화"), OnOff, [S] { return S->bVSync ? 1 : 0; }, [S](int32 v) { S->bVSync = v == 1; }),
		Slider(LOCTEXT("Bright", "밝기"), [S] { return S->Brightness; }, [S](float v) { S->Brightness = v; }),
		Slider(LOCTEXT("Fov", "시야각"), [S] { return (S->FOV - 60.f) / 40.f; }, [S](float v) { S->FOV = FMath::RoundToFloat(60.f + v * 40.f); }),
		Choice(LOCTEXT("Bob", "걸을 때 화면 흔들림"), { LOCTEXT("B0", "끔"), LOCTEXT("B1", "약하게"), LOCTEXT("B2", "보통") },
			[S] { return S->HeadBob; }, [S](int32 v) { S->HeadBob = v; }),
		Choice(LOCTEXT("LessMotion", "움직임 줄이기"), OnOff, [S] { return S->bLessMotion ? 1 : 0; }, [S](int32 v) { S->bLessMotion = v == 1; },
			LOCTEXT("LessMotionNote", "카메라 반동, 레버 흔들림,\n메뉴 움직임을 끕니다.")),
		Choice(LOCTEXT("LessFlash", "번쩍임 줄이기"), OnOff, [S] { return S->bLessFlash ? 1 : 0; }, [S](int32 v) { S->bLessFlash = v == 1; },
			LOCTEXT("LessFlashNote", "불꽃놀이와 전철 불빛을\n부드럽게 합니다.")),
	};
	Tabs[1] = {
		Slider(LOCTEXT("VMaster", "전체 소리"), [S] { return S->VolMaster; }, [S](float v) { S->VolMaster = v; }),
		Slider(LOCTEXT("VMusic", "음악"), [S] { return S->VolMusic; }, [S](float v) { S->VolMusic = v; }),
		Slider(LOCTEXT("VAmb", "빗소리·동네 소리"), [S] { return S->VolAmbient; }, [S](float v) { S->VolAmbient = v; }),
	};
	Tabs[2] = {
		Slider(LOCTEXT("Sens", "마우스 감도"), [S] { return S->MouseSens; }, [S](float v) { S->MouseSens = v; }),
		Slider(LOCTEXT("PadSens", "패드 감도"), [S] { return S->PadSens; }, [S](float v) { S->PadSens = v; }),
		Choice(LOCTEXT("InvY", "위아래 뒤집기"), OnOff, [S] { return S->bInvertY ? 1 : 0; }, [S](int32 v) { S->bInvertY = v == 1; }),
		Choice(LOCTEXT("FinderHold", "파인더 들기"), { LOCTEXT("FH0", "누를 때마다"), LOCTEXT("FH1", "누르고 있는 동안") },
			[S] { return S->bFinderHold ? 1 : 0; }, [S](int32 v) { S->bFinderHold = v == 1; }),
		Choice(LOCTEXT("Rumble", "패드 진동"), OnOff, [S] { return S->bRumble ? 1 : 0; }, [S](int32 v) { S->bRumble = v == 1; }),
		Choice(LOCTEXT("Glyphs", "패드 버튼 모양"), { FText::FromString(TEXT("A · B · X · Y")), FText::FromString(TEXT("✕ · ○ · □ · △")) },
			[S] { return S->PadGlyphs; }, [S](int32 v) { S->PadGlyphs = v; }, LOCTEXT("GlyphsNote", "키 안내 그림만 바뀝니다.\n스팀 덱은 A·B·X·Y.")),
	};
	Tabs[3] = {
		Choice(LOCTEXT("Lang", "언어"), { FText::FromString(TEXT("한국어")), FText::FromString(TEXT("日本語")), FText::FromString(TEXT("English")) },
			[S] { return S->Language == TEXT("ja") ? 1 : S->Language == TEXT("en") ? 2 : 0; },
			[S](int32 v) { S->Language = v == 1 ? TEXT("ja") : v == 2 ? TEXT("en") : TEXT("ko"); },
			LOCTEXT("LangNote", "지금은 한국어만 있습니다.")),
		Choice(LOCTEXT("SubSize", "자막 크기"), { LOCTEXT("S0", "작게"), LOCTEXT("S1", "보통"), LOCTEXT("S2", "크게") },
			[S] { return S->SubSize; }, [S](int32 v) { S->SubSize = v; }),
		Choice(LOCTEXT("SubBack", "자막 뒤 띠"), OnOff, [S] { return S->bSubBack ? 1 : 0; }, [S](int32 v) { S->bSubBack = v == 1; }),
	};
	Tabs[4] = {
		Choice(LOCTEXT("Walk", "걷기 영상 모드"), OnOff, [S] { return S->bWalkVideo ? 1 : 0; }, [S](int32 v) { S->bWalkVideo = v == 1; },
			LOCTEXT("WalkNote", "목표·키 안내·저장 표시를 숨깁니다.\n녹화·방송할 때 쓰세요.")),
		Choice(LOCTEXT("WalkSubs", "걷기 영상 모드에서 자막"), OnOff, [S] { return S->bWalkVideoSubs ? 1 : 0; }, [S](int32 v) { S->bWalkVideoSubs = v == 1; }),
	};
}

FText SAsaSettings::ValueText(const FRow& R) const
{
	if (R.Choices.Num()) return R.Choices.IsValidIndex(R.GetI()) ? R.Choices[R.GetI()] : FText();
	if (R.Label.EqualTo(LOCTEXT("Fov", "시야각"))) return FText::FromString(FString::Printf(TEXT("%d°"), FMath::RoundToInt(FAsaSettings::Get().FOV)));
	return FText();
}

static const FSlateBrush* PaperTile()
{
	static FSlateBrush* B = nullptr;
	if (!B)
	{
		B = const_cast<FSlateBrush*>(AsaUI::Image(TEXT("paper.png"), FVector2D(1024, 1024)));
		B->Tiling = ESlateBrushTileType::Both;
	}
	return B;
}

void SAsaSettings::Construct(const FArguments& Args)
{
	OnClose = Args._OnClose;
	BuildRows();
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FLinearColor Fg = AsaUI::Blue;   // 종이 위 파랑 잉크

	TSharedRef<SHorizontalBox> TabBox = SNew(SHorizontalBox);
	for (int32 t = 0; t < TabNames.Num(); ++t)
	{
		TabBox->AddSlot().AutoWidth().Padding(0, 0, 46, 0)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight()
			[ SNew(STextBlock).Text(TabNames[t]).Font(AsaUI::Serif(26)).ColorAndOpacity_Lambda([this, t, Fg] { return FSlateColor(Fg.CopyWithNewOpacity(Tab == t ? 1.f : 0.5f)); }) ]
			+ SVerticalBox::Slot().AutoHeight().Padding(0, 18, 0, 0)
			[ SNew(SBox).HeightOverride(2)[ SNew(SImage).Image(White).ColorAndOpacity_Lambda([this, t] { return FSlateColor(AsaUI::Red.CopyWithNewOpacity(Tab == t ? 1.f : 0.f)); }) ] ]
		];
	}

	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity(FLinearColor(0.08f, 0.095f, 0.11f, 0.2f)) ]
		// 학교 프린트 같은 갱지(바둑판으로 깖)
		+ SOverlay::Slot().HAlign(HAlign_Fill).VAlign(VAlign_Top).Padding(110, 110, 110, 0)
		[ SNew(SBox).HeightOverride(770)[ SNew(SImage).Image(PaperTile()) ] ]
		+ SOverlay::Slot().Padding(190, 130, 190, 200)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight()[ TabBox ]
			+ SVerticalBox::Slot().AutoHeight()[ SNew(SBox).HeightOverride(1)[ SNew(SImage).Image(White).ColorAndOpacity(Fg.CopyWithNewOpacity(0.18f)) ] ]
			+ SVerticalBox::Slot().FillHeight(1).Padding(0, 40, 0, 0)
			[
				SNew(SHorizontalBox)
				+ SHorizontalBox::Slot().AutoWidth()[ SNew(SBox).WidthOverride(1060)[ SAssignNew(RowBox, SVerticalBox) ] ]
				+ SHorizontalBox::Slot().AutoWidth().Padding(80, 40, 0, 0)
				[
					SNew(SBox).WidthOverride(420)
					[ SNew(STextBlock).Font(AsaUI::Hand(31)).AutoWrapText(true).LineHeightPercentage(1.3f).ColorAndOpacity(AsaUI::Ink.CopyWithNewOpacity(0.85f))   // 연필 메모
						.Text_Lambda([this] { return Tabs[Tab].IsValidIndex(Row) ? Tabs[Tab][Row].Note : FText(); }) ]
				]
			]
		]
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 120, 40)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::TabPrev, FText::GetEmpty(), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(-22, 0, 0, 0)[ AsaKeyHint(EAsaAction::TabNext, LOCTEXT("HTab", "탭"), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::LeftRight, LOCTEXT("HChange", "바꾸기"), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Back, LOCTEXT("HBack", "뒤로"), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Reset, LOCTEXT("HReset", "기본값"), AsaUI::Light) ]
		]
	];
	Rebuild();
}

void SAsaSettings::Rebuild()
{
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FLinearColor Fg = AsaUI::Blue;
	RowBox->ClearChildren();
	for (int32 i = 0; i < Tabs[Tab].Num(); ++i)
	{
		const FRow* R = &Tabs[Tab][i];
		TSharedRef<SWidget> Value = SNullWidget::NullWidget;
		if (R->Choices.Num())
		{
			Value = SNew(SHorizontalBox)
				+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(0, 0, 22, 0)[ SNew(STextBlock).Text(FText::FromString(TEXT("◀"))).Font(AsaUI::Sans(16)).ColorAndOpacity(Fg.CopyWithNewOpacity(0.45f)) ]
				+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center)[ SNew(STextBlock).Font(AsaUI::Sans(21, true)).ColorAndOpacity(Fg).Text_Lambda([this, R] { return ValueText(*R); }) ]
				+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(22, 0, 0, 0)[ SNew(STextBlock).Text(FText::FromString(TEXT("▶"))).Font(AsaUI::Sans(16)).ColorAndOpacity(Fg.CopyWithNewOpacity(0.45f)) ];
		}
		else
		{
			Value = SNew(SHorizontalBox)
				+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center)
				[
					SNew(SBox).WidthOverride(280).HeightOverride(3)
					[
						SNew(SOverlay)
						+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity(Fg.CopyWithNewOpacity(0.22f)) ]
						+ SOverlay::Slot().HAlign(HAlign_Left)
						[ SNew(SBox).WidthOverride_Lambda([R] { return FOptionalSize(280.f * FMath::Clamp(R->GetF(), 0.f, 1.f)); })[ SNew(SImage).Image(White).ColorAndOpacity(AsaUI::Red) ] ]
					]
				]
				+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(22, 0, 0, 0)
				[ SNew(STextBlock).Font(AsaUI::Sans(21, true)).ColorAndOpacity(Fg).Text_Lambda([this, R] { return ValueText(*R); }) ];
		}
		RowBox->AddSlot().AutoHeight()
		[
			SNew(SBorder).BorderImage(White).Padding(FMargin(22, 0))
			.BorderBackgroundColor_Lambda([this, i] { return FSlateColor(AsaUI::Red.CopyWithNewOpacity(Row == i ? 0.07f : 0.f)); })   // 고른 줄: 아주 옅은 빨강
			[
				SNew(SBox).HeightOverride(66)
				[
					SNew(SHorizontalBox)
					+ SHorizontalBox::Slot().FillWidth(1).VAlign(VAlign_Center)[ SNew(STextBlock).Text(R->Label).Font(AsaUI::Sans(21)).ColorAndOpacity(Fg) ]
					+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center)[ Value ]
				]
			]
		];
	}
}

void SAsaSettings::Change(int32 D)
{
	if (!Tabs[Tab].IsValidIndex(Row)) return;
	FRow& R = Tabs[Tab][Row];
	if (R.Choices.Num()) R.SetI((R.GetI() + D + R.Choices.Num()) % R.Choices.Num());
	else R.SetF(FMath::Clamp(R.GetF() + D * 0.05f, 0.f, 1.f));
	FAsaSettings::OnChanged().Broadcast();
}

FReply SAsaSettings::OnKeyDown(const FGeometry& G, const FKeyEvent& E)
{
	const FKey K = E.GetKey();
	const int32 N = Tabs[Tab].Num();
	if (K == EKeys::Up || K == EKeys::W || K == EKeys::Gamepad_DPad_Up) { Row = (Row - 1 + N) % N; return FReply::Handled(); }
	if (K == EKeys::Down || K == EKeys::S || K == EKeys::Gamepad_DPad_Down) { Row = (Row + 1) % N; return FReply::Handled(); }
	if (K == EKeys::Left || K == EKeys::A || K == EKeys::Gamepad_DPad_Left) { Change(-1); return FReply::Handled(); }
	if (K == EKeys::Right || K == EKeys::D || K == EKeys::Gamepad_DPad_Right || K == EKeys::Enter) { Change(1); return FReply::Handled(); }
	if (K == EKeys::Q || K == EKeys::Gamepad_LeftShoulder) { Tab = (Tab - 1 + Tabs.Num()) % Tabs.Num(); Row = 0; Rebuild(); return FReply::Handled(); }
	if (K == EKeys::E || K == EKeys::Gamepad_RightShoulder) { Tab = (Tab + 1) % Tabs.Num(); Row = 0; Rebuild(); return FReply::Handled(); }
	if (K == EKeys::R)
	{
		FAsaSettings& S = FAsaSettings::Get();
		FIntPoint KeepRes = S.Resolution; S = FAsaSettings(); S.Resolution = KeepRes;   // 해상도는 그대로
		FAsaSettings::OnChanged().Broadcast(); return FReply::Handled();
	}
	if (K == EKeys::Escape || K == EKeys::Gamepad_FaceButton_Right)
	{
		FAsaSettings& S = FAsaSettings::Get();
		S.Save(); S.ApplyEngine(); FAsaSettings::OnChanged().Broadcast();
		OnClose.ExecuteIfBound();
		return FReply::Handled();
	}
	return FReply::Unhandled();
}

#undef LOCTEXT_NAMESPACE
