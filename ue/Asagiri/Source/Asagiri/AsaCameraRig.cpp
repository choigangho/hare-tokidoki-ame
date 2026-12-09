// 1인칭 필름 카메라 — 설명은 AsaCameraRig.h. 컴파일 전 초안.
#include "AsaCameraRig.h"
#include "Components/StaticMeshComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Engine/StaticMesh.h"
#include "UObject/ConstructorHelpers.h"

// 카메라 모델 좌표(m: x 오른쪽(앞에서 봄), y 뒤, z 위) → 메시 공간(cm: X=x, Y=-y, Z=z)
static FVector Mesh(float X, float Y, float Z) { return FVector(X * 100.f, -Y * 100.f, Z * 100.f); }
// 카메라 모델 좌표 → Model 공간(앞 = 렌즈, 오른쪽 = 찍는 사람 오른손): (-y, -x, z) cm. Inner 가 yaw -90 으로 메시를 이렇게 돌림.
static FVector ModelP(float X, float Y, float Z) { return FVector(-Y * 100.f, -X * 100.f, Z * 100.f); }

// make_camera.py 의 치수(바꾸면 같이)
static const float ZT = 0.062f, Y0 = -0.017f;
static const FVector2D HUB(-0.047f, 0.002f);
static const FVector EYEPIECE_M(0.f, 0.0245f, 0.075f);

static float Smooth(float A) { A = FMath::Clamp(A, 0.f, 1.f); return A * A * (3.f - 2.f * A); }
static float EaseOut(float A) { A = FMath::Clamp(A, 0.f, 1.f); return 1.f - (1.f - A) * (1.f - A); }
static float Win(float T, float A, float B) { return FMath::Clamp((T - A) / FMath::Max(1e-4f, B - A), 0.f, 1.f); }

UAsaCameraRig::UAsaCameraRig()
{
	PrimaryComponentTick.bCanEverTick = true;
}

void UAsaCameraRig::BeginPlay()
{
	Super::BeginPlay();
	Build();
	Show(false);
}

UStaticMeshComponent* UAsaCameraRig::Part(const TCHAR* Name, USceneComponent* Parent, const FVector& AtCm)
{
	UStaticMesh* M = LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Game/Camera/SM_Cam_%s.SM_Cam_%s"), Name, Name));
	UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(GetOwner());
	C->SetupAttachment(Parent); C->RegisterComponent();
	C->SetStaticMesh(M); C->SetRelativeLocation(AtCm);
	C->SetCollisionEnabled(ECollisionEnabled::NoCollision); C->CastShadow = false; C->bReceivesDecals = false;
	C->SetOnlyOwnerSee(true);
	if (!M) UE_LOG(LogTemp, Warning, TEXT("[cam] SM_Cam_%s 없음 — tools/ue/live/camera_import.py 먼저"), Name);
	All.Add(C);
	return C;
}

