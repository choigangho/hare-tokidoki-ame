#include "AsaHands.h"
#include "AsaCharacter.h"
#include "AsaLog.h"
#include "Components/PointLightComponent.h"
#include "Components/SceneCaptureComponent2D.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"

namespace
{
	enum : uint32
	{
		H_UMB = 1 << 0, H_BAG = 1 << 1, H_CAM = 1 << 2, H_PHONE = 1 << 3, H_NOTE = 1 << 4, H_LANTERN = 1 << 5,
		H_KEY = 1 << 6, H_CARD = 1 << 7, H_PENCIL = 1 << 8, H_CANS = 1 << 9, H_HER_WRIST = 1 << 10, H_HER_FINGERS = 1 << 11, H_CAM_LOW = 1 << 12,
	};
	const FLinearColor Skin(0.86f, 0.69f, 0.58f), HerSkin(0.88f, 0.72f, 0.62f), Shirt(0.9f, 0.9f, 0.88f), Coat(0.11f, 0.11f, 0.13f);

	FAsaArmPose A(FVector Loc, FRotator Rot = FRotator(30, 0, 0), bool bFlat = false) { FAsaArmPose P; P.bShow = true; P.Loc = Loc; P.Rot = Rot; P.bFlat = bFlat; return P; }

	// 화면 안: X=35 에서 좌우 ±29, 위아래 ±16 정도(FOV 80, 16:9). 숫자는 맥에서 보고 고칠 곳.
	TMap<FName, FAsaHandsPose>& Poses()
	{
		static TMap<FName, FAsaHandsPose> M;
		if (M.Num()) return M;
		auto Add = [](FName N, FAsaArmPose L, FAsaArmPose R, uint32 Props = 0, uint8 Wob = 0) { FAsaHandsPose P; P.L = L; P.R = R; P.Props = Props; P.Wobble = Wob; M.Add(N, P); };
		const FAsaArmPose Off;
		Add(TEXT("none"), Off, Off);
		Add(TEXT("umbrella"), Off, A(FVector(32, 12, -13), FRotator(35, -10, 0)), H_UMB);                                   // 2036 검정 우산(6장 내내)
		Add(TEXT("bag_head"), A(FVector(26, -18, 17), FRotator(70, 15, 0)), A(FVector(26, 18, 17), FRotator(70, -15, 0)), H_BAG);   // c3_03 가방을 머리에
		Add(TEXT("camera"), A(FVector(26, -9, -13), FRotator(20, 25, 0)), A(FVector(26, 9, -13), FRotator(20, -25, 0)), H_CAM);     // 찍기 전 내려 든 필름 카메라
		Add(TEXT("camera_low"), A(FVector(26, -9, -31), FRotator(5, 25, 0)), A(FVector(26, 9, -31), FRotator(5, -25, 0)), H_CAM_LOW);   // c6_05 가슴 아래로 내려 찍기·c6_12 들었다 내림(2036 도 필름 카메라)
		Add(TEXT("phone"), Off, A(FVector(30, 6, -17), FRotator(25, -15, 0)), H_PHONE);
		Add(TEXT("phone_low"), Off, A(FVector(28, 9, -30), FRotator(10, -10, 0)), H_PHONE);                                   // c6_05·c6_12 휴대폰을 가슴 아래로
		Add(TEXT("notebook"), A(FVector(28, -12, -17), FRotator(25, 20, 0)), A(FVector(28, 12, -17), FRotator(25, -20, 0)), H_NOTE);
		Add(TEXT("lantern"), Off, A(FVector(32, 10, -14), FRotator(15, -10, 0)), H_LANTERN);                                  // c3_12 시오리가 맡긴 랜턴
		Add(TEXT("wrist_held"), A(FVector(42, -2, -16), FRotator(5, 8, 0)), Off, H_HER_WRIST);                               // c3_08 손목 잡혀 끌려감
		Add(TEXT("rub_wrist"), A(FVector(30, -6, -19), FRotator(15, 30, 0)), A(FVector(30, -1, -16), FRotator(10, -40, 0), true), 0, 1);   // c3_08 뒤: 손목 문지르기만
		Add(TEXT("palm_wall"), Off, A(FVector(40, 8, -4), FRotator(70, 0, 0), true));                                        // c6_09 전철 올 때 벽에 손(자동)
		Add(TEXT("palm_wall_stop"), Off, A(FVector(30, 9, -7), FRotator(65, 0, 0), true), 0, 2);                             // c6_03 손이 벽 앞에서 멈춤
		Add(TEXT("hold_fingers"), A(FVector(27, -15, -30), FRotator(-5, 15, 0)), Off, H_HER_FINGERS);                         // c4_07 손가락 두 개 잡힘(내려다보면 보임)
		Add(TEXT("pocket"), Off, A(FVector(28, 13, -27), FRotator(10, -15, 0), true));                                       // c4_08 빈손 주머니에 넣었다 뺌
		Add(TEXT("key"), A(FVector(34, -4, -16), FRotator(0, 10, 0), true), Off, H_KEY);                                     // c1_08 손바닥 위 열쇠
		Add(TEXT("card"), A(FVector(30, -8, -15), FRotator(20, 20, 0)), A(FVector(30, 8, -15), FRotator(20, -20, 0)), H_CARD | H_PENCIL);   // c4_05 카드 날짜 고치기
		Add(TEXT("cans"), A(FVector(30, -11, -17), FRotator(20, 15, 0)), A(FVector(30, 11, -17), FRotator(20, -15, 0)), H_CANS);  // c4_03 자판기 음료 둘
		return M;
	}

