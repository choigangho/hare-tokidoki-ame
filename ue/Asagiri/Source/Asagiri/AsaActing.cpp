#include "AsaActing.h"
#include "AsaFigure.h"
#include "AsaLog.h"
#include "Animation/AnimInstance.h"
#include "Animation/AnimMontage.h"
#include "Components/PointLightComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/Pawn.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"

// ─────────────────────────────────────────────────────────────
// 자세 섞기
// ─────────────────────────────────────────────────────────────
FAsaFigPose FAsaFigPose::Lerp(const FAsaFigPose& A, const FAsaFigPose& B, float T)
{
	FAsaFigPose R;
	auto LR = [T](const FRotator& X, const FRotator& Y) { return FRotator(FMath::Lerp(X.Pitch, Y.Pitch, T), FMath::Lerp(X.Yaw, Y.Yaw, T), FMath::Lerp(X.Roll, Y.Roll, T)); };
	R.ArmL = LR(A.ArmL, B.ArmL); R.ArmR = LR(A.ArmR, B.ArmR);
	R.LegL = FMath::Lerp(A.LegL, B.LegL, T); R.LegR = FMath::Lerp(A.LegR, B.LegR, T);
	R.Pitch = FMath::Lerp(A.Pitch, B.Pitch, T); R.Roll = FMath::Lerp(A.Roll, B.Roll, T); R.Yaw = FMath::Lerp(A.Yaw, B.Yaw, T);
	R.Drop = FMath::Lerp(A.Drop, B.Drop, T); R.Fwd = FMath::Lerp(A.Fwd, B.Fwd, T);
	R.UmbTilt = FMath::Lerp(A.UmbTilt, B.UmbTilt, T);
	R.Props = T < 0.5f ? A.Props : B.Props;
	return R;
}

// ─────────────────────────────────────────────────────────────
// 동작 표 — 이름은 장면표(scenes_v10.json)의 shiori.anim 과 같음.
// 숫자는 도형 인형 기준 어림값: 맥에서 보고 고칠 곳은 여기 한 군데.
// ─────────────────────────────────────────────────────────────
namespace
{
	// 자주 쓰는 팔 자세
	const FRotator Down(0, 0, 0);
	const FRotator FaceR(105, 0, -28), FaceL(105, 0, 28);      // 카메라를 얼굴로(두 손)
	const FRotator ChestR(55, 0, -30), ChestL(50, 0, 30);       // 가슴 앞(노트·연필)
	const FRotator LapR(35, 0, -12), LapL(35, 0, 12);           // 무릎 위
	const FRotator ReachR(85, 0, 0);                            // 앞으로 뻗기(문·유리)

	FAsaFigPose P(FRotator L = Down, FRotator R = Down, uint32 Props = 0)
	{
		FAsaFigPose X; X.ArmL = L; X.ArmR = R; X.Props = Props; return X;
	}
	FAsaFigPose Body(FAsaFigPose X, float Pitch, float Drop = 0.f, float Yaw = 0.f) { X.Pitch = Pitch; X.Drop = Drop; X.Yaw = Yaw; return X; }
	FAsaFigPose Legs(FAsaFigPose X, float L, float R) { X.LegL = L; X.LegR = R; return X; }
	FAsaFigPose Umb(FAsaFigPose X, float Tilt) { X.UmbTilt = Tilt; return X; }

	FAsaFigPose SitStep(uint32 Props = 0, FRotator L = LapL, FRotator R = LapR)       // 돌계단에 앉음
	{
		return Legs(Body(P(L, R, Props), 8.f, -40.f), 80.f, 75.f);
	}

