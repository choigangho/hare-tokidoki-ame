#include "AsaCharacter.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/SceneCaptureComponent2D.h"
#include "Engine/TextureRenderTarget2D.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "InputCoreTypes.h"
#include "Engine/World.h"
#include "Engine/StaticMesh.h"
#include "Components/StaticMeshComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "CollisionQueryParams.h"

AAsaCharacter::AAsaCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(24.f, 88.f);      // 좁은 틈(0.7 m)도 지나게
	Cam = CreateDefaultSubobject<UCameraComponent>(TEXT("Cam"));
	Cam->SetupAttachment(GetCapsuleComponent());
	Cam->SetRelativeLocation(FVector(0, 0, 68.f));          // 눈높이 약 1.56 m
	Cam->bUsePawnControlRotation = true;
	Cam->SetFieldOfView(80.f);
	Capture = CreateDefaultSubobject<USceneCaptureComponent2D>(TEXT("Capture"));
	Capture->SetupAttachment(Cam);
	Capture->bCaptureEveryFrame = false;
	Capture->bCaptureOnMovement = false;
	Capture->CaptureSource = ESceneCaptureSource::SCS_FinalColorLDR;
	Capture->FOVAngle = 62.f;                                 // 노트 카메라는 조금 좁게
	bUseControllerRotationYaw = true;
	UCharacterMovementComponent* M = GetCharacterMovement();
	M->MaxWalkSpeed = WalkSpeed;
	M->MaxStepHeight = 48.f;                                  // 계단 한 단 + 턱
	M->SetWalkableFloorAngle(50.f);
	M->JumpZVelocity = 380.f;
	M->AirControl = 0.3f;
	M->BrakingDecelerationWalking = 1400.f;
}

void AAsaCharacter::BeginPlay()
{
	Super::BeginPlay();
	// 1인칭 손: 교복 소매(남색) + 흰 셔츠 소맷부리 + 손
	UStaticMesh* Cyl = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	auto Part = [&](UStaticMesh* Mesh, const FLinearColor& Col, const FVector& Loc, const FRotator& Rot, const FVector& Scl) {
		UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(this);
		C->SetupAttachment(Cam); C->SetStaticMesh(Mesh); C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		C->SetCastShadow(false); C->SetRelativeLocation(Loc); C->SetRelativeRotation(Rot); C->SetRelativeScale3D(Scl);
		if (Base) { UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Base, this); M->SetVectorParameterValue(TEXT("Color"), Col); C->SetMaterial(0, M); }
		C->SetVisibility(false); C->RegisterComponent(); return C; };
	Sleeve = Part(Cyl, FLinearColor(0.035f, 0.045f, 0.09f), FVector(30, 16, -26), FRotator(-80, 0, 0), FVector(0.085f, 0.085f, 0.42f));
	Cuff = Part(Cyl, FLinearColor(0.85f, 0.85f, 0.82f), FVector(51, 16, -22.5f), FRotator(-80, 0, 0), FVector(0.07f, 0.07f, 0.04f));
	Hand = Part(Cube, FLinearColor(0.78f, 0.6f, 0.5f), FVector(58, 16, -21), FRotator(-10, 0, 0), FVector(0.11f, 0.035f, 0.08f));
	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		PC->SetInputMode(FInputModeGameOnly());
		PC->SetShowMouseCursor(false);
	}
}

FVector AAsaCharacter::EyeLoc() const { return Cam->GetComponentLocation(); }
FVector AAsaCharacter::EyeDir() const { return Cam->GetForwardVector(); }

