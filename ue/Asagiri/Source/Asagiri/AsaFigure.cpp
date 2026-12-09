#include "AsaFigure.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

static UStaticMesh* Shape(const TCHAR* Name)
{
	return LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), Name, Name));
}

AAsaFigure::AAsaFigure()
{
	PrimaryActorTick.bCanEverTick = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);
	Body = CreateDefaultSubobject<USceneComponent>(TEXT("Body"));
	Body->SetupAttachment(Root);
	UmbrellaRoot = CreateDefaultSubobject<USceneComponent>(TEXT("Umbrella"));
	UmbrellaRoot->SetupAttachment(Body);
	SetActorEnableCollision(false);
}

UStaticMeshComponent* AAsaFigure::Part(USceneComponent* Parent, const TCHAR* Mesh, FVector Loc, FVector Size, FLinearColor C, FRotator Rot)
{
	UStaticMeshComponent* P = NewObject<UStaticMeshComponent>(this);
	P->SetStaticMesh(Shape(Mesh));
	P->SetupAttachment(Parent);
	P->SetRelativeLocation(Loc * Scale);
	P->SetRelativeRotation(Rot);
	P->SetRelativeScale3D(Size * Scale / 100.f);
	P->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	P->SetCastShadow(true);
	P->RegisterComponent();
	static UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Base, this);
	M->SetVectorParameterValue(TEXT("Color"), C);
	P->SetMaterial(0, M);
	Parts.Add(P);
	return P;
}

void AAsaFigure::Build(float H, FLinearColor Skirt, FLinearColor Top, FLinearColor Vest, FLinearColor Hair, bool bPonytail)
{
	Scale = H / 158.f;
	const FLinearColor Skin(0.78f, 0.6f, 0.5f), Sock(0.9f, 0.9f, 0.9f), Shoe(0.12f, 0.1f, 0.1f);
	// 다리(엉덩이에서 매달린 피벗) — 피벗 컴포넌트 아래 원기둥
	auto Leg = [&](float Y) {
		USceneComponent* Pv = NewObject<USceneComponent>(this);
		Pv->SetupAttachment(Body); Pv->SetRelativeLocation(FVector(0, Y, 74) * Scale); Pv->RegisterComponent();
		UStaticMeshComponent* L = Part(Pv, TEXT("Cylinder"), FVector(0, 0, -34), FVector(11, 11, 68), Skin);
		Part(Pv, TEXT("Cylinder"), FVector(0, 0, -60), FVector(11.5f, 11.5f, 20), Sock);
		Part(Pv, TEXT("Cube"), FVector(3, 0, -71), FVector(20, 10, 6), Shoe);
		return L;
	};
	LegL = Leg(-7); LegR = Leg(7);
	Part(Body, TEXT("Cone"), FVector(0, 0, 80), FVector(44, 40, 34), Skirt);                 // 치마(아래로 퍼짐)
	Part(Body, TEXT("Cylinder"), FVector(0, 0, 112), FVector(30, 22, 40), Top);              // 몸통
	Part(Body, TEXT("Cylinder"), FVector(0, 0, 108), FVector(31, 23, 26), Vest);             // 조끼
	Part(Body, TEXT("Cylinder"), FVector(0, 0, 134), FVector(9, 9, 10), Skin);               // 목
	auto Arm = [&](float Y) {
		USceneComponent* Pv = NewObject<USceneComponent>(this);
		Pv->SetupAttachment(Body); Pv->SetRelativeLocation(FVector(0, Y, 130) * Scale); Pv->RegisterComponent();
		Part(Pv, TEXT("Cylinder"), FVector(0, 0, -10), FVector(9.5f, 9.5f, 20), Top);
		Part(Pv, TEXT("Cylinder"), FVector(0, 0, -34), FVector(7.5f, 7.5f, 30), Skin);
		return Pv;
	};
	USceneComponent* AL = Arm(-19); USceneComponent* AR = Arm(19);
	AL->ComponentTags.Add(TEXT("ArmL")); AR->ComponentTags.Add(TEXT("ArmR"));
	Head = Part(Body, TEXT("Sphere"), FVector(0, 0, 148), FVector(21, 19, 23), Skin);
	Part(Body, TEXT("Sphere"), FVector(-2.5f, 0, 151), FVector(22.5f, 21, 22), Hair);       // 머리카락(뒤로 조금)
	if (bPonytail) Part(Body, TEXT("Sphere"), FVector(-12, 0, 139), FVector(8, 8, 14), Hair);
	Part(Body, TEXT("Cube"), FVector(13, 6, 112), FVector(5, 11, 7), FLinearColor(0.05f, 0.05f, 0.05f)); // 카메라
	// 투명 우산 자리(옅은 회청색 원뿔 + 자루)
	UmbrellaRoot->SetRelativeLocation(FVector(4, 6, 0) * Scale);
	Part(UmbrellaRoot, TEXT("Cone"), FVector(0, 0, 196), FVector(108, 108, 26), FLinearColor(0.78f, 0.84f, 0.88f));
	Part(UmbrellaRoot, TEXT("Cylinder"), FVector(0, 0, 150), FVector(2, 2, 92), FLinearColor(0.2f, 0.2f, 0.2f));
	SetUmbrella(false);
}

