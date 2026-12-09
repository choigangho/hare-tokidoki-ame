#include "AsaDoor.h"
#include "AsaActs.h"
#include "AsaHands.h"
#include "AsaFigure.h"
#include "AsaLog.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/Pawn.h"
#include "GameFramework/PlayerController.h"
#include "InputCoreTypes.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

AAsaDoor::AAsaDoor()
{
	PrimaryActorTick.bCanEverTick = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);
	Hinge = CreateDefaultSubobject<USceneComponent>(TEXT("Hinge"));
	Hinge->SetupAttachment(Root);
	Hinge->SetMobility(EComponentMobility::Movable);
	Panel = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Panel"));
	Panel->SetupAttachment(Hinge);
	Panel->SetMobility(EComponentMobility::Movable);
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
	if (Cube.Succeeded()) Panel->SetStaticMesh(Cube.Object);
	Panel->SetCollisionProfileName(TEXT("BlockAll"));
}

void AAsaDoor::BeginPlay()
{
	Super::BeginPlay();
	// 판: 경첩(원점)에서 +Y 로 폭만큼, 바닥에서 위로
	Panel->SetRelativeLocation(FVector(0, Width * 0.5f, Height * 0.5f));
	Panel->SetRelativeScale3D(FVector(Thick, Width, Height) / 100.f);
	static UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	UMaterialInstanceDynamic* MI = UMaterialInstanceDynamic::Create(Base, this);
	MI->SetVectorParameterValue(TEXT("Color"), Color);
	Panel->SetMaterial(0, MI);
	if (DoorTag != NAME_None)
	{
		for (TActorIterator<AActor> It(GetWorld()); It; ++It)
			if (*It != this && It->ActorHasTag(DoorTag))
			{
				if (USceneComponent* R = It->GetRootComponent()) R->SetMobility(EComponentMobility::Movable);
				It->AttachToComponent(Hinge, FAttachmentTransformRules::KeepWorldTransform);
				Panel->SetVisibility(false); Panel->SetCollisionEnabled(ECollisionEnabled::NoCollision);
				UE_LOG(LogAsa, Display, TEXT("[asa] 문 %s ← %s"), *DoorTag.ToString(), *It->GetName());
				break;
			}
	}
}

FVector AAsaDoor::Center() const { return GetActorLocation() + GetActorRightVector() * Width * 0.5f + FVector(0, 0, 90.f); }

void AAsaDoor::Tick(float Dt)
{
	Super::Tick(Dt);
	const FVector C = Center();
	// 인물이 가까우면 열림(감독이 시오리를 문 앞까지 걷게 하면 저절로)
	bool bNear = false;
	if (bAutoForFigures && !bLocked)
		for (TActorIterator<AAsaFigure> It(GetWorld()); It; ++It)
			if (!It->IsHidden() && FVector::Dist(It->GetActorLocation() + FVector(0, 0, 90.f), C) < 170.f) { bNear = true; break; }
	if (bNear) { if (!bWantOpen) OnDoor.Broadcast(this, true); bWantOpen = true; HoldT = 2.5f; }
	// 플레이어 E
	if (APlayerController* PC = UGameplayStatics::GetPlayerController(this, 0))
		if (APawn* P = PC->GetPawn())
			if (!bLocked && PC->WasInputKeyJustPressed(EKeys::E) && FVector::Dist(P->GetActorLocation(), C) < 180.f)
			{
				bWantOpen = !bWantOpen; HoldT = bWantOpen ? 1e9f : 0.f;
				OnDoor.Broadcast(this, bWantOpen);
				if (UAsaHands* H = AsaActs::Hands(GetWorld())) H->PlayAction(TEXT("reach"));   // 손 뻗어 미는 동작
			}
	if (HoldT < 1e8f && HoldT > 0.f) { HoldT -= Dt; if (HoldT <= 0.f) { bWantOpen = false; OnDoor.Broadcast(this, false); } }
	// 녹슨 문: 20% 에서 0.35초 덜컥
	if (bSticky && bWantOpen && !bJammed && Open > 0.2f) { bJammed = true; JamT = 0.35f; }
	if (JamT > 0.f) { JamT -= Dt; return; }
	const float Want = bWantOpen ? 1.f : 0.f;
	Open = FMath::FInterpConstantTo(Open, Want, Dt, Speed);
	Hinge->SetRelativeRotation(FRotator(0, OpenYaw * FMath::SmoothStep(0.f, 1.f, Open), 0));
}