UStaticMeshComponent* UAsaCameraRig::Box(USceneComponent* Parent, const TCHAR* MeshName, FVector Loc, FVector SizeCm, FLinearColor Col, FRotator Rot)
{
	static const TCHAR* Paths[] = { TEXT("/Engine/BasicShapes/Cube.Cube"), TEXT("/Engine/BasicShapes/Cylinder.Cylinder") };
	UStaticMesh* M = LoadObject<UStaticMesh>(nullptr, FCString::Strcmp(MeshName, TEXT("Cube")) == 0 ? Paths[0] : Paths[1]);
	UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(GetOwner());
	C->SetupAttachment(Parent); C->RegisterComponent(); C->SetStaticMesh(M);
	C->SetRelativeLocationAndRotation(Loc, Rot); C->SetRelativeScale3D(SizeCm / 100.f);
	C->SetCollisionEnabled(ECollisionEnabled::NoCollision); C->CastShadow = false; C->SetOnlyOwnerSee(true);
	if (UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")))
	{
		UMaterialInstanceDynamic* D = UMaterialInstanceDynamic::Create(Base, C); D->SetVectorParameterValue(TEXT("Color"), Col); C->SetMaterial(0, D);
	}
	All.Add(C);
	return C;
}

void UAsaCameraRig::Build()
{
	Model = NewObject<USceneComponent>(GetOwner(), TEXT("CamModel")); Model->SetupAttachment(this); Model->RegisterComponent();
	USceneComponent* Inner = NewObject<USceneComponent>(GetOwner(), TEXT("CamInner")); Inner->SetupAttachment(Model); Inner->RegisterComponent();
	Inner->SetRelativeRotation(FRotator(0.f, -90.f, 0.f));          // 메시 렌즈(+Y) → Model 앞(+X)

	Body = Part(TEXT("Body"), Inner, FVector::ZeroVector);
	LeverC = Part(TEXT("Lever"), Inner, Mesh(HUB.X, HUB.Y, ZT + 0.0048f));
	ButtonC = Part(TEXT("Button"), Inner, Mesh(HUB.X, HUB.Y, ZT + 0.0064f));
	CounterC = Part(TEXT("Counter"), Inner, Mesh(-0.062f, 0.011f, ZT));
	RewindC = Part(TEXT("Rewind"), Inner, Mesh(0.047f, 0.001f, ZT + 0.002f));
	FocusC = Part(TEXT("Focus"), Inner, Mesh(0.f, Y0 - 0.004f, 0.034f));
	DoorC = Part(TEXT("Door"), Inner, Mesh(0.066f, -Y0, 0.f));
	CartC = Part(TEXT("Cartridge"), Inner, Mesh(0.048f, 0.0215f, 0.012f));
	CartC->SetVisibility(false);

	// 손(자리표시 — AsaHands 와 같은 맨살·소매 색). Model 공간 cm: X 앞, Y 오른쪽, Z 위.
	const FLinearColor Skin(0.78f, 0.6f, 0.5f), Shirt(0.92f, 0.92f, 0.9f);
	HandR = NewObject<USceneComponent>(GetOwner(), TEXT("CamHandR")); HandR->SetupAttachment(Model); HandR->RegisterComponent();
	HandR->SetRelativeLocation(ModelP(-0.064f, 0.004f, 0.030f));
	Box(HandR, TEXT("Cube"), FVector(-1.5f, 2.2f, -0.5f), FVector(8.5f, 3.0f, 8.0f), Skin);                         // 손바닥(몸통 오른쪽 끝을 감쌈)
	Box(HandR, TEXT("Cube"), FVector(2.5f, 0.4f, -1.0f), FVector(2.0f, 4.0f, 6.0f), Skin);                          // 가운데·약지·새끼(앞에서 감음)
	Sleeves.Add(Box(HandR, TEXT("Cylinder"), FVector(-6.f, 6.f, -8.f), FVector(7.5f, 7.5f, 24.f), Shirt, FRotator(-55.f, -35.f, 0.f)));
	IndexR = NewObject<USceneComponent>(GetOwner(), TEXT("CamIndexR")); IndexR->SetupAttachment(Model); IndexR->RegisterComponent();
	IndexR->SetRelativeLocation(ModelP(HUB.X, HUB.Y, ZT + 0.0105f));                                                  // 끝이 셔터 단추 위
	Box(IndexR, TEXT("Cube"), FVector(0.4f, 2.8f, 0.2f), FVector(1.7f, 6.0f, 1.6f), Skin, FRotator(0.f, -12.f, -8.f));
	ThumbR = NewObject<USceneComponent>(GetOwner(), TEXT("CamThumbR")); ThumbR->SetupAttachment(Model); ThumbR->RegisterComponent();
	Box(ThumbR, TEXT("Cube"), FVector(-1.6f, 1.0f, -0.4f), FVector(3.8f, 1.8f, 1.7f), Skin, FRotator(-20.f, 25.f, 0.f));
	HandL = NewObject<USceneComponent>(GetOwner(), TEXT("CamHandL")); HandL->SetupAttachment(Model); HandL->RegisterComponent();
	HandL->SetRelativeLocation(ModelP(0.f, Y0 - 0.025f, 0.004f));                                                     // 렌즈 밑
	Box(HandL, TEXT("Cube"), FVector(0.f, -0.5f, -0.8f), FVector(7.5f, 8.0f, 2.6f), Skin);                          // 받치는 손바닥
	Box(HandL, TEXT("Cube"), FVector(0.5f, 3.5f, 2.2f), FVector(5.f, 1.8f, 4.5f), Skin);                            // 초점 링 잡은 엄지
	Box(HandL, TEXT("Cube"), FVector(0.5f, -3.6f, 2.4f), FVector(5.f, 1.8f, 5.f), Skin);                            // 검지·중지
	Sleeves.Add(Box(HandL, TEXT("Cylinder"), FVector(-9.f, -3.f, -6.f), FVector(7.5f, 7.5f, 24.f), Shirt, FRotator(-70.f, 15.f, 0.f)));
}

void UAsaCameraRig::SetSleeve(bool bIsCoat)
{
	bCoat = bIsCoat;
	const FLinearColor C = bCoat ? FLinearColor(0.07f, 0.07f, 0.08f) : FLinearColor(0.92f, 0.92f, 0.9f);
	for (UStaticMeshComponent* S : Sleeves)
		if (UMaterialInstanceDynamic* D = Cast<UMaterialInstanceDynamic>(S->GetMaterial(0))) D->SetVectorParameterValue(TEXT("Color"), C);
}

// ── 자세(Model 의 상대 변환, 카메라 컴포넌트 기준 cm) ──
FTransform UAsaCameraRig::PoseHold() const
{
	// 가슴 앞에 내려 듦: 렌즈가 앞을 보고, 윗판·뒷면이 눈에 보이게 앞으로 30° 숙임. 숨 쉬듯 아주 조금 흔들림은 Tick 에서.
	return FTransform(FRotator(-30.f, -6.f, 3.f), FVector(27.f, 4.f, -27.f));
}
FTransform UAsaCameraRig::PoseEye() const
{
	// 접안부가 눈 1.2 cm 앞
	const FVector Eye = ModelP(EYEPIECE_M.X, EYEPIECE_M.Y, EYEPIECE_M.Z);
	return FTransform(FRotator::ZeroRotator, FVector(1.2f, 0.f, 0.f) - Eye);
}
FTransform UAsaCameraRig::PoseInspect() const
{
	// 필름 넣기: 뒷면이 위로 오게 더 숙이고 가까이
	return FTransform(FRotator(-62.f, 0.f, 0.f), FVector(22.f, 1.f, -15.f));
}

void UAsaCameraRig::Show(bool bOn)
{
	State = bOn ? EAsaCamState::Hold : EAsaCamState::Hidden; T = 0.f;
	RaiseA = FinderA = BlackA = 0.f;
	for (UPrimitiveComponent* P : All) P->SetVisibility(bOn);
	if (CartC) CartC->SetVisibility(false);
}

void UAsaCameraRig::Raise(bool bUp)
{
	if (State == EAsaCamState::Hidden || State == EAsaCamState::Loading) return;
	if (bUp && (State == EAsaCamState::Hold || State == EAsaCamState::Lowering)) { RaiseFrom = RaiseA; State = EAsaCamState::Raising; T = 0.f; if (PlaySound) PlaySound(TEXT("raise")); }
	if (!bUp && (State == EAsaCamState::Eye || State == EAsaCamState::Raising)) { RaiseFrom = RaiseA; State = EAsaCamState::Lowering; T = 0.f; if (PlaySound) PlaySound(TEXT("lower")); }
}

void UAsaCameraRig::Shutter(bool bFire, bool bLastFrame)
{
	if (ActT >= 0.f) return;
	Act = bFire ? EAct::Fire : EAct::Dry; ActT = 0.f; bLast = bLastFrame;
}

void UAsaCameraRig::PlayLoadFilm()
{
	if (State == EAsaCamState::Hidden) Show(true);
	State = EAsaCamState::Loading; LoadT = 0.f; LoadCue = 0; T = 0.f; RaiseA = FinderA = 0.f;
	Counter = 0.f; CounterTo = -1;   // S
}

void UAsaCameraRig::TickAction(float Dt)
{
	if (ActT < 0.f) return;
	const float P = ActT; ActT += Dt;
	auto Cue = [&](float At, const TCHAR* S) { if (P < At && ActT >= At && PlaySound) PlaySound(FName(S)); };
	if (Act == EAct::Dry)
	{
		Button = -0.04f * FMath::Sin(PI * Win(ActT, 0.f, 0.16f));     // 0.4 mm 만 들어가고 걸림
		Cue(0.03f, TEXT("shutter_dry"));
		if (ActT > 0.2f) { ActT = -1.f; Act = EAct::None; Button = 0.f; }
		return;
	}
	if (Act == EAct::Fire)
	{
		// 0~0.05 누름 / 0.05 미러 올라감(파인더 검정) / 0.12 미러 내려옴 / 0.15 손가락 뗌 / 0.35 감기 시작
		Button = -0.12f * (ActT < 0.15f ? Smooth(Win(ActT, 0.f, 0.05f)) : 1.f - Smooth(Win(ActT, 0.15f, 0.22f)));
		Cue(0.05f, TEXT("shutter_film")); Cue(0.12f, TEXT("mirror_return"));
		BlackA = (ActT >= 0.05f && ActT < 0.12f && State == EAsaCamState::Eye) ? 1.f : FMath::Max(0.f, BlackA - Dt * 14.f);
		const float K = Win(ActT, 0.05f, 0.35f);
		ViewKick = FRotator(0.35f * FMath::Sin(PI * FMath::Min(1.f, K * 3.f)) * (1.f - K), 0.f, 0.f);    // 미러 반동
		if (ActT >= 0.35f) { Act = bLast ? EAct::WindStuck : EAct::Wind; ActT = 0.f; if (PlaySound) PlaySound(bLast ? TEXT("lever_stuck") : TEXT("film_advance")); }
		return;
	}
	// 감기: 0~0.30 레버 0→135°(엄지), 0.30~0.46 스프링으로 돌아옴. 막힘: 50° 에서 멈칫.
	const float Max = Act == EAct::WindStuck ? 50.f : 135.f;
	if (ActT < 0.30f) Lever = Max * Smooth(Win(ActT, 0.f, 0.30f));
	else Lever = Max * (1.f - EaseOut(Win(ActT, 0.30f, 0.46f)));
	if (P < 0.30f && ActT >= 0.30f && PlaySound) PlaySound(TEXT("lever_return"));
	ViewKick = FRotator(0.f, 0.f, 0.25f * FMath::Sin(2.f * PI * Win(ActT, 0.f, 0.46f)));                     // 엄지로 밀 때 몸이 조금 비틀림
	if (ActT > 0.5f) { ActT = -1.f; Act = EAct::None; Lever = 0.f; ViewKick = FRotator::ZeroRotator; }
}

void UAsaCameraRig::TickLoad(float Dt)
{
	const float P = LoadT; LoadT += Dt;
	auto Cue = [&](float At, const TCHAR* S) { if (P < At && LoadT >= At && PlaySound) PlaySound(FName(S)); };
	// 자세: 0~0.6 Hold→Inspect, 5.9~6.4 Inspect→Hold
	const float Toward = LoadT < 5.9f ? Smooth(Win(LoadT, 0.f, 0.6f)) : 1.f - Smooth(Win(LoadT, 5.9f, 6.4f));
	FTransform A = PoseHold(), B = PoseInspect(), X; X.Blend(A, B, Toward);
	Model->SetRelativeTransform(X);
	// 되감기 손잡이 뽑기(0.8) → 뒷뚜껑 탁(1.05) → 필름 통(1.7) → 혀(2.4) → 손잡이 누름(3.0) → 닫기(3.3~3.6) → 빈 셔터 둘(3.9, 4.9)
	Rewind = 1.f * Smooth(Win(LoadT, 0.8f, 1.0f)) * (1.f - Smooth(Win(LoadT, 3.0f, 3.15f)));
	const float Open = EaseOut(Win(LoadT, 1.05f, 1.45f)); const float Close = Smooth(Win(LoadT, 3.3f, 3.6f));
	Door = 100.f * Open * (1.f - Close) + 4.f * FMath::Sin(PI * Win(LoadT, 1.45f, 1.6f)) * (1.f - Close);    // 끝에서 살짝 튕김
	if (LoadT >= 1.7f && LoadT < 1.75f) CartC->SetVisibility(true);
	const float CIn = Smooth(Win(LoadT, 1.7f, 2.2f));
	CartC->SetRelativeLocation(FMath::Lerp(Mesh(0.10f, 0.08f, -0.03f), Mesh(0.048f, 0.0215f, 0.012f), CIn));
	Cue(0.8f, TEXT("rewind_pull")); Cue(1.05f, TEXT("door_open")); Cue(1.7f, TEXT("cartridge_in")); Cue(2.4f, TEXT("film_leader")); Cue(3.6f, TEXT("door_close"));
	if (P < 3.9f && LoadT >= 3.9f) { CounterTo = 0; Shutter(true, false); }   // S → ·
	if (P < 4.9f && LoadT >= 4.9f) { CounterTo = 1; Shutter(true, false); }   // · → 1
	if (LoadT >= 3.6f && LoadT < 3.65f) CartC->SetVisibility(false);          // 뚜껑 닫히면 안 보임(몸통 안)
	if (LoadT > 6.5f) { State = EAsaCamState::Hold; LoadT = -1.f; T = 0.f; if (OnLoaded) OnLoaded(); }
}

void UAsaCameraRig::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* F)
{
	Super::TickComponent(Dt, TickType, F);
	if (State == EAsaCamState::Hidden || !Model) return;
	T += Dt;
	TickAction(Dt);
	if (State == EAsaCamState::Loading) TickLoad(Dt);
	else
	{
		// 들기·내리기: 아래 → 앞 위로 호를 그리며(가운데에서 3 cm 더 위·4 cm 몸 쪽), 마지막에 살짝 넘쳤다 자리 잡음
		if (State == EAsaCamState::Raising) { RaiseA = FMath::Min(1.f, RaiseFrom + T / 0.42f); if (RaiseA >= 1.f) { State = EAsaCamState::Eye; T = 0.f; SplitFrom = (FMath::RandBool() ? 1.f : -1.f) * FMath::FRandRange(6.f, 14.f); FocusT = 0.f; FocusedCm = FocusCmTo; } }
		if (State == EAsaCamState::Lowering) { RaiseA = FMath::Max(0.f, RaiseFrom - T / 0.32f); if (RaiseA <= 0.f) { State = EAsaCamState::Hold; T = 0.f; } }
		const float E = Smooth(RaiseA);
		FTransform A = PoseHold(), B = PoseEye(), X; X.Blend(A, B, E);
		X.AddToTranslation(FVector(-4.f, 0.f, 3.f) * FMath::Sin(PI * E));
		if (State == EAsaCamState::Hold)   // 숨
			X.AddToTranslation(FVector(0.f, 0.f, 0.25f * FMath::Sin(T * 2.f * PI / 4.2f)));
		Model->SetRelativeTransform(X);
		// 접안부가 눈에 닿는 마지막 18 %: 가장자리부터 어두워지며 파인더 화면으로(SAsaViewfinder·후처리 재질이 FinderA 를 씀)
		FinderA = Smooth(Win(RaiseA, 0.82f, 1.f));
		const bool bHideModel = FinderA > 0.98f;   // 눈앞 메시가 근평면에 잘리기 전에 숨김
		for (UPrimitiveComponent* P : All) if (P != CartC) P->SetVisibility(!bHideModel);
		// 초점: 눈에 대면 왼손이 초점 링을 돌려 분할 원이 맞음(0.35초). 바라보는 거리가 크게 바뀌면 다시 어긋났다 맞춤.
		if (State == EAsaCamState::Eye)
		{
			FocusCm = FocusCmTo;
			if (FocusT < 0.f && FMath::Abs(FocusCm - FocusedCm) / FMath::Max(50.f, FocusedCm) > 0.35f)
			{ SplitFrom = FMath::Clamp((FocusCm - FocusedCm) / FMath::Max(50.f, FocusedCm) * 8.f, -14.f, 14.f); FocusT = -0.12f; FocusedCm = FocusCm; }
			if (FocusT < 0.f && FocusT > -0.13f) { FocusT += Dt; SplitPx = SplitFrom; if (FocusT >= 0.f) FocusT = 0.f; }
			else if (FocusT >= 0.f)
			{
				const float P = FocusT; FocusT += Dt;
				if (P == 0.f && PlaySound) PlaySound(TEXT("focus"));
				const float K = EaseOut(Win(FocusT, 0.f, 0.35f));
				SplitPx = SplitFrom * (1.f - K);
				FocusDeg += (SplitFrom * 3.f) * (K - EaseOut(Win(P, 0.f, 0.35f)));
				if (FocusT > 0.35f) { FocusT = -1.f; SplitPx = 0.f; }
			}
		}
		else SplitPx = 0.f;
	}
	if (Act != EAct::Fire) BlackA = FMath::Max(0.f, BlackA - Dt * 14.f);
	if (ActT < 0.f) ViewKick = FMath::RInterpTo(ViewKick, FRotator::ZeroRotator, Dt, 12.f);

	// 카운터: 한 칸 9°, 감는 동안 따라 돎(CounterTo -1 = S 앞)
	const float CTarget = (float)(CounterTo + 1);
	Counter = FMath::FInterpConstantTo(Counter, CTarget, Dt, 6.f);

	// 부품(메시 공간: 위 축 회전 = yaw, 메시 Z 축 기준 반시계(위에서) = 음의 yaw)
	LeverC->SetRelativeRotation(FRotator(0.f, -Lever, 0.f));
	ButtonC->SetRelativeLocation(Mesh(HUB.X, HUB.Y, ZT + 0.0064f) + FVector(0.f, 0.f, Button));
	CounterC->SetRelativeRotation(FRotator(0.f, -9.f * Counter, 0.f));
	RewindC->SetRelativeLocation(Mesh(0.047f, 0.001f, ZT + 0.002f) + FVector(0.f, 0.f, Rewind));
	DoorC->SetRelativeRotation(FRotator(0.f, -Door, 0.f));
	FocusC->SetRelativeRotation(FRotator(FocusDeg, 0.f, 0.f));
	// 손가락: 검지는 단추를 따라 내려감, 엄지는 레버 끝을 따라감
	IndexR->SetRelativeLocation(ModelP(HUB.X, HUB.Y, ZT + 0.0105f) + FVector(0.f, 0.f, Button * 1.2f));
	const float La = FMath::DegreesToRadians(18.f + Lever);
	const FVector2D Tip = HUB + 0.045f * FVector2D(FMath::Cos(La), FMath::Sin(La));
	ThumbR->SetRelativeLocation(ModelP(Tip.X, Tip.Y + 0.004f, ZT + 0.004f));
	HandL->SetRelativeRotation(FRotator(0.f, 0.f, FMath::Clamp(SplitPx * 0.6f, -8.f, 8.f)));   // 초점 링 돌리며 손목이 조금 돎
}
