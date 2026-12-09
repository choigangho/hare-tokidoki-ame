#pragma once
// 맑음, 때때로 비 — 시작 화면·일시정지·설정 (Slate). 디자인: docs/ui/UI_v10.md, 시안: docs/ui/mock/*.jpg
// ※ 클라우드에서 쓴 초안(컴파일 안 해 봄). 맥 스레드가 넣으며 고침. AsaDirector.cpp 는 건드리지 않음 —
//   연결은 UI_v10.md 6절 「넣는 법」 대로 AsaGameMode/AsaDirector 쪽에서 부름.
#include "CoreMinimal.h"
#include "Widgets/SCompoundWidget.h"
#include "Fonts/SlateFontInfo.h"
#include "Styling/SlateBrush.h"

// ───────────────────────── 글꼴·색 ─────────────────────────
namespace AsaUI
{
	/** 바탕(명조): 고운바탕 + 일본어 글자는 시포리 명조. 제목·자막·장 카드·메뉴. */
	FSlateFontInfo Serif(int32 Size);
	/** 고딕: 프리텐다드 JP(한·일·영 다 있음). 설정 표·키 안내·2036 화면. */
	FSlateFontInfo Sans(int32 Size, bool bMedium = false);
	/** 손글씨: 나눔손글씨 펜(시오리 노트). 일본어판은 Klee One 을 sub 로 추가 예정. */
	FSlateFontInfo Hand(int32 Size);

	/** Content/UI/<Name> PNG 를 디스크에서 읽는 브러시(에디터 가져오기 없이). 패키징은 UI 폴더를 UFS 로 스테이징. */
	const FSlateBrush* Image(const FString& Name, FVector2D Size, float BoxMargin = 0.f);   // BoxMargin>0 → 9칸 늘이기(테두리)

	// 색(UI_v10.md 2절 표와 같게)
	extern const FLinearColor Paper;   // #EEEAE1 인화지 흰색
	extern const FLinearColor Ink;     // #22282D 먹
	extern const FLinearColor Rain;    // #7D8C95 빗빛 회청
	extern const FLinearColor Amber;   // #C98B45 필름 번호 주황(선택 표시)
	extern const FLinearColor Clean;   // #F4F6F7 2036 깨끗한 흰색
	extern const FLinearColor Light;   // #F3F1EC 어두운 바탕 위 글자
	extern const FLinearColor Blue;    // #2F4E9C 등사 파랑 잉크(2026 종이 화면 글자)
	extern const FLinearColor Red;     // #E0503C 등사 빨강(해·도장·고른 표시)
}

// ───────────────────────── 설정 값(저장: GameUserSettings.ini [Asagiri.Settings]) ─────────────────────────
struct FAsaSettings
{
	// 화면
	int32 Quality = 1;              // 0 가벼움 · 1 보통 · 2 높음 (지금 F5/F6/F7 과 같은 값 → AsaDirector::ApplyQuality)
	FIntPoint Resolution = FIntPoint(1920, 1080);
	int32 WindowMode = 1;           // 0 전체 화면 · 1 전체 화면(창) · 2 창
	int32 FrameLimit = 60;          // 0 = 제한 없음
	bool bVSync = true;
	float Brightness = 0.5f;        // 0~1 → 포스트 프로세스 노출 보정(맥에서 연결)
	float FOV = 80.f;
	int32 HeadBob = 1;              // 0 끔 · 1 약하게 · 2 보통
	bool bLessMotion = false;       // 움직임 줄이기: 걸음 흔들림 끔 + 셔터 반동·감기 흔들림 끔 + 메뉴 움직임 없앰(멀미)
	bool bLessFlash = false;        // 번쩍임 줄이기: 불꽃·전철 불빛·번개를 약하게(경고문 대신 설정 한 줄)
	// 조작
	float MouseSens = 0.5f;         // 0~1
	float PadSens = 0.5f;           // 0~1
	bool bInvertY = false;
	bool bFinderHold = false;       // 파인더: 누를 때마다 들고 내림(끔) / 누르고 있는 동안만(켬)
	bool bRumble = true;            // 패드 진동(셔터·감기 레버에 아주 짧게)
	int32 PadGlyphs = 0;            // 패드 버튼 모양: 0 A·B·X·Y(덱 포함) · 1 ✕·○·□·△
	// 소리(0~1) — 사운드 클래스는 SOUND_v10 작업 때 연결
	float VolMaster = 0.9f, VolMusic = 0.7f, VolAmbient = 0.9f;
	// 자막·언어
	FString Language = TEXT("ko");  // ko · ja · en
	int32 SubSize = 1;              // 0 작게 · 1 보통 · 2 크게
	bool bSubBack = false;          // 자막 뒤 반투명 띠
	// 걷기 영상(녹화용): 목표·키 안내·저장 표시를 끔. 자막은 따로.
	bool bWalkVideo = false;
	bool bWalkVideoSubs = true;

