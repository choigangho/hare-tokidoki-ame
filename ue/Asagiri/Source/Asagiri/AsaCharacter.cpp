#include "AsaCharacter.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/SceneCaptureComponent2D.h"
#include "Engine/TextureRenderTarget2D.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "InputCoreTypes.h"

AAsaCharacter::AAsaCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(30.f, 88.f);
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
	}
	M->MaxWalkSpeed = bRunning ? RunSpeed : WalkSpeed;

	// 걸음 흔들림(아주 작게) + 연출용 흔들림(전철)
	const float Sp = GetVelocity().Size2D();
	Bob += Dt * Sp * 0.035f;
	const float Amp = FMath::Clamp(Sp / 400.f, 0.f, 1.f);
	const FVector J = ShakeAmt > 0.f ? FVector(FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f)) * ShakeAmt : FVector::ZeroVector;
	Cam->SetRelativeLocation(FVector(0, FMath::Sin(Bob * 0.5f) * 0.8f * Amp, 68.f + FMath::Sin(Bob) * 1.6f * Amp) + J);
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