void AAsaFigure::SetUmbrella(bool b)
{
	bUmbrella = b;
	UmbrellaRoot->SetVisibility(b, true);
}

void AAsaFigure::PlaceAt(const FVector& Feet, float Speed, float Dt)
{
	SetActorLocation(Feet);
	CurSpeed = FMath::FInterpTo(CurSpeed, Speed, Dt, 8.f);
}

void AAsaFigure::FaceDir(const FVector& D, float Dt, float Rate)
{
	if (D.Size2D() < 1.f) return;
	const FRotator Want(0, D.Rotation().Yaw, 0);
	SetActorRotation(FMath::RInterpTo(GetActorRotation(), Want, Dt, Rate));
}

void AAsaFigure::FaceTo(const FVector& P, float Dt, float Rate) { FaceDir(P - GetActorLocation(), Dt, Rate); }

void AAsaFigure::Tick(float Dt)
{
	Super::Tick(Dt);
	// 걸음: 속도에 맞춰 다리·팔 흔들고 몸을 살짝 위아래로. 서 있으면 숨쉬기만.
	const float Walk = FMath::Clamp(CurSpeed / 150.f, 0.f, 2.2f);
	Phase += Dt * (2.2f + 3.2f * FMath::Min(Walk, 1.6f)) * (Walk > 0.05f ? 1.f : 0.25f);
	const float Sw = FMath::Sin(Phase) * 28.f * FMath::Min(Walk, 1.3f);
	if (LegL && LegL->GetAttachParent()) LegL->GetAttachParent()->SetRelativeRotation(FRotator(Sw, 0, 0));
	if (LegR && LegR->GetAttachParent()) LegR->GetAttachParent()->SetRelativeRotation(FRotator(-Sw, 0, 0));
	TArray<USceneComponent*> Kids; Body->GetChildrenComponents(false, Kids);
	for (USceneComponent* K : Kids)
	{
		if (K->ComponentHasTag(TEXT("ArmL"))) K->SetRelativeRotation(FRotator(-Sw * (bUmbrella ? 0.2f : 0.8f), 0, 4));
		if (K->ComponentHasTag(TEXT("ArmR"))) K->SetRelativeRotation(bUmbrella ? FRotator(55, 0, -8) : FRotator(Sw * 0.8f, 0, -4));
	}
	const float BobZ = Walk > 0.05f ? FMath::Abs(FMath::Sin(Phase)) * 2.5f * Scale : FMath::Sin(Phase) * 0.6f;
	Body->SetRelativeLocation(FVector(0, 0, BobZ));
	Body->SetRelativeRotation(FRotator(-4.f * FMath::Min(Walk, 1.5f), 0, 0));   // 걸을 때 살짝 앞으로
}
