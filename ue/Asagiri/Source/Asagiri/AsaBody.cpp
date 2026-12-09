#include "AsaBody.h"
#include "AsaCharacter.h"
#include "AsaLog.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "InputCoreTypes.h"

namespace
{
	const float CrouchHalf = 42.f;     // 웅크린 캡슐 반높이(전체 84 cm) — 暗渠 허리~가슴 높이에 맞춤
	const float NarrowR = 19.f;        // 틈에서 캡슐 반지름(원래 24)
	const float NarrowGap = 72.f;      // 양옆 벽 사이가 이보다 좁으면 옆으로 걷기
}

UAsaBody::UAsaBody()
{
	PrimaryComponentTick.bCanEverTick = true;
	PrimaryComponentTick.TickGroup = TG_PrePhysics;
}

AAsaCharacter* UAsaBody::Ch() const { return Cast<AAsaCharacter>(GetOwner()); }

void UAsaBody::BeginPlay()
{
	Super::BeginPlay();
	AAsaCharacter* C = Ch();
	if (!C) return;
	// 순서: 캐릭터 Tick(키·속도·카메라 흔들림) → 이 부품(덮어쓰기) → 이동 계산
	if (C->PrimaryActorTick.bCanEverTick && C->PrimaryActorTick.IsTickFunctionRegistered()) AddTickPrerequisiteActor(C);   // 캐릭터가 Tick 안 하면 걸지 않음(경고 줄줄이)
	UCharacterMovementComponent* M = C->GetCharacterMovement();
	M->PrimaryComponentTick.AddPrerequisite(this, PrimaryComponentTick);
	M->GetNavAgentPropertiesRef().bCanCrouch = true;
	M->SetCrouchedHalfHeight(CrouchHalf);
	M->MaxWalkSpeedCrouched = 120.f;
	M->bCanWalkOffLedgesWhenCrouching = true;
	EyeStand = C->GetCapsuleComponent()->GetUnscaledCapsuleHalfHeight() + 68.f;
	StandRadius = C->GetCapsuleComponent()->GetUnscaledCapsuleRadius();   // 캐릭터 기본(지금 24)
	Eye = EyeWant = EyeStand;
}

float UAsaBody::CeilingAbove(const FVector& FeetAt, float MaxUp) const
{
	FHitResult H; FCollisionQueryParams Q(TEXT("AsaCeil"), false, GetOwner());
	const FVector A = FeetAt + FVector(0, 0, 40.f), B = FeetAt + FVector(0, 0, MaxUp);
	if (GetWorld()->SweepSingleByChannel(H, A, B, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeSphere(16.f), Q))
		return H.Location.Z + 16.f - FeetAt.Z;
	return MaxUp + 100.f;
}

float UAsaBody::GapWidth(const FVector& At, const FVector& Right) const
{
	FCollisionQueryParams Q(TEXT("AsaGap"), false, GetOwner());
	auto Side = [&](float S) { FHitResult H; return GetWorld()->LineTraceSingleByChannel(H, At, At + Right * S * 120.f, ECC_Pawn, Q) ? H.Distance : 120.f; };
	return Side(1.f) + Side(-1.f);
}

void UAsaBody::SitAt(const FVector& Seat, const FVector& Face, float EyeAboveSeat, float MinSec)
{
	bSit = true; SitSeat = Seat; SitFace = Face; SitEye = EyeAboveSeat; SitT = 0.f; SitMin = MinSec;
	if (AAsaCharacter* C = Ch()) { C->bLockMove = true; bLockedByMe = true; }
}

void UAsaBody::StandUp()
{
	bSit = false;
	if (AAsaCharacter* C = Ch()) if (bLockedByMe) { C->bLockMove = false; bLockedByMe = false; }
}

void UAsaBody::Slip()
{
	if (SlipT < 0.f) if (AAsaCharacter* C = Ch()) bPrevLock = C->bLockMove;
	SlipT = 0.f;
}
void UAsaBody::Nod(float Deg) { NodT = 0.f; NodDeg = Deg; }

void UAsaBody::SetCameraRaise(float A)
{
	RaiseIn = FMath::Clamp(A, 0.f, 1.f);
	RaiseStamp = GetWorld() ? GetWorld()->GetTimeSeconds() : 0.f;
}