	UStaticMesh* Shape(const TCHAR* Name) { return LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), Name, Name)); }
}

const FAsaHandsPose* UAsaHands::FindPose(FName Name) { return Poses().Find(Name); }

UAsaHands::UAsaHands()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickGroup = TG_PostUpdateWork;
}

UStaticMeshComponent* UAsaHands::Mk(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot)
{
	AActor* O = GetOwner();
	UStaticMeshComponent* M = NewObject<UStaticMeshComponent>(O);
	M->SetStaticMesh(Shape(Mesh));
	M->SetupAttachment(Parent);
	M->SetRelativeLocation(Loc);
	M->SetRelativeRotation(Rot);
	M->SetRelativeScale3D(Size / 100.f);
	M->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	M->SetCastShadow(false);
	M->RegisterComponent();
	static UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	UMaterialInstanceDynamic* MI = UMaterialInstanceDynamic::Create(Base, O);
	MI->SetVectorParameterValue(TEXT("Color"), C);
	M->SetMaterial(0, MI);
	AllPrims.Add(M);
	return M;
}

void UAsaHands::Build()
{
	if (bBuilt) return;
	bBuilt = true;
	auto Scene = [&](USceneComponent* Parent) { USceneComponent* S = NewObject<USceneComponent>(GetOwner()); S->SetupAttachment(Parent); S->RegisterComponent(); return S; };
	RigL = Scene(this); RigR = Scene(this);
	WristL = Scene(RigL); WristR = Scene(RigR);
	// 팔: 손목 피벗에서 -X 로 아래팔(원기둥을 Pitch 90 으로 눕힘), +X 로 손
	auto Arm = [&](USceneComponent* Wr, TArray<UStaticMeshComponent*>& Sl, UStaticMeshComponent*& Hand)
	{
		Mk(Wr, TEXT("Cylinder"), FVector(-20, 0, 0), FVector(6.5f, 6.5f, 40), Skin, FRotator(90, 0, 0));          // 아래팔(맨살)
		UStaticMeshComponent* S = Mk(Wr, TEXT("Cylinder"), FVector(-34, 0, 0), FVector(8.5f, 8.5f, 26), Shirt, FRotator(90, 0, 0));   // 소매
		UStaticMeshComponent* Cuff = Mk(Wr, TEXT("Cylinder"), FVector(-21, 0, 0), FVector(9.2f, 9.2f, 3), Shirt, FRotator(90, 0, 0)); // 걷어 올린 단
		Sl = { S, Cuff };
		for (UStaticMeshComponent* X : Sl) SleeveMats.Add(Cast<UMaterialInstanceDynamic>(X->GetMaterial(0)));
		Hand = Mk(Wr, TEXT("Cube"), FVector(5, 0, 0), FVector(9, 8, 6), Skin);
		Mk(Hand, TEXT("Cube"), FVector(-10, 55, 10), FVector(45, 25, 30), Skin);                                    // 엄지(손 비율 기준)
	};
	Arm(WristL, SleeveL, HandL);
	Arm(WristR, SleeveR, HandR);
	// 소품: 카메라 공간 자리(같은 쪽 Rig 에 붙어 손과 함께 오르내림)
	auto Prop = [&](uint32 Id, USceneComponent* Rig) { USceneComponent* S = Scene(Rig); Props.Add(Id, S); S->SetVisibility(false, true); return S; };
	{
		USceneComponent* U = Prop(H_UMB, RigR);
		Mk(U, TEXT("Cylinder"), FVector(33, 12, 14), FVector(1.6f, 1.6f, 62), FLinearColor(0.15f, 0.15f, 0.15f));     // 우산대
		UStaticMeshComponent* Can = Mk(U, TEXT("Cone"), FVector(33, 12, 46), FVector(112, 112, 24), Coat);             // 우산 천(아래 가장자리가 화면 위쪽에 걸림)
		UmbMats.Add(Cast<UMaterialInstanceDynamic>(Can->GetMaterial(0)));
		Mk(U, TEXT("Cylinder"), FVector(33, 12, -15), FVector(2.6f, 2.6f, 7), FLinearColor(0.1f, 0.08f, 0.06f));      // 손잡이
	}
	{
		USceneComponent* B = Prop(H_BAG, RigR);
		Mk(B, TEXT("Cube"), FVector(22, 0, 32), FVector(30, 42, 11), FLinearColor(0.1f, 0.11f, 0.18f));             // 학생 가방(두 Rig 모두 카메라 원점 기준)
	}
	{
		USceneComponent* C = Prop(H_CAM, RigR);
		Mk(C, TEXT("Cube"), FVector(30, 0, -8), FVector(7, 14, 8.5f), FLinearColor(0.06f, 0.06f, 0.06f));
		Mk(C, TEXT("Cylinder"), FVector(35, 0, -8), FVector(5, 5, 4), FLinearColor(0.12f, 0.12f, 0.12f), FRotator(90, 0, 0));
		Mk(C, TEXT("Cube"), FVector(30, 0, -3.3f), FVector(5, 12.6f, 1), FLinearColor(0.65f, 0.65f, 0.63f));          // 윗판 은색
	}
	{
		USceneComponent* C = Prop(H_CAM_LOW, RigR);                                                                    // 같은 카메라를 가슴 아래에
		Mk(C, TEXT("Cube"), FVector(29, 0, -27), FVector(7, 14, 8.5f), FLinearColor(0.06f, 0.06f, 0.06f), FRotator(-25, 0, 0));
		Mk(C, TEXT("Cylinder"), FVector(33, 0, -25), FVector(5, 5, 4), FLinearColor(0.12f, 0.12f, 0.12f), FRotator(65, 0, 0));
	}
	{
		USceneComponent* P = Prop(H_PHONE, RigR);
		Mk(P, TEXT("Cube"), FVector(33, 6, -12), FVector(0.9f, 7, 14.5f), FLinearColor(0.05f, 0.05f, 0.06f), FRotator(-20, 15, 0));
	}
	{
		USceneComponent* N = Prop(H_NOTE, RigR);
		Mk(N, TEXT("Cube"), FVector(31, 0, -12), FVector(15, 22, 1), FLinearColor(0.93f, 0.91f, 0.84f), FRotator(35, 0, 0));   // 펼친 노트
	}
	{
		USceneComponent* L = Prop(H_LANTERN, RigR);
		UStaticMeshComponent* Body = Mk(L, TEXT("Cylinder"), FVector(33, 10, -23), FVector(8, 8, 13), FLinearColor(0.9f, 0.78f, 0.5f));
		Lamp = NewObject<UPointLightComponent>(GetOwner());
		Lamp->SetupAttachment(Body);
		Lamp->SetIntensityUnits(ELightUnits::Candelas); Lamp->SetIntensity(20.f); Lamp->SetAttenuationRadius(600.f); Lamp->SetLightColor(FLinearColor(1.f, 0.72f, 0.42f));
		Lamp->SetCastShadows(false);
		Lamp->RegisterComponent();
	}
	{
		USceneComponent* K = Prop(H_KEY, RigL);
		Mk(K, TEXT("Cube"), FVector(37, -4, -13), FVector(5, 1.4f, 0.5f), FLinearColor(0.75f, 0.72f, 0.65f));
		Mk(K, TEXT("Cube"), FVector(40, -2, -13), FVector(3.5f, 2.5f, 0.3f), FLinearColor(0.9f, 0.78f, 0.1f));          // 노란 꼬리표
	}
	{
		USceneComponent* C = Prop(H_CARD, RigL);
		Mk(C, TEXT("Cube"), FVector(32, -6, -11), FVector(10, 7, 0.4f), FLinearColor(0.96f, 0.95f, 0.88f), FRotator(30, 0, 0));
	}
	{
		USceneComponent* P = Prop(H_PENCIL, RigR);
		Mk(P, TEXT("Cylinder"), FVector(33, 5, -12), FVector(0.8f, 0.8f, 7), FLinearColor(0.75f, 0.6f, 0.2f), FRotator(40, 0, 60));
	}
	{
		USceneComponent* C = Prop(H_CANS, RigR);
		Mk(C, TEXT("Cylinder"), FVector(34, 11, -12), FVector(6.5f, 6.5f, 12), FLinearColor(0.75f, 0.2f, 0.18f));
		Mk(C, TEXT("Cylinder"), FVector(34, -11, -12), FVector(6.5f, 6.5f, 12), FLinearColor(0.2f, 0.4f, 0.7f));
	}
	{
		USceneComponent* H = Prop(H_HER_WRIST, RigL);                                                                  // 시오리 손이 앞에서 손목을 감쌈
		Mk(H, TEXT("Cube"), FVector(46, -2, -15), FVector(8, 9, 7), HerSkin);
		Mk(H, TEXT("Cylinder"), FVector(60, -2, -13), FVector(5.5f, 5.5f, 24), HerSkin, FRotator(80, 0, 0));
	}
	{
		USceneComponent* H = Prop(H_HER_FINGERS, RigL);                                                                // 시오리가 손가락 두 개를 잡음(오른쪽에서)
		Mk(H, TEXT("Cube"), FVector(31, -10, -30), FVector(7, 8, 6), HerSkin);
		Mk(H, TEXT("Cylinder"), FVector(31, 2, -36), FVector(5.5f, 5.5f, 22), HerSkin, FRotator(0, 0, 70));
	}
	SetVisibility(false, true);
}

