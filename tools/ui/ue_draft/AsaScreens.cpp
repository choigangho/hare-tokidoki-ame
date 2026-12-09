// 출시용 화면 묶음 구현(초안, 컴파일 안 해 봄). 설계 docs/ui/UI_v10.md 5절.
#include "AsaScreens.h"
#include "Widgets/SOverlay.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Text/STextBlock.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SSpacer.h"
#include "Widgets/Input/SButton.h"
#include "Framework/Application/SlateApplication.h"
#include "Styling/CoreStyle.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"

#define LOCTEXT_NAMESPACE "AsaScreens"

// ───────────────────────── 입력 장치 ─────────────────────────
bool FAsaInput::bPad = false;

void FAsaInput::Init()
{
	static TSharedPtr<FAsaInput> P;
	if (P.IsValid() || !FSlateApplication::IsInitialized()) return;
	P = MakeShared<FAsaInput>();
	FSlateApplication::Get().RegisterInputPreProcessor(P);
}

bool FAsaInput::UsingPad() { return bPad; }

const FSlateBrush* FAsaInput::Glyph(EAsaAction A)
{
	auto G = [](const TCHAR* N) { return AsaUI::Image(FString(TEXT("glyphs/")) + N + TEXT(".png"), FVector2D(32, 32)); };
	if (!bPad)
	{
		// 키보드는 글자 키캡(KeyText). 마우스만 그림.
		switch (A)
		{
		case EAsaAction::Raise:   return G(TEXT("mouse_r"));
		case EAsaAction::Shutter: return G(TEXT("mouse_l"));
		default: return nullptr;
		}
	}
	const bool bShape = FAsaSettings::Get().PadGlyphs == 1;
	switch (A)
	{
	case EAsaAction::Confirm:  return G(bShape ? TEXT("ps_cross") : TEXT("xb_a"));
	case EAsaAction::Back:     return G(bShape ? TEXT("ps_circle") : TEXT("xb_b"));
	case EAsaAction::Reset:    return G(bShape ? TEXT("ps_square") : TEXT("xb_x"));
	case EAsaAction::Notebook: return G(bShape ? TEXT("ps_triangle") : TEXT("xb_y"));
	case EAsaAction::TabPrev:  return G(bShape ? TEXT("ps_l1") : TEXT("xb_lb"));
	case EAsaAction::TabNext:  return G(bShape ? TEXT("ps_r1") : TEXT("xb_rb"));
	case EAsaAction::Raise:    return G(bShape ? TEXT("ps_l2") : TEXT("xb_lt"));
	case EAsaAction::Shutter:  return G(bShape ? TEXT("ps_r2") : TEXT("xb_rt"));
	case EAsaAction::Pause:    return G(bShape ? TEXT("ps_options") : TEXT("xb_menu"));
	case EAsaAction::PageLR:   return G(TEXT("dpad_lr"));
	case EAsaAction::LeftRight:return G(TEXT("dpad_lr"));
	case EAsaAction::UpDown:   return G(TEXT("dpad_ud"));
	case EAsaAction::Skip:     return G(bShape ? TEXT("ps_cross") : TEXT("xb_a"));
	}
	return nullptr;
}

FText FAsaInput::KeyText(EAsaAction A)
{
	switch (A)
	{
	case EAsaAction::Confirm:  return LOCTEXT("kEnter", "Enter");
	case EAsaAction::Back:     return LOCTEXT("kEsc", "Esc");
	case EAsaAction::TabPrev:  return LOCTEXT("kQ", "Q");
	case EAsaAction::TabNext:  return LOCTEXT("kE", "E");
	case EAsaAction::Reset:    return LOCTEXT("kR", "R");
	case EAsaAction::Notebook: return LOCTEXT("kTab", "Tab");
	case EAsaAction::Pause:    return LOCTEXT("kEsc2", "Esc");
	case EAsaAction::PageLR:   return LOCTEXT("kAD", "A · D");
	case EAsaAction::LeftRight:return LOCTEXT("kLR", "← →");
	case EAsaAction::UpDown:   return LOCTEXT("kUD", "↑ ↓");
	case EAsaAction::Skip:     return LOCTEXT("kHold", "아무 키");
	default:                   return FText::GetEmpty();
	}
}