	static FAsaSettings& Get();
	void Load();
	void Save() const;
	/** 엔진 쪽(해상도·창·수직 동기·프레임)만 바로 적용. 나머지는 OnChanged 를 받은 쪽이 읽어 씀. */
	void ApplyEngine() const;
	int32 SubFontSize() const { return SubSize == 0 ? 28 : SubSize == 2 ? 42 : 34; }

	/** 값이 바뀌면 알림(AsaDirector·AsaCharacter 가 받아 화질·FOV·감도·자막 등을 다시 읽음). */
	DECLARE_MULTICAST_DELEGATE(FOnChanged);
	static FOnChanged& OnChanged();
};

// ───────────────────────── 메뉴 줄(시작·일시정지 공통) ─────────────────────────
DECLARE_DELEGATE_OneParam(FAsaOnPick, int32);

class SAsaMenu : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaMenu) : _Dark(false), _Paper(true), _FontSize(30), _LineHeight(0) {}
		SLATE_ARGUMENT(TArray<FText>, Items)
		SLATE_ARGUMENT(TArray<bool>, Disabled)
		SLATE_ARGUMENT(bool, Dark)            // true = 어두운 바탕 위 밝은 글자
		SLATE_ARGUMENT(bool, Paper)           // true = 종이 위 파랑 잉크 + 고른 줄 빨간 연필 동그라미(2026 화면 기본)
		SLATE_ARGUMENT(int32, FontSize)
		SLATE_ARGUMENT(float, LineHeight)     // 0 이면 글자 크기 × 1.75 (일지 줄 간격 64.5 에 맞출 때 지정)
		SLATE_EVENT(FAsaOnPick, OnPick)
		SLATE_EVENT(FSimpleDelegate, OnBack)
	SLATE_END_ARGS()

	void Construct(const FArguments& Args);
	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& G, const FKeyEvent& E) override;
	int32 Sel = 0;

private:
	TArray<bool> Off;
	FAsaOnPick OnPick; FSimpleDelegate OnBack;
	double SelT = -10.0;            // 고른 줄이 바뀐 때 — 동그라미가 0.14초에 쓱 그려짐
	float SelTilt = 0.f;            // 동그라미를 그릴 때마다 손 기울기 조금씩 다르게(-4°~3°)
	int32 SelSeed = 0;
	void SetSel(int32 i);
	float DrawA() const;
	void Move(int32 D);
};

// ───────────────────────── 시작 화면 ─────────────────────────
/** 바탕은 위젯이 아니라 실제 맵: 지학실 창 안쪽 카메라 + 유리 빗방울 재질(UI_v10.md 3-1).
 *  그 창에 테이프로 붙인 등사 종이(title_sheet.png) + 그 위 메뉴 글자. */
class SAsaTitle : public SCompoundWidget
{
public:
	enum EItem { Continue, NewGame, Chapters, Settings, Credits, Quit };
	SLATE_BEGIN_ARGS(SAsaTitle) : _bHasSave(false) {}
		SLATE_ARGUMENT(bool, bHasSave)
		SLATE_EVENT(FAsaOnPick, OnPick)      // EItem
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	TSharedPtr<SAsaMenu> Menu;
};

// ───────────────────────── 일시정지 ─────────────────────────
class SAsaPause : public SCompoundWidget
{
public:
	enum EItem { Resume, Notebook, Film, Settings, RestartChapter, ToTitle };
	SLATE_BEGIN_ARGS(SAsaPause) {}
		SLATE_ARGUMENT(FText, Era)           // 예: 「2026 · 7월 · 3장」
		SLATE_ARGUMENT(FText, Chapter)       // 예: 「비 그치기 전에」
		SLATE_ARGUMENT(int32, Frame)         // 지금 필름 칸(0 이면 안 보임; 2036 장은 0)
		SLATE_EVENT(FAsaOnPick, OnPick)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	TSharedPtr<SAsaMenu> Menu;
};

// ───────────────────────── 설정 ─────────────────────────
class SAsaSettings : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SAsaSettings) {}
		SLATE_EVENT(FSimpleDelegate, OnClose)
	SLATE_END_ARGS()
	void Construct(const FArguments& Args);
	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& G, const FKeyEvent& E) override;

private:
	struct FRow
	{
		FText Label;
		TArray<FText> Choices;                 // 비면 슬라이더
		TFunction<int32()> GetI; TFunction<void(int32)> SetI;
		TFunction<float()> GetF; TFunction<void(float)> SetF;
		FText Note;
	};
	TArray<TArray<FRow>> Tabs; TArray<FText> TabNames;
	int32 Tab = 0, Row = 0;
	TArray<FIntPoint> Resolutions;
	FSimpleDelegate OnClose;
	TSharedPtr<class SVerticalBox> RowBox;
	void BuildRows();
	void Rebuild();
	void Change(int32 D);
	FText ValueText(const FRow& R) const;
};