void AAsaCharacter::Tick(float Dt)
{
	Super::Tick(Dt);
	APlayerController* PC = Cast<APlayerController>(GetController());
	if (!PC) return;
	UCharacterMovementComponent* M = GetCharacterMovement();

	if (!bFrozen && !bAuto)
	{
		float DX = 0, DY = 0;
		PC->GetInputMouseDelta(DX, DY);
		PC->AddYawInput(DX * 1.0f);
		PC->AddPitchInput(-DY * 1.0f);
		if (PC->IsInputKeyDown(EKeys::Left)) PC->AddYawInput(-90.f * Dt);
		if (PC->IsInputKeyDown(EKeys::Right)) PC->AddYawInput(90.f * Dt);
	}
	FVector Move = FVector::ZeroVector;
	if (!bFrozen && !bLockMove)
	{
		const FRotator Yaw(0, PC->GetControlRotation().Yaw, 0);
		const FVector F = FRotationMatrix(Yaw).GetUnitAxis(EAxis::X), R = FRotationMatrix(Yaw).GetUnitAxis(EAxis::Y);
		if (bAuto)
		{
			if (bHasAutoTarget)
			{
				FVector D = AutoTarget - GetActorLocation(); D.Z = 0;
				if (D.Size() > 40.f)
				{
					Move = D.GetSafeNormal();
					const FRotator Want = Move.Rotation();
					FRotator C = PC->GetControlRotation();
					C.Yaw = FMath::RInterpTo(FRotator(0, C.Yaw, 0), FRotator(0, Want.Yaw, 0), Dt, 6.f).Yaw;
					C.Pitch = FMath::FInterpTo(FRotator::NormalizeAxis(C.Pitch), -4.f, Dt, 2.f);
					PC->SetControlRotation(C);
				}
			}
		}
		else
		{
			if (PC->IsInputKeyDown(EKeys::W) || PC->IsInputKeyDown(EKeys::Up)) Move += F;
			if (PC->IsInputKeyDown(EKeys::S) || PC->IsInputKeyDown(EKeys::Down)) Move -= F;
			if (PC->IsInputKeyDown(EKeys::D)) Move += R;
			if (PC->IsInputKeyDown(EKeys::A)) Move -= R;
			if (PC->WasInputKeyJustPressed(EKeys::SpaceBar)) Jump();
			bRunning = PC->IsInputKeyDown(EKeys::LeftShift) || PC->IsInputKeyDown(EKeys::RightShift);
		}
		if (!Move.IsNearlyZero()) AddMovementInput(Move.GetSafeNormal(), 1.f);
		// 막힘 → 턱오르기
		if (MantleT < 0.f && !Move.IsNearlyZero() && M->IsMovingOnGround() && GetVelocity().Size2D() < 40.f) BlockedT += Dt; else BlockedT = 0.f;
		if (BlockedT > 0.25f) { BlockedT = 0.f; TryMantle(Move.GetSafeNormal2D()); }
	}
	if (MantleT >= 0.f)
	{
		MantleT += Dt / 0.45f;
		const float A = FMath::Clamp(MantleT, 0.f, 1.f);
		// 먼저 위로, 다음에 앞으로(손 짚고 넘는 느낌)
		const FVector P = FVector(FMath::Lerp(MantleFrom.X, MantleTo.X, FMath::SmoothStep(0.35f, 1.f, A)), FMath::Lerp(MantleFrom.Y, MantleTo.Y, FMath::SmoothStep(0.35f, 1.f, A)),
			FMath::Lerp(MantleFrom.Z, MantleTo.Z, FMath::SmoothStep(0.f, 0.6f, A)));
		SetActorLocation(P, false);
		if (A >= 1.f) { MantleT = -1.f; M->SetMovementMode(MOVE_Walking); }
	}
	M->MaxWalkSpeed = bRunning ? RunSpeed : WalkSpeed;

	// 손: 아래에서 올라와 앞으로 뻗음
	HandT = FMath::FInterpConstantTo(HandT, HandTo, Dt, 1.6f);
	if (Sleeve)
	{
		const bool bVis = HandT > 0.01f;
		const FVector Off(FMath::Lerp(-25.f, 0.f, HandT), 0.f, FMath::Lerp(-30.f, 0.f, FMath::SmoothStep(0.f, 1.f, HandT)));
		Sleeve->SetVisibility(bVis); Cuff->SetVisibility(bVis); Hand->SetVisibility(bVis);
		Sleeve->SetRelativeLocation(FVector(30, 16, -26) + Off); Cuff->SetRelativeLocation(FVector(51, 16, -22.5f) + Off); Hand->SetRelativeLocation(FVector(58, 16, -21) + Off);
	}

	// 걸음 흔들림(아주 작게) + 연출용 흔들림(전철)
	const float Sp = GetVelocity().Size2D();
	Bob += Dt * Sp * 0.035f;
	const float Amp = FMath::Clamp(Sp / 400.f, 0.f, 1.f);
	const FVector J = ShakeAmt > 0.f ? FVector(FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f)) * ShakeAmt : FVector::ZeroVector;
	Cam->SetRelativeLocation(FVector(0, FMath::Sin(Bob * 0.5f) * 0.8f * Amp, 68.f + FMath::Sin(Bob) * 1.6f * Amp) + J);
}

bool AAsaCharacter::TryMantle(const FVector& Dir)
{
	UWorld* W = GetWorld(); if (!W || Dir.IsNearlyZero()) return false;
	const float HH = GetCapsuleComponent()->GetScaledCapsuleHalfHeight(), Rad = GetCapsuleComponent()->GetScaledCapsuleRadius();
	const FVector Feet = GetActorLocation() - FVector(0, 0, HH);
	FCollisionQueryParams Q(SCENE_QUERY_STAT(AsaMantle), false, this);
	FHitResult H;
	// 앞에 벽(무릎~허리)이 있어야
	if (!W->LineTraceSingleByChannel(H, Feet + FVector(0, 0, 40.f), Feet + FVector(0, 0, 40.f) + Dir * (Rad + 45.f), ECC_Visibility, Q)) return false;
	// 그 위 디딜 곳: 벽 너머 25 cm 를 위에서 아래로
	const FVector Over = Feet + Dir * (Rad + 45.f + 20.f);
	if (!W->LineTraceSingleByChannel(H, Over + FVector(0, 0, 140.f), Over + FVector(0, 0, 30.f), ECC_Visibility, Q)) return false;
	const float Rise = H.ImpactPoint.Z - Feet.Z;
	if (Rise < 30.f || Rise > 128.f || H.ImpactNormal.Z < 0.7f) return false;
	const FVector To = H.ImpactPoint + FVector(0, 0, HH + 2.f);
	// 머리 위·올라선 자리에 몸이 들어가나
	if (W->SweepTestByChannel(GetActorLocation() + FVector(0, 0, Rise + 4.f), To, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeCapsule(Rad * 0.9f, HH * 0.95f), Q)) return false;
	MantleFrom = GetActorLocation(); MantleTo = To; MantleT = 0.f;
	GetCharacterMovement()->SetMovementMode(MOVE_Flying); GetCharacterMovement()->StopMovementImmediately();
	return true;
}

UTextureRenderTarget2D* AAsaCharacter::TakePhoto(int32 W, int32 H)
{
	UTextureRenderTarget2D* RT = NewObject<UTextureRenderTarget2D>(this);
	RT->RenderTargetFormat = ETextureRenderTargetFormat::RTF_RGBA8;
	RT->ClearColor = FLinearColor::Black;
	RT->InitAutoFormat(W, H);
	RT->UpdateResourceImmediate(true);
	Capture->TextureTarget = RT;
	Capture->CaptureScene();
	Capture->TextureTarget = nullptr;
	return RT;
}