TSharedRef<SWidget> AsaKeyHint(EAsaAction A, const FText& What, FLinearColor Fg)
{
	// 장치가 바뀌면 다시 그림: 키캡/그림 둘 다 두고 보이기만 바꿈
	return SNew(SHorizontalBox)
		+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(0, 0, 8, 0)
		[
			SNew(SOverlay)
			+ SOverlay::Slot()
			[
				SNew(SBox).WidthOverride(30).HeightOverride(30)
				.Visibility_Lambda([A] { return FAsaInput::Glyph(A) ? EVisibility::Visible : EVisibility::Collapsed; })
				[ SNew(SImage).Image_Lambda([A] { return FAsaInput::Glyph(A); }).ColorAndOpacity(Fg) ]
			]
			+ SOverlay::Slot()
			[
				SNew(SBorder).BorderImage(AsaUI::Image(TEXT("key_frame.png"), FVector2D(32, 32), 0.4f)).BorderBackgroundColor(Fg)
				.Visibility_Lambda([A] { return FAsaInput::Glyph(A) ? EVisibility::Collapsed : EVisibility::Visible; })
				.Padding(FMargin(8, 3)).HAlign(HAlign_Center)
				[ SNew(STextBlock).Text_Lambda([A] { return FAsaInput::KeyText(A); }).Font(AsaUI::Sans(15, true)).ColorAndOpacity(Fg) ]
			]
		]
		+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(0, 0, 26, 0)
		[ SNew(STextBlock).Text(What).Font(AsaUI::Sans(17)).ColorAndOpacity(Fg.CopyWithNewOpacity(0.7f)) ];
}

// 공통: 0→1 로 0.18초(움직임 줄이기면 바로 1)
static float Ease(double T0, float Dur = 0.18f)
{
	if (FAsaSettings::Get().bLessMotion) return 1.f;
	const float t = FMath::Clamp(float(FSlateApplication::Get().GetCurrentTime() - T0) / Dur, 0.f, 1.f);
	return 1.f - FMath::Pow(1.f - t, 3.f);
}

static bool IsUp(const FKey& K)    { return K == EKeys::Up || K == EKeys::W || K == EKeys::Gamepad_DPad_Up || K == EKeys::Gamepad_LeftStick_Up; }
static bool IsDown(const FKey& K)  { return K == EKeys::Down || K == EKeys::S || K == EKeys::Gamepad_DPad_Down || K == EKeys::Gamepad_LeftStick_Down; }
static bool IsLeft(const FKey& K)  { return K == EKeys::Left || K == EKeys::A || K == EKeys::Gamepad_DPad_Left || K == EKeys::Gamepad_LeftStick_Left; }
static bool IsRight(const FKey& K) { return K == EKeys::Right || K == EKeys::D || K == EKeys::Gamepad_DPad_Right || K == EKeys::Gamepad_LeftStick_Right; }
static bool IsOk(const FKey& K)    { return K == EKeys::Enter || K == EKeys::SpaceBar || K == EKeys::Gamepad_FaceButton_Bottom; }
static bool IsBack(const FKey& K)  { return K == EKeys::Escape || K == EKeys::Gamepad_FaceButton_Right || K == EKeys::Gamepad_Special_Right; }