void UAsaHands::BeginPlay()
{
	Super::BeginPlay();
	Build();
	// 노트 사진엔 손이 안 찍히게
	if (AAsaCharacter* Ch = Cast<AAsaCharacter>(GetOwner()))
		if (Ch->Capture) for (UPrimitiveComponent* P : AllPrims) Ch->Capture->HideComponent(P);
}

void UAsaHands::SetSleeve(FName Kind)
{
	Build();
	bCoat = Kind == TEXT("coat");
	for (UMaterialInstanceDynamic* M : SleeveMats) if (M) M->SetVectorParameterValue(TEXT("Color"), bCoat ? Coat : Shirt);
	// 코트는 소매가 손목까지: 소매를 앞으로 당김
	for (TArray<UStaticMeshComponent*>* S : { &SleeveL, &SleeveR })
		if (S->Num() == 2)
		{
			(*S)[0]->SetRelativeLocation(FVector(bCoat ? -17.f : -34.f, 0, 0));
			(*S)[0]->SetRelativeScale3D(FVector(bCoat ? 9.f : 8.5f, bCoat ? 9.f : 8.5f, bCoat ? 30.f : 26.f) / 100.f);
			(*S)[1]->SetRelativeLocation(FVector(bCoat ? -3.f : -21.f, 0, 0));
		}
}

