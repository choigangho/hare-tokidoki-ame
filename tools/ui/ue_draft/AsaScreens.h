#pragma once
// 출시용 화면 묶음(컴파일 전 초안): 입력 장치별 버튼 그림, 확인 쪽지, 장 고르기(사진부 앨범), 준비 중, 만든 사람들.
// 그림은 Content/UI(render_ui_png.js), 시안 docs/ui/mock/{confirm,chapters,loading,credits}.jpg, 덱 1280×800 확인 deck_*.jpg.
#include "CoreMinimal.h"
#include "Widgets/SCompoundWidget.h"
#include "Framework/Application/IInputProcessor.h"
#include "InputCoreTypes.h"
#include "AsaUI.h"

// ───────────────────────── 입력 장치 · 버튼 그림 ─────────────────────────
/** 마지막으로 만진 장치를 따라 키 안내 그림이 바뀜(키보드·마우스 ↔ 패드). 패드 모양은 설정 「패드 버튼 모양」(0 ABXY · 1 도형).
 *  스팀 덱은 ABXY. 상표 로고는 안 씀(글자·도형만). */
enum class EAsaAction : uint8 { Confirm, Back, TabPrev, TabNext, Reset, Raise, Shutter, Notebook, Pause, PageLR, UpDown, LeftRight, Skip };

class FAsaInput : public IInputProcessor
{
public:
	static void Init();          // 게임 시작 때 한 번(GameMode::StartPlay) — FSlateApplication 에 등록
	static bool UsingPad();
	/** 그림(패드·마우스) 또는 null(키보드 → 글자 키캡). */
	static const FSlateBrush* Glyph(EAsaAction A);
	static FText KeyText(EAsaAction A);

	virtual void Tick(const float, FSlateApplication&, TSharedRef<ICursor>) override {}
	virtual bool HandleKeyDownEvent(FSlateApplication&, const FKeyEvent& E) override { bPad = E.GetKey().IsGamepadKey(); return false; }
	virtual bool HandleAnalogInputEvent(FSlateApplication&, const FAnalogInputEvent& E) override { if (FMath::Abs(E.GetAnalogValue()) > 0.35f) bPad = true; return false; }
	virtual bool HandleMouseMoveEvent(FSlateApplication&, const FPointerEvent& E) override { if (E.GetCursorDelta().SizeSquared() > 4.f) bPad = false; return false; }
	virtual bool HandleMouseButtonDownEvent(FSlateApplication&, const FPointerEvent&) override { bPad = false; return false; }
private:
	static bool bPad;
};

/** 「[Enter] 고르기」 — 장치가 바뀌면 그 자리에서 그림이 바뀜. */
TSharedRef<SWidget> AsaKeyHint(EAsaAction A, const FText& What, FLinearColor Fg);

// ───────────────────────── 확인 쪽지 ─────────────────────────
/** 되돌릴 수 없는 것만 물음: 「이 장 처음부터」「시작 화면으로」(저장 안 한 걸음 잃음 없음 — 자동 저장이라 안내만)「처음부터(이어 걷기 지움)」.
 *  찢은 공책 쪽지 한 장이 화면 가운데에 기울어 붙음. 기본 선택 = 아니오. */
DECLARE_DELEGATE_OneParam(FAsaOnAnswer, bool);
class SAsaConfirm : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaConfirm) {}
		SLATE_ARGUMENT(FText, Question)
		SLATE_ARGUMENT(FText, Detail)
		SLATE_ARGUMENT(FText, Yes)
		SLATE_ARGUMENT(FText, No)
		SLATE_EVENT(FAsaOnAnswer, OnAnswer)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& G, const FKeyEvent& E) override;
private:
	FAsaOnAnswer OnAnswer; int32 Sel = 1; double T0 = 0.0;
};

// ───────────────────────── 장 고르기(사진부 앨범) ─────────────────────────
struct FAsaChapterCard
{
	FString Id;          // story.json 장 id
	FText Title;         // 「비 그치기 전에」
	FText Number;        // 「三」 「1」 …
	FText Date;          // 「2026. 7. 3」
	bool bOpen = false;  // 다 걸은 장(메타 저장 ChaptersSeen) — 안 연 장은 빈 사진 모서리만
	bool b2036 = false;  // 2036 장은 깨끗한 흰 카드
};
class SAsaChapters : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaChapters) {}
		SLATE_ARGUMENT(TArray<FAsaChapterCard>, Cards)
		SLATE_EVENT(FAsaOnPick, OnPick)
		SLATE_EVENT(FSimpleDelegate, OnBack)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& G, const FKeyEvent& E) override;
private:
	TArray<FAsaChapterCard> Cards; int32 Sel = 0; FAsaOnPick OnPick; FSimpleDelegate OnBack;
	void Move(int32 D);
};

// ───────────────────────── 준비 중(셰이더·불러오기) ─────────────────────────
/** 오른쪽 아래 작은 晴|雨 기호: 우산이 천천히 펴졌다 접힘. 처음 켤 때(셰이더 준비)는 가운데 한 줄 안내도. 빗소리만. */
class SAsaLoading : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaLoading) : _bFirstRun(false) {}
		SLATE_ARGUMENT(bool, bFirstRun)
		SLATE_ATTRIBUTE(float, Progress)   // 0~1, 모르면 -1(진행 줄 없음)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
private:
	double T0 = 0.0;
};

// ───────────────────────── 만든 사람들 ─────────────────────────
/** Content/UI/credits_<언어>.txt 를 한 줄씩 올림. 「# 」 = 갈래 제목(빨강), 빈 줄 = 간격. 종이 위 등사 글씨. 아무 키나 누르고 있으면 빨리. 끝나면 OnDone. */
class SAsaCredits : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaCredits) {}
		SLATE_EVENT(FSimpleDelegate, OnDone)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	virtual void Tick(const FGeometry& G, const double Now, const float Dt) override;
	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& G, const FKeyEvent& E) override { bFast = true; if (E.GetKey() == EKeys::Escape || E.GetKey() == EKeys::Gamepad_FaceButton_Right) OnDone.ExecuteIfBound(); return FReply::Handled(); }
	virtual FReply OnKeyUp(const FGeometry& G, const FKeyEvent& E) override { bFast = false; return FReply::Handled(); }
private:
	FSimpleDelegate OnDone; float Y = 0.f, Height = 0.f; bool bFast = false, bDone = false;
	TSharedPtr<class SVerticalBox> List;
};