// ───────────────────────── 확인 쪽지 ─────────────────────────
void SAsaConfirm::Construct(const FArguments& Args)
{
	OnAnswer = Args._OnAnswer;
	T0 = FSlateApplication::Get().GetCurrentTime();
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	const FSlateBrush* Circle = AsaUI::Image(TEXT("red_circle.png"), FVector2D(128, 48));
	auto Choice = [this, Circle](int32 i, const FText& T)
	{
		return SNew(SButton).ButtonStyle(&FCoreStyle::Get().GetWidgetStyle<FButtonStyle>("NoBorder")).ContentPadding(FMargin(26, 8)).IsFocusable(false)
			.OnHovered_Lambda([this, i] { Sel = i; })
			.OnClicked_Lambda([this, i] { OnAnswer.ExecuteIfBound(i == 0); return FReply::Handled(); })
			[
				SNew(SOverlay)
				+ SOverlay::Slot().Padding(FMargin(-26, -12, -30, -12))
				[ SNew(SImage).Image(Circle).ColorAndOpacity_Lambda([this, i] { return FSlateColor(FLinearColor(1, 1, 1, Sel == i ? 1.f : 0.f)); }) ]
				+ SOverlay::Slot()[ SNew(STextBlock).Text(T).Font(AsaUI::Serif(28)).ColorAndOpacity(AsaUI::Blue) ]
			];
	};
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity(FLinearColor(0.05f, 0.06f, 0.07f, 0.45f)) ]
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[
			// 쪽지: 찢은 공책 한 장(confirm_slip.png 640×360), 1.4° 기울고 위에서 살짝 내려앉음
			SNew(SBox).WidthOverride(640).HeightOverride(360)
			.RenderTransform_Lambda([this] { const float a = Ease(T0, 0.22f); return FSlateRenderTransform(FQuat2D(FMath::DegreesToRadians(1.4f)), FVector2D(0, -18.f * (1.f - a))); })
			.RenderTransformPivot(FVector2D(0.5f, 0.5f))
			.RenderOpacity_Lambda([this] { return Ease(T0, 0.16f); })
			[
				SNew(SOverlay)
				+ SOverlay::Slot()[ SNew(SImage).Image(AsaUI::Image(TEXT("confirm_slip.png"), FVector2D(640, 360))) ]
				+ SOverlay::Slot().Padding(FMargin(64, 62, 56, 40))
				[
					SNew(SVerticalBox)
					+ SVerticalBox::Slot().AutoHeight()[ SNew(STextBlock).Text(Args._Question).Font(AsaUI::Serif(32)).ColorAndOpacity(AsaUI::Blue).AutoWrapText(true) ]
					+ SVerticalBox::Slot().AutoHeight().Padding(0, 14, 0, 0)[ SNew(STextBlock).Text(Args._Detail).Font(AsaUI::Sans(18)).ColorAndOpacity(AsaUI::Blue.CopyWithNewOpacity(0.75f)).AutoWrapText(true) ]
					+ SVerticalBox::Slot().FillHeight(1.f)[ SNew(SSpacer) ]
					+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Right)
					[
						SNew(SHorizontalBox)
						+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 24, 0)[ Choice(0, Args._Yes) ]
						+ SHorizontalBox::Slot().AutoWidth()[ Choice(1, Args._No) ]
					]
				]
			]
		]
	];
}

FReply SAsaConfirm::OnKeyDown(const FGeometry& G, const FKeyEvent& E)
{
	const FKey K = E.GetKey();
	if (IsLeft(K) || IsRight(K)) { Sel = 1 - Sel; return FReply::Handled(); }
	if (IsOk(K))   { OnAnswer.ExecuteIfBound(Sel == 0); return FReply::Handled(); }
	if (IsBack(K)) { OnAnswer.ExecuteIfBound(false); return FReply::Handled(); }
	return FReply::Handled();   // 쪽지가 떠 있는 동안 밑으로 새지 않게
}