void UAsaHands::SetUmbrellaColor(FLinearColor C)
{
	Build();
	for (UMaterialInstanceDynamic* M : UmbMats) if (M) M->SetVectorParameterValue(TEXT("Color"), C);
}

bool UAsaHands::SetPose(FName Pose, float Sec)
{
	if (!FindPose(Pose)) { UE_LOG(LogAsa, Warning, TEXT("[asa] 모르는 손 자세 %s"), *Pose.ToString()); return false; }
	Target = Pose; AutoOffT = Sec;
	return true;
}

void UAsaHands::ApplySide(bool bRight, const FAsaArmPose& P, float Dt, bool bSnap)
{
	USceneComponent* Wr = bRight ? WristR : WristL;
	UStaticMeshComponent* Hand = bRight ? HandR : HandL;
	if (!P.bShow) return;
	const FVector L = bSnap ? P.Loc : FMath::VInterpTo(Wr->GetRelativeLocation(), P.Loc, Dt, 10.f);
	const FRotator R = bSnap ? P.Rot : FMath::RInterpTo(Wr->GetRelativeRotation(), P.Rot, Dt, 10.f);
	Wr->SetRelativeLocation(L); Wr->SetRelativeRotation(R);
	Hand->SetRelativeScale3D(P.bFlat ? FVector(10, 8.5f, 2.6f) / 100.f : FVector(9, 8, 6) / 100.f);
}