	TMap<FName, FAsaActDef>& Table()
	{
		static TMap<FName, FAsaActDef> M;
		if (M.Num()) return M;
		auto Add = [](FName N, std::initializer_list<TPair<float, FAsaFigPose>> K, uint8 Mask = MASK_ARMS, bool bLoop = false, std::initializer_list<FAsaOsc> O = {}, int32 Umbrella = 0, FName Next = NAME_None)
		{
			FAsaActDef D; D.Keys = K; D.Mask = Mask; D.bLoop = bLoop; D.Osc = O; D.Umbrella = Umbrella; D.Next = Next;
			M.Add(N, D);
		};
		auto K = [](float t, const FAsaFigPose& p) { return TPair<float, FAsaFigPose>(t, p); };
		auto Osc = [](uint8 Ch, float Amp, float Hz, float T0 = 0.f, float T1 = 1e9f) { FAsaOsc o; o.Ch = Ch; o.Amp = Amp; o.Hz = Hz; o.T0 = T0; o.T1 = T1; return o; };
		const FAsaFigPose Z = P();

		// ── 여는 장면 ──
		Add(TEXT("wipe_hands"), { K(0, P(FRotator(38, 0, 25), FRotator(38, 0, -25), PROP_TOWEL)), K(2.4f, P(FRotator(38, 0, 25), FRotator(38, 0, -25), PROP_TOWEL)) },
			MASK_ARMS, false, { Osc(1, 8, 2.2f), Osc(2, 6, 2.2f) });
		Add(TEXT("chin_point"), { K(0, Body(Z, 0)), K(0.35f, Body(Z, -9)), K(0.7f, Body(Z, 4)), K(1.2f, Body(Z, 0)) }, MASK_BODY);

		// ── 2장 ──
		Add(TEXT("sit_window"), { K(0, Legs(Body(P(LapL, LapR, PROP_CAM), 4.f, 6.f), 85.f, 22.f)) }, MASK_ALL, true);
		Add(TEXT("shoot_then_write"), {
			K(0, P(Down, Down, PROP_CAM)), K(0.5f, P(FaceL, FaceR, PROP_CAM)), K(1.3f, P(FaceL, FaceR, PROP_CAM)),
			K(1.7f, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K(3.4f, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K(3.8f, Z) },
			MASK_ARMS, false, { Osc(1, 4, 6.f, 1.8f, 3.3f) });
		Add(TEXT("walk_slow_head_down"), { K(0, Body(Z, 9.f)) }, MASK_BODY, true);
		Add(TEXT("desk_sleep_then_up"), { K(0, Legs(Body(P(FRotator(70, 0, 20), FRotator(70, 0, -20)), 62.f, -34.f), 88.f, 88.f)) }, MASK_ALL, true);
		Add(TEXT("stand_up"), { K(0, Legs(Body(P(FRotator(70, 0, 20), FRotator(70, 0, -20)), 62.f, -34.f), 88.f, 88.f)), K(0.35f, Body(Z, 4.f)), K(0.6f, Z) }, MASK_ALL);
		Add(TEXT("duck"), { K(0, Z), K(0.35f, Body(P(FRotator(20, 0, 0), FRotator(20, 0, 0)), 32.f, -16.f)), K(1.9f, Body(P(FRotator(20, 0, 0), FRotator(20, 0, 0)), 32.f, -16.f)), K(2.3f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("palm_wall_pass"), { K(0, Z), K(0.35f, P(Down, FRotator(25, 0, 70))), K(0.9f, P(Down, FRotator(25, 0, 70))), K(1.3f, Z) });
		Add(TEXT("look_up_lower_camera"), { K(0, P(FaceL, FaceR, PROP_CAM)), K(1.0f, P(FaceL, FaceR, PROP_CAM)), K(1.4f, Body(P(Down, Down, PROP_CAM), -14.f)), K(2.6f, Body(P(Down, Down, PROP_CAM), -14.f)), K(3.0f, P(Down, Down, PROP_CAM)) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("turn_stop"), { K(0, Z), K(0.4f, P(Down, FRotator(12, 0, -4))), K(1.6f, P(Down, FRotator(12, 0, -4))) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("raise_hand"), { K(0, Z), K(0.3f, P(Down, FRotator(150, 0, 10))), K(0.9f, P(Down, FRotator(150, 0, 10))), K(1.2f, Z) });   // 돌아보지 않고 손만(c2_03·c2_05)

		// ── 3장 ──
		Add(TEXT("run"), { K(0, Body(Z, 10.f)) }, MASK_BODY, true);
		Add(TEXT("shoot_down"), { K(0, Z), K(0.5f, Body(P(FaceL, FaceR, PROP_CAM), 24.f)), K(2.0f, Body(P(FaceL, FaceR, PROP_CAM), 24.f)), K(2.4f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("umbrella_open_run"), { K(0, Z), K(0.5f, P(Down, FRotator(55, 0, -8))) }, MASK_ARMS, true, {}, +1);
		Add(TEXT("shoot_back"), { K(0, Z), K(0.45f, Body(P(FaceL, FaceR, PROP_CAM), -6.f, 0.f, 180.f)), K(1.8f, Body(P(FaceL, FaceR, PROP_CAM), -6.f, 0.f, 180.f)), K(2.3f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("wave"), { K(0, Z), K(0.3f, P(Down, FRotator(150, 0, 12))), K(1.6f, P(Down, FRotator(150, 0, 12))), K(1.9f, Z) }, MASK_ARMS, false, { Osc(0, 18, 2.4f, 0.3f, 1.6f) });
		Add(TEXT("duck_enter"), { K(0, Z), K(0.5f, Body(P(FRotator(25, 0, 0), FRotator(25, 0, 0)), 42.f, -26.f)) }, MASK_ARMS | MASK_BODY, true);
		Add(TEXT("point_up"), { K(0, Z), K(0.4f, Body(P(Down, FRotator(172, 0, 6)), -6.f)), K(2.6f, Body(P(Down, FRotator(172, 0, 6)), -6.f)), K(3.0f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("grab_wrist_pull"), { K(0, Z), K(0.25f, P(FRotator(-38, 0, 10), Down)) }, MASK_ARMS, true);
		Add(TEXT("door_push"), { K(0, Z), K(0.25f, P(Down, ReachR)), K(0.7f, P(Down, ReachR)), K(1.0f, Z) });
		Add(TEXT("face_up_rain"), { K(0, Z), K(0.5f, Body(P(FRotator(10, 0, -16), FRotator(10, 0, 16)), -20.f)), K(3.2f, Body(P(FRotator(10, 0, -16), FRotator(10, 0, 16)), -20.f)), K(3.7f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("squeeze"), { K(0, Z), K(0.4f, Body(P(FRotator(10, 0, 6), FRotator(10, 0, -6)), 4.f, 0.f, 80.f)) }, MASK_ARMS | MASK_BODY, true);
		Add(TEXT("lantern_off_on"), { K(0, Z), K(0.3f, P(Down, FRotator(48, 0, -10), PROP_LANTERN)) }, MASK_ARMS, true);
		Add(TEXT("nod"), { K(0, Z), K(0.18f, Body(Z, 12.f)), K(0.45f, Z) }, MASK_BODY);
		Add(TEXT("turn_shoot_school_kick"), {
			K(0, Z), K(0.5f, P(FaceL, FaceR, PROP_CAM)), K(1.6f, P(FaceL, FaceR, PROP_CAM)),
			K(2.0f, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)), K(3.4f, P(ChestL, ChestR, PROP_NOTE | PROP_PENCIL)),
			K(3.7f, P(Down, Down, PROP_NOTE)), K(3.85f, Legs(P(Down, Down, PROP_NOTE), 0.f, 42.f)), K(4.1f, P(Down, Down, PROP_NOTE)), K(4.5f, Z) },
			MASK_ALL, false, { Osc(1, 4, 6.f, 2.1f, 3.3f) });
		Add(TEXT("sit_side_by_side"), { K(0, Z), K(0.8f, SitStep()) }, MASK_ALL, true);   // c3_14 끝: 도리이 밑 돌에 나란히

		// ── 4장 ──
		Add(TEXT("umbrella_spin"), { K(0, P(Down, FRotator(55, 0, -8))) }, MASK_ARMS, true, { Osc(4, 300, 0.f), Osc(5, 5, 0.9f) }, 2);
		Add(TEXT("stop_still"), { K(0, Z), K(0.3f, P(Down, FRotator(55, 0, -8))) }, MASK_ARMS | MASK_BODY, true, {}, 2);
		Add(TEXT("shoot_glass"), { K(0, Z), K(0.5f, Body(P(FaceL, FaceR, PROP_CAM), 0.f, 0.f, -20.f)), K(2.0f, Body(P(FaceL, FaceR, PROP_CAM), 0.f, 0.f, -20.f)), K(2.4f, Z) }, MASK_ARMS | MASK_BODY);
		Add(TEXT("sit_steps"), { K(0, Z), K(0.8f, SitStep()) }, MASK_ALL, true);
		Add(TEXT("write_card"), { K(0, SitStep()), K(0.4f, SitStep(PROP_CARD | PROP_PENCIL, ChestL, ChestR)), K(3.6f, SitStep(PROP_CARD | PROP_PENCIL, ChestL, ChestR)), K(4.0f, SitStep(0, LapL, FRotator(70, 0, -10))), K(4.6f, SitStep()) },
			MASK_ALL, false, { Osc(1, 4, 6.f, 0.5f, 3.5f) }, 0, TEXT("sit_steps"));
		Add(TEXT("shoot_down_crowd"), { K(0, SitStep()), K(0.5f, Body(SitStep(PROP_CAM, FRotator(70, 0, 28), FRotator(70, 0, -28)), 22.f, -40.f)), K(3.0f, Body(SitStep(PROP_CAM, FRotator(70, 0, 28), FRotator(70, 0, -28)), 22.f, -40.f)), K(3.5f, SitStep()) },
			MASK_ALL, false, {}, 0, TEXT("sit_steps"));
		Add(TEXT("palm_glass_then_hold_two_fingers"), { K(0, Z), K(0.4f, P(Down, ReachR)), K(2.2f, P(Down, ReachR)), K(2.6f, Z), K(3.6f, Z), K(4.0f, P(FRotator(12, 0, 22), Down)) }, MASK_ARMS, false, {}, 0, TEXT("hold_fingers"));
		Add(TEXT("hold_fingers"), { K(0, P(FRotator(12, 0, 22), Down)) }, MASK_ARMS, true);   // 왼손이 플레이어 쪽(시오리가 플레이어 오른쪽에 섬)
		Add(TEXT("let_go_walk"), { K(0, P(FRotator(12, 0, 22), Down)), K(0.3f, Z) });

		// ── 5장 ──
		Add(TEXT("share_umbrella"), { K(0, Umb(P(Down, FRotator(55, 0, -24)), -14.f)) }, MASK_ARMS, true, {}, 2);
		Add(TEXT("tap_mailbox"), { K(0, Umb(P(Down, FRotator(55, 0, -24)), -14.f)), K(0.3f, Umb(P(FRotator(60, 0, -10), FRotator(55, 0, -24)), -14.f)), K(1.0f, Umb(P(FRotator(60, 0, -10), FRotator(55, 0, -24)), -14.f)), K(1.3f, Umb(P(Down, FRotator(55, 0, -24)), -14.f)) },
			MASK_ARMS, false, { Osc(2, 7, 4.f, 0.4f, 0.9f) }, 2, TEXT("share_umbrella"));   // 우체통 투입구를 손가락으로 톡톡(두 번 = 0.5초에 4 Hz)
		Add(TEXT("catch"), { K(0, Z), K(0.25f, P(Down, FRotator(120, 0, -10))), K(0.45f, P(Down, FRotator(120, 0, -10), PROP_FILM)), K(0.9f, P(Down, FRotator(40, 0, -20), PROP_FILM)), K(1.3f, Z) });
		Add(TEXT("palm_wall_talk"), { K(0, Z), K(0.5f, Body(P(Down, FRotator(80, 0, 8)), 4.f)) }, MASK_ARMS | MASK_BODY, true, { Osc(3, 1.2f, 0.7f) });
		Add(TEXT("laugh"), { K(0, Z), K(0.3f, P(FRotator(28, 0, 20), FRotator(28, 0, -20))), K(3.2f, P(FRotator(28, 0, 20), FRotator(28, 0, -20))), K(3.6f, Z) }, MASK_ARMS | MASK_BODY, false, { Osc(3, 3.5f, 3.6f, 0.2f, 3.3f) });
		Add(TEXT("phone_look"), { K(0, Z), K(0.35f, P(FRotator(75, 0, 30), Down, PROP_PHONE)), K(1.6f, P(FRotator(75, 0, 30), Down, PROP_PHONE)), K(2.0f, Z) });
		Add(TEXT("look_up_rail_kiss"), { K(0, Umb(Z, -14.f)), K(0.5f, Umb(Body(P(Down, FRotator(55, 0, -8)), -12.f), -30.f)), K(1.6f, Umb(Body(P(Down, FRotator(55, 0, -8)), -12.f), -30.f)), K(2.1f, Umb(Body(P(FRotator(70, 0, -40), FRotator(55, 0, -8)), -6.f), -14.f)), K(2.6f, Umb(P(Down, FRotator(55, 0, -8)), -14.f)) },
			MASK_ARMS | MASK_BODY, true, {}, 2);
		Add(TEXT("kiss"), { K(0, Z), K(0.45f, Body(Z, -5.f, 0.f)), K(1.05f, Body(Z, -5.f, 0.f)), K(1.4f, Z) }, MASK_BODY);   // 다가서기·물러서기는 동반 거리(AsaActs 가 함께 움직임)
		Add(TEXT("walk_away_bridge"), { K(0, Umb(P(Down, FRotator(55, 0, -8)), 24.f)) }, MASK_ARMS, true, {}, 2);
		Add(TEXT("umbrella_close"), { K(0, P(Down, FRotator(55, 0, -8))), K(0.6f, P(Down, FRotator(30, 0, -8))), K(1.25f, P(Down, FRotator(30, 0, -8))), K(1.5f, Z) },
			MASK_ARMS, false, { Osc(1, 9, 5.f, 0.65f, 1.2f) }, -1);   // 접고 두어 번 털기

		// ── 1장(2036): 소마·다카노 ──
		Add(TEXT("give"), { K(0, Z), K(0.4f, P(Down, FRotator(70, 0, -6), PROP_KEY)), K(2.2f, P(Down, FRotator(70, 0, -6), PROP_KEY)), K(2.4f, P(Down, FRotator(70, 0, -6))), K(2.8f, Z) });
		Add(TEXT("idle"), { K(0, Z) }, MASK_ARMS, true);

		// 찍은 뒤 필름 감기: 오른손 엄지로 레버를 한 번 젖힘(팔 Roll 한 번 까딱, 0.33초)
		auto Lever = [&](const TCHAR* N, float T0) { if (FAsaActDef* D = M.Find(FName(N))) D->Osc.Add(Osc(0, -7, 3.f, T0, T0 + 0.33f)); };
		Lever(TEXT("shoot_then_write"), 1.0f);
		Lever(TEXT("look_up_lower_camera"), 0.6f);
		Lever(TEXT("shoot_down"), 1.6f);
		Lever(TEXT("shoot_back"), 1.4f);
		Lever(TEXT("turn_shoot_school_kick"), 1.2f);
		Lever(TEXT("shoot_glass"), 1.6f);
		Lever(TEXT("shoot_down_crowd"), 2.5f);
		return M;
	}

	UStaticMesh* Shape(const TCHAR* Name)
	{
		return LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), Name, Name));
	}
}

const FAsaActDef* UAsaActing::FindAct(FName Name) { return Table().Find(Name); }
void UAsaActing::ListActs(TArray<FName>& Out) { Table().GetKeys(Out); }

// ─────────────────────────────────────────────────────────────
UAsaActing::UAsaActing()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickGroup = TG_PostUpdateWork;     // 인형 걸음·감독 자리 잡기 뒤에 덮어씀
}

void UAsaActing::BeginPlay()
{
	Super::BeginPlay();
	if (AActor* O = GetOwner()) AddTickPrerequisiteActor(O);
}

AAsaFigure* UAsaActing::Fig() const { return Cast<AAsaFigure>(GetOwner()); }

void UAsaActing::EnsureRig()
{
	if (bRig) return;
	AAsaFigure* F = Fig();
	if (!F || !F->Body) return;
	TArray<USceneComponent*> Kids; F->Body->GetChildrenComponents(false, Kids);
	for (USceneComponent* K : Kids)
	{
		if (K->ComponentHasTag(TEXT("ArmL"))) ArmLPv = K;
		if (K->ComponentHasTag(TEXT("ArmR"))) ArmRPv = K;
	}
	if (F->LegL) LegLPv = F->LegL->GetAttachParent();
	if (F->LegR) LegRPv = F->LegR->GetAttachParent();
	for (UStaticMeshComponent* Pt : F->Parts)                   // 가슴 카메라 = 몸통에 바로 붙은 상자
		if (Pt && Pt->GetAttachParent() == F->Body && Pt->GetStaticMesh() && Pt->GetStaticMesh()->GetName() == TEXT("Cube")) ChestCam = Pt;
	if (!ArmLPv || !ArmRPv) return;
	BuildProps();
	bRig = true;
}

void UAsaActing::BuildProps()
{
	AAsaFigure* F = Fig();
	const float S = F->Scale;
	static UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	auto Mk = [&](uint32 Id, USceneComponent* Hand, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot = FRotator::ZeroRotator)
	{
		UStaticMeshComponent* M = NewObject<UStaticMeshComponent>(F);
		M->SetStaticMesh(Shape(Mesh));
		M->SetupAttachment(Hand);
		M->SetRelativeLocation(Loc * S);
		M->SetRelativeRotation(Rot);
		M->SetRelativeScale3D(Size * S / 100.f);
		M->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		M->SetCastShadow(true);
		M->RegisterComponent();
		UMaterialInstanceDynamic* MI = UMaterialInstanceDynamic::Create(Base, F);
		MI->SetVectorParameterValue(TEXT("Color"), C);
		M->SetMaterial(0, MI);
		M->SetVisibility(false);
		PropMesh.Add(Id, M);
		return M;
	};
	// 손끝 = 피벗에서 아래로 약 50(키 158 기준)
	const FVector HandR(3, -2, -50), HandL(3, 2, -50);
	Mk(PROP_CAM, ArmRPv, TEXT("Cube"), HandR + FVector(2, -7, 0), FVector(6, 13, 8), FLinearColor(0.05f, 0.05f, 0.05f));
	Mk(PROP_NOTE, ArmLPv, TEXT("Cube"), HandL + FVector(4, 3, 0), FVector(11, 15, 1.2f), FLinearColor(0.55f, 0.42f, 0.3f));
	Mk(PROP_PENCIL, ArmRPv, TEXT("Cylinder"), HandR + FVector(2, 0, -2), FVector(0.8f, 0.8f, 8), FLinearColor(0.7f, 0.6f, 0.2f), FRotator(0, 0, 70));
	Mk(PROP_TOWEL, ArmLPv, TEXT("Cube"), HandL + FVector(2, 6, -3), FVector(3, 14, 18), FLinearColor(0.88f, 0.88f, 0.84f));
	UStaticMeshComponent* Lan = Mk(PROP_LANTERN, ArmRPv, TEXT("Cylinder"), HandR + FVector(0, 0, -12), FVector(8, 8, 14), FLinearColor(0.85f, 0.7f, 0.35f));
	Mk(PROP_FILM, ArmRPv, TEXT("Cylinder"), HandR + FVector(2, 0, -1), FVector(3.2f, 3.2f, 4.5f), FLinearColor(0.15f, 0.15f, 0.15f));
	Mk(PROP_PHONE, ArmLPv, TEXT("Cube"), HandL + FVector(3, 2, 0), FVector(1, 7, 14), FLinearColor(0.08f, 0.08f, 0.1f));
	Mk(PROP_CARD, ArmLPv, TEXT("Cube"), HandL + FVector(4, 3, 0), FVector(9, 6, 0.4f), FLinearColor(0.95f, 0.93f, 0.85f));
	Mk(PROP_KEY, ArmRPv, TEXT("Cube"), HandR + FVector(4, 0, 0), FVector(5, 1.5f, 0.6f), FLinearColor(0.85f, 0.7f, 0.1f));   // 노란 꼬리표
	LanternLight = NewObject<UPointLightComponent>(F);
	LanternLight->SetupAttachment(Lan);
	LanternLight->SetRelativeLocation(FVector(0, 0, 0));
	LanternLight->SetIntensityUnits(ELightUnits::Candelas);
	LanternLight->SetIntensity(20.f);                    // 굴 안을 겨우 밝히는 정도(맥에서 조절)
	LanternLight->SetAttenuationRadius(650.f);
	LanternLight->SetLightColor(FLinearColor(1.f, 0.72f, 0.42f));
	LanternLight->SetCastShadows(false);                   // 포워드: 그림자 있는 움직이는 빛은 비쌈
	LanternLight->SetVisibility(false);
	LanternLight->RegisterComponent();
}

// ─────────────────────────────────────────────────────────────
bool UAsaActing::TryMontage(FName Anim)
{
	USkeletalMeshComponent* SK = GetOwner() ? GetOwner()->FindComponentByClass<USkeletalMeshComponent>() : nullptr;
	if (!SK || !SK->GetAnimInstance()) return false;
	const FString N = Anim.ToString();
	UAnimMontage* M = LoadObject<UAnimMontage>(nullptr, *FString::Printf(TEXT("/Game/Anim/Acts/AM_%s.AM_%s"), *N, *N));
	if (!M) return false;
	SK->GetAnimInstance()->Montage_Play(M);
	return true;
}

bool UAsaActing::Play(FName Anim)
{
	const FAsaActDef* D = FindAct(Anim);
	if (!D) { UE_LOG(LogAsa, Warning, TEXT("[asa] 모르는 동작 %s"), *Anim.ToString()); return false; }
	bMontage = TryMontage(Anim);
	Cur = Anim; T = 0.f; WTarget = 1.f; WSpeed = 4.f;
	if (AAsaFigure* F = Fig())
	{
		if (D->Umbrella == 1) { F->SetUmbrella(true); UmbOpen = 0.15f; }
		else if (D->Umbrella == 2) { F->SetUmbrella(true); UmbOpen = 1.f; }
		else if (D->Umbrella == -1) { F->SetUmbrella(true); UmbOpen = 1.f; }
	}
	UE_LOG(LogAsa, Display, TEXT("[asa] 동작 %s %s"), *GetOwner()->GetName(), *Anim.ToString());
	return true;
}

void UAsaActing::Stop(float BlendOut)
{
	WTarget = 0.f; WSpeed = 1.f / FMath::Max(0.05f, BlendOut);
	if (bMontage)
		if (USkeletalMeshComponent* SK = GetOwner()->FindComponentByClass<USkeletalMeshComponent>())
			if (SK->GetAnimInstance()) SK->GetAnimInstance()->Montage_Stop(BlendOut);
}

bool UAsaActing::IsBusy() const
{
	const FAsaActDef* D = FindAct(Cur);
	return D && !D->bLoop && WTarget > 0.f && T < D->Len();
}

void UAsaActing::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(Dt, TickType, ThisTickFunction);
	EnsureRig();
	UpdateCompanion(Dt);
	if (!bMontage) ApplyPrimitive(Dt);
	else if (const FAsaActDef* D = FindAct(Cur))
	{
		T += Dt;
		if (!D->bLoop && T >= D->Len()) { if (D->Next != NAME_None) Play(D->Next); else Cur = NAME_None; }
	}
}

void UAsaActing::ApplyPrimitive(float Dt)
{
	AAsaFigure* F = Fig();
	if (!bRig || !F) return;
	const FAsaActDef* D = FindAct(Cur);
	W = FMath::FInterpConstantTo(W, D ? WTarget : 0.f, Dt, WSpeed);
	if (D)
	{
		T += Dt;
		if (!D->bLoop && T >= D->Len())
		{
			if (D->Next != NAME_None) { const float Keep = W; Play(D->Next); W = Keep; D = FindAct(Cur); }
			else { if (D->Umbrella == -1) F->SetUmbrella(false); WTarget = 0.f; WSpeed = 3.f; }
		}
	}
	// 소품: 동작이 없거나 다 풀렸으면 숨김
	FAsaFigPose Pose;
	if (D && D->Keys.Num())
	{
		const float Tc = FMath::Min(T, D->Len());
		int32 i = 0; while (i + 1 < D->Keys.Num() && D->Keys[i + 1].Key <= Tc) ++i;
		if (i + 1 < D->Keys.Num())
		{
			const float A = D->Keys[i].Key, B = D->Keys[i + 1].Key;
			Pose = FAsaFigPose::Lerp(D->Keys[i].Value, D->Keys[i + 1].Value, FMath::SmoothStep(0.f, 1.f, (Tc - A) / FMath::Max(0.01f, B - A)));
		}
		else Pose = D->Keys[i].Value;
		for (const FAsaOsc& O : D->Osc)
		{
			if (T < O.T0 || T > O.T1) continue;
			const float V = O.Hz > 0.f ? O.Amp * FMath::Sin((T - O.T0) * O.Hz * 2.f * PI) : 0.f;
			switch (O.Ch)
			{
			case 0: Pose.ArmR.Roll += V; break;
			case 1: Pose.ArmR.Pitch += V; break;
			case 2: Pose.ArmL.Pitch += V; break;
			case 3: Pose.Pitch += V; break;
			case 4: UmbSpin += O.Amp * Dt; break;              // 우산대 굴리기(도/초)
			case 5: Pose.UmbTilt += V; break;
			case 6: Pose.ArmL.Roll += V; break;
			case 7: Pose.LegR += V; break;
			}
		}
	}
	const uint8 Mask = D ? D->Mask : MASK_ALL;
	const float Wt = FMath::SmoothStep(0.f, 1.f, W);
	if (Wt > 0.001f)
	{
		auto Blend = [Wt](USceneComponent* C, const FRotator& Want)
		{
			if (!C) return;
			const FRotator Now = C->GetRelativeRotation();
			C->SetRelativeRotation(FRotator(FMath::Lerp(Now.Pitch, Want.Pitch, Wt), FMath::Lerp(Now.Yaw, Want.Yaw, Wt), FMath::Lerp(Now.Roll, Want.Roll, Wt)));
		};
		if (Mask & MASK_ARMS) { Blend(ArmLPv, Pose.ArmL); Blend(ArmRPv, Pose.ArmR); }
		if (Mask & MASK_LEGS) { Blend(LegLPv, FRotator(Pose.LegL, 0, 0)); Blend(LegRPv, FRotator(Pose.LegR, 0, 0)); }
		if (Mask & MASK_BODY)
		{
			const FVector L = F->Body->GetRelativeLocation();
			F->Body->SetRelativeLocation(FMath::Lerp(L, FVector(Pose.Fwd, 0, Pose.Drop * F->Scale), Wt));
			Blend(F->Body, FRotator(Pose.Pitch, Pose.Yaw, Pose.Roll));
		}
	}
	// 서 있고 동작이 없으면: 몇 초마다 무게를 한쪽 다리로 옮김(몸 Roll·옆 밀기) + 숨
	{
		IdleT = (Wt < 0.05f && F->CurSpeed < 12.f) ? IdleT + Dt : 0.f;
		IdleW = FMath::FInterpConstantTo(IdleW, IdleT > 0.6f ? 1.f : 0.f, Dt, 1.5f);
		if (IdleW > 0.f)
		{
			const float Shift = FMath::Sin(IdleT * 2.f * PI / 7.f + IdlePhase);           // 7초 주기
			FRotator R = F->Body->GetRelativeRotation();
			R.Roll += 1.6f * Shift * IdleW; R.Pitch += FMath::Sin(IdleT * 1.6f) * 0.5f * IdleW;
			F->Body->SetRelativeRotation(R);
			F->Body->AddRelativeLocation(FVector(0, 1.8f * Shift * IdleW * F->Scale, 0));
			if (LegLPv && LegRPv)                                                          // 무게 실린 쪽 반대 무릎이 살짝 앞으로
			{
				LegLPv->SetRelativeRotation(FRotator(FMath::Max(0.f, -Shift) * 6.f * IdleW, 0, 0));
				LegRPv->SetRelativeRotation(FRotator(FMath::Max(0.f, Shift) * 6.f * IdleW, 0, 0));
			}
		}
	}
	// 우산: 펴기/접기 크기, 돌리기, 기울기
	if (F->UmbrellaRoot && F->bUmbrella)
	{
		const float Want = (D && D->Umbrella == -1 && T > D->Len() * 0.3f) ? 0.15f : 1.f;
		UmbOpen = FMath::FInterpTo(UmbOpen, Want, Dt, 6.f);
		F->UmbrellaRoot->SetRelativeScale3D(FVector(UmbOpen, UmbOpen, 1.f));
		F->UmbrellaRoot->SetRelativeRotation(FRotator(0, UmbSpin, Pose.UmbTilt * Wt));
	}
	// 소품 보이기
	const uint32 Show = Wt > 0.5f ? Pose.Props : 0u;
	for (auto& KV : PropMesh) if (KV.Value) KV.Value->SetVisibility((Show & KV.Key) != 0);
	if (LanternLight) LanternLight->SetVisibility((Show & PROP_LANTERN) != 0);
	if (ChestCam) ChestCam->SetVisibility((Show & PROP_CAM) == 0);
	if (D && WTarget <= 0.f && W <= 0.001f) Cur = NAME_None;
}

// ─────────────────────────────────────────────────────────────
// 옆에 붙어 걷기
// ─────────────────────────────────────────────────────────────
void UAsaActing::UpdateCompanion(float Dt)
{
	AAsaFigure* F = Fig();
	if (!F) return;
	CompBlend = FMath::FInterpConstantTo(CompBlend, Comp.bOn ? 1.f : 0.f, Dt, 2.f);
	if (CompBlend <= 0.f) { bCompInit = false; return; }
	APawn* Pl = UGameplayStatics::GetPlayerPawn(this, 0);
	if (!Pl) return;
	const float Half = Pl->GetSimpleCollisionHalfHeight();
	const FVector Feet = Pl->GetActorLocation() - FVector(0, 0, Half);
	const FRotator Yaw(0, Pl->GetControlRotation().Yaw, 0);
	const FVector Fw = Yaw.Vector(), Rt = FRotationMatrix(Yaw).GetUnitAxis(EAxis::Y);
	FVector Want = Comp.Side != 0.f ? Feet + Rt * Comp.Side * Comp.Dist + Fw * 8.f : Feet + Fw * Comp.Dist;
	// 땅에 붙이기
	FHitResult H; FCollisionQueryParams Q(TEXT("AsaComp"), false, F); Q.AddIgnoredActor(Pl);
	if (GetWorld()->LineTraceSingleByChannel(H, Want + FVector(0, 0, 120), Want - FVector(0, 0, 300), ECC_Visibility, Q)) Want.Z = H.ImpactPoint.Z;
	if (!bCompInit) { CompPos = F->GetActorLocation(); CompYaw = F->GetActorRotation().Yaw; bCompInit = true; }
	const FVector Old = CompPos;
	CompPos = FMath::VInterpTo(CompPos, Want, Dt, 7.f);
	const FVector P = FMath::Lerp(F->GetActorLocation(), CompPos, CompBlend);
	const float Sp = FVector::Dist2D(Old, CompPos) / FMath::Max(Dt, 1e-3f);
	F->PlaceAt(P, Sp, Dt);
	const float YawWant = Comp.bFacePlayer ? (Feet - P).Rotation().Yaw : Yaw.Yaw;
	CompYaw = FMath::FixedTurn(CompYaw, YawWant, 360.f * Dt);
	F->SetActorRotation(FRotator(0, FMath::Lerp(F->GetActorRotation().Yaw, CompYaw, CompBlend), 0));
}