// ───────────────────────── 장 고르기(앨범) ─────────────────────────
// 사진부 앨범(검은 대지 黒台紙) 펼친 두 쪽(album_spread.png). 왼쪽 쪽 = 2026(2~5장, 흰 연필 손글씨), 오른쪽 쪽 = 2036(1장·6장·끝, 흰 라벨 스티커).
// 2026 필름은 현상 안 됐으니 사진은 없음 → 카드 = 사진 모서리만 붙은 빈 자리. 다 걸은 장은 자리에 장 번호를 흰 연필로 + 아래 제목·날짜.
// 아직 안 걸은 장은 빈 모서리만(제목도 안 보임 — 앞질러 알리지 않음). 시안 docs/ui/mock/chapters.jpg (tools/ui/web/mock/chapters.html 과 자리 같음).
// Cards 순서 = 플레이 순서: 0 1장(2036) · 1~4 2~5장(2026) · 5 6장(2036) · 6 끝
void SAsaChapters::Construct(const FArguments& Args)
{
	Cards = Args._Cards; OnPick = Args._OnPick; OnBack = Args._OnBack;
	const FSlateBrush* Circle = AsaUI::Image(TEXT("red_circle.png"), FVector2D(128, 48));
	const FLinearColor Pencil = FLinearColor(FColor(0xE9, 0xE4, 0xD8)).CopyWithNewOpacity(0.88f);   // 흰 연필
	TSharedRef<SOverlay> Page = SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(AsaUI::Image(TEXT("album_spread.png"), FVector2D(1920, 1080))) ];
	static const FVector2D At[] = { {1140, 234}, {330, 234}, {660, 234}, {330, 604}, {660, 604}, {1470, 234}, {1305, 604} };
	static const float Tilt[]   = { 0.6f, -1.6f, 0.9f, 1.2f, -1.0f, -0.5f, 0.4f };
	for (int32 i = 0; i < Cards.Num() && i < UE_ARRAY_COUNT(At); ++i)
	{
		const FAsaChapterCard& C = Cards[i];
		const TCHAR* Img = !C.bOpen ? TEXT("album_corners.png") : C.b2036 ? TEXT("album_card_2036.png") : TEXT("album_card.png");
		Page->AddSlot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(At[i].X, At[i].Y, 0, 0)
		[
			SNew(SButton).ButtonStyle(&FCoreStyle::Get().GetWidgetStyle<FButtonStyle>("NoBorder")).ContentPadding(0).IsFocusable(false)
			.OnHovered_Lambda([this, i] { if (Cards[i].bOpen) Sel = i; })
			.OnClicked_Lambda([this, i] { if (Cards[i].bOpen) OnPick.ExecuteIfBound(i); return FReply::Handled(); })
			[
				SNew(SBox).WidthOverride(260).HeightOverride(300)
				.RenderTransform(FSlateRenderTransform(FQuat2D(FMath::DegreesToRadians(Tilt[i]))))
				.RenderTransformPivot(FVector2D(0.5f, 0.5f))
				[
					SNew(SOverlay)
					+ SOverlay::Slot()[ SNew(SImage).Image(AsaUI::Image(Img, FVector2D(260, 300))) ]
					// 사진 자리 안: 장 번호(흰 연필, 크게)
					+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Top).Padding(0, 40, 0, 0)
					[ SNew(STextBlock).Visibility(C.bOpen ? EVisibility::Visible : EVisibility::Collapsed).Text(C.Number).Font(AsaUI::Hand(96)).ColorAndOpacity(Pencil) ]
					// 아래: 제목 + 날짜. 2026 = 흰 연필 + 빨간 날짜, 2036 = 라벨 위 먹 글씨 + 회청 날짜
					+ SOverlay::Slot().VAlign(VAlign_Bottom).Padding(FMargin(C.b2036 ? 32 : 20, 0, 20, C.b2036 ? 32 : 22))
					[
						SNew(SVerticalBox).Visibility(C.bOpen ? EVisibility::Visible : EVisibility::Collapsed)
						+ SVerticalBox::Slot().AutoHeight()[ SNew(STextBlock).Text(C.Title).Font(C.b2036 ? AsaUI::Sans(20, true) : AsaUI::Hand(32)).ColorAndOpacity(C.b2036 ? AsaUI::Ink : Pencil) ]
						+ SVerticalBox::Slot().AutoHeight().Padding(0, 4, 0, 0)[ SNew(STextBlock).Text(C.Date).Font(AsaUI::Sans(15)).ColorAndOpacity(C.b2036 ? AsaUI::Rain : AsaUI::Red) ]
					]
					// 고른 카드: 빨간 연필 동그라미가 제목을 감쌈
					+ SOverlay::Slot().VAlign(VAlign_Bottom).Padding(FMargin(-14, 0, -14, -8))
					[
						SNew(SBox).HeightOverride(104)
						[ SNew(SImage).Image(Circle).ColorAndOpacity_Lambda([this, i] { return FSlateColor(FLinearColor(1, 1, 1, Sel == i ? 1.f : 0.f)); }) ]
					]
				]
			]
		];
	}
	// 앨범은 1920 폭 그대로 가운데(16:10 스팀 덱은 양쪽 96 px 씩 잘려도 카드는 안 잘림 — deck_chapters.jpg), 키 안내는 화면 오른쪽 아래
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(FCoreStyle::Get().GetBrush("WhiteBrush")).ColorAndOpacity(FLinearColor(FColor(0x1B, 0x1D, 0x1F))) ]
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[ SNew(SBox).WidthOverride(1920).HeightOverride(1080).Clipping(EWidgetClipping::ClipToBounds)[ Page ] ]
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 80, 30)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Confirm, LOCTEXT("Walk", "이 장 걷기"), AsaUI::Light) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Back, LOCTEXT("Back", "뒤로"), AsaUI::Light) ]
		]
	];
	while (Sel < Cards.Num() - 1 && !Cards[Sel].bOpen) ++Sel;
}