void UAsaHands::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(Dt, TickType, ThisTickFunction);
	Build();
	Clock += Dt;
	if (AutoOffT > 0.f) { AutoOffT -= Dt; if (AutoOffT <= 0.f) Target = TEXT("none"); }
	// 자세 바꾸기: 내렸다가(W→0) 바꾸고 올림(W→1)
	const bool bSwitch = Cur != Target;
	W = FMath::FInterpConstantTo(W, (bSwitch || Cur == TEXT("none")) ? 0.f : 1.f, Dt, 4.f);
	bool bSnap = false;
	if (bSwitch && W <= 0.f) { Cur = Target; bSnap = true; }
	const FAsaHandsPose* P = FindPose(Cur);
	if (!P) return;
	ApplySide(false, P->L, Dt, bSnap);
	ApplySide(true, P->R, Dt, bSnap);
	if (P->Wobble == 1 && P->R.bShow) WristR->AddRelativeLocation(FVector(0, FMath::Sin(Clock * 9.f) * 1.6f, 0));
	if (P->Wobble == 2 && P->R.bShow) WristR->AddRelativeLocation(FVector(FMath::Sin(Clock * 23.f) * 0.25f, 0, FMath::Sin(Clock * 17.f) * 0.2f));
	const float E = FMath::SmoothStep(0.f, 1.f, W);
	RigL->SetRelativeLocation(FVector(0, 0, -40.f * (1.f - E)));
	RigR->SetRelativeLocation(FVector(0, 0, -40.f * (1.f - E)));
	const bool bVis = W > 0.01f;
	RigL->SetVisibility(bVis && P->L.bShow, false); WristL->SetVisibility(bVis && P->L.bShow, true);
	RigR->SetVisibility(bVis && P->R.bShow, false); WristR->SetVisibility(bVis && P->R.bShow, true);
	for (auto& KV : Props) KV.Value->SetVisibility(bVis && (P->Props & KV.Key) != 0, true);
}