void UAsaBody::TickComponent(float Dt, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(Dt, TickType, ThisTickFunction);
	AAsaCharacter* C = Ch();
	if (!C) return;
	APlayerController* PC = Cast<APlayerController>(C->GetController());
	if (!PC) return;                                          // 캐릭터 Tick 도 컨트롤러 없으면 카메라를 안 놓음 → 덧붙이면 쌓임
	UCharacterMovementComponent* M = C->GetCharacterMovement();
	UCapsuleComponent* Cap = C->GetCapsuleComponent();
	const float Half = Cap->GetScaledCapsuleHalfHeight();
	const FVector Feet = C->GetActorLocation() - FVector(0, 0, Half);
	const FRotator Yaw(0, PC ? PC->GetControlRotation().Yaw : C->GetActorRotation().Yaw, 0);
	const FVector Fw = Yaw.Vector(), Rt = FRotationMatrix(Yaw).GetUnitAxis(EAxis::Y);
	const FVector Vel = C->GetVelocity();
	const FVector MoveDir = Vel.Size2D() > 20.f ? Vel.GetSafeNormal2D() : Fw;

	// ── 자동 웅크리기: 지금 자리와 반걸음 앞 천장 중 낮은 것 ──
	EyeWant = EyeStand;
	const bool bMantle = C->MantleT >= 0.f;                  // 턱오르기 중엔 자세 판단 쉼(캐릭터가 위치를 직접 옮김)
	if (bAutoPosture && !bSit && !bMantle)
	{
		const float Ceil = FMath::Min(CeilingAbove(Feet, 230.f), CeilingAbove(Feet + MoveDir * 55.f, 230.f));
		const bool bLow = Ceil < 178.f;
		if (bLow && !C->bIsCrouched) C->Crouch();
		else if (!bLow && C->bIsCrouched && Ceil > 190.f) C->UnCrouch();
		if (bLow) EyeWant = FMath::Clamp(Ceil - 22.f, 70.f, EyeStand);
		// ── 좁은 틈: 어깨 높이에서 양옆 ──
		const FVector Chest = Feet + FVector(0, 0, 120.f);
		const float GapHere = GapWidth(Chest, Rt), GapAhead = GapWidth(Chest + MoveDir * 45.f, FRotationMatrix(MoveDir.Rotation()).GetUnitAxis(EAxis::Y));
		const bool bWantNarrow = FMath::Min(GapHere, GapAhead) < NarrowGap;
		if (bWantNarrow && !bNarrow) { Cap->SetCapsuleRadius(NarrowR); bNarrow = true; }
		else if (!bWantNarrow && bNarrow && GapHere > NarrowGap + 8.f) { Cap->SetCapsuleRadius(StandRadius); bNarrow = false; }
	}
	// ── 얕은 웅크림: C / 왼쪽 Ctrl 누르는 동안 약 10 cm ──
	const bool bSoftKey = !C->bFrozen && (PC->IsInputKeyDown(EKeys::C) || PC->IsInputKeyDown(EKeys::LeftControl));
	Soft = FMath::FInterpConstantTo(Soft, bSoftKey ? 1.f : 0.f, Dt, 5.f);
	EyeWant -= SoftDrop * FMath::SmoothStep(0.f, 1.f, Soft);
	// ── 앉기 ──
	if (bSit)
	{
		SitT += Dt;
		EyeWant = FMath::Clamp(SitSeat.Z + SitEye - Feet.Z, 50.f, 200.f);
		if (PC && SitT < 0.8f)
		{
			FRotator R = PC->GetControlRotation();
			const FRotator Want = (SitFace - C->GetActorLocation()).Rotation();
			R.Yaw = FMath::RInterpTo(FRotator(0, R.Yaw, 0), FRotator(0, Want.Yaw, 0), Dt, 5.f).Yaw;
			PC->SetControlRotation(R);
		}
		if (PC && SitT > SitMin && (PC->WasInputKeyJustPressed(EKeys::W) || PC->WasInputKeyJustPressed(EKeys::S) || PC->WasInputKeyJustPressed(EKeys::E))) StandUp();
	}
	// ── 미끄러짐: 0.25초에 쿵 → 1초 주저앉음 → 0.6초에 일어남 ──
	float Jolt = 0.f;
	if (SlipT >= 0.f)
	{
		SlipT += Dt;
		const float D = SlipT < 0.25f ? SlipT / 0.25f : SlipT < 1.25f ? 1.f : FMath::Clamp(1.f - (SlipT - 1.25f) / 0.6f, 0.f, 1.f);
		EyeWant = FMath::Lerp(EyeWant, 72.f, D);
		Jolt = SlipT < 0.45f ? (0.45f - SlipT) * 6.f : 0.f;
		C->bLockMove = true;
		if (SlipT >= 1.85f) { SlipT = -1.f; C->bLockMove = bPrevLock || bSit; }
	}
	// ── 눈높이: 내려갈 땐 빨리, 올라갈 땐 천천히 ──
	const float Rate = EyeWant < Eye ? (SlipT >= 0.f && SlipT < 0.3f ? 30.f : 7.f) : 3.5f;
	Eye = FMath::FInterpTo(Eye, EyeWant, Dt, Rate);
	// ── 카메라 들기: 0.25초 안 오면 내려놓은 것 ──
	{
		const float In = (RaiseStamp >= 0.f && GetWorld()->GetTimeSeconds() - RaiseStamp < 0.25f) ? RaiseIn : 0.f;
		Raise = FMath::FInterpConstantTo(Raise, In, Dt, 1.f / 0.18f);
	}
	// 캐릭터가 이번 프레임에 카메라를 (0, 흔들림, 68+흔들림) 으로 놓았음 → 높이만 덧붙임
	const float Base = Cap->GetUnscaledCapsuleHalfHeight() + 68.f;   // 이 캡슐 높이에서 카메라가 있는 눈높이
	FVector J = FVector::ZeroVector;
	if (Jolt > 0.f) J = FVector(FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f), FMath::FRandRange(-1.f, 1.f)) * Jolt;
	// 카메라를 대고 있으면 걸음 흔들림을 반으로(캐릭터가 놓은 흔들림 = 지금 위치 - (0,0,68))
	FVector BobOff = FVector::ZeroVector;
	if (Raise > 0.01f)
	{
		const FVector Now = C->Cam->GetRelativeLocation();
		BobOff = -FVector(0, Now.Y, Now.Z - 68.f) * 0.5f * Raise;
	}
	C->Cam->AddRelativeLocation(FVector(0, 0, Eye - Base) + J + BobOff);

	// ── 화면 기울임(틈) · 꾸벅 ──
	if (PC)
	{
		FRotator R = PC->GetControlRotation();
		Roll = FMath::FInterpTo(Roll, bNarrow ? 6.f : 0.f, Dt, 4.f);
		R.Roll += Roll - RollApplied; RollApplied = Roll;
		float NodP = 0.f;
		if (NodT >= 0.f) { NodT += Dt; NodP = -NodDeg * FMath::Sin(FMath::Clamp(NodT / 0.7f, 0.f, 1.f) * PI); if (NodT > 0.7f) NodT = -1.f; }
		R.Pitch += NodP - PitchApplied; PitchApplied = NodP;
		PC->SetControlRotation(R);
	}

	// ── 속도: 틈·제한·멈춤 ──
	float Cap2 = M->MaxWalkSpeed;
	if (bNarrow) Cap2 = FMath::Min(Cap2, 95.f);
	if (SpeedCap > 0.f) Cap2 = FMath::Min(Cap2, SpeedCap);
	if (PaceCap > 0.f) Cap2 = FMath::Min(Cap2, PaceCap);
	if (Soft > 0.5f) Cap2 = FMath::Min(Cap2, 150.f);
	if (Raise > 0.01f) Cap2 = FMath::Min(Cap2, FMath::Lerp(C->WalkSpeed, CamCap, Raise));   // 카메라 대고는 뛰지 않음
	if (StopR > 0.f)
	{
		const FVector To = StopAt - Feet;
		const float Dist = To.Size2D();
		const bool bToward = FVector::DotProduct(Fw, To.GetSafeNormal2D()) > 0.2f;
		if (bToward) Cap2 = FMath::Min(Cap2, C->WalkSpeed * FMath::Clamp((Dist - StopR) / StopRamp, 0.f, 1.f));
	}
	M->MaxWalkSpeed = Cap2;
	M->MaxWalkSpeedCrouched = FMath::Min(120.f, Cap2);
}