void SAsaChapters::Move(int32 D)
{
	const int32 N = Cards.Num(); if (!N) return;
	for (int32 k = 0; k < N; ++k) { Sel = (Sel + D + N) % N; if (Cards[Sel].bOpen) break; }
}

FReply SAsaChapters::OnKeyDown(const FGeometry& G, const FKeyEvent& E)
{
	const FKey K = E.GetKey();
	if (IsLeft(K) || IsUp(K))    { Move(-1); return FReply::Handled(); }
	if (IsRight(K) || IsDown(K)) { Move(1);  return FReply::Handled(); }
	if (IsOk(K) && Cards.IsValidIndex(Sel) && Cards[Sel].bOpen) { OnPick.ExecuteIfBound(Sel); return FReply::Handled(); }
	if (IsBack(K)) { OnBack.ExecuteIfBound(); return FReply::Handled(); }
	return FReply::Unhandled();
}

// ───────────────────────── 준비 중 ─────────────────────────
void SAsaLoading::Construct(const FArguments& Args)
{
	T0 = FSlateApplication::Get().GetCurrentTime();
	const FSlateBrush* White = FCoreStyle::Get().GetBrush("WhiteBrush");
	TAttribute<float> P = Args._Progress;
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(White).ColorAndOpacity(FLinearColor(FColor(0x14, 0x17, 0x1A))) ]
		// 처음 켤 때만: 가운데 한 줄(셰이더 준비는 몇 분 걸릴 수 있음)
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[
			SNew(SVerticalBox).Visibility(Args._bFirstRun ? EVisibility::Visible : EVisibility::Collapsed)
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center)
			[ SNew(STextBlock).Text(LOCTEXT("First", "처음 한 번만, 그림을 준비하고 있어요.")).Font(AsaUI::Serif(26)).ColorAndOpacity(AsaUI::Light.CopyWithNewOpacity(0.85f)) ]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 10, 0, 0)
			[ SNew(STextBlock).Text(LOCTEXT("First2", "몇 분 걸릴 수 있습니다.")).Font(AsaUI::Sans(17)).ColorAndOpacity(AsaUI::Rain) ]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 28, 0, 0)
			[
				// 진행 줄: 필름 가장자리 구멍(퍼포레이션) 줄이 하나씩 채워짐
				SNew(SBox).WidthOverride(360).HeightOverride(14).Visibility_Lambda([P] { return P.Get() >= 0.f ? EVisibility::Visible : EVisibility::Collapsed; })
				[
					SNew(SOverlay)
					+ SOverlay::Slot()[ SNew(SImage).Image(AsaUI::Image(TEXT("perf_strip.png"), FVector2D(360, 14))).ColorAndOpacity(AsaUI::Light.CopyWithNewOpacity(0.18f)) ]
					+ SOverlay::Slot().HAlign(HAlign_Left)
					[
						SNew(SBox).WidthOverride_Lambda([P] { return FOptionalSize(360.f * FMath::Clamp(P.Get(), 0.f, 1.f)); }).Clipping(EWidgetClipping::ClipToBounds)
						[ SNew(SImage).Image(AsaUI::Image(TEXT("perf_strip.png"), FVector2D(360, 14))).ColorAndOpacity(AsaUI::Amber) ]
					]
				]
			]
		]
		// 오른쪽 아래: 저장 표시와 같은 우산(save_umbrella.png)이 천천히 흔들림
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 72, 60)
		[
			SNew(SBox).WidthOverride(64).HeightOverride(64)
			[
				SNew(SImage).Image(AsaUI::Image(TEXT("save_umbrella.png"), FVector2D(64, 64)))
				.ColorAndOpacity(AsaUI::Light.CopyWithNewOpacity(0.8f))
				.RenderTransform_Lambda([this]
				{
					// 칸 넘기기 대신 아주 느린 흔들림(움직임 줄이기면 멈춤). 칸 그림은 맥에서 머티리얼 Flipbook 으로 바꿔도 됨.
					if (FAsaSettings::Get().bLessMotion) return FSlateRenderTransform();
					const float t = float(FSlateApplication::Get().GetCurrentTime() - T0);
					return FSlateRenderTransform(FQuat2D(FMath::DegreesToRadians(4.f * FMath::Sin(t * 1.3f))));
				})
				.RenderTransformPivot(FVector2D(0.5f, 0.9f))
			]
		]
	];
}

// ───────────────────────── 만든 사람들 ─────────────────────────
void SAsaCredits::Construct(const FArguments& Args)
{
	OnDone = Args._OnDone;
	FString Raw;
	const FString Lang = FAsaSettings::Get().Language;
	const FString Dir = FPaths::ProjectContentDir() / TEXT("UI");
	if (!FFileHelper::LoadFileToString(Raw, *(Dir / FString::Printf(TEXT("credits_%s.txt"), *Lang))))
		FFileHelper::LoadFileToString(Raw, *(Dir / TEXT("credits_ko.txt")));
	TArray<FString> Lines; Raw.ParseIntoArrayLines(Lines, false);

	SAssignNew(List, SVerticalBox);
	for (const FString& L : Lines)
	{
		if (L.IsEmpty()) { List->AddSlot().AutoHeight()[ SNew(SBox).HeightOverride(40) ]; continue; }
		if (L.StartsWith(TEXT("@logo")))
		{
			List->AddSlot().AutoHeight().HAlign(HAlign_Center).Padding(0, 0, 0, 30)
			[ SNew(SImage).Image(AsaUI::Image(TEXT("logo_ko_ink.png"), FVector2D(520, 126))) ];
			continue;
		}
		const bool bHead = L.StartsWith(TEXT("# "));
		List->AddSlot().AutoHeight().HAlign(HAlign_Center).Padding(0, bHead ? 18 : 4)
		[
			SNew(STextBlock).Text(FText::FromString(bHead ? L.Mid(2) : L)).Justification(ETextJustify::Center)
			.Font(bHead ? AsaUI::Sans(17, true) : AsaUI::Serif(26)).ColorAndOpacity(bHead ? AsaUI::Red : AsaUI::Blue)
		];
	}
	// 갱지 결은 바둑판으로 깖(설정 화면과 같은 브러시)
	FSlateBrush* PaperBrush = const_cast<FSlateBrush*>(AsaUI::Image(TEXT("paper.png"), FVector2D(1024, 1024)));
	PaperBrush->Tiling = ESlateBrushTileType::Both;
	ChildSlot
	[
		SNew(SOverlay)
		+ SOverlay::Slot()[ SNew(SImage).Image(PaperBrush) ]
		+ SOverlay::Slot().VAlign(VAlign_Top)
		[
			SNew(SBox).RenderTransform_Lambda([this] { return FSlateRenderTransform(FVector2D(0, 1080.f - Y)); })
			[ List.ToSharedRef() ]
		]
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Bottom).Padding(0, 0, 80, 48)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Skip, LOCTEXT("Fast", "누르고 있으면 빨리"), AsaUI::Ink) ]
			+ SHorizontalBox::Slot().AutoWidth()[ AsaKeyHint(EAsaAction::Back, LOCTEXT("Close", "닫기"), AsaUI::Ink) ]
		]
	];
}

void SAsaCredits::Tick(const FGeometry& G, const double Now, const float Dt)
{
	SCompoundWidget::Tick(G, Now, Dt);
	Height = List.IsValid() ? List->GetDesiredSize().Y : 0.f;
	Y += Dt * (bFast ? 260.f : 52.f);       // 보통 1초에 52 px(한 줄 반) — 6~7분짜리 곡 하나에 맞춤
	if (!bDone && Y > Height + 1080.f * 0.55f) { bDone = true; OnDone.ExecuteIfBound(); }
}

#undef LOCTEXT_NAMESPACE
